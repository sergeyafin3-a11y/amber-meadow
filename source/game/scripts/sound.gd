extends Node
# Музыка и звуки. Автозагрузка Sound.
var _pool: Array[AudioStreamPlayer] = []
var _i := 0
var _cache := {}
var _last := {}
var _mus := [AudioStreamPlayer.new(), AudioStreamPlayer.new()]
var _amb := AudioStreamPlayer.new()
var _eat := AudioStreamPlayer.new()
var _river := AudioStreamPlayer.new()
var _cur := 0
var now := ""
var music_volume := 0.7:
	set(v): music_volume = v; _apply()
var sfx_volume := 0.9:
	set(v): sfx_volume = v; _apply()
var run_lock := false # бег включается одним нажатием, держать не нужно
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for b in ["Music", "Sfx"]:
		AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	for i in 14:
		var p := AudioStreamPlayer.new(); p.bus = "Sfx"; add_child(p); _pool.append(p)
	for m in _mus: m.bus = "Music"; add_child(m)
	_amb.bus = "Sfx"; _river.bus = "Sfx"; _eat.bus = "Sfx"; add_child(_eat); add_child(_amb); add_child(_river)
	var c := ConfigFile.new()
	if c.load("user://settings.cfg") == OK:
		run_lock = c.get_value("play", "run_lock", false)
		music_volume = c.get_value("sound", "music", 0.7); sfx_volume = c.get_value("sound", "sfx", 0.9)
	_apply()
func save_settings() -> void:
	var c := ConfigFile.new(); c.set_value("sound", "music", music_volume); c.set_value("sound", "sfx", sfx_volume); c.set_value("play", "run_lock", run_lock); c.save("user://settings.cfg")
func _apply() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(0.0001, music_volume)) - 6.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Sfx"), linear_to_db(maxf(0.0001, sfx_volume)))
func _get_stream(n: String) -> AudioStream:
	if not _cache.has(n):
		var names := []
		if ResourceLoader.exists("res://audio/%s.ogg" % n): names = [n]
		else:
			for i in range(1, 5):
				if ResourceLoader.exists("res://audio/%s_%d.ogg" % [n, i]): names.append("%s_%d" % [n, i])
		_cache[n] = names.map(func(x): return load("res://audio/%s.ogg" % x))
	return null if _cache[n].is_empty() else _cache[n].pick_random()
func play(n: String, db := 0.0, pitch := 0.06) -> void:
	var now_ms := Time.get_ticks_msec()
	if now_ms - int(_last.get(n, -1000)) < 70: return # один звук не накладывается сам на себя
	_last[n] = now_ms
	var st := _get_stream(n)
	if st == null: return
	var p := _pool[_i]; _i = (_i + 1) % _pool.size()
	p.stream = st; p.volume_db = db; p.pitch_scale = 1.0 + randf_range(-pitch, pitch); p.play()
func eat(k: String) -> void: _eat.stream = _get_stream("eat_" + k); _eat.volume_db = -2; _eat.pitch_scale = randf_range(.96, 1.03); _eat.play()
func notes(db := -3.0) -> void: play("pet_" + (now.trim_prefix("mus_") if now in ["mus_morning", "mus_evening"] else "day"), db, 0) # нежные нотки в тон музыке
func music(n: String, fade := 2.5) -> void: # mus_morning, mus_day, mus_evening, mus_race, mus_title, ""
	if n == now: return
	now = n
	var old: AudioStreamPlayer = _mus[_cur]; _cur = 1 - _cur
	var t := create_tween().set_parallel()
	t.tween_property(old, "volume_db", -50.0, fade); t.chain().tween_callback(old.stop)
	if n == "": return
	var st: AudioStreamOggVorbis = load("res://audio/%s.ogg" % n); st.loop = true
	var m: AudioStreamPlayer = _mus[_cur]; m.stream = st; m.volume_db = -40.0; m.play(); t.tween_property(m, "volume_db", 0.0, fade)
func ambient(n: String) -> void:
	var st: AudioStreamOggVorbis = load("res://audio/%s.ogg" % n)
	if _amb.stream == st: return
	st.loop = true; _amb.stream = st; _amb.volume_db = -10; _amb.play()
func river(near: float) -> void: # 0..1
	if near <= 0.01:
		if _river.playing: _river.stop()
		return
	if not _river.playing:
		var st: AudioStreamOggVorbis = load("res://audio/amb_river.ogg"); st.loop = true; _river.stream = st; _river.play()
	_river.volume_db = linear_to_db(near) - 8.0
