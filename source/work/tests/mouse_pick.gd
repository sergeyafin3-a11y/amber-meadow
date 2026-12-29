extends RefCounted
# мышь: выбор только щелчком, наведение ничего не меняет; стрелки и Enter по-прежнему
var t
func hover(names): # провести курсор по клеткам, не нажимая
	for w in names:
		for b in t.main.ui.base.find_children("*", "Button", true, false):
			if b.is_visible_in_tree() and (b.text.begins_with(w) or b.find_children("*", "Label", true, false).any(func(l): return l.text.begins_with(w))):
				var e = InputEventMouseMotion.new(); e.position = t.get_viewport().get_final_transform() * (b.get_global_transform_with_canvas() * (b.size / 2)); e.global_position = e.position; Input.parse_input_event(e); await t.frames(4); break
func hover_cells(sc): for b in sc.find_children("*", "Button", true, false).filter(func(b): return b.theme_type_variation == "Slot" and b.is_visible_in_tree()): var e = InputEventMouseMotion.new(); e.position = t.get_viewport().get_final_transform() * (b.get_global_transform_with_canvas() * (b.size / 2)); e.global_position = e.position; Input.parse_input_event(e); await t.frames(3)
func ck(what, ok): t.say("%s: %s" % [what, "верно" if ok else "НЕТ"]); if not ok: t.bad(what)
func run(tt):
	t = tt; var m = t.main; await t.wait(1); await t.talk([1]); await t.calm(); Game.s.coins = 900; for k in ["m_pet","m_feed","m_ride","m_vera","m_plant","met_maya"]: Game.set_flag(k)
	m.ui.open("shop"); await t.wait(.8); var s = m.ui.top_screen(); var e0
	var at = func(k): e0 = InputEventMouseMotion.new(); var b = s.cells[k]; e0.position = t.get_viewport().get_final_transform() * (b.get_global_transform_with_canvas() * (b.size / 2)); e0.global_position = e0.position; Input.parse_input_event(e0); await t.frames(3); return e0.position
	var ps = await at.call("boards"); for k in 2: var c = InputEventMouseButton.new(); c.button_index = 1; c.pressed = k == 0; c.position = ps; c.global_position = ps; Input.parse_input_event(c); await t.frames(2)
	ck("щелчок выбрал доски", s.sel == "boards"); await hover_cells(s); await at.call("bone"); ck("после наведения выбраны доски", s.sel == "boards"); await t.wait(.3); await t.shot("/tmp/s/m1.png")
	var n = Game.count("boards"); await t.click("Купить: доски"); await t.wait(.6); ck("куплены доски", Game.count("boards") == n + 1 and Game.count("bone") == 0); await t.shot("/tmp/s/m2.png")
	s.cells["boards"].grab_focus(); await t.press("Right"); await t.wait(.2); ck("стрелка выбрала соседа: " + s.sel, s.sel != "boards"); await t.press("Esc"); await t.wait(.5)
	m.ui.open("book", "bag"); await t.wait(.8); s = m.ui.top_screen(); var lab = func(): return s.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree() and l.get_theme_font_size("font_size") == 30).map(func(l): return l.text)
	await t.click("Доски"); var a = lab.call(); await hover_cells(s); ck("сумка " + str(a), lab.call() == a); await t.shot("/tmp/s/m3.png"); await t.press("Esc"); await t.wait(.5)
	for scr in ["wear", "wear_shop", "tack", "tack_shop"]:
		m.ui.open(scr); await t.wait(1); s = m.ui.top_screen(); var cs = s.find_children("*", "Button", true, false).filter(func(b): return b.theme_type_variation == "Slot" and b.is_visible_in_tree()); await t.click(cs[1].find_children("*", "Label", true, false)[0].text); var k0 = s.sel; await hover_cells(s); ck("%s: выбор %s" % [scr, k0], s.sel == k0); await t.shot("/tmp/s/m_%s.png" % scr); await t.press("Esc"); await t.wait(.6)
