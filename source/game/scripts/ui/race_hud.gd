extends Control
# Скачки: отсчёт, место, круг, силы, верёвка с четырьмя головами. И утренняя карточка.
var ui
var main
var box := Control.new()
var place_l: Label
var lap_l: Label
var line := Control.new()
var heads := []
var en: Control
var note := Control.new()
var _shown := false
func setup(u) -> void:
	ui = u; main = u.main; UIKit.full(self); mouse_filter = MOUSE_FILTER_IGNORE
	add_child(box); UIKit.full(box); box.mouse_filter = MOUSE_FILTER_IGNORE; box.visible = false; add_child(note); note.mouse_filter = MOUSE_FILTER_IGNORE; UIKit.full(note)
	var s := UIKit.box("Sign"); s.position = Vector2(22, 18); s.custom_minimum_size = Vector2(178, 96); var v := UIKit.v(-6); v.alignment = BoxContainer.ALIGNMENT_CENTER; s.add_child(v)
	place_l = UIKit.halo(UIKit.lab("1", 44, UIKit.CREAM, "title", false, 1), Color(.2, .1, .07, .9), 9); v.add_child(place_l); lap_l = UIKit.halo(UIKit.lab("", 18, UIKit.CREAM, "bold", false, 1), Color(.2, .1, .07, .9), 6); v.add_child(lap_l); box.add_child(s)
	box.add_child(line); line.mouse_filter = MOUSE_FILTER_IGNORE
	var r := UIKit.icon("rope", 8); r.stretch_mode = TextureRect.STRETCH_TILE; r.texture = UIKit.scaled_wh("rope", 170, 16); r.size = Vector2(600, 16); r.position = Vector2(0, 30); line.add_child(r)
	var f := UIKit.icon("flag", 58); f.size = Vector2(58, 58); f.position = Vector2(584, -14); line.add_child(f)
	var e := UIKit.box("Note"); e.name = "E"; e.add_theme_stylebox_override("panel", PatchBox.make("paper_s", 70, 70, Vector4(16, 8, 20, 11), 4)); var hb := UIKit.h(8); e.add_child(hb); hb.add_child(UIKit.lab("Силы", 21, UIKit.INK, "head")); en = UIKit.bar(300, 28, 1, Color("7f9f4c")); hb.add_child(en); hb.add_child(ui.keycap("Shift", 28)); hb.add_child(UIKit.lab("рывок", 17, UIKit.INK2, "text")); hb.add_child(ui.keycap("Пробел", 28)); hb.add_child(UIKit.lab("прыжок", 17, UIKit.INK2, "text")); box.add_child(e)
func _process(_dt: float) -> void:
	if not box.visible: return
	line.position = Vector2((size.x - 620) / 2, 34); var e: Control = box.get_node("E"); e.position = Vector2((size.x - e.size.x) / 2, size.y - e.size.y - 20)
func feed(d: Dictionary) -> void:
	if d.is_empty(): box.visible = false; _shown = false; heads = []; return
	if not _shown:
		_shown = true; box.visible = true; box.modulate.a = 0; create_tween().tween_property(box, "modulate:a", 1.0, .4)
		for c in line.get_children(): if c.has_meta("h"): c.queue_free()
		heads = []; var coats := [str(main.player.horse.data.look.coat) if main.player.horse else "bay", "white", "chestnut", "grey"]
		for i in [3, 2, 1, 0]:
			var c := Control.new(); c.set_meta("h", 1); c.set_meta("i", i); line.add_child(c); var px := 62 if i == 0 else 46; var ic := UIKit.icon("coat_" + coats[i], px); ic.size = Vector2(px, px); ic.flip_h = true; ic.position = Vector2(-px / 2.0, 36 - px + (10 if i == 0 else 4)); c.add_child(ic); if i > 0: ic.modulate = Color(.93, .9, .88)
			heads.append(c)
		en.get_meta("fill"); place_l.text = "-"; lap_l.text = Game.CUPS[main.race.cup].name
	if d.has("count"): _count(int(d.count))
	if d.has("note"): _note(str(d.note))
	if d.has("place"):
		var t := "%d место" % int(d.place); if place_l.text != t: place_l.text = t; place_l.add_theme_font_size_override("font_size", 32); place_l.pivot_offset = place_l.size / 2; place_l.scale = Vector2(1.35, 1.35); create_tween().tween_property(place_l, "scale", Vector2.ONE, .4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		lap_l.text = "Ещё %d м   %s" % [ceili(float(d.left) / 10.0) * 10, clock(d.time)]
		UIKit.set_bar(en, d.energy, false, Color("a8644e") if d.tired else (Color("7f9f4c") if d.energy > .5 else (Color("e0a63a") if d.energy > .22 else Color("c8473a"))))
		var ord := heads.filter(func(c): return c.get_meta("i") < d.all.size()); ord.sort_custom(func(p, q): return d.all[p.get_meta("i")] < d.all[q.get_meta("i")]); var last := -99.0
		for c in ord: last = maxf(20 + 540 * float(d.all[c.get_meta("i")]), last + 24); c.position.x = lerpf(c.position.x, last, .3) # головы не слипаются
static func clock(t: float) -> String: var d := roundi(t * 10); return "%d:%02d.%d" % [d / 600, d / 10 % 60, d % 10]
func _count(n: int) -> void:
	var l := UIKit.halo(UIKit.lab(str(n) if n > 0 else "Старт!", 150 if n > 0 else 110, Color("ffd36a") if n > 0 else UIKit.CREAM, "title", false, 1), Color(.24, .1, .07, .95), 26); note.add_child(l); l.size = Vector2(700, 200); l.position = Vector2((size.x - 700) / 2, size.y * .09); l.pivot_offset = Vector2(350, 100)
	l.scale = Vector2(2, 2); l.modulate.a = 0; var t := l.create_tween(); t.tween_property(l, "scale", Vector2.ONE, .25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.parallel().tween_property(l, "modulate:a", 1.0, .1); t.tween_interval(.3 if n > 0 else .7); t.tween_property(l, "modulate:a", 0.0, .2); t.tween_callback(l.queue_free)
func _note(s: String) -> void:
	var bad := s.begins_with("Ой"); var l := UIKit.halo(UIKit.lab(s, 46, Color("f6b9a0") if bad else Color("ffe08a"), "title", false, 1), Color(.24, .1, .07, .95), 14); note.add_child(l); l.size = Vector2(500, 60); l.position = Vector2((size.x - 500) / 2, size.y * .30); l.pivot_offset = Vector2(250, 30); l.rotation = -.05
	l.scale = Vector2(.4, .4); var t := l.create_tween(); t.tween_property(l, "scale", Vector2.ONE, .3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_property(l, "position:y", l.position.y - 40, .7); t.parallel().tween_property(l, "modulate:a", 0.0, .5).set_delay(.25); t.tween_callback(l.queue_free)
# --- утро ---
func day_card(n: int, line_t: String) -> void:
	var c := Control.new(); ui.base.add_child(c); UIKit.full(c); c.mouse_filter = MOUSE_FILTER_STOP; var state := {"skip": false}; c.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: state.skip = true)
	var bg := ColorRect.new(); bg.color = Color(.09, .05, .07); UIKit.full(bg); bg.mouse_filter = MOUSE_FILTER_IGNORE; c.add_child(bg)
	var sky := ColorRect.new(); sky.material = load("res://scripts/ui/hud.gd").sky_mat(); sky.size = Vector2(660, 215); c.add_child(sky); var at := Vector2((size.x - 660) / 2, size.y / 2 - 200); sky.position = at
	var f := Panel.new(); var pb := PatchBox.make("frame", 110, 70, Vector4.ZERO, 0); pb.k = .8; f.add_theme_stylebox_override("panel", pb); f.position = at - Vector2(26, 26); f.size = Vector2(712, 272); c.add_child(f)
	var l := UIKit.lab("День %d" % n, 56, Color("ffe2a0"), "title", false, 1); l.position = Vector2(0, at.y + 250); l.size = Vector2(size.x, 66); c.add_child(l)
	var l2 := UIKit.lab(line_t, 27, UIKit.CREAM, "it", true, 1); l2.position = Vector2(size.x / 2 - 380, at.y + 322); l2.size = Vector2(760, 70); c.add_child(l2)
	c.modulate.a = 0; l.modulate.a = 0; l2.modulate.a = 0; var t := create_tween(); t.tween_property(c, "modulate:a", 1.0, .5); t.tween_property(l, "modulate:a", 1.0, .4); t.tween_property(l2, "modulate:a", 1.0, .5)
	var k := 0.0
	while k < 6.4 and not state.skip and not (k > .5 and (Input.is_action_just_pressed("act1") or Input.is_action_just_pressed("jump"))): k += get_process_delta_time(); sky.material.set_shader_parameter("moon", smoothstep(-.8, 4.4, k)); sky.material.set_shader_parameter("dawn", smoothstep(3.0, 5.2, k)); sky.material.set_shader_parameter("t", lerpf(-.05, .16, smoothstep(3.2, 6.2, k))); await get_tree().process_frame
	var t2 := create_tween(); t2.tween_property(c, "modulate:a", 0.0, .4); await t2.finished; c.queue_free(); ui._lock = 3
