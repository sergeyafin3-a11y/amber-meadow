extends UIScreen
# Лавка Веры: полка с товаром слева, листок с выбранным справа.
var f: Control
var shelf: GridContainer
var pane: Control
var mode := 0
var sel := ""
var n := 1
var cells := {}
var face: UIStage
func build(_a: Variant) -> void:
	f = frame(1120, 620); panel(f, "Board", 0, 40, 700, 580)
	put(f, banner("Лавка Веры", 380), 160, 2); tabs(f, ["Купить", "Продать"], 40, 92, 150, _mode, ["coin", "millet"])[0].set_pressed_no_signal(true)
	put(f, coins(), 510, 86); shelf = grid(5, 9); scroll(f, 25, 149, 658, 424).add_child(shelf)
	panel(f, "Paper", 726, 40, 394, 580); pane = Control.new(); put(f, pane, 760, 70, 326, 520)
	closer(f, 1068, 48); var ft := foot([["E", "выбрать"], ["Tab", "купить или продать"], ["Esc", "выйти"]]); put(f, ft, 20, 626)
	_mode(0)
func tab_key(_b: bool) -> bool: _mode(1 - mode); return true
func _list() -> Array:
	return Game.ITEMS.keys().filter(func(k): return Game.ITEMS[k].buy > 0) if mode == 0 else Game.ITEMS.keys().filter(func(k): return Game.count(k) > 0 and Game.ITEMS[k].sell > 0)
func _mode(m: int) -> void:
	mode = m; var l := _list(); sel = l[0] if l.size() > 0 else ""; n = 1
	for b in find_children("*", "Button", true, false): if b.theme_type_variation == "Tab": b.set_pressed_no_signal(b.text == ["Купить", "Продать"][m])
	_fill(true)
func _fill(focus := false) -> void:
	UIKit.clear(shelf); cells = {}
	for k in _list():
		var it: Dictionary = Game.ITEMS[k]; var c := cell({"icon": k, "price": it.buy if mode == 0 else Game.sell_one(k), "badge": Game.count(k) if Game.count(k) > 0 else "", "on": k == sel}, func(): _pick(k)); shelf.add_child(c); cells[k] = c
		c.focus_entered.connect(func(): if sel != k: _pick(k))
	for i in range(_list().size(), 15): var e := Panel.new(); e.custom_minimum_size = Vector2(116, 124); e.add_theme_stylebox_override("panel", PatchBox.make("slot", 60, 60, Vector4.ZERO, 0, Color(.45, .33, .24, .45))); shelf.add_child(e)
	if focus and sel != "" and cells.has(sel): first = cells[sel]; cells[sel].grab_focus.call_deferred()
	_pane()
func _pick(k: String) -> void:
	if sel == k: return
	if cells.has(sel): cell_on(cells[sel], false)
	sel = k; n = 1; cell_on(cells[k], true); _pane()
func _most() -> int: return clampi(int(Game.s.coins) / maxi(1, Game.ITEMS[sel].buy), 0, 99) if mode == 0 else Game.count(sel)
func _pane() -> void:
	UIKit.clear(pane)
	if sel == "":
		put(pane, UIKit.icon("scarecrow", 130), 98, 120); put(pane, UIKit.lab("Продавать пока нечего. Урожай с грядок и яблоки из сада Вера берёт с радостью.", 21, UIKit.INK2, "text", true, 1), 0, 270, 326, 120); return
	var it: Dictionary = Game.ITEMS[sel]; n = clampi(n, 1, maxi(1, _most()))
	var ic := UIKit.icon(sel, 150); put(pane, ic, 88, 6, 150, 150); UIKit.pop(ic, 0, .8)
	put(pane, UIKit.lab(it.name, 29, UIKit.INK, "head", false, 1), 0, 164, 326, 36); put(pane, UIKit.lab(it.about, 20, UIKit.INK2, "text", true, 1), 6, 204, 314, 56)
	var hv := UIKit.lab("", 19, UIKit.INK, "bold", true, 1); hv.name = "have"; put(pane, hv, 0, 254, 326, 46); put(pane, UIKit.stitch(), 0, 300, 326, 12)
	var m := UIKit.btn("−", func(): _step(-1)); put(pane, m, 40, 326, 64, 50); var p := UIKit.btn("+", func(): _step(1)); put(pane, p, 222, 326, 64, 50); for b in [m, p]: b.add_theme_font_size_override("font_size", 36)
	var q := UIKit.lab(str(n), 36, UIKit.INK, "head", false, 1); q.name = "q"; put(pane, q, 104, 326, 118, 46); var all := UIKit.btn("всё" if mode else "много", func(): n = _most(); _tot(), "Tab", "", 17); put(pane, all, 122, 384, 82, 34)
	var go := UIKit.btn("", _go, "RedButton", "", 24); go.name = "go"; put(pane, go, 6, 452, 314, 60); var sm := UIKit.lab("", 20, UIKit.INK, "bold", false, 1); sm.name = "sum"; put(pane, sm, 0, 421, 326, 26); _tot()
func _step(d: int) -> void: n = clampi(n + d, 1, maxi(1, _most())); _tot()
func _tot() -> void:
	var one: int = Game.ITEMS[sel].buy if mode == 0 else Game.sell_one(sel); pane.get_node("q").text = str(n); var go: Button = pane.get_node("go"); var ok := _most() >= 1; pane.get_node("have").text = "Есть у тебя: %d" % Game.count(sel)
	go.text = ("%s: %s" % ["Купить" if mode == 0 else "Продать", Game.ITEMS[sel].name.to_lower()]) if ok else "Не хватает монет"; go.disabled = not ok
	go.add_theme_font_size_override("font_size", 23 if go.text.length() < 21 else 18); pane.get_node("sum").text = "%d шт. за %s" % [n, main.coins_v(one * n if mode == 0 else Game.sell_sum(sel, n))]
	if mode == 1 and ok and n > Game.market_left(sel): pane.get_node("have").text = "Вера запаслась: дальше за полцены, завтра как обычно"
func _go() -> void:
	if _most() < n: UIKit.shake(pane); return
	var one: int = Game.ITEMS[sel].buy if mode == 0 else Game.sell_one(sel)
	if mode == 0: if Game.pay(one * n): Game.give(sel, n, true)
	if mode == 1: Game.sell(sel, n)
	var fly := UIKit.icon(sel if mode == 0 else "coin", 60); fly.size = Vector2(60, 60); f.add_child(fly); fly.position = Vector2(893, 130); var t := fly.create_tween().set_parallel(); t.tween_property(fly, "position", Vector2(540, 90) if mode == 1 else Vector2(893, 330), .45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK); t.tween_property(fly, "modulate:a", 0.0, .5); t.chain().tween_callback(fly.queue_free)
	if mode == 1 and Game.count(sel) == 0: _mode(1)
	else:
		var had := sel; _fill(); sel = had; var go: Button = pane.get_node("go")
		if go.disabled: cells[sel].grab_focus()
		else: go.grab_focus()
