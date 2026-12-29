extends Node
# Проверка без человека: --test сценарий. Текстовый сценарий, по команде в строке:
# wait 1.5 | key up+run 2 | tap act1 | press E | walk x z [run] | until 60 выражение | do Погладить | click Дальше | talk [0 1] | shot файл | goto x z | ui N | eval выражение
# Сценарий .gd: функция run(t), где t этот узел; те же команды доступны как методы.
var main
var clock := 0.0          # игровые секунды с начала проверки
var fails := 0
const PK := {"up": KEY_W, "down": KEY_S, "left": KEY_A, "right": KEY_D, "run": KEY_SHIFT, "jump": KEY_SPACE, "act1": KEY_E, "act2": KEY_F, "act3": KEY_R, "act4": KEY_C, "whistle": KEY_Q, "book": KEY_TAB, "map": KEY_M, "menu": KEY_ESCAPE}
func _ready() -> void:
	main = get_parent(); process_mode = PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args(); var path: String = a[a.find("--test") + 1]
	if path.ends_with(".gd"):
		var s := GDScript.new(); s.source_code = FileAccess.get_file_as_string(path); s.reload(); await frames(3); await s.new().run(self); get_tree().quit()
	else: _run(FileAccess.get_file_as_string(path))
var _cd := []; var _cn := 0
func _process(dt: float) -> void: clock += dt; _cam_watch()
func _cam_watch() -> void: # камера отъехала и тут же вернулась: рывок, которого быть не должно
	if main.in_title or main.race.on or main.paused or main.player.speed_now() > 4.5: _cd = []; return
	_cd.append([clock, main._dist]); while _cd.size() > 2 and clock - _cd[0][0] > 3.0: _cd.pop_front()
	var hi: float = _cd.map(func(x): return x[1]).max(); var i := _cd.find_custom(func(x): return x[1] == hi)
	var rise: float = hi - _cd.slice(0, i + 1).map(func(x): return x[1]).min(); var fall: float = hi - _cd[-1][1]
	if rise > .9 and fall > .9: _cn += 1; say("!!! камера качнулась: %.1f -> %.1f -> %.1f, %s, %s" % [hi - rise, hi, _cd[-1][1], main.cur.get("title", "-"), "верхом" if main.player.horse else "пешком"]); _cd = []
func say(x: Variant) -> void: print("## [%d:%02d] " % [int(clock) / 60, int(clock) % 60], x)
func bad(x: Variant) -> void: fails += 1; say("!!! " + str(x))
func frames(n := 1) -> void: for i in n: await get_tree().process_frame
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func _key(code: int, on: bool) -> void:
	var e := InputEventKey.new(); e.physical_keycode = code; e.keycode = code; e.pressed = on; Input.parse_input_event(e)
func _press(a: String, on: bool) -> void: _key(PK.get(a, 0), on)
func tap(a: String) -> void: _press(a, true); await frames(2); _press(a, false); await frames(1)
func press(k: String) -> void: var c := OS.find_keycode_from_string({"Esc": "Escape"}.get(k, k)); _key(c, true); await frames(2); _key(c, false); await frames(1)
func hold(keys: String, s: float) -> void:
	for k in keys.split("+"): _press(k, true)
	await wait(s)
	for k in keys.split("+"): _press(k, false)
func ev(x: String) -> Variant:
	var e := Expression.new()
	if e.parse(x, ["main", "Game"]) != OK: return "ошибка: " + e.get_error_text()
	return e.execute([main, Game], main)
func until(x: Variant, s: float) -> bool:
	var end := clock + s
	while clock < end:
		if (x.call() if x is Callable else ev(x)): return true
		await frames(1)
	return false
func ready_now() -> bool: return main.can_move() and not main.race.on
# --- ходьба по карте нажатиями: путь ищется по препятствиям, дальше обычные клавиши ---
func path(from: Vector2, to: Vector2, rad: float) -> PackedVector2Array:
	var g := AStarGrid2D.new(); var r := Rect2i(Vector2i(from.min(to)) - Vector2i(45, 45), Vector2i((to - from).abs()) + Vector2i(90, 90)).intersection(Rect2i(-157, -137, 314, 254))
	g.region = r; g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; g.update()
	for x in range(r.position.x, r.end.x):
		for y in range(r.position.y, r.end.y):
			if Obstacles.blocked(Vector2(x, y), rad): g.set_point_solid(Vector2i(x, y))
	for p in [from, to]: for dx in 2: for dy in 2: var c := Vector2i(floori(p.x) + dx, floori(p.y) + dy); if r.has_point(c): g.set_point_solid(c, false)
	return PackedVector2Array(g.get_id_path(Vector2i(from.round()), Vector2i(to.round()), true))
func walk(to: Vector2, run := true, near := 1.2) -> bool:
	var pl = main.player; var pts := path(pl.pos2(), to, .75 if pl.horse else .6); var held := {}
	if pts.is_empty(): bad("нет пути к %s от %s" % [to, pl.pos2()]); return false
	pts.append(to); var i := 0; var stuck := clock; var last: Vector2 = pl.pos2(); var ok := false
	while true:
		var p: Vector2 = pl.pos2(); var acc := near if i == pts.size() - 1 else (2.4 if pl.horse else .9)
		if p.distance_to(pts[-1]) < near: ok = true; break
		while i < pts.size() - 1 and p.distance_to(pts[i]) < acc: i += 1
		if p.distance_to(last) > 1.0: last = p; stuck = clock
		if clock - stuck > 6.0: bad("застрял у %s по пути к %s (%s)" % [p, to, "верхом" if pl.horse else "пешком"]); say(["пауза" if main.paused else "", "речь" if main.talking else "", main.ui.stack, main.ui._lock, "занят %.1f" % pl.busy, pl.input_dir(), held, pts.slice(i, i + 3), Obstacles.near(p, 2.0)]); break
		var d := (pts[i] - p).normalized(); var want := {}
		if d.x > .38: want.right = 1
		if d.x < -.38: want.left = 1
		if d.y > .38: want.down = 1
		if d.y < -.38: want.up = 1
		if run and p.distance_to(to) > 5: want.run = 1
		for k in held.keys(): if not want.has(k): _press(k, false); held.erase(k)
		for k in want: if not held.has(k): _press(k, true); held[k] = 1
		await frames(1)
	for k in held: _press(k, false)
	await frames(2)
	if pl.horse: await until(func(): return pl.speed_now() < .3, 3)
	return ok
# --- действия по подписи: ищем подсказку на экране и жмём её клавишу ---
func act(text: String, quiet := false) -> bool:
	await until(func(): return ready_now() and main.cur_acts.any(func(a): return a[1].begins_with(text)), 2.5)
	for a in main.cur_acts:
		if a[1].begins_with(text): await tap(a[0]); await frames(2); return true
	if not quiet: bad("нет подсказки «%s», есть %s %s" % [text, main.cur.get("title", "-"), main.cur_acts.map(func(a): return a[1])])
	return false
func calm(s := 20.0) -> bool: return await until(func(): return ready_now(), s)
func talk(picks := []) -> void: # пролистать разговор клавишей E, на вопросах жать цифру
	var end := clock + 40; var i := 0; await frames(3)
	while clock < end and main.ui.dlg.visible and (main.ui.dlg._busy or main.talking):
		if main.ui.dlg.opts.visible and main.ui.dlg._busy:
			say("  ? " + main.ui.dlg.text.text + "  -> " + main.ui.dlg._btns[picks[i] if i < picks.size() else 0].text)
			OS.delay_msec(260); await press(str((picks[i] if i < picks.size() else 0) + 1)); i += 1
		elif main.ui.dlg._busy and main.ui.dlg.text.visible_ratio >= 1:
			say("  " + main.ui.dlg.who + ": " + main.ui.dlg.text.text); OS.delay_msec(130); await press("E")
		await frames(2)
# щелчок мышью по кнопке с такой подписью (своей или на вложенной надписи)
func click(text: String) -> bool:
	for tr in 8:
		for b in main.ui.base.find_children("*", "Button", true, false):
			if not b.is_visible_in_tree() or b.disabled: continue
			if b.text.begins_with(text) or b.tooltip_text == text or b.find_children("*", "Label", true, false).any(func(l): return l.text.begins_with(text)):
				var at: Vector2 = b.get_global_transform_with_canvas() * (b.size / 2)
				at = get_viewport().get_final_transform() * at
				for k in 3:
					var e: InputEventMouse = InputEventMouseMotion.new() if k == 0 else InputEventMouseButton.new(); e.position = at; e.global_position = at
					if k > 0: e.button_index = 1; e.pressed = k == 1; e.button_mask = 1 if k == 1 else 0
					Input.parse_input_event(e); await frames(1)
				await frames(3); return true
		await frames(4)
	bad("нет кнопки «%s»" % text); return false
func shot(p: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(p)
	print("## shot ", p, " fps ", Engine.get_frames_per_second(), " tris ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " calls ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
func goto(q: Vector2) -> void: (main.player.horse if main.player.horse else main.player).place(q); main._look = main.player.wpos()
func _run(t: String) -> void:
	for l in t.split("\n"):
		l = l.strip_edges(); if l == "" or l.begins_with("#"): continue
		var p := l.split(" ", false); var rest := l.substr(p[0].length() + 1)
		match p[0]:
			"wait": await wait(float(p[1]))
			"key": await hold(p[1], float(p[2]))
			"tap": await tap(p[1])
			"press": await press(p[1])
			"walk": await walk(Vector2(float(p[1]), float(p[2])), p.size() > 3)
			"until": if not await until(rest.substr(p[1].length() + 1), float(p[1])): bad("не дождались: " + rest)
			"do": await act(rest)
			"click": await click(rest)
			"talk": await talk(Array(p.slice(1)).map(func(x): return int(x)))
			"goto": goto(Vector2(float(p[1]), float(p[2])))
			"ui": main.ui.picked.emit(int(p[1])); await frames(1)
			"shot": await shot(p[1])
			"eval": print("## ", rest, " = ", ev(rest))
	get_tree().quit()
