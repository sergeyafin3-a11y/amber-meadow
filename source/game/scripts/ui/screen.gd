class_name UIScreen extends Control
# Общее для всех экранов: затемнение, закрытие по Esc, клавиши, фокус, хвостик с подсказкой.
signal closed(v)
var ui
var main
var dim := ColorRect.new()
var result: Variant = null
var can_close := true
var first: Control
var _gone := false
func build(_arg: Variant) -> void: pass
func start(u, arg: Variant, shade := .5) -> void:
	ui = u; main = u.main; theme = UIKit.theme(); UIKit.full(self); mouse_filter = Control.MOUSE_FILTER_STOP
	if shade > 0: dim.color = Color(.13, .07, .08, shade); UIKit.full(dim); dim.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(dim); dim.modulate.a = 0; create_tween().tween_property(dim, "modulate:a", 1.0, .2)
	build(arg); refocus()
func refocus() -> void:
	if not is_inside_tree(): return
	await get_tree().process_frame
	if _gone or not is_inside_tree(): return
	var f := get_viewport().gui_get_focus_owner()
	if f and is_ancestor_of(f) and f.is_visible_in_tree(): return
	if is_instance_valid(first) and first and first.is_visible_in_tree(): first.grab_focus(); return
	for b in find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled and b.focus_mode != 0: b.grab_focus(); return
func close(v: Variant = null) -> void:
	if _gone: return
	_gone = true; result = v; Sound.play("page_turn", -8); closed.emit(v)
func back() -> void: close()
func _input(e: InputEvent) -> void:
	if _gone or not is_visible_in_tree() or ui.top_screen() != self: return
	if e is InputEventKey and e.pressed:
		var f := get_viewport().gui_get_focus_owner(); var typing := f is LineEdit
		var k: int = e.physical_keycode
		if k == KEY_ESCAPE:
			if can_close: get_viewport().set_input_as_handled(); back()
			return
		if typing:
			if k == KEY_ENTER or k == KEY_KP_ENTER: f.release_focus(); get_viewport().set_input_as_handled(); refocus()
			return
		if not e.echo and extra_key(k): get_viewport().set_input_as_handled(); return
		if k == KEY_TAB and tab_key(e.shift_pressed): get_viewport().set_input_as_handled(); return
		if k == KEY_E and not e.echo and f is BaseButton and is_ancestor_of(f):
			get_viewport().set_input_as_handled()
			if f.toggle_mode: f.set_pressed(true)
			else: f.pressed.emit()
			return
		var s: int = {KEY_W: SIDE_TOP, KEY_S: SIDE_BOTTOM, KEY_A: SIDE_LEFT, KEY_D: SIDE_RIGHT}.get(k, -1)
		if s >= 0 and f:
			if f is HSlider and s in [SIDE_LEFT, SIDE_RIGHT]: f.value += f.step * (5 if s == SIDE_RIGHT else -5)
			else: var n := f.find_valid_focus_neighbor(s); if n: n.grab_focus()
			get_viewport().set_input_as_handled()
func extra_key(_k: int) -> bool: return false
func tab_key(_back: bool) -> bool: return false
# заголовок на льняной ленте
func banner(t: String, w := 420.0) -> Control:
	var b := TextureRect.new(); b.texture = UIKit.tex("banner"); b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; b.custom_minimum_size = Vector2(w, 74); b.size = b.custom_minimum_size; b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var np := NinePatchRect.new(); np.texture = b.texture; np.patch_margin_left = 150; np.patch_margin_right = 150; np.scale = Vector2(.62, .62); np.size = Vector2(w / .62, 120); np.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.texture = null; b.add_child(np)
	var l := UIKit.halo(UIKit.lab(t, 30, UIKit.CREAM, "head", false, 1), Color(.25, .1, .07, .8), 7); l.position = Vector2(0, 7); l.size = Vector2(w, 44); l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; b.add_child(l); return b
func foot(parts: Array) -> Control: # подсказки клавиш внизу: [["Esc","закрыть"], ...]
	var b := UIKit.h(6)
	for p in parts: b.add_child(ui.keycap(p[0], 26)); var l := UIKit.halo(UIKit.lab(p[1], 17, UIKit.CREAM, "bold"), Color(.17, .09, .07, .8), 6); b.add_child(l); b.add_child(UIKit.gap(8))
	return b
func coins() -> Control: # кошелёк на экране
	var p := UIKit.box("Note"); var hb := UIKit.price(int(Game.s.coins), 24); p.add_child(hb)
	var f := func(): if is_instance_valid(hb): hb.get_child(1).text = str(int(Game.s.coins))
	Game.changed.connect(f); p.tree_exiting.connect(func(): Game.changed.disconnect(f)); return p

# лист/щит по центру экрана с фиксированным размером; кладём в него что угодно по координатам
func frame(w: float, h: float) -> Control:
	var c := Control.new(); c.custom_minimum_size = Vector2(w, h); c.size = Vector2(w, h); c.mouse_filter = MOUSE_FILTER_IGNORE; add_child(c)
	c.anchor_left = .5; c.anchor_right = .5; c.anchor_top = .5; c.anchor_bottom = .5; c.offset_left = -w / 2; c.offset_right = w / 2; c.offset_top = -h / 2; c.offset_bottom = h / 2; UIKit.pop(c, 0.0, .94); return c
func put(parent: Control, n: Control, x: float, y: float, w := 0.0, h := 0.0) -> Control:
	parent.add_child(n); n.position = Vector2(x, y)
	if w > 0: n.custom_minimum_size = Vector2(w, h); n.size = Vector2(w, h)
	return n
func panel(parent: Control, kind: String, x: float, y: float, w: float, h: float) -> PanelContainer: return put(parent, UIKit.box(kind), x, y, w, h)
func closer(parent: Control, x: float, y: float) -> Button: # крестик-бирка
	var b := UIKit.btn("", back, "Slot"); for s in ["normal", "hover", "pressed", "hover_pressed"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	b.custom_minimum_size = Vector2(46, 46); var i := UIKit.icon("cross", 34); i.position = Vector2(6, 6); b.add_child(i); b.position = Vector2(x, y); parent.add_child(b); b.tooltip_text = "Закрыть"; return b
func tabs(parent: Control, names: Array, x: float, y: float, w: float, cb: Callable, icons := []) -> Array:
	var g := ButtonGroup.new(); var hb := UIKit.h(4); var out := []; hb.position = Vector2(x, y); parent.add_child(hb)
	for i in names.size():
		var b := Button.new(); b.text = names[i]; b.theme_type_variation = "Tab"; b.toggle_mode = true; b.button_group = g; b.custom_minimum_size = Vector2(w, 42); UIKit.wire(b, 1.02)
		if icons.size() > i: b.icon = UIKit.tex(icons[i]); b.add_theme_constant_override("icon_max_width", 26); b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b.toggled.connect(func(on): if on: Sound.play("page_turn", -12); cb.call(i)); hb.add_child(b); out.append(b)
	return out
# ячейка-лоскуток с картинкой: {icon, name, price, badge, lock, on}
func cell(d: Dictionary, cb: Callable, w := 116.0, h := 124.0) -> Button:
	var b := Button.new(); b.theme_type_variation = "Slot"; b.custom_minimum_size = Vector2(w, h); UIKit.wire(b, 1.05, false); b.pressed.connect(func(): Sound.play("ui_tap", -4); cb.call())
	if d.get("on", false): cell_on(b, true)
	b.clip_contents = false; var ih: float = h - (58 if d.get("name", "") != "" else 40); var ic := UIKit.icon(d.icon, ih); ic.size = Vector2(ih, ih); ic.position = Vector2((w - ih) / 2, 10); b.add_child(ic); b.set_meta("ic", ic)
	if d.has("tint"): ic.modulate = d.tint
	if d.get("lock", "") != "": ic.modulate = Color(.75, .7, .66, .55)
	if d.get("far", false): ic.modulate = Color(.62, .52, .45, .4)
	if d.get("name", "") != "":
		var l := UIKit.lab(d.name, 16, UIKit.INK, "bold", true, 1); l.add_theme_constant_override("line_spacing", -5); l.position = Vector2(5, h - 47); l.size = Vector2(w - 10, 40); l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; b.add_child(l)
	if d.has("price"): var p := UIKit.price(int(d.price), 18); p.position = Vector2(w / 2 - 24, h - 33); b.add_child(p)
	if str(d.get("badge", "")) != "":
		var t := UIKit.halo(UIKit.lab(str(d.badge), 21, UIKit.CREAM, "head"), UIKit.DARK, 9); t.position = Vector2(10, 3); b.add_child(t)
	if d.get("mark", "") != "": var m := UIKit.icon(d.mark, 28); m.size = Vector2(28, 28); m.position = Vector2(w - 32, 3); b.add_child(m)
	return b
static func cell_on(b: Button, on: bool) -> void: # выбранная клетка видна всегда, и под мышкой тоже
	for s in ["normal", "hover"]:
		if on: b.add_theme_stylebox_override(s, PatchBox.make("slot_on", 60, 60, Vector4(8, 8, 8, 8), 3))
		else: b.remove_theme_stylebox_override(s)
func scroll(parent: Control, x: float, y: float, w: float, h: float) -> VBoxContainer:
	var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.follow_focus = true; put(parent, s, x, y, w, h); var m := MarginContainer.new(); for k in ["left", "top", "right", "bottom"]: m.add_theme_constant_override("margin_" + k, 9)
	m.size_flags_horizontal = 3; s.add_child(m); var v := UIKit.v(10); v.size_flags_horizontal = 3; m.add_child(v); return v
func grid(cols: int, sep := 10) -> GridContainer: var g := GridContainer.new(); g.columns = cols; g.add_theme_constant_override("h_separation", sep); g.add_theme_constant_override("v_separation", sep); return g
# окно со сценкой: дощатая стена, живая модель, рама
func scene(parent: Control, x: float, y: float, w: float, h: float) -> UIStage:
	var bg := UIKit.pic("room", Vector2(w - 16, h - 16)); bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; put(parent, bg, x + 8, y + 8, w - 16, h - 16)
	var sh := UIKit.pic("bead", Vector2(10, 10)); sh.texture = blob(); sh.modulate = Color(.12, .06, .08, .55); put(parent, sh, x + w * .5 - w * .3, y + h * .82, w * .6, h * .10); sh.name = "blob"
	var st := UIStage.new(); put(parent, st, x + 8, y + 8, w - 16, h - 16); st.mouse_default_cursor_shape = CURSOR_DRAG; st.set_meta("blob", sh)
	var f := Panel.new(); var pb := PatchBox.make("frame", 110, 70, Vector4.ZERO, 8); f.add_theme_stylebox_override("panel", pb); f.mouse_filter = MOUSE_FILTER_IGNORE; put(parent, f, x, y, w, h); return st
static var _blob: Texture2D
static func blob() -> Texture2D:
	if _blob == null: var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(.5, .5); g.fill_to = Vector2(1, .5); var r := Gradient.new(); r.set_color(0, Color.WHITE); r.set_color(1, Color(1, 1, 1, 0)); g.gradient = r; _blob = g
	return _blob
