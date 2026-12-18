extends Node
## Cloud save through Google Play Games Saved Games: meta.json mirrored to one snapshot, so a new phone or a
## reinstall gets the progress back (stars bought with money included). Talks to the GodotPlayGameServices Android
## singleton straight; on PC and in tests there is none and every call here does nothing.

const SLOT = "meta"
const PUSH_DELAY = 20.0   # seconds after a save before it goes up, so a burst of saves is one upload
const BOARD_OVERTIME = "CgkImZfvnqQNEAIQBA"    # Play Games leaderboard for the best Overtime waves after a win
const BOARD_OVERTIME_FRESH = "CgkImZfvnqQNEAIQBQ"    # ...and for Overtime started from the title ("Overtime: Fresh Start")
const BOARD_DAILY = "CgkImZfvnqQNEAIQAw"    # Play Games leaderboard for daily challenge scores (Play Console > Play Games services > Leaderboards)

signal resolved   # the menu should look at `pending` (a Google copy to take, or a choice to ask)

var pgs: Object = null
var signed_in = false
var last_push = 0.0      # unix s of the last upload Google confirmed
var pending = {}         # a Google copy waiting for the title screen
var pending_kind = ""    # "cloud": take it; "ask": let the player pick
var _push_at = 0.0       # when the next upload is due (0: nothing to upload)

func available() -> bool:
	return pgs != null

func _ready() -> void:
	if not Engine.has_singleton("GodotPlayGameServices"): return
	pgs = Engine.get_singleton("GodotPlayGameServices")
	pgs.initialize()
	pgs.userAuthenticated.connect(_on_auth)
	pgs.gameLoaded.connect(func(json: String): _got_copy(_snapshot_content(JSON.parse_string(json))))
	pgs.gameSaved.connect(func(ok: bool, _n, _d): if ok: last_push = Time.get_unix_time_from_system())
	pgs.conflictEmitted.connect(func(json: String):   # two phones wrote at once: judge Google's own copy again
		var c = JSON.parse_string(json)
		_got_copy(_snapshot_content(c.get("serverSnapshot")) if c is Dictionary else {}))
	pgs.isAuthenticated()   # Play Games signs in by itself at launch; this reports how that went

func _process(_dt: float) -> void:
	if _push_at > 0 and Time.get_unix_time_from_system() >= _push_at: push()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and _push_at > 0: push()   # leaving the app: upload now

## Meta saved: upload a little later.
func changed() -> void:
	if pgs and _push_at <= 0: _push_at = Time.get_unix_time_from_system() + PUSH_DELAY

## Settings' button, for a player Play Games didn't sign in by itself.
func sign_in() -> void:
	if pgs: pgs.signIn()

func _on_auth(ok: bool) -> void:
	signed_in = ok
	if ok: pgs.loadGame(SLOT, false)
	if ok and int(Meta.daily.day) == Meta.today() and int(Meta.daily.best) > 0: submit(BOARD_DAILY, int(Meta.daily.best))   # a score made while signed out

## A score for a leaderboard (Google keeps each player's best). Nothing off Android, signed out, or with no board yet.
var last_sent = {}   # board -> score, for tests
func submit(board: String, score: int) -> void:
	last_sent[board] = score
	if pgs and signed_in and board != "": pgs.submitScore(board, score)

## Google's own leaderboard screen, today's scores first. Signed out: sign in first (the player taps again after).
func show_board(board: String) -> void:
	if not pgs or board == "": return
	if not signed_in: pgs.signIn(); return
	pgs.showLeaderboardForTimeSpan(board, 0)

func push() -> void:
	_push_at = 0.0
	if not pgs or not signed_in or pending_kind == "ask": return   # never write over a copy the player hasn't chosen on
	Meta.cloud_at = Meta.saved_at; Meta.save(false)
	var d = Meta.to_dict()
	pgs.saveGame(SLOT, "%d stars, %d runs" % [Meta.stars, Meta.runs], encode(d), 0, int(Meta.total_kills))

## Google's copy arrived (empty if there is none yet).
func _got_copy(cloud: Dictionary) -> void:
	pending = cloud; recheck()
	if pending_kind != "": resolved.emit()

## Judges the waiting copy against this phone's progress as it is now (the player may have played since it came).
func recheck() -> void:
	var k = pick(Meta.to_dict(), pending) if not pending.is_empty() else "same"
	pending_kind = k if k in ["cloud", "ask"] else ""
	if pending_kind == "": pending = {}
	if k == "local": push()
	elif k == "same" and Meta.cloud_at != Meta.saved_at: Meta.cloud_at = Meta.saved_at; Meta.save(false)

## Settings' line.
func status_text() -> String:
	if not signed_in: return "Cloud save: off (sign in to Google Play Games)"
	if last_push <= 0: return "Cloud save: on"
	var m = int((Time.get_unix_time_from_system() - last_push) / 60.0)
	return "Cloud save: on  ·  saved %s" % ("just now" if m < 1 else "%d min ago" % m if m < 60 else "%d h ago" % (m / 60))

## The title screen's answer: "cloud" takes Google's copy, anything else keeps this phone's and uploads it.
func settle(take_cloud: bool) -> void:
	var cloud = pending
	pending = {}; pending_kind = ""
	if take_cloud: Meta.use_cloud(cloud)
	else: push()

## Which copy wins. "same": nothing to do; "local": this phone's is newer (upload it); "cloud": take Google's;
## "ask": both moved on since they last matched, so only the player can say (never lose progress by guessing).
static func pick(local: Dictionary, cloud: Dictionary) -> String:
	if cloud.is_empty(): return "local"
	var l_at = float(local.get("saved_at", 0.0)); var c_at = float(cloud.get("saved_at", 0.0))
	var synced = float(local.get("cloud_at", 0.0))
	if l_at == c_at: return "same"
	if synced > 0 and c_at == synced: return "local"   # Google still has what this phone last sent or took
	if synced > 0 and l_at == synced: return "cloud"   # this phone hasn't changed since; Google has newer
	if fresh(local): return "cloud"                    # a new phone or a reinstall: nothing here to lose
	return "ask"

## No progress worth keeping: nothing chopped, nothing bought, no skins.
static func fresh(d: Dictionary) -> bool:
	return int(d.get("total_kills", 0)) == 0 and d.get("tokens", []).is_empty() and d.get("skins_owned", {}).is_empty()

## Base64 text, so every byte is plain ASCII however the Android bridge passes the bytes.
static func encode(d: Dictionary) -> PackedByteArray:
	return Marshalls.utf8_to_base64(JSON.stringify(d)).to_utf8_buffer()

static func decode(content) -> Dictionary:
	var raw := PackedByteArray()
	if content is PackedByteArray: raw = content
	elif content is Array: raw = PackedByteArray(content.map(func(x): return int(x) & 255))   # Java bytes are signed
	elif content is String: raw = content.to_utf8_buffer()
	else: return {}
	var txt = raw.get_string_from_utf8().strip_edges()
	if not txt.begins_with("{"): txt = Marshalls.base64_to_utf8(txt)
	var d = JSON.parse_string(txt)
	return d if d is Dictionary else {}

func _snapshot_content(s) -> Dictionary:
	return decode(s.get("content")) if s is Dictionary else {}

## A copy's headline for the choice: stars, runs and chefs.
static func summary(d: Dictionary) -> String:
	return "%d stars · %d runs · %d chefs" % [int(d.get("stars", 0)), int(d.get("runs", 0)), d.get("unlocked", {}).size()]
