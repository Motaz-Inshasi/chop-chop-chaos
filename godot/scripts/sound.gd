extends Node
## Sound effects and music exported from the web game's synth (tools/bake).

var music_lv = 3   # volume steps: 0 off, 1 low, 2 mid, 3 full
var sfx_lv = 3
const BUS_DB = {"Music": -4.0, "SFX": 6.0}   # each bus's full volume
var _sfx = {}
var _last = {}
var _pool: Array[AudioStreamPlayer] = []
var _pi = 0
var _music: AudioStreamPlayer
var _song = ""
var _boss_next = ""

func _ready() -> void:
	_add_bus("Music", BUS_DB.Music)
	_add_bus("SFX", BUS_DB.SFX)
	for i in 14:
		var p = AudioStreamPlayer.new(); p.bus = "SFX"; add_child(p); _pool.append(p)
	_music = AudioStreamPlayer.new(); _music.bus = "Music"; add_child(_music)
	_music.finished.connect(_on_music_finished)
	var cfg = ConfigFile.new()
	if cfg.load("user://settings.cfg") == OK:
		# older saves only had on/off: on means full
		music_lv = cfg.get_value("audio", "music_lv", 3 if cfg.get_value("audio", "music", true) else 0)
		sfx_lv = cfg.get_value("audio", "sfx_lv", 3 if cfg.get_value("audio", "sfx", true) else 0)
	_apply()

func _add_bus(name: String, db: float) -> void:
	if AudioServer.get_bus_index(name) != -1: return
	AudioServer.add_bus()
	var i = AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, name); AudioServer.set_bus_volume_db(i, db); AudioServer.set_bus_send(i, "Master")

func _apply() -> void:
	for b in [["Music", music_lv], ["SFX", sfx_lv]]:
		var i = AudioServer.get_bus_index(b[0])
		AudioServer.set_bus_mute(i, b[1] == 0)
		if b[1] > 0: AudioServer.set_bus_volume_db(i, BUS_DB[b[0]] + linear_to_db(b[1] / 3.0))

func set_music(lv: int) -> void:
	music_lv = lv; _apply(); _save()

func set_sfx(lv: int) -> void:
	sfx_lv = lv; _apply(); _save()

func _save() -> void:
	var cfg = ConfigFile.new(); cfg.load("user://settings.cfg")
	cfg.set_value("audio", "music_lv", music_lv); cfg.set_value("audio", "sfx_lv", sfx_lv); cfg.save("user://settings.cfg")

func _stream(path: String, loop: bool) -> AudioStream:
	if not ResourceLoader.exists(path): return null
	var s: AudioStreamWAV = load(path)
	if loop and s:
		s = s.duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
	return s

func sfx(name: String, vol_db = 0.0) -> void:
	if sfx_lv == 0: return
	var now = Time.get_ticks_msec()
	if _last.get(name, -1000) > now - 40: return
	_last[name] = now
	if not _sfx.has(name): _sfx[name] = _stream("res://assets/audio/sfx_%s.wav" % name, false)
	var s = _sfx[name]
	if s == null: return
	var p = _pool[_pi]; _pi = (_pi + 1) % _pool.size()
	p.stream = s; p.volume_db = vol_db; p.pitch_scale = randf_range(0.96, 1.04); p.play()

func jingle(name: String) -> void:
	if sfx_lv == 0: return
	var s = _stream("res://assets/audio/jingle_%s.wav" % name, false)
	if s == null: return
	var p = _pool[_pi]; _pi = (_pi + 1) % _pool.size()
	p.stream = s; p.volume_db = 0.0; p.pitch_scale = 1.0; p.play()

## Floor songs loop; boss songs play their intro, then loop.
func play(name: String) -> void:
	if name == _song: return
	_song = name; _boss_next = ""
	var loop = _stream("res://assets/audio/music_%s.wav" % name, true)
	if loop:
		_music.stream = loop; _music.play(); return
	var intro = _stream("res://assets/audio/music_%s_intro.wav" % name, false)
	if intro:
		_boss_next = "res://assets/audio/music_%s_loop.wav" % name
		_music.stream = intro; _music.play()

func boss_phase2() -> void:
	if _song == "": return
	var hit = _stream("res://assets/audio/music_%s_hit.wav" % _song, false)
	if hit == null: return
	_boss_next = "res://assets/audio/music_%s_p2loop.wav" % _song
	_music.stream = hit; _music.play()

func _on_music_finished() -> void:
	if _boss_next != "":
		var s = _stream(_boss_next, true); _boss_next = ""
		if s: _music.stream = s; _music.play()

func stop() -> void:
	_song = ""; _boss_next = ""; _music.stop()
