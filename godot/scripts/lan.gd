extends Node
## Local co-op over Wi-Fi or a phone hotspot - no internet.
## The host runs an ENet server and answers "is anyone hosting?" pings; guests ping every broadcast address
## they can think of (plus the likely hotspot gateway, which is the host when the host shares the hotspot)
## and list whoever answers.

signal hosts_changed
signal connected            # guest: connected to a host / host: a guest joined
signal disconnected(reason: String)
signal packet(data: Array)  # a message from the other phone
signal partner_lost         # host: the guest's line dropped (the kitchen stays open so it can come back)

const GAME_PORT = 24567
const ASK_PORT = 24568
const REPLY_PORT = 24569
const MAGIC = "CCCHOP1"

var role = ""              # "", "host", "guest"
var hosts = {}             # ip -> {name, seen}
var peer_id = 0            # the other phone's peer id
var my_name = ""
var _ask: PacketPeerUDP     # host: listens for pings
var _reply: PacketPeerUDP   # guest: listens for answers and host beacons
var _ping_t = 0.0
var bind_ip = "*"           # tests bind to 127.0.0.1
var fake_lag = 0.0          # tests (--lag ms): hold every outgoing packet this long, like a slow hotspot
var _held = []
var max_sent = 0            # biggest packet sent (bytes, compressed), for tests
var mute = false            # tests: a dead hotspot (nothing goes out, nothing comes in, no disconnect)
var last_ip = ""            # guest: the host it joined, to reconnect to
var last_heard = 0          # msec of the last packet from the other phone (both sides beat twice a second)
var _beat_t = 0.0

func _ready() -> void:
	my_name = OS.get_model_name() if OS.get_model_name() != "GenericDevice" else "Chef"
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connection_failed.connect(func(): _fail("Could not reach that kitchen."))
	multiplayer.server_disconnected.connect(func(): _fail("The host left."))
	var smp = multiplayer as SceneMultiplayer
	if smp: smp.peer_packet.connect(_on_packet)

func local_ips() -> Array:
	var out = []
	for ip in IP.get_local_addresses():
		if ip.count(".") == 3 and not ip.begins_with("127.") and not ip.begins_with("169.254."): out.append(ip)
	return out

func host() -> Error:
	stop()
	var e = ENetMultiplayerPeer.new()
	e.set_bind_ip(bind_ip)
	var err = e.create_server(GAME_PORT, 2)   # room for a returning guest while its old line times out
	if err != OK: return err
	multiplayer.multiplayer_peer = e
	_ask = PacketPeerUDP.new()
	_ask.set_broadcast_enabled(true)
	_ask.bind(ASK_PORT, bind_ip)
	role = "host"
	return OK

func search() -> void:
	stop()
	hosts.clear()
	_reply = PacketPeerUDP.new()
	_reply.set_broadcast_enabled(true)
	_reply.bind(REPLY_PORT)
	role = "searching"
	_ping_t = 0.0

func join(ip: String) -> Error:
	if _reply: _reply.close(); _reply = null
	last_ip = ip
	var e = ENetMultiplayerPeer.new()
	var err = e.create_client(ip, GAME_PORT)
	if err != OK: return err
	multiplayer.multiplayer_peer = e
	role = "guest"
	return OK

func stop() -> void:
	if multiplayer.multiplayer_peer and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer):
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if _ask: _ask.close(); _ask = null
	if _reply: _reply.close(); _reply = null
	role = ""; peer_id = 0

func is_live() -> bool:
	return peer_id != 0

func my_pid() -> int:
	return 1 if role == "guest" else 0

## Send an Array message. reliable=false for snapshots and controls (latest wins).
func send(data: Array, reliable = true) -> void:
	if peer_id == 0 or mute: return
	var smp = multiplayer as SceneMultiplayer
	var raw = var_to_bytes(data)
	# Snapshots are 4-10 KB raw; deflate cuts them ~3x so fewer fragments get lost on a hotspot.
	# shortcut: busy fights still send 2-3 KB (2-3 fragments); quantize positions in the snapshot if hotspot co-op stutters.
	var packed = raw.compress(FileAccess.COMPRESSION_DEFLATE)
	assert(packed.decompress_dynamic(1 << 20, FileAccess.COMPRESSION_DEFLATE) == raw)
	max_sent = maxi(max_sent, packed.size())
	var mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
	if fake_lag > 0.0:
		_held.append([Time.get_ticks_msec() + int(fake_lag * 1000.0), packed, mode])
		return
	smp.send_bytes(packed, peer_id, mode, 0)

func _process(delta: float) -> void:
	if peer_id != 0:
		_beat_t -= delta
		if _beat_t <= 0.0:
			_beat_t = 0.5; send(["k"], false)   # heartbeat, so a silent phone (paused, in a menu) still counts as there
	while _held.size() and _held[0][0] <= Time.get_ticks_msec():
		var h = _held.pop_front()
		if peer_id != 0: (multiplayer as SceneMultiplayer).send_bytes(h[1], peer_id, h[2], 0)
	if _ask:
		while _ask.get_available_packet_count() > 0:
			var msg = _ask.get_packet().get_string_from_utf8()
			var ip = _ask.get_packet_ip()
			if msg.begins_with(MAGIC + "?") and peer_id == 0:
				var out = PacketPeerUDP.new(); out.set_broadcast_enabled(true)
				out.set_dest_address(ip, REPLY_PORT); out.put_packet((MAGIC + "!" + my_name).to_utf8_buffer()); out.close()
	if _reply:
		while _reply.get_available_packet_count() > 0:
			var msg = _reply.get_packet().get_string_from_utf8()
			var ip = _reply.get_packet_ip()
			if msg.begins_with(MAGIC + "!"):
				var fresh = not hosts.has(ip)
				hosts[ip] = {"name": msg.substr(MAGIC.length() + 1), "seen": Time.get_ticks_msec()}
				if fresh: hosts_changed.emit()
		_ping_t -= delta
		if _ping_t <= 0.0:
			_ping_t = 0.7
			_ping()

func _ping() -> void:
	var targets = {"255.255.255.255": true}
	for ip in local_ips():
		var p: PackedStringArray = ip.split(".")
		targets["%s.%s.%s.255" % [p[0], p[1], p[2]]] = true
		targets["%s.%s.%s.1" % [p[0], p[1], p[2]]] = true   # hotspot / router gateway
	var u = PacketPeerUDP.new(); u.set_broadcast_enabled(true)
	for t in targets:
		u.set_dest_address(t, ASK_PORT); u.put_packet((MAGIC + "?").to_utf8_buffer())
	u.close()

func _on_peer_connected(id: int) -> void:
	if peer_id != 0:
		if role != "host" or id == peer_id: return
		call_deferred("_kick", peer_id)   # the guest came back on a new line before its old one timed out
	peer_id = id if role == "host" else 1
	last_heard = Time.get_ticks_msec()
	connected.emit()

func _kick(id: int) -> void:
	if multiplayer.multiplayer_peer and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer): multiplayer.multiplayer_peer.disconnect_peer(id)

## Host: give up on a silent guest (its old line is closed; the kitchen stays open for it to return).
func drop_partner() -> void:
	if peer_id == 0: return
	var old = peer_id
	peer_id = 0
	call_deferred("_kick", old)

func _on_peer_disconnected(id: int) -> void:
	if role == "host":
		if id == peer_id:
			peer_id = 0; call_deferred("emit_signal", "partner_lost")
	elif id == peer_id or id == 1:
		_fail("Your partner left the kitchen.")

## Never tear the connection down inside the network's own callback (that crashes); do it right after.
var _failing = false

func _fail(reason: String) -> void:
	if _failing: return
	_failing = true
	call_deferred("_finish_fail", reason)

func _finish_fail(reason: String) -> void:
	_failing = false
	var was = role
	stop()
	if was != "": disconnected.emit(reason)

func stop_soon() -> void:
	call_deferred("stop")

func _on_packet(_id: int, bytes: PackedByteArray) -> void:
	if mute: return
	last_heard = Time.get_ticks_msec()
	var raw = bytes.decompress_dynamic(1 << 20, FileAccess.COMPRESSION_DEFLATE)  # 1 MB cap: never inflate a hostile packet unbounded
	if raw.is_empty(): return
	var v = bytes_to_var(raw)
	if v is Array: packet.emit(v)
