extends UIScreen
# Наряды: примерочная с живым героем. В лавке всё с ценами, дома только своё.
var f: Control
var st: UIStage
var list: VBoxContainer
var shop := true
var slot := "body"
var sel := ""
var act: Button
var cap: Label
var abt: Label
var lastc: Button
var dabs: HBoxContainer
var cols := {}       # примерка расцветок до покупки
func build(a: Variant) -> void:
	shop = a.shop; f = frame(1120, 630); st = scene(f, 0, 46, 420, 574); st.hero(Game.s.me); st.view(Vector3(0, .88, 0), 4.9, 4, true); put(f, UIKit.halo(UIKit.lab("потяни, чтобы повернуть", 16, UIKit.CREAM, "it", false, 1)), 60, 582, 300, 24)
	panel(f, "Paper", 440, 46, 680, 574); put(f, banner("Наряды" if shop else "Гардероб", 340), 610, 4); if shop: put(f, coins(), 1000, 0)
	tabs(f, ["Одежда", "Шляпы"], 478, 92, 140, func(i): slot = ["body", "hat"][i]; sel = Game.s.me[slot]; _fill(); _show(), ["overalls", "hat_straw"])[0].set_pressed_no_signal(true)
	list = scroll(f, 466, 142, 630, 310); cap = put(f, UIKit.lab("", 24, UIKit.INK, "head"), 482, 510, 400, 30); abt = put(f, UIKit.lab("", 18, UIKit.INK2, "text", true), 482, 541, 380, 50)
	dabs = HBoxContainer.new(); dabs.add_theme_constant_override("separation", 6); put(f, dabs, 482, 459, 600, 48); cols = Game.s.me.get("cols", {}).duplicate()
	act = UIKit.btn("", _act, "RedButton", "", 22); put(f, act, 876, 520, 208, 58); closer(f, 1066, 58); put(f, foot([["Tab", "одежда и шляпы"], ["Esc", "выйти"]]), 446, 628)
	sel = Game.s.me[slot]; _fill(); _show(false)
func tab_key(_b: bool) -> bool:
	for b in find_children("*", "Button", true, false): if b.theme_type_variation == "Tab" and not b.button_pressed: b.button_pressed = true; break
	return true
func _fill() -> void:
	UIKit.clear(list); first = null; list.add_child(_grid(Game.WEAR.keys().filter(func(k): return Game.WEAR[k].slot == slot)))
	if not shop: list.add_child(UIKit.lab("Бледные вещи пока не твои. Они ждут в лавке у Веры.", 18, UIKit.INK2, "it", true, 1))
func _grid(a: Array) -> Control:
	var g := grid(4, 12)
	for k in a:
		var it: Dictionary = Game.wear_info(k); var own := Game.owns(k); var on: bool = Game.s.me[slot] == k
		var d := {"icon": it.icon, "on": k == sel, "mark": "heart" if on else ("check" if own else "")}
		if not shop and not own: d["far"] = true; d["name"] = it.name
		elif own: d["name"] = it.name
		else: d["price"] = it.price
		var c := cell(d, func(): _sel(k), 138, 122); g.add_child(c); c.set_meta("k", k); if k == sel: first = c
	return g
func _sel(k: String) -> void:
	if sel == k and Game.s.me[slot] != k: _act(); return
	sel = k; _fill(); _show(); if first: first.grab_focus()
func _show(turn := true) -> void:
	var me: Dictionary = Game.s.me.duplicate(true); me[slot] = sel; me.cols = cols.duplicate(); _dabs(); st.hero(me); if turn: st.play("wave", 1.5); st.turn()
	if slot == "hat": st.view(Vector3(0, 1.28, 0), 2.9, 3)
	else: st.view(Vector3(0, .88, 0), 4.9, 4)
	var it: Dictionary = Game.wear_info(sel); cap.text = it.name; abt.text = it.about; var own := Game.owns(sel)
	if not shop and not own: act.disabled = true; act.text = "Есть у Веры"; return
	act.disabled = Game.s.me[slot] == sel or (not own and Game.s.coins < it.price); act.text = "Надето" if Game.s.me[slot] == sel else ("Надеть" if own else ("Купить за %d" % it.price if Game.s.coins >= it.price else "Нужно %d" % it.price))
func _dabs() -> void: # кружки расцветок под списком
	UIKit.clear(dabs); var a: Array = Game.WEAR_COLS.get(sel, []); if a.is_empty(): return
	var l := UIKit.lab("Цвет", 20, UIKit.INK, "head"); l.custom_minimum_size = Vector2(62, 46); l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; dabs.add_child(l)
	for k in a.size():
		var c := cell({"icon": "dab", "tint": Color(a[k][0]).lightened(.06), "on": int(cols.get(sel, 0)) == k}, func(): _dye(k), 50, 46); dabs.add_child(c)
		var i: Control = c.get_child(0); i.position = Vector2(7, 5); i.size = Vector2(36, 36); i.custom_minimum_size = Vector2(36, 36)
func _dye(k: int) -> void:
	cols[sel] = k
	if Game.owns(sel): Game.dye(sel, k)
	_show(false); if dabs.get_child_count() > k + 1: dabs.get_child(k + 1).grab_focus()
func _act() -> void:
	if not shop and not Game.owns(sel): return
	if not Game.owns(sel) and not Game.buy_wear(sel): UIKit.shake(act); return
	if cols.has(sel) and Game.wear_col(sel) != int(cols[sel]): Game.dye(sel, int(cols[sel]))
	Game.put_on(sel); Sound.play("heart", -6); _fill(); _show(); if first: first.grab_focus()
