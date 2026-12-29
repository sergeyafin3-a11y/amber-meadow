extends UIScreen
# Блокнот: разворот с закладками.
const TABS := [["quests", "Задания", "quest"], ["horses", "Табун", "horseshoe"], ["bag", "Сумка", "bag"], ["map", "Карта", "chart"], ["debt", "Ранчо и кубки", "cup"], ["folk", "Соседи", "folk"]]
var f: Control
var pg: Control
var tb := []
var cur := 0
var hid := 0
var _under := 1 # куда в списке карты класть домик: над листом, под метками
var west := false # какой лист карты открыт
var _keys := false # последнее движение сделано клавишами
func build(a: Variant) -> void:
	hid = int(Game.s.active); west = main.player.pos2().x < -150; f = frame(1180, 650); tb = tabs(f, TABS.map(func(t): return t[1]), 40, 0, 178, _show, TABS.map(func(t): return t[2]))
	panel(f, "Cover", 0, 34, 1180, 610); var l := Panel.new(); l.add_theme_stylebox_override("panel", PatchBox.make("page_l", 110, 120, Vector4.ZERO, 3)); put(f, l, 28, 56, 562, 562); var r := Panel.new(); r.add_theme_stylebox_override("panel", PatchBox.make("page_r", 110, 120, Vector4.ZERO, 3)); put(f, r, 590, 56, 562, 562)
	pg = Control.new(); put(f, pg, 0, 0, 1180, 640); pg.mouse_filter = MOUSE_FILTER_IGNORE; closer(f, 1126, -8); put(f, foot([["Tab", "листать"], ["Esc", "закрыть"]]), 40, 648)
	var i := 0; for k in TABS.size(): if TABS[k][0] == str(a): i = k
	first = tb[i]; tb[i].button_pressed = true
func tab_key(b: bool) -> bool: tb[posmod(cur + (-1 if b else 1), TABS.size())].button_pressed = true; tb[cur].grab_focus(); return true
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed: _keys = true
	elif e is InputEventMouse: _keys = false
	super(e)
func extra_key(k: int) -> bool: # M: карта; ещё раз M: закрыть
	if k != KEY_M: return false
	if TABS[cur][0] == "map": back()
	else: tb[3].button_pressed = true; tb[3].grab_focus()
	return true
func _show(i: int) -> void:
	cur = i; Game.s.flags["h_book"] = true; if TABS[i][0] == "map": Game.s.flags["h_map"] = true
	UIKit.clear(pg); call("_" + TABS[i][0]); pg.modulate.a = 0; create_tween().tween_property(pg, "modulate:a", 1.0, .18)
func _head(t: String, x: float, y := 82.0) -> void: put(pg, UIKit.lab(t, 28, UIKit.RED, "head"), x, y); put(pg, UIKit.stitch(), x, y + 38, 480, 12)
# --- задания ---
var _done := false # справа: истории соседей или уже сделанное
func _dots(p: Control, x: float, y: float, n: int, k: int, gap := 30.0, sz := 24.0) -> void: # сколько глав прошли
	for i in n: var ic := UIKit.icon("star", int(sz)); put(p, ic, x + i * gap, y, sz, sz); if i >= k: ic.modulate = Color(.62, .5, .4, .32)
func _quests() -> void:
	var sg: Saga = main.saga; var list := []; var y := 134.0
	_head("Главное", 64); _dots(pg, 338, 88, Saga.ALL.size(), sg.n(), 29)
	if not main.story.tracker().is_empty():
		for q in main.story.tracker(): if not q.get("main", false): list.append(q)
		var m: Dictionary = main.story.main_step(); var c := sg.cur(); var on: bool = m.has("saga") or sg.ev("ss") > 0
		if on and not c.is_empty(): put(pg, UIKit.lab("Глава %d. %s" % [sg.n() + 1, c.name], 21, Color("9a5a1c"), "hand"), 120, y); y += 30
		y = _task(m, y, "star") + 6
	put(pg, UIKit.lab("Ещё дела", 23, UIKit.RED, "head"), 64, y); y += 36
	if list.is_empty(): put(pg, UIKit.lab("Больше ничего срочного. Можно просто покататься.", 22, UIKit.INK2, "hand", true), 66, y, 470, 60)
	for q in list: if y < 540: y = _task(q, y, "quest")
	_head("Уже сделано" if _done else "Истории соседей", 640)
	var sw := UIKit.btn("Истории" if _done else "Уже сделано", func(): _done = not _done; _show(0), "Button", "", 17); put(pg, sw, 964, 74, 156, 40)
	if _done: _did()
	else: _tales()
func _task(q: Dictionary, y: float, ic: String) -> float:
	put(pg, UIKit.icon(ic, 40), 64, y, 40, 40); var v := UIKit.v(1); put(pg, v, 120, y - 2, 424, 0); v.add_child(UIKit.lab(q.t, 22, UIKit.INK, "head", true)); v.add_child(UIKit.lab(q.h, 19, UIKit.INK2, "text", true)); for l in v.get_children(): l.custom_minimum_size.x = 424
	return y + 52 + 23 * ceilf(q.h.length() / 49.0) + 27 * floorf(q.t.length() / 38.0)
func _tales() -> void:
	var y := 134.0; var va: Valley = main.valley
	for id in ["vera", "arkhip", "leva", "maya", "tihon", "asya", "marta", "gordey"]:
		var far: bool = id in Valley.NEW; var nm: String = main.story.NAMES[id]; var tot: int = va.list(id).size(); var n: int = va.ev("ch_" + id); var known: bool = Game.flag("met_" + id) if far or id == "maya" else Game.flag("m_vera"); var s := ""
		if far and not va.opened(): s = "За старым завалом, на западе"
		elif not known: s = "Ещё не познакомились"
		elif n >= tot: s = "Все истории рассказаны"
		elif not va.line(id).is_empty(): s = str(va.line(id).t).trim_prefix(nm + ": "); s = s[0].to_upper() + s.substr(1)
		elif not va.ready_for(id): s = "Сначала %s" % {"vera": "яблоки и подсолнухи", "arkhip": "забор у двора", "leva": "козочка Пуговка"}.get(id, "знакомство")
		elif va.can(id): s = "Есть новая история. Заезжай!"
		else: s = "Новая история будет через день-другой"
		put(pg, UIKit.lab(nm if known else ("Кто-то с хутора" if far else nm), 22, UIKit.INK if known else UIKit.INK2, "head"), 646, y); _dots(pg, 1112 - tot * 27, y + 3, tot, n, 27, 22)
		var l := UIKit.lab(s, 19, Color("9a5a1c") if "новая история." in s else UIKit.INK2, "text"); l.clip_text = true; l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; put(pg, l, 646, y + 26, 460, 26); y += 55
func _did() -> void:
	var done := []
	for d in [["m_ride", "Первая поездка верхом"], ["m_vera", "Разговор с Верой о долге"]]: if Game.flag(d[0]): done.append(d[1])
	if "saddle_simple" in Game.s.tack: done.append("Бабушкино седло у меня")
	for d in [["apples", "Яблоки для пирога Веры"], ["goat", "Пуговка вернулась к Лёве"], ["fence", "Забор Архипа починен"], ["sun", "Подсолнухи украсили ярмарку"], ["letters", "Пять писем бабушки прочитаны"], ["foal", "Росинка переехала ко мне"], ["fire", "Вечер у костра с соседями"]]: if Game.quest(d[0]) == 2: done.append(d[1])
	for c in Game.CUPS: if int(Game.s.cups.get(c.id, 0)) > 0: done.append(c.name + (" моя" if "скачка" in c.name else " мой"))
	if not Game.s.dog.is_empty(): done.append("%s живёт на ранчо" % Game.s.dog.get("name", "Щенок"))
	var er := int(Game.s.get("done_errands", 0)); if er > 0: done.append("Помощь соседям: %d %s" % [er, UIKit.plural(er, "раз", "раза", "раз")])
	var pl: int = Array(Game.s.flags.get("places", [])).size(); if pl > 0: done.append("Открыто мест: %d из %d" % [pl, Story.PLACES.size()])
	if main.saga.n() > 0: done.append("Главы большой истории: %d из %d" % [main.saga.n(), Saga.ALL.size()])
	var dn: float = minf(36.0, 440.0 / maxi(1, done.size())); var k := dn / 36.0
	var y := 134.0; for d in done: put(pg, UIKit.icon("check", int(28 * k)), 640, y, 28 * k, 28 * k); put(pg, UIKit.lab(d, int(maxf(17, 24 * k)), UIKit.INK, "hand"), 680, y - 1); y += dn
	if done.is_empty(): put(pg, UIKit.icon("flower", 110), 820, 230, 110, 110); put(pg, UIKit.lab("Пока чистая страница. Самое время её заполнить.", 24, UIKit.INK2, "hand", true, 1), 700, 356, 350, 70)
# --- табун ---
func _horses() -> void:
	_head("Мой табун", 64); put(pg, UIKit.lab("%d из %d мест" % [Game.s.horses.size(), Game.capacity()], 19, UIKit.INK2, "hand"), 420, 92); var list := scroll(pg, 50, 134, 512, 410); list.add_theme_constant_override("separation", 6)
	for h in Game.s.horses:
		var id := int(h.id); var b := UIKit.btn("", func(): hid = id; _show(1), "Slot"); b.custom_minimum_size = Vector2(480, 82); if id == hid: b.add_theme_stylebox_override("normal", PatchBox.make("slot_on", 60, 60, Vector4.ZERO, 3)); first = b
		put(b, UIKit.icon("coat_" + str(h.look.coat), 66), 12, 7, 66, 66); put(b, UIKit.lab(h.name, 22, UIKit.INK, "head"), 90, 11); put(b, UIKit.lab("уровень %d" % int(h.level) + (", рядом" if h.with_me else ""), 18, UIKit.INK2, "text"), 90, 42); put(b, UIKit.hearts(Game.hearts(h), 22), 248, 14); var r := UIKit.h(6); put(b, r, 248, 44)
		for t in [["fed", "carrot"], ["groomed", "brush"], ["petted", "heart"]]:
			var ic := UIKit.icon(t[1], 26); r.add_child(ic)
			if not h[t[0]]: ic.modulate = Color(.55, .45, .38, .28)
		if id == int(Game.s.active): put(b, UIKit.icon("star", 32), 432, 24, 32, 32)
		list.add_child(b)
	if Game.s.horses.size() > 1 and not main.race.on:
		var on: bool = main.herd_with() > 0; put(pg, UIKit.btn("Отпустить всех домой" if on else "Позвать весь табун с собой", func(): if on: main.release_all() else: main.call_all(); _show(1), "Button", "hay" if on else "horseshoe", 18), 130, 552, 340, 48)
	var h := Game.horse(hid); if h.is_empty(): h = Game.s.horses[0]; hid = int(h.id)
	var st := scene(pg, 640, 84, 462, 268); st.horse(h.look, .75, Tales.is_foal(h)); st.view(Vector3(0, 1.02, 0), 5.3, 6, true)
	if not Tales.is_foal(h) and not main.race.on: put(pg, UIKit.btn("Внешность", func(): close(); ui.open.call_deferred("create", {"horse": hid}), "Button", "comb", 18), 930, 454, 164, 46)
	var e := LineEdit.new(); e.text = h.name; e.max_length = 14; e.tooltip_text = "Можно переименовать"; e.alignment = 1; put(pg, e, 720, 360, 302, 46); var sv := func(): Game.rename(hid, e.text); e.text = Game.horse(hid).name
	e.text_submitted.connect(func(_t): sv.call()); e.focus_exited.connect(sv)
	var xp := float(h.xp) / Game.need_xp(int(h.level)); put(pg, UIKit.lab("Уровень %d" % int(h.level), 20, UIKit.INK, "head"), 646, 420); put(pg, UIKit.bar(190, 24, xp, Color("e8b03c")), 756, 420, 190, 24); put(pg, UIKit.hearts(Game.hearts(h), 26), 958, 418)
	var cared := []; for t in [["fed", "накормлена"], ["groomed", "вычищена"], ["petted", "обласкана"]]: if h[t[0]]: cared.append(t[1])
	put(pg, UIKit.lab("Сегодня " + (", ".join(cared) if cared.size() > 0 else "ещё ждёт внимания"), 21, UIKit.INK2, "hand"), 646, 452)
	if Game.knack(h) != "": put(pg, UIKit.icon("star", 24), 644, 482, 24, 24); var tl := put(pg, UIKit.lab("Талант: " + Game.knack(h), 21, Color("9a5a1c"), "hand"), 674, 480); tl.tooltip_text = Game.TALENTS[h.talent].about.capitalize(); tl.mouse_filter = MOUSE_FILTER_STOP
	if Tales.is_foal(h):
		var ln: Dictionary = h.get("lessons", {}); put(pg, UIKit.icon("star", 24), 644, 482, 24, 24); put(pg, UIKit.lab("Растёт, день %d из %d. " % [int(h.foal) + 1, Tales.GROW_DAYS] + (", ".join(["walk", "jump", "run"].filter(func(k): return int(ln.get(k, 0)) > 0).map(func(k): return "%s %d" % [Nursery.KINDS[k].name.to_lower(), int(ln[k])])).capitalize() if ln.size() > 0 else "Поиграй с ней"), 20, Color("9a5a1c"), "hand"), 674, 480)
	var hb := UIKit.h(10); put(pg, hb, 640, 512); var act := hid == int(Game.s.active); var b1 := UIKit.btn("Ещё подрастает" if Tales.is_foal(h) else "Любимица" if act else "Сделать главной", _fav, "RedButton", "star", 18); b1.disabled = act; hb.add_child(b1)
	var a = main.horses.get(hid); var away: bool = h.with_me; var b2 := UIKit.btn("Пусть пасётся" if away else "Позвать с собой", _go.bind(h, a), "Button", "", 18); b2.disabled = a == null or a == main.player.horse; hb.add_child(b2)
func _fav() -> void:
	if Tales.is_foal(Game.horse(hid)): Game.toast.emit("Ей рано носить седло, пусть подрастёт", "horseshoe"); return
	Game.s.active = hid; Game.touch(); Sound.play("heart"); _show(1)
func _go(h: Dictionary, a: Variant) -> void:
	h.with_me = not h.with_me; Sound.play("neigh_soft", -10)
	if a and a != main.player.horse: a.mode = "follow" if h.with_me else "free"
	_show(1)
# --- сумка ---
func _bag() -> void:
	_head("Сумка", 64); _head("Что это", 640); var g := grid(4, 11); scroll(pg, 53, 133, 512, 474).add_child(g); var ks := Game.ITEMS.keys().filter(func(k): return Game.count(k) > 0); var hold := Control.new(); put(pg, hold, 640, 140, 480, 450)
	var cs := {}; var info := func(k):
		for j in cs: cell_on(cs[j], j == k)
		UIKit.clear(hold); var it: Dictionary = Game.ITEMS[k]; put(hold, UIKit.icon(k, 180), 146, 10, 180, 180); put(hold, UIKit.lab(it.name, 30, UIKit.INK, "head", false, 1), 0, 200, 472, 40); put(hold, UIKit.lab(it.about, 22, UIKit.INK2, "text", true, 1), 40, 246, 392, 60); var p := UIKit.h(8); p.add_child(UIKit.lab("Вера даёт за штуку", 20, UIKit.INK2, "hand")); p.add_child(UIKit.price(Game.sell_one(k), 20)); p.alignment = 1; put(hold, p, 0, 320, 472, 34)
	for k in ks: var c := cell({"icon": k, "badge": Game.count(k), "name": Game.ITEMS[k].name}, func(): info.call(k), 112, 126); g.add_child(c); cs[k] = c; c.focus_entered.connect(func(): info.call(k))
	if ks.is_empty(): put(pg, UIKit.lab("Пока пусто. Яблоки, семена и урожай появятся здесь.", 24, UIKit.INK2, "hand", false, 1), 64, 300, 480, 40)
	else: info.call(ks[0])
# --- карта ---
func _home() -> void:
	if main.home_why() != "": Game.toast.emit(main.home_why(), "horseshoe"); return
	close(); await get_tree().process_frame; main.go_home()
func _map() -> void: # лист карты лежит на развороте
	var w := 660.0; var k := w / 292.0; var x0 := 44.0; var y0 := 66.0; var m := UIKit.pic("map2" if west else "map", Vector2(w, 246 * k)); m.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; put(pg, m, x0, y0)
	var off := Vector2(414, 110) if west else Vector2(138, 132); var to := func(p: Vector2) -> Vector2: return Vector2(x0, y0) + (p + off) * k
	var names := [["Тихон", Layout.TIHON + Vector2(0, 11)], ["Марта", Layout.MARTA + Vector2(0, 11)], ["Ася", Layout.ASYA + Vector2(0, 11)], ["Гордей", Layout.GORDEY + Vector2(-4, 11)], ["Тихое озеро", Vector2(-298, 68)], ["Туманная поляна", Layout.GLADE + Vector2(0, 14)], ["Козы и овечки", Vector2(-342, -13)], ["Долгий мост", Vector2(-222, 74)], ["Брусничный лес", Vector2(-352, 84)], ["Дорога домой", Vector2(-158, 32)]] if west else [["Ранчо", Vector2(-3, 24)], ["Сад", Vector2(-66, 43)], ["Дикий луг", Vector2(-87, -36)], ["Ипподром", Vector2(105, -70)], ["Деревня", Vector2(100, 46)], ["Красные скалы", Vector2(-8, -112)], ["Мост", Vector2(46, 86)], ["Подсолнухи", Vector2(72, 104)]]
	for p in names:
		var l := UIKit.lab(p[0], 22, UIKit.DARK, "hand", false, 1); l.add_theme_color_override("font_outline_color", Color("f8e9c8")); l.add_theme_constant_override("outline_size", 8); put(pg, l, 0, 0, 160, 26); l.position = to.call(p[1]) - Vector2(80, 16)
	var on := func(p: Vector2) -> bool: return Rect2(-off, Vector2(292, 246)).grow(-3).has_point(p)
	if Game.flag("valley_open"): put(pg, UIKit.btn("К ранчо" if west else "К озеру", func(): west = not west; Sound.play("page_turn", -4); _show(3), "Button", "chart", 18), 966, 76, 150, 42)
	_under = m.get_index() + 1
	var pin := func(p: Vector2, n: String, px: float, tip: String): var i := UIKit.icon(n, px); put(pg, i, 0, 0, px, px); i.position = to.call(p) - Vector2(px / 2, px if n == "pin" else px / 2); i.tooltip_text = tip; i.mouse_filter = MOUSE_FILTER_PASS; return i
	var y := 142.0; _side_head()
	for q in main.story.tracker():
		if q.p != null and on.call(q.p): var i: Control = pin.call(q.p, "pin", 40.0, q.t); var t := i.create_tween().set_loops(); var py := i.position.y; t.tween_property(i, "position:y", py - 7, .5).set_trans(Tween.TRANS_SINE); t.tween_property(i, "position:y", py, .5).set_trans(Tween.TRANS_SINE)
		put(pg, UIKit.icon("pin" if q.p != null and on.call(q.p) else "quest", 30), 742, y, 30, 30); var l := UIKit.lab(q.t, 21, UIKit.INK, "hand", true); put(pg, l, 782, y - 1, 340, 52); y += 58
	_herd_pins(pin, to, on)
	if on.call(main.player.pos2()): var pl: Control = pin.call(main.player.pos2(), "me_pin", 34.0, "Ты здесь"); pl.pivot_offset = Vector2(17, 17); var fw: Vector2 = main.player.fwd(); pl.rotation = fw.angle() + PI / 2
	put(pg, UIKit.icon("me_pin", 30), 742, 520, 30, 30); put(pg, UIKit.lab("ты здесь", 21, UIKit.INK, "hand"), 782, 521)
	put(pg, UIKit.icon("home", 34), 884, 514, 38, 38); put(pg, UIKit.lab("щёлкни: вернёшься домой", 21, UIKit.INK, "hand"), 926, 521)
	_house(to.call(Vector2(-137, 58) if west else Layout.HOUSE + Vector2(-2, -3)))
func _house(c: Vector2) -> void: # домик на карте: навести мышку, засветится, щёлкнуть, окажешься у крыльца
	var why: String = main.home_why(); var px := 84.0; var glow := UIKit.icon("home_glow", px * 1.12); var pic := UIKit.icon("home", px)
	for n in [glow, pic]: put(pg, n, 0, 0); n.size = n.custom_minimum_size; n.position = c - n.size / 2; n.pivot_offset = n.size / 2; n.mouse_filter = MOUSE_FILTER_IGNORE
	glow.modulate.a = .35; var tw := glow.create_tween().set_loops(); tw.tween_property(glow, "self_modulate:a", .35, 1.1).set_trans(Tween.TRANS_SINE); tw.tween_property(glow, "self_modulate:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	pg.move_child(glow, _under); pg.move_child(pic, _under + 1) # под метками лошадей и героя
	var tag := UIKit.box("Note"); var tl := UIKit.lab("Вернуться домой" if why == "" else why, 20, UIKit.RED if why == "" else UIKit.INK, "head"); tag.add_child(tl); tag.mouse_filter = MOUSE_FILTER_IGNORE
	var b := Button.new(); b.flat = true; b.focus_mode = FOCUS_ALL; b.mouse_default_cursor_shape = CURSOR_POINTING_HAND; b.set_meta("home", true)
	for s in ["normal", "hover", "pressed", "focus", "hover_pressed"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	put(pg, b, c.x - px / 2, c.y - px / 2, px, px); put(pg, tag, 0, 0); tag.reset_size(); tag.position = Vector2(c.x - tag.size.x / 2, c.y - px / 2 - tag.size.y - 8); tag.pivot_offset = Vector2(tag.size.x / 2, tag.size.y); tag.visible = false
	var lit := func(on: bool): # картинка подрастает, вокруг тёплый свет, сверху подпись
		if tag.visible == on: return
		tag.visible = on; if on: tag.move_to_front(); UIKit.pop(tag); Sound.play("ui_tap", -14)
		var t := pic.create_tween().set_parallel(); t.tween_property(pic, "scale", Vector2.ONE * (1.22 if on else 1.0), .22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_property(glow, "scale", Vector2.ONE * (1.34 if on else 1.0), .22); t.tween_property(glow, "modulate:a", 1.0 if on else .35, .18)
	b.mouse_entered.connect(func(): lit.call(true)); b.mouse_exited.connect(func(): lit.call(b.has_focus() and not b.is_hovered() and _keys)); b.focus_entered.connect(func(): lit.call(_keys or b.is_hovered())); b.focus_exited.connect(func(): lit.call(b.is_hovered()))
	b.pressed.connect(func(): Sound.play("ui_tap"); _home())
func _herd_pins(pin: Callable, to: Callable, on: Callable) -> void: # весь табун на карте, чтобы никто не казался пропавшим
	var row := HFlowContainer.new(); row.add_theme_constant_override("h_separation", 12); row.add_theme_constant_override("v_separation", 0); put(pg, row, 740, 552, 380, 66); var hs: Vector2 = to.call(Layout.HOUSE + Vector2(-2, -3)); var used := [hs, hs + Vector2(-20, 16), hs + Vector2(20, 16)]
	var ids: Array = main.horses.keys(); ids.sort_custom(func(a, b): return int(a) == int(Game.s.active) if a != b else false)
	for id in ids:
		var a: HorseActor = main.horses[id]; var fav: bool = int(id) == int(Game.s.active); var ic := "coat_" + str(a.data.look.coat)
		var r := UIKit.h(4); r.add_child(UIKit.icon(ic, 30)); r.add_child(UIKit.lab(a.data.name + (", любимица" if fav else ""), 19, UIKit.INK, "hand")); row.add_child(r)
		if a == main.player.horse: used.append(to.call(a.pos2())); continue
		if not on.call(a.pos2()): continue
		var at: Vector2 = to.call(a.pos2()); var o := at; var n := 0
		while n < 12 and used.any(func(u): return u.distance_to(o) < 33): n += 1; o = at + Vector2.from_angle(n * 1.05) * (34 if n < 7 else 62)
		used.append(o); var px := 40.0 if fav else 32.0; var i: Control = pin.call(a.pos2(), ic, px, a.data.name); i.position = o - Vector2(px, px) / 2
		if fav or ids.all(func(q): return q == id or main.horses[q].pos2().distance_to(a.pos2()) > 25):
			var l := UIKit.lab(a.data.name, 17, UIKit.DARK, "hand", false, 1); l.add_theme_color_override("font_outline_color", Color("f8e9c8")); l.add_theme_constant_override("outline_size", 7); put(pg, l, 0, 0, 120, 20); l.position = o + Vector2(-60, px / 2 - 5)
func _side_head() -> void: put(pg, UIKit.lab("Куда теперь", 28, UIKit.RED, "head"), 742, 82); put(pg, UIKit.stitch(), 742, 120, 370, 12)
# --- соседи ---
const WHO := {"vera": "пекарня и лавка", "arkhip": "кузнец и лошадник", "leva": "непоседа с козочкой", "maya": "наездница", "tihon": "рыбак", "asya": "пастушка", "marta": "ткачиха", "gordey": "лесник"}
var fid := ""
func _folk() -> void:
	_head("Соседи", 64); var v: Valley = main.valley; var ids := ["vera", "arkhip", "leva", "maya"] + (Valley.NEW.filter(func(i): return Game.flag("met_" + i)) if v.opened() else [])
	if not fid in ids:
		fid = ids[0]
		for i in ids: if not v.line(i).is_empty(): fid = i; break
	var li := scroll(pg, 50, 134, 512, 474); li.add_theme_constant_override("separation", 4)
	for id in ids:
		var b := UIKit.btn("", func(): fid = id; _show(5), "Slot"); b.custom_minimum_size = Vector2(480, 54 if ids.size() > 4 else 74); var h: float = b.custom_minimum_size.y; if id == fid: b.add_theme_stylebox_override("normal", PatchBox.make("slot_on", 60, 60, Vector4.ZERO, 3)); first = b
		put(b, UIKit.lab(main.story.NAMES[id], 23, UIKit.INK, "head"), 24, h / 2 - 16); put(b, UIKit.lab(WHO[id], 19, UIKit.INK2, "hand"), 128, h / 2 - 13); var n := v.ev("ch_" + id); var all: int = v.list(id).size()
		for i in all: var st := UIKit.icon("star", 24); put(b, st, 454 - 25 * (all - i), h / 2 - 12, 24, 24); if i >= n: st.modulate = Color(.55, .45, .38, .28)
		if v.can(id) and v.ready_for(id) or v.ripe(id): put(b, UIKit.icon("heart", 22), 302, h / 2 - 11, 22, 22)
		li.add_child(b)
	var s := scene(pg, 640, 84, 210, 200); s.portrait(fid); put(pg, UIKit.lab(main.story.NAMES[fid], 32, UIKit.RED, "head"), 874, 96); put(pg, UIKit.lab(WHO[fid], 22, UIKit.INK2, "hand"), 874, 138)
	var ln := v.line(fid); var y := 304.0; var t := "Сейчас"; var c := v.cur(fid); var say := ""; var tt := ""
	if not ln.is_empty(): tt = "«%s»" % c.name; say = "%s. %s." % [ln.t, ln.h.trim_suffix(".")]
	elif v.can(fid) and v.ready_for(fid): say = "Кажется, есть новая история. Загляни в гости."
	elif c.is_empty(): say = "Все истории рассказаны. Теперь можно просто заходить на чай."
	elif v.rests(fid) or v.ev("ca_" + fid) >= int(Game.s.day): say = "Продолжение будет через день. Хорошие истории не торопятся."
	elif not v.ready_for(fid): say = "Сначала помоги с тем, о чём уже просили."
	elif not v.opened(): say = "Дальше история ведёт туда, где дорога завалена камнями."
	else: say = "Пока тихо. Похоже, ждут остальных."
	put(pg, UIKit.lab(tt if tt != "" else t, 24, UIKit.INK, "head"), 646, y); put(pg, UIKit.lab(say, 21, UIKit.INK2, "text", true), 646, y + 34, 460, 90)
	y = 436; var done := v.list(fid).slice(0, v.ev("ch_" + fid)); put(pg, UIKit.stitch(), 640, y - 14, 470, 12)
	for d in done: put(pg, UIKit.icon("check", 24), 648, y + 2, 24, 24); put(pg, UIKit.lab(d.name, 23, UIKit.INK, "hand"), 684, y); y += 33
	if done.is_empty(): put(pg, UIKit.lab("Здесь будут истории, которые вы прожили вместе.", 22, UIKit.INK2, "hand", true, 1), 660, y + 40, 430, 60)
# --- долг и кубки ---
func _debt() -> void:
	_head("Отстоять ранчо", 64); _head("Кубки", 640); var paid := int(Game.s.debt_paid); put(pg, UIKit.icon("barn", 96), 72, 124, 96, 96)
	put(pg, UIKit.lab("Долг закрыт. Земля наша, от крыльца до реки." if Game.debt_left() == 0 else "Осталось внести %d монет. Без спешки, но до последней монетки." % Game.debt_left(), 23, UIKit.INK, "hand", true), 184, 138, 370, 66)
	for i in Game.DEBT.size():
		var y := 226 + i * 57.0; var ok := i < paid; var now := i == paid; put(pg, UIKit.icon("seal" if ok else ("coin" if now else "lock"), 42), 76, y + 3, 42, 42)
		put(pg, UIKit.lab(["Первая", "Вторая", "Третья", "Четвёртая", "Пятая", "Последняя"][i] + " часть", 21, UIKit.INK if ok or now else UIKit.INK2, "head"), 134, y - 1); put(pg, UIKit.price(Game.DEBT[i], 21), 460, y + 6)
		put(pg, UIKit.lab("внесена" if ok else ("можно отнести Вере" if now and Game.s.coins >= Game.DEBT[i] else "откроет " + ["чертежи у Архипа", "Речной кубок", "печь, прудик и качели", "Кубок долины", "особенных лошадей", "Большую скачку"][i]), 17, UIKit.GREEN if ok or now and Game.s.coins >= Game.DEBT[i] else UIKit.INK2, "text"), 134, y + 24)
	var seen: Array = main.story.KINDS.keys().filter(func(q): return Game.flag("end_" + q))
	if seen.size() > 0: put(pg, UIKit.lab("Вечера у крыльца: %s. Говорят, бывают и другие." % ", ".join(seen.map(func(q): return "«%s»" % main.story.KINDS[q])) if seen.size() < 4 else "Все четыре вечера у крыльца уже были. И каждый хотелось бы повторить.", 18, UIKit.INK2, "hand", true, 1), 90, 566, 420, 46)
	for i in 4:
		var c: Dictionary = Game.CUPS[i]; var y := 132 + i * 113.0; var won := int(Game.s.cups.get(c.id, 0)) > 0; put(pg, UIKit.icon("cup_" + c.id if won else "cup_empty", 100), 654, y, 100, 100); put(pg, UIKit.lab(c.name, 25, UIKit.INK, "head"), 790, y + 14)
		var why := Game.cup_short(i, main.mine()); put(pg, UIKit.lab("Выигран! Стоит на полке." if won else (("Скачки %s" % Game.fair_when()) if why == "" else why), 20, UIKit.GREEN if won or why == "" else UIKit.INK2, "text", true), 790, y + 46, 330, 50)
