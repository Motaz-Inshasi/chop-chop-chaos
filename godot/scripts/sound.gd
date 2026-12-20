extends Node
## Sound effects exported from the web game's synth (tools/bake); music is HydroGene's CC0 chiptunes (assets/audio/MUSIC_LICENSE.txt).

var music_vol = 1.0   # Settings sliders: 0 (off) .. 1 (full)
var sfx_vol = 1.0
const BUS_DB = {"Music": -4.0, "SFX": 6.0}   # each bus's full volume
var _sfx = {}
var _last = {}
var _pool: Array[AudioStreamPlayer] = []
var _pi = 0
var _music: AudioStreamPlayer    # the song playing now
var _music2: AudioStreamPlayer   # the one before it, fading out
var _song = ""   # the song the scene asked for
var cur = ""     # the song playing now
var _tw: Tween
var _at = {}     # song -> where it was when another took over, so coming back carries on instead of starting over (user)
var _lp: AudioEffectLowPassFilter   # the shop muffles the floor's song (muffle)
var _lp_tw: Tween
const SWAP = 1.5   # seconds a scene's song change crossfades

func _ready() -> void:
	_add_bus("Music", BUS_DB.Music)
	_lp = AudioEffectLowPassFilter.new(); _lp.cutoff_hz = 20000.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Music"), _lp)
	_add_bus("SFX", BUS_DB.SFX)
	for i in 14:
		var p = AudioStreamPlayer.new(); p.bus = "SFX"; add_child(p); _pool.append(p)
	_music = AudioStreamPlayer.new(); _music.bus = "Music"; add_child(_music)
	_music2 = AudioStreamPlayer.new(); _music2.bus = "Music"; add_child(_music2)
	var cfg = ConfigFile.new()
	if cfg.load("user://settings.cfg") == OK:
		# older saves had 4 steps (music_lv 0..3), and before that on/off (on means full)
		var m_lv = cfg.get_value("audio", "music_lv", 3 if cfg.get_value("audio", "music", true) else 0)
		var s_lv = cfg.get_value("audio", "sfx_lv", 3 if cfg.get_value("audio", "sfx", true) else 0)
		music_vol = clampf(float(cfg.get_value("audio", "music_vol", m_lv / 3.0)), 0.0, 1.0)
		sfx_vol = clampf(float(cfg.get_value("audio", "sfx_vol", s_lv / 3.0)), 0.0, 1.0)
	_apply()

func _add_bus(name: String, db: float) -> void:
	if AudioServer.get_bus_index(name) != -1: return
	AudioServer.add_bus()
	var i = AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, name); AudioServer.set_bus_volume_db(i, db); AudioServer.set_bus_send(i, "Master")

func _apply() -> void:
	for b in [["Music", music_vol], ["SFX", sfx_vol]]:
		var i = AudioServer.get_bus_index(b[0])
		AudioServer.set_bus_mute(i, b[1] <= 0.0)
		if b[1] > 0.0: AudioServer.set_bus_volume_db(i, BUS_DB[b[0]] + linear_to_db(b[1]))

func set_music(v: float) -> void:
	music_vol = clampf(v, 0.0, 1.0); _apply(); _save()

func set_sfx(v: float) -> void:
	sfx_vol = clampf(v, 0.0, 1.0); _apply(); _save()

func _save() -> void:
	var cfg = ConfigFile.new(); cfg.load("user://settings.cfg")
	cfg.set_value("audio", "music_vol", music_vol); cfg.set_value("audio", "sfx_vol", sfx_vol); cfg.save("user://settings.cfg")

func _stream(path: String) -> AudioStream:
	return load(path) if ResourceLoader.exists(path) else null

func sfx(name: String, vol_db = 0.0) -> void:
	if sfx_vol <= 0.0: return
	var now = Time.get_ticks_msec()
	if _last.get(name, -1000) > now - 40: return
	_last[name] = now
	if not _sfx.has(name): _sfx[name] = _stream("res://assets/audio/sfx_%s.wav" % name)
	var s = _sfx[name]
	if s == null: return
	var p = _pool[_pi]; _pi = (_pi + 1) % _pool.size()
	p.stream = s; p.volume_db = vol_db; p.pitch_scale = randf_range(0.96, 1.04); p.play()

func jingle(name: String) -> void:
	if sfx_vol <= 0.0: return
	var s = _stream("res://assets/audio/jingle_%s.wav" % name)
	if s == null: return
	var p = _pool[_pi]; _pi = (_pi + 1) % _pool.size()
	p.stream = s; p.volume_db = 0.0; p.pitch_scale = 1.0; p.play()

## The scene's song (music_<name>.ogg); asking again for the song already asked for changes nothing.
func play(name: String) -> void:
	if name == _song: return
	_song = name; muffle(false)
	_start(name, SWAP, true)

## Behind a door (the shop): the song goes on, muffled, and opens back up outside.
func muffle(on: bool) -> void:
	if _lp == null: return
	if _lp_tw: _lp_tw.kill()
	_lp_tw = create_tween()
	_lp_tw.tween_property(_lp, "cutoff_hz", 900.0 if on else 20000.0, 0.8).set_trans(Tween.TRANS_SINE)

## Crossfades to `name` over `fade` s. The songs are seamless loops (full volume to their last note), so a song
## loops for as long as its scene lasts; equal-power curves keep the loudness steady through the swap.
func _start(name: String, fade: float, resume := false) -> void:
	var path = "res://assets/audio/music_%s.ogg" % name
	if not ResourceLoader.exists(path): return
	var m: AudioStreamOggVorbis = load(path)
	m.loop = true
	if cur != "" and _music.playing: _at[cur] = _music.get_playback_position()
	var from: float = _at.get(name, 0.0) if resume else 0.0
	_at.erase(name)
	var old = _music; _music = _music2; _music2 = old
	cur = name
	if _tw: _tw.kill()
	var out_db: float = _music2.volume_db if _music2.playing else -80.0   # a swap cut short fades out from where it was
	_music.stream = m; _music.volume_db = -80.0; _music.play(from)
	_tw = create_tween()
	_tw.tween_method(_xfade.bind(_music, _music2, db_to_linear(out_db)), 0.0, 1.0, fade)
	_tw.tween_callback(_music2.stop)

func _xfade(t: float, inn: AudioStreamPlayer, out: AudioStreamPlayer, out_from: float) -> void:
	inn.volume_db = linear_to_db(maxf(sin(t * PI / 2), 0.0001))
	out.volume_db = linear_to_db(maxf(cos(t * PI / 2) * out_from, 0.0001))

## Any boss's second phase switches to the same frantic loop.
func boss_phase2() -> void:
	if _song != "": play("boss_p2")

func stop() -> void:
	_song = ""; cur = ""; _at.clear()
	if _tw: _tw.kill()
	_music.stop(); _music2.stop()
