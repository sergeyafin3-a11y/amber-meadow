extends UIScreen
# Знакомство: создаём себя, потом лошадь. Всё происходит прямо у сарая, камера своя.
const NAMES := {"girl": ["Алиса", "Варя", "Мила", "Тая", "Соня", "Ника", "Аня", "Лиза", "Марта", "Зоя", "Ася", "Рита"], "boy": ["Саша", "Мирон", "Тимур", "Егор", "Лука", "Ваня", "Марк", "Платон", "Гоша", "Федя", "Рома", "Яша"]}
const HORSES := ["Рябинка", "Ириска", "Буран", "Каштан", "Звёздочка", "Мята", "Огонёк", "Лакрица", "Вьюга", "Василёк", "Корица", "Янтарь", "Ночка", "Изюм", "Сойка"]
const ENDS := {"face": ["уже", "круглее"], "jaw": ["острее", "шире"], "cheeks": ["меньше", "пухлее"], "nose": ["меньше", "больше"], "nose_up": ["прямой", "курносый"], "eyes": ["меньше", "больше"], "eyes_tilt": ["вниз", "вверх"], "mouth": ["тоньше", "полнее"], "brows": ["тоньше", "гуще"]}
const FN := {"face": "Лицо", "jaw": "Подбородок", "cheeks": "Щёки", "nose": "Нос", "nose_up": "Кончик носа", "eyes": "Глаза", "eyes_tilt": "Разрез глаз", "mouth": "Губы", "brows": "Брови"}
const AT := Vector2(7.2, -7.6)
var me := {}
var look := {}
var hname := "Рябинка"
var step := 0
var tab := 0
var set3 := Node3D.new()
var cam := Camera3D.new()
var hero: Node3D
var hap: AnimationPlayer
var horse: Node3D
var oap: AnimationPlayer
var yaw := .35
var hyaw := -.95
var vel := 0.0
var drag := false
var f: Control
var body: Control
var name_e: LineEdit
var tb := []
var _c := Vector3.ZERO
var _p := Vector3.ZERO
var _off := 0.0
var _wave := 0.0
var _soft := false
var _idle := 0.0
var _hid := []
var races := false # начать сразу перед скачками
var edit := 0        # номер своей лошади, если меняем внешность уже живущей на ранчо
const HT := ["Масть", "Отметины", "Грива", "Фигура", "Глаза"]
func build(a: Variant) -> void:
	races = a is bool and a; if a is Dictionary: edit = int(a.horse)
	can_close = true; mouse_filter = MOUSE_FILTER_STOP; me = Game.s.me.duplicate(true); me.merge({"face": {}, "sex": "girl", "hair": "long", "body": "overalls", "hat": "hat_none"}, true); me.name = NAMES.girl.pick_random(); _rand_face(.25)
	look = Game.make_horse("x", "bay", 0, {"hair": "2a262b", "sock_amount": .35, "blaze_amount": .7}).look; look.shape = {}
	if edit > 0: var d := Game.horse(edit); look = d.look.duplicate(true); look.shape = look.get("shape", {}).duplicate(); hname = d.name; step = 1
	main.add_child(set3); var y: float = main.world.height(AT.x, AT.y); set3.position = Vector3(AT.x, y, AT.y); set3.add_child(cam); cam.fov = 30; cam.far = 420
	var fill := OmniLight3D.new(); fill.light_color = Color("ffe3bd"); fill.light_energy = .34; fill.light_cull_mask = 512; fill.omni_range = 7.0; fill.omni_attenuation = .8; fill.position = Vector3(-1.1, 2.2, 3.0); set3.add_child(fill)
	for id in main.horses: main.horses[id].visible = false; _hid.append(main.horses[id])
	horse = load("res://art/models/horse.glb").instantiate(); Look.dress(horse); Look.horse(horse, look); set3.add_child(horse); _lit(horse); horse.position = Vector3(1.9, 0, -.9); oap = Look.anim(horse); oap.play("idle"); horse.visible = false
	if edit > 0: horse.visible = true; main.player.visible = false; _off = 1.78
	else: _hero(false)
	_aim(); _p = Vector3(-2, 2.6, 11); _c = Vector3(0, 1.2, 0); cam.current = true
	_panel()
func _exit_tree() -> void: cam.current = false; main.cam.current = true; set3.queue_free(); _show_horses()
func _show_horses() -> void:
	main.player.visible = true
	for h in _hid: if is_instance_valid(h): h.visible = true
# --- сцена ---
func _hero(wave := true) -> void:
	var old := hero; hero = Hero.build(me); set3.add_child(hero); _lit(hero); hap = Look.anim(hero); if old: old.queue_free()
	hap.play("idle"); if wave and _wave <= 0: hap.play("wave", .15); _wave = 1.6
func _lit(n: Node) -> void: # свет от вывески падает только на героев
	for m in n.find_children("*", "VisualInstance3D", true, false): m.layers = 1 | 512
func _face() -> void: # живые ползунки, если художник их сделал
	var s: GDScript = load("res://scripts/hero.gd")
	if s.get_script_method_list().any(func(m): return m.name == "apply_face"): s.call("apply_face", hero, me)
func _aim() -> Array: # откуда смотрит камера: [точка, расстояние, наклон, сдвиг]
	if step == 1: return [[Vector3(1.35, 1.0, -.6), 8.3, 7.0, 1.78], [Vector3(1.35, 1.0, -.6), 8.3, 7.0, 1.78], [Vector3(1.35, 1.0, -.6), 5.9, 7.0, 1.36], [Vector3(1.45, 1.08, -.6), 7.2, 6.0, 1.56], [_muzzle(), 3.4, 3.0, .74]][_ht()]
	return [[Vector3(0, .9, 0), 5.0, 5.0, .98], [Vector3(0, 1.46, 0), 1.95, 2.0, .37], [Vector3(0, 1.42, 0), 2.3, 2.0, .44], [Vector3(0, 1.47, 0), 1.7, 2.0, .32], [Vector3(0, 1.38, 0), 2.6, 3.0, .5]][tab]
func _ht() -> int: return tab + (3 if edit > 0 else 0)
func _muzzle() -> Vector3: return horse.position + Vector3(0, 1.62, 0) + Vector3(sin(horse.rotation.y), 0, cos(horse.rotation.y)) * 1.2
func _process(dt: float) -> void:
	if not is_instance_valid(set3) or (hero == null and edit == 0): return
	if _soft: _soft = false; _hlook()
	main.world.update(dt, set3.position)
	var a := _aim(); var k := 1 - exp(-3.6 * dt); _c = _c.lerp(a[0], k); var p := deg_to_rad(a[2]); _p = _p.lerp(a[0] + Vector3(0, sin(p), cos(p)) * a[1], k); var wide := clampf(size.x / size.y / 1.777, .75, 1.3)
	_off = lerpf(_off, a[3] * wide, k); cam.h_offset = _off; cam.look_at_from_position(set3.position + _p, set3.position + _c)
	if not drag: vel = lerpf(vel, 0, 1 - exp(-4 * dt)); if step == 0: yaw += vel * dt
	if not drag and step == 1: hyaw += vel * dt
	if hero: hero.rotation.y = yaw if step == 0 else lerp_angle(hero.rotation.y, .9, k)
	if hero: hero.position = hero.position.lerp(Vector3.ZERO if step == 0 else Vector3(.15, 0, .55), k)
	horse.rotation.y = hyaw
	if hero and _wave > 0: _wave -= dt; if _wave <= 0: hap.play("idle", .3)
	_idle -= dt; if _idle <= 0 and step == 1: _idle = randf_range(5, 9); oap.play(["idle2", "nuzzle", "idle"].pick_random(), .3); oap.queue("idle")
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == 1: drag = e.pressed
	elif e is InputEventMouseMotion and drag:
		if step == 0: yaw += e.relative.x * .010
		else: hyaw += e.relative.x * .010
		vel = clampf(e.velocity.x * .004, -6, 6)
# --- листок ---
func _panel() -> void:
	if f: f.queue_free()
	f = Control.new(); add_child(f); f.anchor_left = 1; f.anchor_right = 1; f.anchor_top = .5; f.anchor_bottom = .5; f.offset_left = -626; f.offset_right = -26; f.offset_top = -340; f.offset_bottom = 340; f.mouse_filter = MOUSE_FILTER_IGNORE
	panel(f, "Paper", 0, 34, 600, 560); put(f, banner("Кто ты?" if step == 0 else "Твоя лошадь", 360), 120, 0)
	put(f, UIKit.lab("Имя" if step == 0 else "Кличка", 22, UIKit.INK, "head"), 40, 100); name_e = LineEdit.new(); name_e.max_length = 14; name_e.text = me.name if step == 0 else hname; put(f, name_e, 134, 92, 330, 48); name_e.text_changed.connect(_named)
	_dice(480, 90, _rand_name, "Другое имя")
	var names := ["Кто", "Лицо", "Кожа", "Глаза", "Волосы"] if step == 0 else HT.slice(3 if edit > 0 else 0); tab = 0
	tb = tabs(f, names, 34, 152, 102.0 if edit == 0 else 200.0, _tab); tb[0].set_pressed_no_signal(true); first = tb[0]; body = Control.new(); put(f, body, 34, 208, 532, 356)
	var foot_y := 610; var rb := UIKit.btn("Случайно", _random, "Button", "dice", 21); put(f, rb, 190 if step else 60, foot_y, 180, 58)
	if step == 1: put(f, UIKit.btn("Назад" if edit == 0 else "Не менять", back, "Button", "", 21), 20, foot_y, 150, 58)
	put(f, UIKit.btn("Дальше" if step == 0 else ("Готово" if edit > 0 else "На ранчо!"), _next, "RedButton", "", 24), 392, foot_y, 196, 58)
	_tab(0); f.modulate.a = 0; var x := f.offset_left; f.offset_left += 60; f.offset_right += 60; var t := create_tween().set_parallel(); t.tween_property(f, "modulate:a", 1.0, .35); t.tween_property(f, "offset_left", x, .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_property(f, "offset_right", -26.0, .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	refocus()
func _named(t: String) -> void:
	if step == 0: me.name = t
	else: hname = t
func _dice(x: float, y: float, cb: Callable, tip: String) -> void: var b := UIKit.btn("", cb, "Slot"); put(f, b, x, y, 52, 52); var i := UIKit.icon("dice", 40); i.position = Vector2(6, 6); i.size = Vector2(40, 40); b.add_child(i); b.tooltip_text = tip
func tab_key(b: bool) -> bool: tb[posmod(tab + (-1 if b else 1), tb.size())].button_pressed = true; tb[tab].grab_focus(); return true
func _tab(i: int) -> void:
	tab = i; UIKit.clear(body)
	match [step, i if step == 0 else _ht()]:
		[0, 0]:
			for k in 2: var s: String = ["girl", "boy"][k]; var c := cell({"icon": "hero_" + s, "name": ["Девочка", "Мальчик"][k], "on": me.sex == s}, func(): _sex(s), 200, 220); put(body, c, 54 + k * 224, 14)
			put(body, UIKit.lab("Одежда пока простая: комбинезон и сапожки. Наряды заработаешь.", 19, UIKit.INK2, "it", true, 1), 40, 262, 452, 56)
		[0, 1]: for k in Game.FACE.size(): _slider(k * 39, FN[Game.FACE[k][0]], ENDS[Game.FACE[k][0]], float(me.face.get(Game.FACE[k][0], 0)), -1, func(v): me.face[Game.FACE[k][0]] = v; _face())
		[0, 2]:
			put(body, UIKit.lab("Цвет кожи", 21, UIKit.INK, "head"), 6, 8); _dabs(Game.SKINS, 44, 78, func(k): return int(me.skin) == k, func(k): me.skin = k; _hero(false); _tab(2))
			put(body, UIKit.stitch(), 0, 150, 520, 12); var b := cell({"icon": "check" if me.freckles else "none", "name": "Веснушки", "on": me.freckles}, func(): me.freckles = not me.freckles; _hero(false); _tab(2), 150, 130); put(body, b, 6, 184); put(body, UIKit.lab("Веснушки есть, солнце постаралось." if me.freckles else "Без веснушек. Их можно добавить в любой момент.", 20, UIKit.INK2, "it", true), 180, 212, 320, 70)
		[0, 3]:
			for k in Game.EYES.size(): var c := cell({"icon": "dab", "tint": Color(Game.EYES[k][1]).lightened(.08), "name": Game.EYES[k][0], "on": int(me.eyes) == k}, func(): me.eyes = k; _hero(false); _tab(3), 156, 140); put(body, c, 14 + (k % 3) * 172, 14 + (k / 3) * 156)
		[0, 4]:
			var hs: Array = Game.HERO_HAIRS[me.sex]
			for k in hs.size(): var c := cell({"icon": "h_" + hs[k][0], "name": hs[k][1], "on": me.hair == hs[k][0]}, func(): me.hair = hs[k][0]; _hero(); _tab(4), 112, 122); put(body, c, 26 + (k % 4) * 124, 0 + (k / 4) * 132)
			_dabs(Game.HERO_HAIR_COLORS, 284, 54, func(k): return int(me.hair_color) == k, func(k): me.hair_color = k; _hero(false); _tab(4))
		[1, 0]:
			for k in Game.COATS.size(): var c := cell({"icon": "coat_" + Game.COATS[k].id, "name": Game.COATS[k].name, "on": look.coat == Game.COATS[k].id}, func(): look.merge(Game.COATS[k].v, true); look.coat = Game.COATS[k].id; _hlook(); _tab(0), 85, 132); put(body, c, 1 + (k % 6) * 89, 8 + (k / 6) * 148); c.find_children("*", "Label", true, false)[0].add_theme_font_size_override("font_size", 13)
			put(body, UIKit.lab(["Масть лошади можно будет сменить у Архипа."][0], 18, UIKit.INK2, "it", false, 1), 0, 316, 532, 26)
		[1, 1]:
			_slider(18, "Носочки", ["нет", "высокие"], look.sock_amount, 0, func(v): look.sock_amount = v; _hlook()); _slider(76, "Проточина", ["нет", "широкая"], look.blaze_amount, 0, func(v): look.blaze_amount = v; _hlook())
			_slider(134, "Яблоки", ["нет", "яркие"], look.dapple_amount, 0, func(v): look.dapple_amount = v; _hlook()); _slider(192, "Пятна", ["нет", "много"], look.patch_amount, 0, func(v): look.patch_amount = v; _hlook())
			var b := UIKit.btn("Другой узор пятен", func(): look.patch_seed = float(randi() % 40); look.patch_amount = maxf(look.patch_amount, .4); _hlook(); _tab(1), "Button", "dice", 20); put(body, b, 136, 268, 260, 56)
		[1, 2]:
			var ms := Game.TACK.keys().filter(func(k): return Game.TACK[k].kind == "mane")
			for k in ms.size(): var c := cell({"icon": ms[k], "name": Game.TACK[ms[k]].name.replace(" грива", "").replace("Грива в косичках", "Косички").replace("Грива шариками", "Шарики"), "on": look.mane == Game.TACK[ms[k]].v}, func(): look.mane = Game.TACK[ms[k]].v; _hlook(); _tab(2), 100, 140); put(body, c, 2 + k * 107, 6)
			put(body, UIKit.lab("Цвет гривы и хвоста", 21, UIKit.INK, "head"), 12, 164); _dabs(Game.HAIRS.map(func(x): return x[1]), 200, 60, func(k): return look.hair == Game.HAIRS[k][1], func(k): look.hair = Game.HAIRS[k][1]; _hlook(); _tab(2))
		[1, 3]:
			var q := Shape.KEYS.filter(func(k): return k[0] != "eyes")
			for k in q.size(): _slider(k * 42, q[k][1], q[k][2], float(look.shape.get(q[k][0], 0)), -1, func(v): look.shape[q[k][0]] = v; _soft = true)
			put(body, UIKit.lab("Седло и уздечка подгоняются сами.", 18, UIKit.INK2, "it", false, 1), 0, 316, 532, 26)
		[1, 4]:
			_slider(14, "Размер", ["меньше", "больше"], float(look.shape.get("eyes", 0)), -1, func(v): look.shape.eyes = v; _soft = true)
			put(body, UIKit.lab("Цвет глаз", 21, UIKit.INK, "head"), 12, 84); _dabs(Shape.EYES.map(func(x): return x[1]), 124, 66, func(k): return look.get("eye", "") == Shape.EYES[k][0], func(k): look.eye = Shape.EYES[k][0]; _hlook(); _tab(tab))
	if tb.size() > i: _refocus_sel.call_deferred()
func _refocus_sel() -> void: # после перерисовки вернуть фокус на выбранную ячейку
	var o := get_viewport().gui_get_focus_owner()
	if o == null or not o.is_inside_tree(): var c := body.find_children("*", "Button", true, false).filter(func(b): return b.get_meta("on", false)); if c.size() > 0: c[0].grab_focus()
func _dabs(cols: Array, y: float, px: float, is_on: Callable, cb: Callable) -> void: # мазки краски
	var w := minf(px + 8, 526.0 / cols.size()); var x0 := (532 - w * cols.size()) / 2
	for k in cols.size():
		var b := UIKit.btn("", func(): cb.call(k), "Slot"); for s in ["normal", "hover", "pressed", "hover_pressed"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		put(body, b, x0 + k * w, y, w - 4, w - 4); var i := UIKit.icon("dab", w - 8); i.modulate = Color(cols[k]).lightened(.06); i.size = Vector2(w - 8, w - 8); i.position = Vector2(2, 2); b.add_child(i); b.set_meta("on", is_on.call(k))
		if is_on.call(k): var r := UIKit.icon("check", w * .5); r.size = Vector2(w * .5, w * .5); r.position = Vector2(w * .46, w * .42); b.add_child(r)
func _slider(y: float, n: String, ends: Array, v: float, lo: float, cb: Callable) -> void:
	put(body, UIKit.lab(n, 19, UIKit.INK, "head"), 0, y + 2, 132, 28); var a := UIKit.lab(ends[0], 16, UIKit.INK2, "it", false, 2); put(body, a, 118, y + 5, 76, 24); put(body, UIKit.lab(ends[1], 16, UIKit.INK2, "it"), 454, y + 5, 80, 24)
	var s := HSlider.new(); s.min_value = lo; s.max_value = 1; s.step = .05; s.value = v; put(body, s, 210, y + 2, 230, 30); s.value_changed.connect(func(x): cb.call(x))
# --- выбор ---
func _sex(s: String) -> void:
	if me.sex == s: return
	var auto_name: bool = me.name in NAMES[me.sex] or me.name.strip_edges() == ""; me.sex = s; me.hair = Game.HERO_HAIRS[s][0][0]
	if auto_name: me.name = NAMES[s].pick_random(); name_e.text = me.name
	_hero(); _tab(0)
func _rand_name() -> void:
	if step == 0: me.name = NAMES[me.sex].filter(func(n): return n != me.name).pick_random(); name_e.text = me.name
	else: hname = HORSES.filter(func(n): return n != hname).pick_random(); name_e.text = hname
func _rand_face(k: float) -> void: for q in Game.FACE: me.face[q[0]] = snappedf(randf_range(-k, k), .05)
func _random() -> void:
	if step == 0:
		_rand_face(.7); me.skin = randi() % Game.SKINS.size(); me.eyes = randi() % Game.EYES.size(); me.hair = Game.HERO_HAIRS[me.sex].pick_random()[0]; me.hair_color = randi() % Game.HERO_HAIR_COLORS.size(); me.freckles = randf() < .5; _hero()
	elif edit > 0: look.shape = Shape.random(.85); look.eye = Shape.random_eye(); _hlook()
	else:
		look.shape = Shape.random(.85); look.eye = Shape.random_eye()
		var c: Dictionary = Game.COATS.pick_random(); look.merge(c.v, true); look.coat = c.id; look.hair = Game.HAIRS.pick_random()[1]; look.mane = Look.MANES.pick_random(); look.sock_amount = [0.0, .3, .6, .9].pick_random(); look.blaze_amount = [0.0, 0.0, .5, .9].pick_random(); look.patch_seed = float(randi() % 40); _hlook()
	_tab(tab)
func _hlook() -> void: Look.horse(horse, look)
func _next() -> void:
	if step == 0:
		if me.name.strip_edges() == "": me.name = "Алиса" if me.sex == "girl" else "Саша"
		step = 1; tab = 0; horse.visible = true; Sound.play("neigh_soft", -8); oap.play("nuzzle"); oap.queue("idle"); _panel(); return
	_done()
func _done() -> void:
	if edit > 0: Game.set_look(edit, {"shape": look.shape, "eye": look.get("eye", "")}); Game.rename(edit, hname); Game.save(); Sound.play("neigh_soft", -6); back(); return
	can_close = false; ui._lock = 3; Sound.play("neigh_soft", -4); hap.play("wave", .2); oap.play("nuzzle", .2); f.visible = false
	await get_tree().create_timer(.7).timeout; await ui.fade(1, .8); finish()
func finish() -> void:
	me.name = me.name.strip_edges(); if me.name == "": me.name = "Алиса" if me.sex == "girl" else "Саша"
	if hname.strip_edges() == "": hname = "Рябинка"
	var m := me.duplicate(true); var l := look.duplicate(true); var hn := hname; Game.new_game(); Game.s.me = m
	if races:
		RaceStart.apply()
		for k in ["saddle", "shoes", "bridle"]: l[k] = Game.horse(1).look[k]
	Game.set_look(1, l); Game.rename(1, hn); Game.hero_changed.emit(); _show_horses()
	cam.current = false; main.cam.current = true; set3.visible = false; close(); main.start(true); ui.fade(0, 1.4)
func back() -> void:
	if edit > 0: _show_horses(); cam.current = false; main.cam.current = true; set3.visible = false; close(); return
	if step == 1: step = 0; horse.visible = false; _panel(); return
	cam.current = false; main.cam.current = true; set3.visible = false; close(); ui.open("title")
func auto(_i: int) -> void: # для проверок: дальше и дальше
	if step == 0: _next()
	else: _done()
