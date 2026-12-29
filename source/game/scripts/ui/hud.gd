extends Control
# Экран во время игры: полоска дня, монеты, записка с заданием, подсказки у предметов, лошадь, советы.
var ui
var main
# день
var day_box := Control.new()
var sky := ColorRect.new()
var day_l: Label
var fair_b: Control
var fair_l: Label
var sleep_l: Control
var coin_l: Label
var coin_ic: TextureRect
var _coins := -1.0
# задания
var note: PanelContainer
var note_v := UIKit.v(3)
var peg: TextureRect
var _sig := ""
var folded := false
var track := 0
var marker := TextureRect.new()
var dist_l: Label
# подсказки
var pr := UIKit.v(3)
var _pr_sig := ""
var _pr_info := {}
var _pr_pos := Vector2.ZERO
var _pr_on := false
# лошадь
var hb: Control
var hb_ic: TextureRect
var hb_name: Label
var hb_xp: Control
var hb_en: Control
var hb_en_row: Control
var _hb_id := -1
var moodb := UIKit.v(2)
var mood_bar: Control
var mood_l: Label
var _mood := -1.0
var _mood_p := Vector3.ZERO
var toasts := UIKit.v(4)
var hint := UIKit.h(6)
var _hint := ""
var lesson: Control = load("res://scripts/ui/lesson.gd").new()
var book_b: Control
var _moved := 0.0
var _alpha := 1.0
func setup(u) -> void:
	ui = u; main = u.main; UIKit.full(self); mouse_filter = MOUSE_FILTER_IGNORE
	_day(); _note(); _horse(); _mood_ui()
	for c in [marker, pr, toasts, hint, lesson]: add_child(c)
	lesson.setup(u)
	marker.texture = UIKit.tex("marker"); marker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; marker.size = Vector2(66, 66); marker.pivot_offset = Vector2(33, 33); marker.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; marker.mouse_filter = MOUSE_FILTER_IGNORE
	dist_l = UIKit.halo(UIKit.lab("", 17, UIKit.CREAM, "bold", false, 1)); add_child(dist_l); move_child(dist_l, marker.get_index()); dist_l.size.x = 80
	pr.mouse_filter = MOUSE_FILTER_IGNORE; pr.visible = false; toasts.position = Vector2(24, 172)
	var bb := UIKit.btn("", func(): if main.can_move(): ui.open("book"), "Slot"); for s in ["normal", "hover", "pressed", "focus", "hover_pressed"]: bb.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	bb.focus_mode = FOCUS_NONE; bb.custom_minimum_size = Vector2(76, 76); bb.tooltip_text = "Блокнот"; book_b = bb; add_child(bb)
	bb.mouse_entered.connect(func(): bb.pivot_offset = bb.size / 2; create_tween().tween_property(bb, "scale", Vector2.ONE * 1.1, .15)); bb.mouse_exited.connect(func(): create_tween().tween_property(bb, "scale", Vector2.ONE, .15))
	var ic := UIKit.icon("book", 64); ic.position = Vector2(8, 0); bb.add_child(ic); var kc: Control = ui.keycap("Tab", 26); kc.position = Vector2(22, 54); bb.add_child(kc)
	Game.level_up.connect(_level); Game.quest_changed.connect(func(_id): _sig = "")
# --- день и монеты ---
func _day() -> void:
	add_child(day_box); day_box.position = Vector2(16, 12); day_box.mouse_filter = MOUSE_FILTER_IGNORE
	sky.position = Vector2(14, 13); sky.size = Vector2(196, 64); sky.mouse_filter = MOUSE_FILTER_IGNORE; day_box.add_child(sky); sky.material = sky_mat()
	var f := Panel.new(); f.add_theme_stylebox_override("panel", PatchBox.make("frame", 110, 70, Vector4.ZERO, 0)); f.size = Vector2(224, 92); f.mouse_filter = MOUSE_FILTER_IGNORE; day_box.add_child(f)
	var t := UIKit.box("LeatherTag"); day_l = UIKit.halo(UIKit.lab("День 1", 20, UIKit.CREAM, "head"), Color(.18, .09, .06, .8), 5); t.add_child(day_l); t.position = Vector2(8, 88); day_box.add_child(t)
	var ft := UIKit.box("LeatherTag"); var fh := UIKit.h(5); fh.add_child(UIKit.icon("flag", 22)); fair_l = UIKit.halo(UIKit.lab("", 17, UIKit.CREAM, "bold"), Color(.18, .09, .06, .8), 5); fh.add_child(fair_l); ft.add_child(fh); ft.position = Vector2(8, 128); day_box.add_child(ft); fair_b = ft; ft.visible = false
	var c := UIKit.box("Kraft"); c.add_theme_stylebox_override("panel", PatchBox.make("paper_s", 70, 70, Vector4(14, 5, 18, 7), 3)); var hbx := UIKit.h(5); coin_ic = UIKit.icon("coin", 28); hbx.add_child(coin_ic); coin_l = UIKit.lab("0", 22, UIKit.INK, "head"); hbx.add_child(coin_l); c.add_child(hbx); c.position = Vector2(118, 87); day_box.add_child(c)
	sleep_l = UIKit.h(4); var sl := UIKit.halo(UIKit.lab("Вечер. Можно ложиться спать", 18, UIKit.CREAM, "bold")); sleep_l.add_child(UIKit.icon("moon", 26)); sleep_l.add_child(sl); sleep_l.position = Vector2(236, 30); day_box.add_child(sleep_l); sleep_l.modulate.a = 0
static func sky_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new(); var s := Shader.new(); m.shader = s; m.set_shader_parameter("hills", UIKit.tex("day_hills")); m.set_shader_parameter("moon_tex", UIKit.tex("moon")); m.set_shader_parameter("noise", load("res://art/tex/brush.png"))
	s.code = """shader_type canvas_item;
uniform float t = 0.0; uniform float dawn = 1.0; uniform float moon = -1.0; uniform float aspect = 3.0; uniform sampler2D hills : filter_linear; uniform sampler2D moon_tex : filter_linear_mipmap; uniform sampler2D noise : repeat_enable;
vec3 g4(float x, vec3 a, vec3 b, vec3 c, vec3 d){ return x<.3?mix(a,b,x/.3):(x<.68?mix(b,c,(x-.3)/.38):mix(c,d,smoothstep(0.,1.,(x-.68)/.26))); }
void fragment(){
	vec2 u = UV; float n = texture(noise, u*vec2(aspect*.35,.5)).r-.5; float n2 = texture(noise, u*vec2(aspect*1.1,1.4)+.3).r-.5;
	vec3 top = mix(g4(1., vec3(.62,.72,.82), vec3(.45,.66,.80), vec3(.56,.50,.62), vec3(.13,.16,.29)), g4(t, vec3(.62,.72,.82), vec3(.45,.66,.80), vec3(.56,.50,.62), vec3(.13,.16,.29)), dawn);
	vec3 bot = mix(g4(1., vec3(.98,.80,.60), vec3(.90,.90,.80), vec3(.98,.62,.36), vec3(.30,.31,.46)), g4(t, vec3(.98,.80,.60), vec3(.90,.90,.80), vec3(.98,.62,.36), vec3(.30,.31,.46)), dawn);
	vec3 c = mix(top, bot, smoothstep(.0,.8,u.y+n*.35)); c *= 1.+n2*.12;
	float cl = smoothstep(.56,.72, texture(noise, vec2(u.x*aspect*.16+TIME*.002, u.y*.55+.2)).r)*(1.-u.y); c = mix(c, mix(vec3(1.,.95,.86), bot, .35), cl*.6*(1.-smoothstep(.75,.95,t)));
	float a = t/.80; vec2 p = vec2(.17+.68*a, .50-sin(clamp(a,0.,1.)*3.1416)*.24); if(a>1.) p.y = .50+(a-1.)*4.;
	// солнце и луна без квадратных картинок: ровный круг и мягкое сияние, которое само сходит на нет
	vec2 q = (u-p)*vec2(aspect,1.); float px = max(fwidth(u.y), .0005); float r0 = length(q); float day = 1.-smoothstep(.80,.95,t); if (moon >= 0.) p.y += (1.-dawn)*.75; q = (u-p)*vec2(aspect,1.); r0 = length(q);
	float edge = r0 + (texture(noise, u*vec2(aspect*.5,.8)+.6).r-.5)*.006; float low_sun = smoothstep(.45,.8,t);
	vec3 halo = mix(vec3(1.,.86,.55), vec3(1.,.62,.34), low_sun); c = mix(c, halo, (exp(-r0*r0*22.)*.50 + exp(-r0*5.5)*.22)*day);
	// нарисованные лучики: длинные и короткие вперемешку, чуть неровные, медленно поворачиваются
	float x = (atan(q.y,q.x)+TIME*.06)/6.28318*12.; float id = mod(floor(x+.5),12.); float fr = (x-floor(x+.5))*6.28318/12.*r0; float ln = (mod(id,2.)<.5?.088:.052)*(.86+.28*fract(sin(id*91.7)*4375.85)); float al = (r0-.134)/ln;
	float w = .0185*(1.-al*.6) + (texture(noise, q*4.+id*.3).r-.5)*.006; float rd = max(abs(fr+sin(al*3.+id)*.003)-w, max(-al,al-1.)*ln); float rin = smoothstep(px,-px,rd);
	c = mix(c, vec3(.72,.42,.20), .42*smoothstep(px*1.3+.003, .0, abs(rd))*day); c = mix(c, mix(vec3(1.,.86,.42), vec3(1.,.68,.34), low_sun), rin*day);
	vec3 disc = mix(vec3(1.,.90,.52), vec3(1.,.74,.38), clamp(low_sun*.8 + (q.y*2.2+q.x)*1.1 + n*.25, 0., 1.)); disc = mix(disc, vec3(1.,.97,.80), smoothstep(.09,.0,length(q+vec2(.035,.04)))*.6);
	c = mix(c, disc, smoothstep(.108+px, .108-px, edge)); c = mix(c, vec3(.72,.42,.20), .55*smoothstep(px*1.6+.004, .0, abs(edge-.108)));
	float night = smoothstep(.74,.92,t); vec2 mp = vec2(.72,1.1-.80*smoothstep(.72,.86,t)); if (moon >= 0.) { night = 1.-smoothstep(.72,1.,moon); mp = vec2(.14+.74*moon, .66-sin(clamp(moon*.94+.03,0.,1.)*3.1416)*.40); } vec2 mq = (u-mp)*vec2(aspect,1.)/.42+.5;
	vec2 st = floor(u*vec2(aspect,1.)*15.); float r = fract(sin(dot(st,vec2(12.9,78.2)))*43758.5); vec2 sf = fract(u*vec2(aspect,1.)*15.)-.5; c += vec3(1.,.95,.8)*step(.90,r)*smoothstep(.22,.04,length(sf))*night*(.6+.4*sin(TIME*2.+r*60.));
float lod = clamp(log2(px*168./.42), 0., 5.); vec4 ms = textureLod(moon_tex, clamp(mq, vec2(.01), vec2(.99)), lod); float mr = length(mq-.5);
	c = mix(c, vec3(.80,.86,1.), exp(-mr*mr*9.)*.22*night); c = mix(c, ms.rgb, ms.a*night*smoothstep(.50,.46,mr)); c += (fract(sin(dot(FRAGCOORD.xy,vec2(12.9898,78.233)))*43758.5453)-.5)/160.;
	vec4 h = texture(hills, vec2(u.x, u.y)); vec3 tint = mix(g4(1., vec3(.95,.86,.86), vec3(1.), vec3(1.05,.78,.66), vec3(.34,.36,.56)), g4(t, vec3(.95,.86,.86), vec3(1.), vec3(1.05,.78,.66), vec3(.34,.36,.56)), dawn); c = mix(c, h.rgb*tint, h.a);
	COLOR = vec4(c,1.);
}"""
	return m
# --- записка на прищепке ---
func _note() -> void:
	note = UIKit.box("Note"); note.add_theme_stylebox_override("panel", PatchBox.make("paper_s", 70, 70, Vector4(16, 20, 18, 14), 5)); note.custom_minimum_size.x = 306; note.add_child(note_v); add_child(note); note.mouse_filter = MOUSE_FILTER_PASS
	peg = UIKit.pic("peg", Vector2(30, 50)); add_child(peg)
	note.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == 1: folded = not folded; _sig = ""; Sound.play("page_turn", -10))
	note.mouse_default_cursor_shape = CURSOR_POINTING_HAND
func _tracker() -> void:
	var q: Array = main.story.tracker(); var sig := str(folded, track, q.map(func(x): return x.t + x.h))
	if track >= q.size(): track = 0
	if sig != _sig:
		var changed: bool = _sig != ""; _sig = sig; UIKit.clear(note_v)
		for i in q.size():
			if folded and i != track: continue
			var row := UIKit.h(7); row.mouse_filter = MOUSE_FILTER_PASS; var ic := UIKit.icon("star" if q[i].get("main", false) else "quest", 26 if i == track else 20); ic.size_flags_vertical = 0; row.add_child(ic)
			var v := UIKit.v(0); v.size_flags_horizontal = 3; v.mouse_filter = MOUSE_FILTER_IGNORE; row.add_child(v)
			var l := UIKit.lab(q[i].t, 20 if i == track else 18, UIKit.INK if i == track else UIKit.INK2, "head" if i == track else "bold", true); l.custom_minimum_size.x = 226; v.add_child(l)
			if i == track and not folded: var hl := UIKit.lab(q[i].h, 17, UIKit.INK2, "text", true); hl.custom_minimum_size.x = 226; hl.add_theme_constant_override("line_spacing", -2); v.add_child(hl)
			if i != track: row.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == 1: track = i; _sig = ""; row.accept_event(); Sound.play("ui_tap")); row.mouse_filter = MOUSE_FILTER_STOP; row.tooltip_text = "Показать путь"
			note_v.add_child(row)
			if i < q.size() - 1 and not folded: note_v.add_child(UIKit.stitch())
		note.reset_size(); if changed: note.pivot_offset = Vector2(153, 0); note.rotation = .06; create_tween().tween_property(note, "rotation", 0.0, .8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	note.position = Vector2(size.x - note.size.x - 18, 30); peg.position = Vector2(size.x - note.size.x * .5 - 33, -4)
	_marker(q[track].p if q.size() > 0 else null)
func _marker(p: Variant) -> void:
	marker.visible = false; dist_l.visible = false
	if p == null or _alpha < .5 or main.race.on: return
	var me: Vector2 = main.player.pos2(); var d: float = me.distance_to(p)
	if d < (9.0 if _pr_on and _pr_info.pos != Vector3.INF and main.tales.ride.is_empty() else 5.0): return
	var w := Vector3(p.x, main.world.height(p.x, p.y) + 2.6, p.y); var cam: Camera3D = main.cam; var bob := sin(Time.get_ticks_msec() * .004) * 5
	var s := cam.unproject_position(w); var r := Rect2(Vector2(60, 130), size - Vector2(120, 250)); var behind := cam.is_position_behind(w)
	marker.visible = true
	if not behind and r.has_point(s): marker.position = s - Vector2(33, 42 - bob); marker.rotation = PI; return
	var dir := Vector2(p.x - me.x, (p.y - me.y) * .8).normalized(); var c := size / 2; var hs := size / 2 - Vector2(70, 100)
	var k := minf(hs.x / maxf(.001, absf(dir.x)), hs.y / maxf(.001, absf(dir.y))); var q := c + dir * (k + bob * .6)
	if q.x > size.x - 340 and q.y < note.size.y + 60: q.y = note.size.y + 76
	if q.x < 260 and q.y < 180: q = Vector2(maxf(q.x, 70), 200)
	if q.x > size.x - 240 and q.y > size.y - 130: q.y = size.y - 150
	marker.position = q - Vector2(33, 33); marker.rotation = dir.angle() + PI / 2; dist_l.visible = true; dist_l.text = "%d м" % int(d); dist_l.position = q - Vector2(40, 0) - dir * 48 - Vector2(0, 12)
# --- подсказки у предмета ---
func prompts(info: Dictionary, acts: Array) -> void:
	_pr_info = info; var sig := str(info.title, info.get("hearts", -1), acts.map(func(a): return a[0] + a[1]))
	if sig != _pr_sig or not _pr_on:
		_pr_sig = sig; UIKit.clear(pr); var row_mode: bool = info.pos == Vector3.INF
		if info.title != "":
			var t := UIKit.box("LeatherTag"); t.size_flags_horizontal = SIZE_SHRINK_BEGIN; var r := UIKit.h(8); r.add_child(UIKit.halo(UIKit.lab(info.title, 19, UIKit.CREAM, "head"), Color(.18, .09, .06, .8), 5)); if info.has("hearts"): r.add_child(UIKit.hearts(int(info.hearts), 19))
			t.add_child(r); pr.add_child(t)
		for i in acts.size():
			var b := Button.new(); b.focus_mode = FOCUS_NONE; var sb := PatchBox.make("smudge", 100, 40, Vector4(6, 2, 22, 3), 2); b.size_flags_horizontal = SIZE_SHRINK_BEGIN; b.add_theme_stylebox_override("normal", sb); b.add_theme_stylebox_override("pressed", sb); var hv := PatchBox.make("smudge", 100, 40, Vector4(6, 2, 22, 3), 5, Color(1.9, 1.35, 1)); b.add_theme_stylebox_override("hover", hv)
			var hbx := UIKit.h(7); hbx.position = Vector2(8, 3); hbx.add_child(ui.keycap(keyname(acts[i][0]), 32)); hbx.add_child(UIKit.halo(UIKit.lab(acts[i][1], 20, UIKit.CREAM, "bold"), Color(.17, .09, .07, .7), 5)); if info.get("hold", false) and i == 0: hbx.add_child(UIKit.halo(UIKit.lab("держи", 16, Color("e8cf9c"), "it"), Color(.17, .09, .07, .6), 4))
			b.add_child(hbx); pr.add_child(b); b.custom_minimum_size = hbx.get_combined_minimum_size() + Vector2(34, 8); 
			if info.get("hold", false) and i == 0: b.button_down.connect(func(): Input.action_press("act1")); b.button_up.connect(func(): Input.action_release("act1")); b.tree_exiting.connect(func(): if b.button_pressed: Input.action_release("act1"))
			else: b.pressed.connect(func(): main.do_act(i))
		pr.reset_size(); pr.pivot_offset = Vector2(0, pr.size.y / 2)
		if not _pr_on: _pr_pos = Vector2.ZERO; pr.modulate.a = 0; pr.scale = Vector2(.9, .9); var tw := create_tween().set_parallel(); tw.tween_property(pr, "modulate:a", 1.0, .12); tw.tween_property(pr, "scale", Vector2.ONE, .22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pr_on = true; pr.visible = true
func no_prompts() -> void: _pr_on = false; pr.visible = false
static func keyname(a: String) -> String: return {"act1": "E", "act2": "F", "act3": "R", "act4": "C"}.get(a, a)
func _place_prompts() -> void:
	if not _pr_on: return
	var q: Vector2; var s := pr.size
	if _pr_info.pos == Vector3.INF: q = Vector2((size.x - s.x) / 2, size.y - s.y - 24)
	else:
		var p: Vector2 = main.cam.unproject_position(_pr_info.pos); q = p + Vector2(66 if _pr_info.has("hearts") else 38, -s.y * .45)
		var hp: Vector2 = main.cam.unproject_position(main.player.wpos() + Vector3(0, 2.3 if main.player.horse else 1.2, 0)); var hr := Rect2(hp - Vector2(36, 70), Vector2(72, 140)) # лицо героя не закрываем
		if Rect2(q, s).intersects(hr): q.x = hr.end.x + 12
		if q.x + s.x > size.x - 20: q.x = minf(p.x - s.x - 46, hr.position.x - s.x - 12)
	q.x = clampf(q.x, 18, size.x - s.x - 18); q.y = clampf(q.y, 18, size.y - s.y - 20)
	if q.y < note.size.y + 44 and q.x + s.x > size.x - note.size.x - 30: q.y = note.size.y + 46 if note.size.y + 46 + s.y < size.y - 20 else q.y; if q.y < note.size.y + 40: q.x = size.x - note.size.x - 34 - s.x
	if q.y < 134 and q.x < 260: q.y = 138
	if lesson.box and q.y < lesson.box.size.y + 24 and q.x < lesson.box.position.x + lesson.box.size.x: q.y = lesson.box.size.y + 26 # карточка обучения не накрывает подсказку
	if hb.visible and q.x < 300 and q.y + s.y > size.y - 130: q.x = 306
	_pr_pos = q if _pr_pos == Vector2.ZERO else _pr_pos.lerp(q, .35); pr.position = _pr_pos.round()
# --- лошадь ---
func _horse() -> void:
	hb = UIKit.box("Note"); add_child(hb); hb.mouse_filter = MOUSE_FILTER_IGNORE; hb.visible = false; hb.add_theme_stylebox_override("panel", PatchBox.make("paper_s", 70, 70, Vector4(84, 10, 20, 13), 4))
	var v := UIKit.v(3); hb.add_child(v); hb_name = UIKit.lab("", 20, UIKit.INK, "head"); v.add_child(hb_name)
	var r := UIKit.h(5); r.add_child(UIKit.icon("star", 20)); hb_xp = UIKit.bar(140, 20, 0, Color("e8b03c")); r.add_child(hb_xp); v.add_child(r)
	hb_en_row = UIKit.h(5); hb_en_row.add_child(UIKit.icon("horseshoe", 20)); hb_en = UIKit.bar(140, 20, 1, Color("7f9f4c")); hb_en_row.add_child(hb_en); v.add_child(hb_en_row)
	hb_ic = UIKit.icon("coat_bay", 84); hb_ic.top_level = false
	add_child(hb_ic); hb_ic.visible = false; hb_ic.size = Vector2(88, 88)
func _horse_upd() -> void:
	var h = main.player.horse; var on: bool = h != null and not main.race.on; hb.visible = on; hb_ic.visible = on
	if not on: return
	var d: Dictionary = h.data; hb_name.text = "%s, уровень %d" % [d.name, int(d.level)]; hb_ic.texture = UIKit.tex("coat_" + str(d.look.coat))
	UIKit.set_bar(hb_xp, float(d.xp) / Game.need_xp(int(d.level)), _hb_id != int(d.id)); _hb_id = int(d.id)
	var en: float = main.player.energy; var need: bool = d.look.saddle == "" or en < .98; hb_en_row.visible = need
	UIKit.set_bar(hb_en, en, false, Color("7f9f4c") if en > .35 else Color("d0703a"))
	hb.reset_size(); hb.position = Vector2(20, size.y - hb.size.y - 18); hb_ic.position = Vector2(12, size.y - 104)
# --- дикая лошадь ---
func _mood_ui() -> void:
	add_child(moodb); moodb.visible = false; mood_l = UIKit.halo(UIKit.lab("", 18, UIKit.CREAM, "bold", false, 1)); moodb.add_child(mood_l); var r := UIKit.h(4); r.add_child(UIKit.icon("ear", 26)); mood_bar = UIKit.bar(130, 22, 0, Color("7f9f4c")); r.add_child(mood_bar); moodb.add_child(r)
func mood(p: Vector3, v: float) -> void: _mood = v; _mood_p = p
func _mood_upd() -> void:
	moodb.visible = _mood >= 0
	if _mood < 0: return
	mood_l.text = "Спокойна" if _mood < .3 else ("Прислушивается" if _mood < .65 else "Замри!")
	UIKit.set_bar(mood_bar, _mood, false, Color("7f9f4c").lerp(Color("e0a63a"), clampf(_mood * 2, 0, 1)).lerp(Color("c8473a"), clampf(_mood * 2 - 1, 0, 1)))
	var q: Vector2 = main.cam.unproject_position(_mood_p) - Vector2(80, 60); moodb.position = q.clamp(Vector2(20, 140), size - Vector2(200, 90))
# --- всплывашки ---
func toast(t: String, icon: String) -> void:
	if icon == "horseshoe" and ": уровень " in t: return # об этом скажет лента
	for c in toasts.get_children():
		if c.get_meta("t", "") == t: return
	var p := UIKit.box("Kraft"); p.set_meta("t", t); p.size_flags_horizontal = SIZE_SHRINK_BEGIN; p.add_theme_stylebox_override("panel", PatchBox.make("paper_s", 70, 70, Vector4(12, 5, 18, 7), 3)); p.mouse_filter = MOUSE_FILTER_IGNORE
	var r := UIKit.h(8); p.add_child(r); if icon != "": r.add_child(UIKit.icon(icon, 34))
	var l := UIKit.lab(t, 19, UIKit.INK, "bold"); r.add_child(l); if t.length() > 28: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 250
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; toasts.add_child(p)
	while toasts.get_child_count() > 4: var o := toasts.get_child(0); toasts.remove_child(o); o.queue_free()
	p.modulate.a = 0; p.pivot_offset = Vector2(0, 20); p.scale = Vector2(.7, .7); var tw := p.create_tween(); tw.tween_property(p, "scale", Vector2.ONE, .3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.parallel().tween_property(p, "modulate:a", 1.0, .15)
	tw.tween_interval(2.4 + t.length() * .05); tw.tween_property(p, "modulate:a", 0.0, .35); tw.tween_callback(p.queue_free)
func _level(id, lv) -> void: # лошадь выросла: лента по центру
	var d: Dictionary = Game.horse(int(id)); if d.is_empty() or main.in_title: return
	var c := Control.new(); add_child(c); c.mouse_filter = MOUSE_FILTER_IGNORE; c.size = Vector2(560, 150); c.position = Vector2((size.x - 560) / 2, 92); c.pivot_offset = Vector2(280, 60)
	var ribbon := NinePatchRect.new(); ribbon.texture = UIKit.tex("ribbon"); ribbon.patch_margin_left = 150; ribbon.patch_margin_right = 150; ribbon.scale = Vector2(.72, .72); ribbon.size = Vector2(560 / .72, 120); ribbon.position = Vector2(0, 30); c.add_child(ribbon)
	var ic := UIKit.icon("coat_" + str(d.look.coat), 96); ic.position = Vector2(52, 6); ic.size = Vector2(96, 96); c.add_child(ic)
	var l := UIKit.halo(UIKit.lab("%s: уровень %d" % [d.name, int(lv)], 30, UIKit.CREAM, "title", false, 1), Color(.28, .07, .06, .9), 8); l.position = Vector2(120, 42); l.size = Vector2(350, 40); c.add_child(l)
	var un := unlocks(int(lv)); if un != "": var p := UIKit.box("Note"); p.add_theme_stylebox_override("panel", PatchBox.make("paper_s", 70, 70, Vector4(20, 7, 20, 10), 3)); p.add_child(UIKit.lab(un, 19, UIKit.INK, "bold", false, 1)); c.add_child(p); p.reset_size(); p.position = Vector2(280 - p.size.x / 2, 112)
	for k in 7: var s := UIKit.icon("star", 26); s.size = Vector2(26, 26); s.position = Vector2(270, 50); s.pivot_offset = Vector2(13, 13); c.add_child(s); c.move_child(s, 0); var a := -PI + PI * k / 6.0; var ts := s.create_tween().set_parallel(); ts.tween_property(s, "position", Vector2(268 + cos(a) * 250, 40 + sin(a) * 74), .7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); ts.tween_property(s, "rotation", a * 2, .9); ts.chain().tween_property(s, "modulate:a", 0.0, 1.2)
	c.scale = Vector2(.5, .5); c.modulate.a = 0; var tw := c.create_tween(); tw.tween_property(c, "scale", Vector2.ONE, .45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.parallel().tween_property(c, "modulate:a", 1.0, .2); tw.tween_interval(3.2); tw.tween_property(c, "modulate:a", 0.0, .5); tw.tween_callback(c.queue_free)
static func unlocks(lv: int) -> String:
	var a := []
	if Game.SHOES.level == lv: a.append("подковы")
	for k in Game.TACK: if int(Game.TACK[k].level) == lv and lv > 1 and a.size() < 3: a.append(Game.TACK[k].name.to_lower())
	for c in Game.CUPS: if int(c.level) == lv: a.append(c.name.to_lower())
	return "" if a.is_empty() else "Теперь можно: " + ", ".join(a.slice(0, 3))
# --- советы, пока не освоишь ---
func _hints(dt: float) -> void:
	var f := func(k): return Game.flag("h_" + k)
	var pl = main.player; var want := ""
	if pl.input_dir() != Vector2.ZERO and main.can_move(): _moved += dt; if _moved > 1.6 and not f.call("move"): Game.set_flag("h_move")
	if Input.is_action_pressed("run") and _moved > 0 and pl.horse == null and not f.call("run"): Game.set_flag("h_run")
	if pl.horse and pl.horse.speed > 7.5 and not f.call("gallop"): Game.set_flag("h_gallop")
	if pl.horse and pl.horse.air > 0 and not f.call("jump"): Game.set_flag("h_jump")
	if Input.is_action_just_pressed("whistle"): if not f.call("whistle") and f.call("move"): Game.set_flag("h_whistle")
	if lesson._step > 0: want = ""
	elif not f.call("move"): want = "move"
	elif pl.horse and not f.call("gallop"): want = "gallop"
	elif pl.horse and not f.call("jump"): want = "jump"
	elif pl.horse == null and not f.call("run") and _moved > 3: want = "run"
	elif pl.horse == null and not f.call("whistle") and main.active() and main.active().pos2().distance_to(pl.pos2()) > 16: want = "whistle"
	elif not f.call("book") and Game.flag("m_ride"): want = "book"
	if want == _hint: return
	_hint = want; UIKit.clear(hint)
	var d: Dictionary = {"move": [["W", "A", "S", "D"], "или стрелки: идти"], "gallop": [["Shift"], "галоп"], "jump": [["Пробел"], "прыжок"], "run": [["Shift"], "бежать"], "whistle": [["Q"], "свистнуть лошади"], "book": [["Tab"], "блокнот: дела и карта"]}
	if want != "":
		for k in d[want][0]: hint.add_child(ui.keycap(k, 34))
		hint.add_child(UIKit.halo(UIKit.lab(d[want][1], 21, UIKit.CREAM, "bold"))); UIKit.pop(hint)
# --- кадр ---
func _process(dt: float) -> void:
	var on: bool = not main.in_title and (not main.talking or main.holding) and not ui.dlg.visible and ui.stack.is_empty() and not main.paused
	_alpha = move_toward(_alpha, 1.0 if on else 0.0, dt * 6); modulate.a = _alpha; visible = _alpha > .01
	if not visible or main.in_title: return
	var race: bool = main.race.on
	var idle: bool = not race and not main.holding
	note.visible = idle; peg.visible = idle; day_box.visible = idle; book_b.visible = idle; hint.visible = idle
	sky.material.set_shader_parameter("t", Game.sun); day_l.text = "День %d" % int(Game.s.day); fair_b.visible = Game.flag("met_maya") and not main.race.on; fair_l.text = "Скачки %s" % Game.fair_when()
	sleep_l.modulate.a = move_toward(sleep_l.modulate.a, 1.0 if Game.is_evening() else 0.0, dt * 2)
	if _coins < 0: _coins = Game.s.coins
	if int(_coins) != int(Game.s.coins):
		coin_ic.pivot_offset = Vector2(14, 14); coin_ic.rotation = sin(Time.get_ticks_msec() * .03) * .3; _coins = move_toward(_coins, float(Game.s.coins), maxf(1, absf(Game.s.coins - _coins) * .15))
	else: coin_ic.rotation = 0
	coin_l.text = str(int(_coins))
	_tracker(); _place_prompts(); _horse_upd(); _mood_upd(); _hints(dt)
	toasts.position.y = (182 if fair_b.visible else 142) if not race else 150
	book_b.position = size - Vector2(92, 98); hint.reset_size(); hint.position = Vector2(size.x - hint.size.x - 116, size.y - 62)
