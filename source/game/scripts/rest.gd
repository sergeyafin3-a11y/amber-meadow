class_name Rest extends Node
# Отдохнуть: сесть на лавочку или у костра и смотреть, как солнце плывёт к закату. Приходит вечер, после сна подрастают грядки.
var main
var on := false
var eye := Vector3.ZERO
var at := Vector3.ZERO
var _skip := false
var _t := 0.0
const LINES := ["Ветер перебирает листья. Спешить некуда.", "Где-то стрекочет кузнечик и сам себе подпевает.", "Облака идут медленно, как стадо домой.", "Пахнет сеном и тёплым деревом.",
	"Тени стали длиннее. День был хороший.", "Кто-то вдалеке смеётся. Наверное, Лёва.", "На этой скамейке, кажется, всегда кто-нибудь ждал заката.", "Грядки пьют последнее солнце. Завтра подрастут."]
const DAY := ["Ветер перебирает листья. Спешить некуда.", "Где-то стрекочет кузнечик и сам себе подпевает.", "Облака идут медленно, как стадо домой.", "Пахнет сеном и тёплым деревом.", "Кто-то вдалеке смеётся. Наверное, Лёва.", "Доска под ладонью гладкая. Здесь часто сидели.", "Можно просто смотреть. Дела подождут."]
func benches() -> Array: # [место, куда смотрит]
	var r := []
	for b in main.world.data.props.get("bench", []): r.append([Vector2(b[0], b[1]), float(b[2])])
	if Game.built("nook"): r.append([Layout.NOOK, 0.0])
	return r
func add_spots() -> void:
	for b in main.world.data.props.get("bench", []): if Vector2(b[0], b[1]).distance_to(Vector2(-11, -9.2)) > 1: _spot(func(): return Vector2(b[0], b[1]), "Лавочка", float(b[2]))
	_spot(func(): return Layout.NOOK if Game.built("nook") else Vector2(9999, 9999), "Лавочка под клёном", 0.0)
	main.spot(func(): return Tales.CAMP if Game.quest("fire") == 2 and int(Game.s.flags.get("fire_day", -1)) == int(Game.s.day) else Vector2(9999, 9999), 3.4, 1.5, func(): return "Костёр", func(): return _acts(Tales.CAMP, FIRE_YAW, true))
const FIRE_YAW := .6
func _spot(p: Callable, name: String, yaw: float) -> void:
	main.spot(p, 1.9, 1.35, func(): return name, func(): return _acts(p.call(), yaw, false))
func _acts(p: Vector2, yaw: float, fire: bool) -> Array:
	if main.player.horse: return []
	var r := [["act1", "Посидеть", func(): go(p, yaw, fire, true)]]
	if not Game.is_evening(): r.append(["act2", "Отдохнуть до вечера", func(): go(p, yaw, fire)])
	return r
func _input(e: InputEvent) -> void:
	if on and (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton) and e.pressed and not e.is_echo(): _skip = true; get_viewport().set_input_as_handled()
func _free(p: Vector2, q: Vector2) -> bool:
	for k in range(2, 9):
		if Obstacles.blocked(p.lerp(q, k / 8.0), .25): return false
	return true
var _far := Vector3.ZERO
func _open(e: Vector2, look: Vector2) -> float: # сколько места за спиной камеры, 0..1
	for k in 6:
		if Obstacles.blocked(e - look * (k + 1) * .5, .3): return k / 6.0
	return 1.0
func go(p: Vector2, yaw: float, fire := false, sit := false) -> void: # sit: просто полюбоваться, день не движется, встаёшь сама
	if on or main.home_why() != "": return
	on = true; eye = main.cam.position; at = eye - main.cam.global_basis.z; _skip = false; main.talking = true; var pl: Player = main.player; var w = main.world; var evening := Game.is_evening()
	await main.ui.fade(1, .6)
	var f := Vector2(sin(yaw), cos(yaw)); var side := f.orthogonal(); var seat := p - f * (2.1 if fire else 0.0); var was := pl.pos2()
	var with := []; var dogs := []
	for id in main.horses:
		var h: HorseActor = main.horses[id]
		if with.size() < 2 and (h.mode == "follow" or (h == main.active() and h.pos2().distance_to(was) < 26)): with.append([h, h.mode, h.pos2()])
	if main.npcs.has("dog") and not Game.s.dog.is_empty() and main.npcs.dog.pos2().distance_to(was) < 22: dogs.append(main.npcs.dog)
	# вид: из-за плеча, туда, где не мешают стены
	var d := 4.7; var a := yaw + PI
	for o in [.45, -.45, 0.0, .8, -.8, 1.15, -1.15]:
		if _free(seat, seat + Vector2(sin(yaw + PI + o), cos(yaw + PI + o)) * d): a = yaw + PI + o; break
	var back := Vector2(sin(a), cos(a)); var g: float = w.height(seat.x, seat.y); var e := seat + back * d
	eye = Vector3(e.x, maxf(g, w.height(e.x, e.y)) + 1.75, e.y); at = Vector3(seat.x, g + 1.95, seat.y) - Vector3(back.x, 0, back.y) * 2.0
	# стена сбоку: чуть отвернуться от неё, туда же поплывут взгляд и солнце
	var lk := -back; var nr := Vector2(-lk.y, lk.x); var turn := 0.0
	for k in [1.0, 2.0, 3.0, 4.0, 5.0]:
		if Obstacles.blocked(e + (lk + nr * .55).normalized() * k, .1): turn -= .09
		if Obstacles.blocked(e + (lk - nr * .55).normalized() * k, .1): turn += .09
	turn = clampf(turn, -.3, .3); var go_ := -1.0 if turn < 0 else 1.0
	if turn != 0: var v := (lk + nr * turn).normalized() * 6.7; at = Vector3(e.x + v.x, at.y, e.y + v.y)
	var log: Node3D
	if fire: log = Env.make("log"); log.scale = Vector3(.62, .62, .5); log.position = Vector3(seat.x, g - .02, seat.y); log.rotation.y = yaw; main.add_child(log)
	pl.busy = 999; pl.speed = 0; pl.position = Vector3(seat.x, g, seat.y) + (Vector3(f.x, 0, f.y) * .17); pl.yaw = yaw; pl.rotation.y = yaw; pl._clip = ""; pl.clip("sit")
	for k in with.size():
		var h: HorseActor = with[k][0]; h.mode = "still"; h.speed = 0; h.air = 0; h.yaw = yaw + (.9 if k else -.7); h.place(Obstacles.solve(seat + side * (3.0 if k else -3.0) + f * 2.2, .7)); h.act("eat", 6.0)
	for n in dogs: n.watch(seat + side * -1.15 + f * .25, yaw)
	var ui = main.ui; ui.hud.visible = false; var cap := _caption(ui)
	var t0: float = Game.sun; var t1 := .80 if not evening else minf(t0 + .05, .97); var len := 15.0 if not evening else 10.0
	if sit: t1 = t0; len = 1e9; var away := pow(clampf(_open(e, -back), 0, 1), 1.0); _far = Vector3(back.x, 0, back.y) * 1.5 * away + Vector3(0, 1.1 + 1.0 * away, 0)
	var e0 := eye; var a0 := at
	if sit:
		var tip := UIKit.lab("Нажми что угодно, чтобы встать", 17, Color("fff6e0"), "it", false, 1); tip.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); tip.offset_top = -36; tip.offset_bottom = -12; tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tip.modulate.a = 0; cap.get_parent().add_child(tip)
		tip.add_theme_color_override("font_shadow_color", Color(.16, .1, .12, .75)); tip.add_theme_constant_override("shadow_outline_size", 6); create_tween().tween_property(tip, "modulate:a", .75, 1.5).set_delay(2.5)
	var sky: ShaderMaterial = w.sky.material_override; var look := Vector2(at.x - eye.x, at.z - eye.z).normalized(); var rt := Vector2(-look.y, look.x)
	var lines: Array = (DAY if sit and not evening else LINES).duplicate(); lines.shuffle(); var t := 0.0; _t = 0.0; var n := -1; Sound.music("mus_evening"); main.ui.fade(0, 1.2)
	while t < len:
		await get_tree().process_frame
		var dt := get_process_delta_time(); if _t > 0: t = _t; _t = 0.0
		t += dt * (6.0 if _skip and t > .8 else 1.0)
		if sit and _skip: break
		var q := smoothstep(0, 1, t / len) if not sit else clampf(t0 / .8, 0, 1); if not sit: Game.sun = lerpf(t0, t1, q); Game.sun_goal = maxf(Game.sun_goal, Game.sun) if evening else Game.sun; w.set_sun(Game.sun)
		var u := lerpf(-.27, .20, q); var el := lerpf(.285, .10, q * q); var dd := (look + rt * u).normalized() * cos(el) # слева направо и вниз, за холмы
		sky.set_shader_parameter("show_dir", Vector3(dd.x, sin(el), dd.y)); sky.set_shader_parameter("show_sun", (1.0 if not evening else 0.0) * smoothstep(0, .1, t))
		if sit: # камера медленно отходит и поднимается: открывается вид
			var z := smoothstep(0, 1, t / 14.0); eye = e0 + _far * z + Vector3(rt.x, 0, rt.y) * go_ * sin(t * .06) * .5; at = a0 + Vector3(0, -.10 * z, 0) + Vector3(look.x, 0, look.y) * 3.0 * z
		else: eye += Vector3(rt.x * go_, .12, rt.y * go_) * dt * .035
		if int(t / 5.0) != n and n < (lines.size() if sit else 2):
			n = int(t / 5.0); var tw := create_tween(); tw.tween_property(cap, "modulate:a", 0.0, .5 if n else .01); tw.tween_callback(func(): cap.text = lines[n] if n < lines.size() else ""); tw.tween_property(cap, "modulate:a", 1.0, .9)
	await main.ui.fade(1, .9)
	cap.get_parent().queue_free(); sky.set_shader_parameter("show_sun", 0.0); ui.hud.visible = true; if log: log.queue_free()
	if not evening: Game.rested(t0, t1)
	pl.busy = 0; pl._clip = ""; pl.clip("idle"); pl.place(Obstacles.solve(seat + f * (.95 if not fire else -.7), .32)); pl.yaw = yaw; pl.rotation.y = yaw
	for x in with: x[0].one_shot = 0; x[0].mode = x[1]
	for x in dogs: x.unwatch()
	main._look = pl.wpos(); on = false; main._sun(Game.sun); Game.save()
	await main.ui.fade(0, .9)
	if sit and not evening: main.talking = false; return
	var r: int = await main.say("", "Солнце садится. Грядки подрастут, пока ты спишь." if not evening else "Звёзды зажигаются одна за другой.", ["Домой, спать", "Ещё погуляю"]); main.talking = false
	if r == 0: main.sleep()
func _caption(ui) -> Label:
	var c := Control.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(c); ui.move_child(c, 0)
	var l := UIKit.lab("", 25, Color("fff6e0"), "it", false, 1); l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); l.offset_top = -92; l.offset_bottom = -44; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_shadow_color", Color(.16, .1, .12, .75)); l.add_theme_constant_override("shadow_offset_y", 2); l.add_theme_constant_override("shadow_outline_size", 8); l.add_theme_color_override("font_outline_color", Color(.20, .13, .13, .6)); l.add_theme_constant_override("outline_size", 7); l.modulate.a = 0; c.add_child(l); return l
