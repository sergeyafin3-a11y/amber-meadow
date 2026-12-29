class_name UIKit
# Материалы интерфейса: шрифты, тема, кнопки-дощечки, бумага, значки, пружинки.
const INK := Color("3b2a20")
const INK2 := Color("6b4f3a")
const CREAM := Color("fff3d6")
const RED := Color("a23c2c")
const OCHRE := Color("d39a34")
const BLUE := Color("3f6c94")
const GREEN := Color("56713a")
const DARK := Color("2e1c16")
static var _t: Theme
static var _f := {}
static var _i := {}
static func font(n: String) -> Font: # head, title, text, bold, it, hand
	if not _f.has(n): _f[n] = load("res://art/fonts/%s.ttf" % {"head": "Podkova-Bold", "title": "Podkova-ExtraBold", "text": "Alegreya-Medium", "bold": "Alegreya-Bold", "it": "Alegreya-Italic", "hand": "Neucha"}[n])
	return _f[n]
static func tex(n: String) -> Texture2D:
	if not _i.has(n):
		var p := "res://art/ui/icons/%s.png" % n
		if not ResourceLoader.exists(p): p = "res://art/ui/%s.png" % n
		if not ResourceLoader.exists(p): p = "res://art/ui/icons/none.png"
		_i[n] = load(p)
	return _i[n]
static func theme() -> Theme:
	if _t: return _t
	var t := Theme.new(); _t = t
	t.default_font = font("text"); t.default_font_size = 20
	t.set_color("font_color", "Label", INK); t.set_constant("line_spacing", "Label", 1)
	var W := Vector4(26, 9, 26, 12)
	for v in [["Button", "wood", CREAM], ["RedButton", "red", CREAM]]:
		if v[0] != "Button": t.set_type_variation(v[0], "Button")
		t.set_stylebox("normal", v[0], PatchBox.make(v[1] + "_n", 80, 46, W)); t.set_stylebox("hover", v[0], PatchBox.make(v[1] + "_h", 80, 46, W))
		t.set_stylebox("pressed", v[0], PatchBox.make(v[1] + "_p", 80, 46, W + Vector4(0, 2, 0, -2))); t.set_stylebox("hover_pressed", v[0], t.get_stylebox("pressed", v[0])); t.set_stylebox("disabled", v[0], PatchBox.make(v[1] + "_d", 80, 46, W))
		t.set_stylebox("focus", v[0], PatchBox.make("focus", 80, 46, W, 5.0))
		t.set_font("font", v[0], font("head")); t.set_font_size("font_size", v[0], 21)
		for c in ["font_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color", "font_pressed_color"]: t.set_color(c, v[0], v[2])
		t.set_color("font_disabled_color", v[0], Color("f2e8d2")); t.set_color("font_outline_color", v[0], Color(.2, .11, .08, .85)); t.set_constant("outline_size", v[0], 6); t.set_constant("h_separation", v[0], 8)
	# ячейка-лоскуток
	for v in [["Slot", "slot", 60, 60, Vector4(8, 8, 8, 8), INK], ["Tab", "leather", 60, 44, Vector4(16, 8, 16, 9), CREAM]]:
		t.set_type_variation(v[0], "Button")
		t.set_stylebox("normal", v[0], PatchBox.make(v[1], v[2], v[3], v[4], 3)); t.set_stylebox("hover", v[0], PatchBox.make(v[1] + "_h", v[2], v[3], v[4], 3)); t.set_stylebox("pressed", v[0], PatchBox.make(v[1] + "_on", v[2], v[3], v[4], 3)); t.set_stylebox("hover_pressed", v[0], t.get_stylebox("pressed", v[0]))
		t.set_stylebox("disabled", v[0], PatchBox.make(v[1], v[2], v[3], v[4], 3, Color(1, 1, 1, .55))); t.set_stylebox("focus", v[0], PatchBox.make("focus_s" if v[0] == "Slot" else "focus", 60 if v[0] == "Slot" else 80, 60 if v[0] == "Slot" else 46, v[4], 5))
		for c in ["font_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color", "font_pressed_color"]: t.set_color(c, v[0], v[5])
		t.set_font("font", v[0], font("head" if v[0] == "Tab" else "bold")); t.set_font_size("font_size", v[0], 18)
	t.set_color("font_outline_color", "Tab", Color(.18, .09, .06, .8)); t.set_constant("outline_size", "Tab", 5)
	# строчка-ответ в разговоре
	t.set_type_variation("Choice", "Button"); var cm := Vector4(18, 7, 18, 8)
	t.set_stylebox("normal", "Choice", PatchBox.make("kraft", 80, 80, cm, 5)); t.set_stylebox("hover", "Choice", PatchBox.make("paper_s", 70, 70, cm, 6)); t.set_stylebox("pressed", "Choice", PatchBox.make("kraft", 80, 80, cm, 3)); t.set_stylebox("focus", "Choice", PatchBox.make("focus_s", 60, 60, cm, 2))
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color", "font_pressed_color"]: t.set_color(c, "Choice", INK)
	t.set_constant("outline_size", "Choice", 0); t.set_constant("h_separation", "Choice", 8); t.set_font("font", "Choice", font("bold")); t.set_font_size("font_size", "Choice", 21)
	for v in [["Paper", "paper", 100, 100, Vector4(34, 28, 34, 30), 6], ["Note", "paper_s", 70, 70, Vector4(20, 14, 20, 16), 5], ["Kraft", "kraft", 80, 80, Vector4(16, 12, 16, 14), 4], ["Board", "board", 100, 100, Vector4(28, 24, 28, 28), 4], ["Sign", "sign", 120, 80, Vector4(40, 16, 40, 20), 4], ["Cover", "cover", 110, 110, Vector4(26, 24, 26, 26), 4], ["Linen", "linen", 80, 80, Vector4(24, 20, 24, 22), 4], ["LeatherTag", "leather", 60, 44, Vector4(18, 7, 18, 8), 3], ["BlueTag", "blue", 70, 48, Vector4(18, 7, 18, 8), 3], ["Trough", "trough", 40, 24, Vector4(6, 5, 6, 6), 2]]:
		t.set_type_variation(v[0], "PanelContainer"); t.set_stylebox("panel", v[0], PatchBox.make(v[1], v[2], v[3], v[4], v[5]))
	var le := PatchBox.make("kraft", 80, 80, Vector4(16, 6, 16, 8), 3)
	t.set_stylebox("normal", "LineEdit", le); t.set_stylebox("focus", "LineEdit", PatchBox.make("focus_s", 60, 60, Vector4(16, 6, 16, 8), 3)); t.set_font("font", "LineEdit", font("hand")); t.set_font_size("font_size", "LineEdit", 26); t.set_color("font_color", "LineEdit", INK); t.set_color("caret_color", "LineEdit", RED); t.set_color("font_placeholder_color", "LineEdit", Color(INK2, .6)); t.set_color("selection_color", "LineEdit", Color(OCHRE, .5)); t.set_color("font_selected_color", "LineEdit", INK)
	# верёвка с бусиной
	var rope := PatchBox.make("rope", 40, 8, Vector4(0, 7, 0, 7), 0); rope.k = .4; rope.tile = true
	t.set_stylebox("slider", "HSlider", rope); var e := StyleBoxEmpty.new(); t.set_stylebox("grabber_area", "HSlider", e); t.set_stylebox("grabber_area_highlight", "HSlider", e); t.set_stylebox("focus", "HSlider", PatchBox.make("focus_s", 60, 60, Vector4.ZERO, 6))
	var bead := scaled("bead", 32); for g in ["grabber", "grabber_highlight", "grabber_disabled"]: t.set_icon(g, "HSlider", bead)
	t.set_constant("center_grabber", "HSlider", 1)
	for s in ["VScrollBar"]:
		var tr := StyleBoxFlat.new(); tr.bg_color = Color(INK2, .16); tr.set_corner_radius_all(4); tr.content_margin_left = 5; tr.content_margin_right = 5
		var gr := PatchBox.make("leather", 30, 44, Vector4(5, 5, 5, 5), 1); gr.k = .3
		t.set_stylebox("scroll", s, tr); t.set_stylebox("scroll_focus", s, tr); for g in ["grabber", "grabber_highlight", "grabber_pressed"]: t.set_stylebox(g, s, gr)
	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new()); t.set_stylebox("focus", "ScrollContainer", StyleBoxEmpty.new())
	t.set_constant("separation", "VBoxContainer", 8); t.set_constant("separation", "HBoxContainer", 10)
	var tt := PatchBox.make("kraft", 80, 80, Vector4(14, 6, 14, 8), 3); t.set_stylebox("panel", "TooltipPanel", tt); t.set_color("font_color", "TooltipLabel", INK); t.set_font_size("font_size", "TooltipLabel", 18)
	return t
static func scaled(n: String, px: int) -> Texture2D:
	var k := "%s@%d" % [n, px]
	if not _i.has(k): var im2 := tex(n).get_image(); im2.resize(px, px, Image.INTERPOLATE_LANCZOS); _i[k] = ImageTexture.create_from_image(im2)
	return _i[k]
# --- кирпичики ---
static func lab(t: String, size := 20, col := INK, f := "text", wrap := false, al := 0) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col); l.add_theme_font_override("font", font(f)); l.horizontal_alignment = al
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l
static func halo(l: Label, col := Color(.17, .09, .07, .85), w := 8) -> Label: l.add_theme_color_override("font_outline_color", col); l.add_theme_constant_override("outline_size", w); return l
static func icon(n: String, px := 32.0) -> TextureRect:
	var r := TextureRect.new(); r.texture = tex(n); r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; r.custom_minimum_size = Vector2(px, px); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; return r
static func pic(n: String, size: Vector2) -> TextureRect: var r := icon(n, 8); r.custom_minimum_size = size; r.size = size; r.stretch_mode = TextureRect.STRETCH_SCALE; return r
static func box(kind: String) -> PanelContainer: var p := PanelContainer.new(); p.theme_type_variation = kind; return p
static func v(sep := 8) -> VBoxContainer: var b := VBoxContainer.new(); b.add_theme_constant_override("separation", sep); b.mouse_filter = Control.MOUSE_FILTER_IGNORE; return b
static func h(sep := 10) -> HBoxContainer: var b := HBoxContainer.new(); b.add_theme_constant_override("separation", sep); b.mouse_filter = Control.MOUSE_FILTER_IGNORE; return b
static func gap(x := 0.0, y := 0.0, fill := false) -> Control:
	var c := Control.new(); c.custom_minimum_size = Vector2(x, y); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if fill: c.size_flags_horizontal = 3; c.size_flags_vertical = 3
	return c
static func stitch(w := 100.0) -> TextureRect: var r := icon("stitches", 6); r.stretch_mode = TextureRect.STRETCH_TILE; r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.custom_minimum_size = Vector2(w, 12); r.size_flags_horizontal = 3; r.scale = Vector2.ONE; r.modulate = Color(1, 1, 1, .8); r.texture = scaled_wh("stitches", 256, 12); return r
static func scaled_wh(n: String, w: int, hh: int) -> Texture2D:
	var k := "%s@%dx%d" % [n, w, hh]
	if not _i.has(k): var im := tex(n).get_image(); im.resize(w, hh, Image.INTERPOLATE_LANCZOS); _i[k] = ImageTexture.create_from_image(im)
	return _i[k]
static func price(n: int, size := 20, col := INK) -> HBoxContainer: var b := h(4); b.add_child(icon("coin", size * 1.25)); b.add_child(lab(str(n), size, col, "head")); return b
static func btn(t: String, cb: Callable, kind := "Button", ic := "", size := 0) -> Button:
	var b := Button.new(); b.text = t; b.theme_type_variation = kind if kind != "Button" else &""
	if size > 0: b.add_theme_font_size_override("font_size", size)
	if ic != "": b.icon = tex(ic); b.expand_icon = false; b.add_theme_constant_override("icon_max_width", 30); b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	wire(b); b.pressed.connect(func(): Sound.play("ui_tap"); if cb.is_valid(): cb.call()); return b
static func wire(b: Control, amount := 1.035, grab := true) -> void: # пружинка и единая подсветка мышью и клавишами; grab=false: наведение мышью только подсвечивает
	if not grab:
		b.mouse_entered.connect(func(): if not (b is BaseButton and b.disabled): _to(b, amount))
		b.mouse_exited.connect(func(): if not b.has_focus(): _to(b, 1.0))
	else: b.mouse_entered.connect(func(): if b.focus_mode != Control.FOCUS_NONE and not b.has_focus() and not (b is BaseButton and b.disabled): b.grab_focus())
	b.focus_entered.connect(func(): _to(b, amount)); b.focus_exited.connect(func(): _to(b, 1.0))
	if b is BaseButton: b.button_down.connect(func(): _to(b, .96)); b.button_up.connect(func(): _to(b, amount if b.has_focus() else 1.0))
static func _to(b: Control, s: float) -> void:
	if not b.is_inside_tree(): return
	b.pivot_offset = b.size / 2; var t := b.create_tween(); t.tween_property(b, "scale", Vector2(s, s), .22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
static func pop(n: Control, delay := 0.0, from := .82) -> void: # появиться с пружинкой
	n.modulate.a = 0.0; n.scale = Vector2(from, from)
	if not n.is_inside_tree(): await n.tree_entered
	await n.get_tree().process_frame
	if not is_instance_valid(n): return
	n.pivot_offset = n.size / 2; var t := n.create_tween().set_parallel()
	t.tween_property(n, "scale", Vector2.ONE, .34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(delay); t.tween_property(n, "modulate:a", 1.0, .16).set_delay(delay)
static func shake(n: Control) -> void:
	var x := n.position.x; var t := n.create_tween()
	for d in [7, -6, 4, -2, 0]: t.tween_property(n, "position:x", x + d, .05)
static func clear(n: Node) -> void:
	for c in n.get_children(): n.remove_child(c); c.queue_free()
static func full(c: Control) -> Control: c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); return c
static func at(c: Control, preset: int, off := Vector2.ZERO) -> Control: # закрепить и сместить
	c.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE); c.position += off; return c
static func hearts(n: int, px := 22.0) -> HBoxContainer:
	var b := h(1); for i in 5: b.add_child(icon("heart" if i < n else "heart_empty", px))
	return b
static func bar(w: float, hh: float, val: float, col: Color) -> Control: # корытце с акварельной полоской
	var p := box("Trough"); p.custom_minimum_size = Vector2(w, hh); p.size_flags_vertical = Control.SIZE_SHRINK_CENTER; var c := Control.new(); c.clip_contents = true; p.add_child(c); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := pic("bar_fill", Vector2(w - 12, hh - 11)); r.modulate = col; r.name = "fill"; c.add_child(r); p.set_meta("fill", r); p.set_meta("w", w - 12); set_bar(p, val, true); return p
static func set_bar(p: Control, val: float, now := false, col := Color.TRANSPARENT) -> void:
	var r: Control = p.get_meta("fill"); var w: float = p.get_meta("w"); var x := -w * (1 - clampf(val, 0, 1)); if col.a > 0: r.modulate = col
	r.position.x = x if now else lerpf(r.position.x, x, .25)
static func plural(n: int, a: String, b: String, c: String) -> String: # 1 монета, 2 монеты, 5 монет
	var m := n % 100; if m > 10 and m < 20: return c
	m = n % 10; return a if m == 1 else (b if m > 1 and m < 5 else c)
