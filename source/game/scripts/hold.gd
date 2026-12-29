class_name Hold extends Control
# Дело, которое делаешь сама: держишь клавишу (или кнопку под пальцем), и работа понемногу идёт.
# Отпустила: всё остаётся как есть, можно передохнуть или отойти и вернуться позже.
var main; var p := 0.0; var on := false; var at := Vector3.ZERO; var _show := 0.0; var _seen := 0.0
static func make(m) -> Hold:
	var h := Hold.new(); h.main = m; m.ui.base.add_child(h); UIKit.full(h); h.mouse_filter = MOUSE_FILTER_IGNORE; m.ui.base.move_child(h, 0); return h
# at: где кольцо; tick(p, on, dt) двигает сцену; вернёт, сколько сделано (1 и больше: готово)
func run(pos: Callable, label: String, dur: float, tick := Callable(), from := 0.0, leave := true) -> float:
	p = from; on = false; main.holding = true; var away := 0.0; var free := false # клавиша, которой начали, сначала отпускается сама
	var none := func(): pass
	while p < 1.0:
		await main.get_tree().process_frame
		if main.hold_out: break # ранчо сменили или позвали домой
		if main.paused or main.ui.is_open(): on = false; main.ui.hide_prompts(); continue
		var dt: float = minf(main.get_process_delta_time(), .1); at = pos.call(); on = Input.is_action_pressed("act1"); if not on: free = true
		if on and dur > 0: p = minf(1.0, p + dt / dur)
		if tick.is_valid():
			var r = tick.call(p, on, dt)
			if dur <= 0: p = float(r) # работа меряется не временем, а пройденным путём
		_show = move_toward(_show, 1.0, dt * 4); queue_redraw()
		main.ui.show_prompts({"pos": at + Vector3(0, .05, 0), "title": "", "hold": true}, [["act1", label, none]] + ([["act2", "Отойти", none]] if leave else []))
		if leave:
			away = away + dt if Input.get_vector("left", "right", "up", "down").length() > .5 and not on else 0.0
			if away > .3 or Input.is_action_just_pressed("act2") or Input.is_action_just_pressed("menu") or main.hold_out: break
	main.hold_out = false; main.holding = false; main.ui.hide_prompts(); return p
func done() -> void: create_tween().tween_property(self, "modulate:a", 0.0, .2).finished.connect(queue_free)
func _draw() -> void:
	if _show <= 0 or main.cam.is_position_behind(at): return
	var c: Vector2 = main.cam.unproject_position(at); var r := 27.0 * (.8 + .2 * _show); var ink := Color(.17, .09, .07, .55 * _show)
	draw_circle(c, r + 7, ink); draw_arc(c, r, 0, TAU, 48, Color(1, .95, .83, .28 * _show), 7, true)
	if p > .002: draw_arc(c, r, -PI / 2, -PI / 2 + TAU * p, maxi(6, int(48 * p)), Color("f0b93e") if on else Color("d9a24a"), 7, true); draw_circle(c + Vector2.from_angle(-PI / 2 + TAU * p) * r, 5.0, Color("fff0c4"))
	var ic: Texture2D = UIKit.tex(get_meta("icon", "horseshoe")); if ic: draw_texture_rect(ic, Rect2(c - Vector2(17, 17), Vector2(34, 34)), false, Color(1, 1, 1, _show))
