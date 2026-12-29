extends UIScreen
# Снаряжение и красота лошадей с живой примеркой.
const KINDS := [["saddle", "Сёдла", "saddle_simple"], ["blanket", "Попоны", "blanket_red"], ["bridle", "Уздечки", "bridle_simple"], ["mane", "Грива", "mane_braids"], ["head", "Уборы", "head_flowers"], ["coat", "Масть", "coat_palomino"], ["hair", "Краска", "brush"]]
var f: Control
var st: UIStage
var list: VBoxContainer
var shop := true
var hid := 0
var kind := "saddle"
var kinds := []
var sel := ""
var tint := "" # цвет уздечки на примерке
var act: Button
var cap: Label
var abt: Label
var who: Label
var who2: Label
var tb := []
func build(a: Variant) -> void:
	shop = a.shop; hid = int(a.arg) if a.arg != null else int(Game.s.active); if Game.horse(hid).is_empty(): hid = int(Game.s.horses[0].id)
	kinds = KINDS if shop else KINDS.slice(0, 5)
	f = frame(1160, 636); st = scene(f, 0, 46, 520, 524); st.horse(Game.horse(hid).look)
	var tg := panel(f, "Sign", 70, 548, 380, 80); who = UIKit.halo(UIKit.lab("", 25, UIKit.CREAM, "head", false, 1), Color(.2, .1, .07, .9), 7); who2 = UIKit.halo(UIKit.lab("", 17, UIKit.CREAM, "bold", false, 1), Color(.2, .1, .07, .9), 5); var vv := UIKit.v(-3); vv.alignment = 1; vv.add_child(who); vv.add_child(who2); tg.add_child(vv)
	if Game.s.horses.size() > 1:
		for d in [-1, 1]: var b := UIKit.btn("", func(): _horse(d), "Slot"); put(f, b, 14 if d < 0 else 450, 560, 56, 56); var i := UIKit.icon("arrow", 40); i.position = Vector2(8, 8); i.size = Vector2(40, 40); i.flip_h = d < 0; b.add_child(i); b.tooltip_text = "Другая лошадь"
	panel(f, "Paper", 540, 46, 620, 580); put(f, banner("Снаряжение" if shop else "Сбруя и красота", 380), 660, 4); if shop: put(f, coins(), 1050, 0)
	tb = tabs(f, kinds.map(func(k): return k[1]), 562, 92, 71 if shop else 100, func(i): kind = kinds[i][0]; _cur(); _fill(); _show()); tb[0].set_pressed_no_signal(true)
	for b in tb: b.add_theme_font_size_override("font_size", 14 if shop else 16); if shop: b.custom_minimum_size.x = 0
	list = scroll(f, 562, 140, 580, 356); cap = put(f, UIKit.lab("", 23, UIKit.INK, "head"), 578, 506, 360, 30); abt = put(f, UIKit.lab("", 18, UIKit.INK2, "text", true), 578, 537, 340, 54)
	act = UIKit.btn("", _act, "RedButton", "", 21); put(f, act, 926, 522, 206, 58); closer(f, 1106, 58); put(f, foot([["Tab", "дальше"], ["Esc", "выйти"]]), 560, 634)
	_cur(); _fill(); _name(); _show()
func tab_key(b: bool) -> bool: var i := kinds.map(func(k): return k[0]).find(kind); tb[posmod(i + (-1 if b else 1), kinds.size())].button_pressed = true; return true
func _horse(d: int) -> void:
	var i := 0
	for k in Game.s.horses.size(): if int(Game.s.horses[k].id) == hid: i = k
	hid = int(Game.s.horses[posmod(i + d, Game.s.horses.size())].id); _cur(); _fill(); _name(); _show(); Sound.play("snort", -10)
func _name() -> void: var h := Game.horse(hid); who.text = h.name; who2.text = "уровень %d, подковы %s" % [int(h.level), "есть" if h.look.shoes else ("ждут у кузнеца" if int(h.level) >= Game.SHOES.level else "с %d уровня" % Game.SHOES.level)]
func _cur() -> void: # что надето сейчас
	tint = ""
	var l: Dictionary = Game.horse(hid).look
	if kind == "coat": sel = l.coat; return
	if kind == "hair": sel = l.hair; return
	sel = ""
	for k in Game.TACK: if Game.TACK[k].kind == kind and Game.TACK[k].v == str(l.get(kind, "")): sel = k; break
func _worn(k: String) -> bool:
	var l: Dictionary = Game.horse(hid).look
	return l.coat == k if kind == "coat" else (l.hair == k if kind == "hair" else str(l.get(kind, "")) == Game.TACK[k].v)
func _keys() -> Array:
	if kind == "coat": return Game.COATS.map(func(c): return c.id)
	if kind == "hair": return Game.HAIRS.map(func(c): return c[1])
	return Game.TACK.keys().filter(func(k): return Game.TACK[k].kind == kind and (not Game.TACK[k].has("gift") or k in Game.s.tack))
func _fill() -> void:
	UIKit.clear(list); first = null; var g := grid(4, 11); list.add_child(g); var lv := int(Game.horse(hid).level); var ks := _keys()
	for k in ks:
		var d := {"on": k == sel, "mark": "heart" if _worn(k) else ""}
		if kind == "coat": d.merge({"icon": "coat_" + k, "name": Game.COATS.filter(func(c): return c.id == k)[0].name})
		elif kind == "hair": d.merge({"icon": "dab", "tint": Color(k), "name": Game.HAIRS.filter(func(c): return c[1] == k)[0][0]})
		else:
			var t: Dictionary = Game.TACK[k]; d["icon"] = k if t.v != "" else "none"
			if lv < int(t.level): d["lock"] = "1"; d["mark"] = "lock"
			if not shop and not Game.owns(k): d["far"] = true; d["name"] = t.name
			elif Game.owns(k): d["name"] = t.name; d["mark"] = "check" if d.mark == "" else d.mark
			elif t.price == 0: d["name"] = t.name
			else: d["price"] = t.price
		var c := cell(d, func(): _sel(k), 126, 126); g.add_child(c); if k == sel: first = c
	if ks.size() > 0 and first == null: first = g.get_child(0)
	if kind == "saddle":
		if not Game.owns("saddle_simple"): list.add_child(UIKit.lab("Своего седла пока нет. Архип отдаст бабушкино, когда лошадь дорастёт до второго уровня.", 20, UIKit.INK2, "text", true, 1))
		var h := Game.horse(hid); var r := UIKit.h(12); r.add_child(UIKit.icon("horseshoe", 50)); r.add_child(UIKit.lab("Подковы на месте, звенят." if h.look.shoes else ("Подковы ставит Архип в кузнице: %d монет." % Game.SHOES.price if lv >= Game.SHOES.level else "Подковы можно ставить с %d уровня." % Game.SHOES.level), 19, UIKit.INK, "bold", true)); r.get_child(1).size_flags_horizontal = 3; r.get_child(1).vertical_alignment = 1; list.add_child(UIKit.stitch()); list.add_child(r)
	elif kind == "bridle" and Game.TACK.has(sel) and Game.TACK[sel].v != "": _dye()
	if not shop and not kind in ["saddle", "bridle"]: list.add_child(UIKit.lab("Бледные вещи пока не твои. Они ждут у Архипа.", 18, UIKit.INK2, "it", true, 1))
# цвет уздечки меняется даром, когда она уже надета; до покупки его можно примерить
const DYES := {"rope": ["c9a66b", "efe0c0", "b5483a", "6f8f9e", "7f9455"], "simple": ["7a4526", "2f2622", "c08a4e", "8c3b2e", "5f6f8c"], "field": ["8a5a34", "4e3024", "b98a55", "7d8a4a", "9a4b3a"], "dress": ["4e3024", "7c2f36", "31566b", "efe0c0", "5a4a7a"], "cap": ["7a5a9a", "b8565a", "4f7f86", "e0b45a", "d8a0a8"]}
func _dyes() -> Array: return DYES.get(Game.TACK[sel].v if Game.TACK.has(sel) else "", [])
func _dye() -> void:
	var r := UIKit.h(9); r.alignment = BoxContainer.ALIGNMENT_CENTER; r.add_child(UIKit.lab("Цвет", 20, UIKit.INK2, "bold"))
	var now: String = tint if tint != "" else (str(Game.horse(hid).look.get("bridle_color", "")) if _worn(sel) else "")
	if not now in _dyes(): now = _dyes()[0] if not _worn(sel) or now == "" else now
	for hex in _dyes():
		var b := cell({"icon": "dab", "tint": Color(hex), "on": hex == now}, func(): _paint(hex), 58, 58); b.tooltip_text = "Цвет уздечки"; r.add_child(b)
	list.add_child(r)
func _paint(hex: String) -> void:
	tint = hex
	if _worn(sel): Game.bridle_color(hid, hex); Sound.play("heart", -10)
	_fill(); _show()
func _sel(k: String) -> void:
	if sel == k and not _worn(k): _act(); return
	sel = k; tint = ""; _fill(); _show(); if first: first.grab_focus()
func _info() -> Dictionary: # {name, about, price, own, why}
	if sel == "": return {"name": "", "about": "", "price": 0, "own": true, "why": ""}
	if kind == "coat": return {"name": Game.COATS.filter(func(c): return c.id == sel)[0].name, "about": "Окраска ложится за одно утро и не вредит", "price": Game.COAT_PRICE, "own": false, "why": ""}
	if kind == "hair": return {"name": Game.HAIRS.filter(func(c): return c[1] == sel)[0][0], "about": "Грива, чёлка и хвост", "price": Game.HAIR_PRICE, "own": false, "why": ""}
	var t: Dictionary = Game.TACK[sel]; var why := "Нужен %d уровень" % t.level if int(Game.horse(hid).level) < int(t.level) else ""
	if sel == "saddle_simple" and not Game.owns(sel): why = "Спроси Архипа"
	elif not shop and not Game.owns(sel): why = "Есть у Архипа"
	return {"name": t.name, "about": t.about, "price": t.price, "own": Game.owns(sel), "why": why}
func _show() -> void:
	var l: Dictionary = Game.horse(hid).look.duplicate(true)
	if sel != "":
		if kind == "coat": for c in Game.COATS: if c.id == sel: l.merge(c.v, true); l.coat = sel
		if kind == "hair": l.hair = sel
		if Game.TACK.has(sel): l[kind] = Game.TACK[sel].v
		if kind == "bridle" and Game.TACK.has(sel) and (tint != "" or not _worn(sel)): l.bridle_color = tint if tint != "" else Look.BRIDLES.get(Game.TACK[sel].v, "7a4526")
	st.horse(l); if kind in ["mane", "head", "hair", "bridle"]: st.view(Vector3(.25, 1.35, .3), 4.9, 4)
	else: st.view(Vector3(0, 1.0, 0), 7.4, 6)
	var i := _info(); cap.text = i.name; abt.text = i.about; act.visible = sel != ""
	if sel == "": return
	var w := _worn(sel); act.disabled = w or i.why != "" or (not i.own and Game.s.coins < i.price)
	act.text = "Уже так" if w else (i.why if i.why != "" else ("Надеть" if i.own else ("За %d монет" % i.price if Game.s.coins >= i.price else "Нужно %d" % i.price)))
func _act() -> void:
	var i := _info(); if _worn(sel) or i.why != "" : UIKit.shake(act); return
	var ok := true
	if kind == "coat": ok = Game.buy_coat(hid, sel)
	elif kind == "hair": ok = Game.buy_hair(hid, sel)
	else: ok = Game.buy_tack(sel); if ok: var e := Game.tack_on(hid, sel); if e != "": ok = false
	if ok and kind == "bridle" and tint != "": Game.bridle_color(hid, tint)
	if not ok: UIKit.shake(act); return
	Sound.play("snort", -6); Sound.play("heart", -6); st.play("nuzzle", 1.6); _fill(); _show(); if first: first.grab_focus()
