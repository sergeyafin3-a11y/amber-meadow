class_name Quality extends Node
# Подбор качества под компьютер: меряет кадры во время игры. Опускает ступень, только если это правда помогает, и возвращает её, когда кадров снова хватает.
const STEPS := [[1080.0, 2, true, true], [900.0, 2, true, true], [860.0, 0, true, true], [760.0, 0, true, true], [640.0, 0, false, false]] # высота картинки, сглаживание, бумага и чернила, тени
const FLOOR := 3 # сама игра ниже не опускается: последняя ступень только вручную
static var mode := 0 # 0 подбирать самой, 1 красиво, 2 легко
static var now: Quality
var main
var level := 0
var t := 0.0
var n := 0
var _slow := 0
var _fast := 0
var _rest := 8.0    # сколько ещё не мерить: загрузка, смена экрана, утро
var _was := 0.0     # кадры до понижения: проверить, помогло ли
var _hold := 0.0    # пауза перед новыми попытками
var _back := 40.0   # после неудачного возврата ждём дольше
func setup(m) -> void:
	main = m; now = self
	var c := ConfigFile.new()
	if c.load("user://quality.cfg") == OK: mode = clampi(int(c.get_value("q", "mode", 0)), 0, 2) # прежняя запомненная ступень больше не действует
	level = [0, 0, 4][mode]; get_viewport().size_changed.connect(apply); Game.day_started.connect(func(_d): rest(8)); apply()
func rest(s: float) -> void: _rest = maxf(_rest, s); t = 0; n = 0
static func set_mode(m: int) -> void:
	mode = m; var c := ConfigFile.new(); c.set_value("q", "mode", m); c.save("user://quality.cfg")
	if is_instance_valid(now): now.level = [0, 0, 4][m]; now._was = 0; now._hold = 0; now.rest(4); now.apply()
func apply() -> void:
	var s: Array = STEPS[level]; var v := get_viewport()
	v.scaling_3d_scale = clampf(s[0] / maxf(DisplayServer.window_get_size().y, 1), .35, 1.0)
	v.msaa_3d = Viewport.MSAA_2X if s[1] == 2 else Viewport.MSAA_DISABLED
	var on: bool = s[2] and (main.ui == null or main.ui.effects)
	main.world.set_post(on, on); main.world.sun.shadow_enabled = s[3]
func _go(l: int) -> void: level = clampi(l, 0, FLOOR); _slow = 0; _fast = 0; rest(2); apply()
func _process(dt: float) -> void:
	_hold = maxf(0, _hold - dt)
	if mode != 0 or main.in_title or main.paused or main.ui.is_open() or not DisplayServer.window_is_focused(): rest(1.5); return
	if dt > .25: return # разовая заминка ни о чём не говорит
	if _rest > 0: _rest -= dt; return
	t += dt; n += 1
	if t < 4.0: return
	var fps := n / t; t = 0; n = 0; judge(fps)
func judge(fps: float) -> void:
	if _was > 0: # только что опустились: если быстрее не стало, дело не в картинке (например, браузер бережёт батарею), вернуть как было
		var better := fps > _was * 1.12; _was = 0
		if not better: _go(level - 1); _hold = 300; return
	if fps < 36: _slow += 1; _fast = 0
	elif fps > 54: _fast += 1; _slow = 0
	else: _slow = 0; _fast = 0
	if _slow >= 3 and level < FLOOR and _hold <= 0:
		if _up: _up = false; _back = minf(_back * 2, 600)
		_was = fps; _go(level + 1)
	elif _fast * 4.0 >= _back and level > 0: _up = true; _go(level - 1)
var _up := false
