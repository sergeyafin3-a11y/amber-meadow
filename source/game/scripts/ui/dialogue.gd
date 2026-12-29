extends Control
# Разговор: пяльцы с живым портретом, бумага, печатающийся текст. Рассказчик говорит письмом.
var ui
var box := Control.new()
var paper: PanelContainer
var text := Label.new()
var tag: PanelContainer
var name_l: Label
var hoop := Control.new()
var stage: UIStage
var opts := UIKit.v(6)
var more: Control
var letter := false
var who := ""
var _t := 0.0
var _len := 0.0
var _busy := false
var _n := 0
var _idle := 0
var _btns := []
var _open_ms := 0
func setup(u) -> void:
	ui = u; UIKit.full(self); mouse_filter = MOUSE_FILTER_IGNORE; visible = false
	add_child(box); UIKit.full(box); box.mouse_filter = MOUSE_FILTER_IGNORE
	paper = UIKit.box("Paper"); box.add_child(paper); paper.mouse_filter = MOUSE_FILTER_STOP; paper.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == 1: _advance())
	text = UIKit.lab("", 25, UIKit.INK, "text", true); text.size_flags_vertical = SIZE_EXPAND_FILL; paper.add_child(text)
	box.add_child(hoop); hoop.size = Vector2(214, 214); hoop.mouse_filter = MOUSE_FILTER_IGNORE
	hoop.add_child(UIKit.pic("hoop_bg", Vector2(188, 188))); hoop.get_child(0).position = Vector2(13, 14)
	stage = UIStage.new(); stage.size = Vector2(182, 182); stage.position = Vector2(16, 17); stage.mouse_filter = MOUSE_FILTER_IGNORE; hoop.add_child(stage)
	var sh := ShaderMaterial.new(); sh.shader = Shader.new(); sh.shader.code = "shader_type canvas_item; void fragment(){ vec4 c=texture(TEXTURE,UV); float d=length(UV-.5); COLOR=vec4(c.rgb/max(c.a,.001),c.a*smoothstep(.5,.49,d)); }"; stage.material = sh
	hoop.add_child(UIKit.pic("hoop", Vector2(214, 214)))
	tag = UIKit.box("LeatherTag"); name_l = UIKit.halo(UIKit.lab("", 24, UIKit.CREAM, "head", false, 1), Color(.18, .09, .06, .8), 5); tag.add_child(name_l); box.add_child(tag)
	box.add_child(opts)
	more = ui.keycap("E", 32); box.add_child(more)
func say(w: String, t: String, choices: Array) -> int:
	_idle = 0; _busy = true; _open_ms = Time.get_ticks_msec()
	var fresh := not visible or w != who
	who = w; letter = w == ""; visible = true; text.text = t; text.visible_ratio = 0; _t = 0; _len = t.length()
	text.add_theme_font_override("font", UIKit.font("it" if letter else "text")); text.add_theme_font_size_override("font_size", 27 if letter else 25); text.horizontal_alignment = 1 if letter else 0; text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hoop.visible = not letter; tag.visible = not letter
	if not letter and (fresh or stage.model == null): _face(w)
	UIKit.clear(opts); _btns = []; _n = choices.size()
	for i in choices.size():
		var b := UIKit.btn(choices[i], func(): ui.auto_pick(i), "Choice"); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.icon = UIKit.tex("horseshoe"); b.add_theme_constant_override("icon_max_width", 22); opts.add_child(b); _btns.append(b)
	opts.visible = false; _place(); more.visible = false
	if fresh: Sound.play("page_turn", -8); box.modulate.a = 0; box.position.y = 40; var tw := create_tween().set_parallel(); tw.tween_property(box, "modulate:a", 1.0, .18); tw.tween_property(box, "position:y", 0.0, .32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not letter: stage.play("wave" if fresh and randf() < .5 else "idle", 1.4)
	var r: int = await ui.answer()
	Sound.play("ui_tap", -6); opts.visible = false; more.visible = false
	await get_tree().process_frame; await get_tree().process_frame
	_busy = false; _idle = 0; return r
func _face(w: String) -> void:
	name_l.text = main_name(w); var known := ResourceLoader.exists("res://art/models/%s.glb" % w)
	if known: stage.portrait(w)
	stage.visible = known
func main_name(w: String) -> String: return ui.main.story.NAMES.get(w, w.capitalize())
func _place() -> void:
	var s := size; var w := minf(940, s.x - 120); var hh := 168.0
	if letter: w = minf(820, s.x - 120); hh = 176
	paper.size = Vector2(w, hh); paper.position = Vector2((s.x - w) / 2 + (0 if letter else 44), s.y - hh - 26)
	var st: PatchBox = PatchBox.make("paper", 100, 100, Vector4(46 if letter else 142, 24, 40, 26), 6); paper.add_theme_stylebox_override("panel", st)
	hoop.position = paper.position + Vector2(-92, -38); tag.reset_size(); tag.position = paper.position + Vector2(132, -22)
	more.position = paper.position + paper.size - Vector2(54, 46)
	await get_tree().process_frame
	tag.reset_size(); opts.reset_size(); opts.size.x = maxf(opts.size.x, 260); opts.position = Vector2(paper.position.x + w - opts.size.x - 10, paper.position.y - opts.size.y - 8)
func hide_now() -> void: visible = false; _busy = false
func _advance() -> void:
	if Time.get_ticks_msec() - _open_ms < 120: return
	if text.visible_ratio < 1: _t = 9999; return
	if _n == 0 and _busy: ui.auto_pick(0)
func _process(dt: float) -> void:
	if not visible: return
	if not _busy:
		_idle += 1
		if _idle > 3: visible = false
		return
	_t += dt * 48.0; text.visible_characters = int(_t) if _t < _len else -1; if _t >= _len: text.visible_ratio = 1
	if text.visible_ratio >= 1:
		if _n > 0 and not opts.visible: opts.visible = true; _place(); for i in _btns.size(): UIKit.pop(_btns[i], i * .06)
		if _n > 0 and _btns[0].is_inside_tree() and get_viewport().gui_get_focus_owner() not in _btns and ui.stack.is_empty(): _btns[0].grab_focus()
		more.visible = _n == 0; more.position.y = paper.position.y + paper.size.y - 46 + sin(Time.get_ticks_msec() * .005) * 3
func _input(e: InputEvent) -> void:
	if not visible or not _busy or not ui.stack.is_empty(): return
	if e is InputEventKey and e.pressed and not e.echo:
		var k: int = e.physical_keycode; get_viewport().set_input_as_handled()
		if k in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			if opts.visible:
				if Time.get_ticks_msec() - _open_ms < 250: return
				for i in _btns.size(): if _btns[i].has_focus(): ui.auto_pick(i); return
			else: _advance()
		elif opts.visible and k in [KEY_UP, KEY_W, KEY_DOWN, KEY_S]:
			var c := maxi(0, _btns.find(get_viewport().gui_get_focus_owner())); _btns[posmod(c + (-1 if k in [KEY_UP, KEY_W] else 1), _n)].grab_focus(); Sound.play("ui_tap", -16)
		elif opts.visible and k >= KEY_1 and k < KEY_1 + _n: ui.auto_pick(k - KEY_1)
		elif opts.visible and k == KEY_ESCAPE: ui.auto_pick(_n - 1)
