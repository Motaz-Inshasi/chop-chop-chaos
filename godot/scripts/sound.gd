extends Node
## Sound effects exported from the web game's synth (tools/bake); music is HydroGene's CC0 chiptunes (assets/audio/MUSIC_LICENSE.txt).

var music_lv = 3   # volume steps: 0 off, 1 low, 2 mid, 3 full
var sfx_lv = 3
const BUS_DB = {"Music": -4.0, "SFX": 6.0}   # each bus's full volume
var _sfx = {}
var _last = {}
var _pool: Array[AudioStreamPlayer] = []
var _pi = 0
var _music: AudioStreamPlayer    # the song playing now
var _music2: AudioStreamPlayer   # the one before it, fading out
var _song = ""   # the song the scene asked for
var cur = ""     # the song playing now: when one ends, the next song of its album fades in
var _tw: Tween
const XFADE = 2.5
## Songs never loop: each runs out into another song of the same mood.
const ALBUMS = [["menu", "diner", "pantry", "grill", "sushi", "banquet"], ["cabbage", "sundae", "chili", "kraken", "fromage", "boss_p2"]]

func _ready() -> void:
	_add_bus("Music", BUS_DB.Music)
	_add_bus("SFX", BUS_DB.SFX)
	for i in 14:
		var p = AudioStreamPlayer.new(); p.bus = "SFX"; add_child(p); _pool.append(p)
	_music = AudioStreamPlayer.new(); _music.bus = "Music"; add_child(_music)
	_music2 = AudioStreamPlayer.new(); _music2.bus = "Music"; add_child(_music2)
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

func _stream(path: String) -> AudioStream:
	return load(path) if ResourceLoader.exists(path) else null

func sfx(name: String, vol_db = 0.0) -> void:
	if sfx_lv == 0: return
	var now = Time.get_ticks_msec()
	if _last.get(name, -1000) > now - 40: return
	_last[name] = now
	if not _sfx.has(name): _sfx[name] = _stream("res://assets/audio/sfx_%s.wav" % name)
	var s = _sfx[name]
	if s == null: return
	var p = _pool[_pi]; _pi = (_pi + 1) % _pool.size()
	p.stream = s; p.volume_db = vol_db; p.pitch_scale = randf_range(0.96, 1.04); p.play()

func jingle(name: String) -> void:
	if sfx_lv == 0: return
	var s = _stream("res://assets/audio/jingle_%s.wav" % name)
	if s == null: return
	var p = _pool[_pi]; _pi = (_pi + 1) % _pool.size()
	p.stream = s; p.volume_db = 0.0; p.pitch_scale = 1.0; p.play()

## The scene's song (music_<name>.mp3); asking again for the song already asked for changes nothing.
func play(name: String) -> void:
	if name == _song: return
	_song = name
	_start(name, 0.6)

## Fades `name` in over `fade` s while the song before it fades out.
func _start(name: String, fade: float) -> void:
	var path = "res://assets/audio/music_%s.mp3" % name
	if not ResourceLoader.exists(path): return
	var m: AudioStreamMP3 = load(path)
	m.loop = false
	var old = _music; _music = _music2; _music2 = old
	cur = name
	_music.stream = m; _music.volume_db = -30.0; _music.play()
	if _tw: _tw.kill()
	_tw = create_tween().set_parallel()
	_tw.tween_property(_music, "volume_db", 0.0, fade)
	if _music2.playing:
		_tw.tween_property(_music2, "volume_db", -40.0, fade)
		_tw.chain().tween_callback(_music2.stop)

## Near a song's end the next one of its album (never the same one again) crossfades in.
func _process(_dt: float) -> void:
	if cur == "" or not _music.playing or _music.stream == null: return
	if _music.stream.get_length() - _music.get_playback_position() < XFADE: next_song()

func next_song() -> void:
	for al in ALBUMS:
		if al.has(cur):
			var pick = al.filter(func(s): return s != cur and s != "boss_p2").pick_random()
			_start(pick, XFADE)
			return
	_start(cur, XFADE)

## Any boss's second phase switches to the same frantic loop.
func boss_phase2() -> void:
	if _song != "": play("boss_p2")

func stop() -> void:
	_song = ""; cur = ""
	if _tw: _tw.kill()
	_music.stop(); _music2.stop()
