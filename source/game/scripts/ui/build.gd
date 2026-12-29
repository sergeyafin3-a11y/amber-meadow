extends UIScreen
# Чертежи ранчо: три листа по шесть на дощатом щите.
const IC := {"fence": "fence", "scarecrow": "scarecrow", "flowers": "flower", "lanterns": "lantern", "doghouse": "doghouse", "barn2": "barn", "compost": "compost", "hens": "hen", "feeder": "hay", "hives": "hive", "mill": "mill", "nook": "bench", "oven": "oven", "stall_gate": "stall", "wash": "wash", "jumps": "jumps", "pond": "pond", "swing": "swing"}
var page := 0
var sheets: HBoxContainer
var g: GridContainer
var f: Control
func build(_a: Variant) -> void:
	f = frame(1120, 640); panel(f, "Board", 0, 36, 1120, 594); put(f, banner("Чертежи ранчо", 420), 350, 0)
	var p := UIKit.box("Note"); var r := UIKit.h(6); r.add_child(UIKit.icon("boards", 32)); var l := UIKit.lab("", 22, UIKit.INK, "head"); l.name = "b"; r.add_child(l); p.add_child(r); put(f, p, 40, 58); put(f, coins(), 960, 58); sheets = UIKit.h(10); put(f, sheets, 280, 64)
	while page < 2 and Game.sheet_open(page + 1) and Game.BUILDS.keys().slice(page * 6, page * 6 + 6).all(Game.built): page += 1
	g = grid(3, 14); put(f, g, 38, 124); closer(f, 1068, 6); put(f, foot([["E", "построить"], ["Esc", "выйти"]]), 24, 638); _fill()
func _fill() -> void:
	UIKit.clear(g); f.find_child("b", true, false).text = "%d" % Game.count("boards") if f.find_child("b", true, false) else ""
	for l in f.find_children("*", "Label", true, false): if l.name == "b": l.text = str(Game.count("boards"))
	first = null; UIKit.clear(sheets)
	for i in 3: var i2 := i; sheets.add_child(UIKit.btn(["Починить дом", "Хозяйство", "Занятия"][i], func(): page = i2; _fill(); refocus(), "RedButton" if i == page else "Button", "", 20))
	if not Game.sheet_open(page): # лист ещё у Веры
		var w0 := Control.new(); w0.custom_minimum_size = Vector2(1040, 480); g.columns = 1; g.add_child(w0); panel(w0, "Kraft", 170, 70, 700, 300); put(w0, UIKit.icon("lock", 96), 472, 96, 96, 96)
		put(w0, UIKit.lab("Эти чертежи пока у Веры", 28, UIKit.INK, "head", false, 1), 190, 206, 660, 38); put(w0, UIKit.lab("Она отдаст их, когда будет внесена %s часть долга." % ["", "первая", "третья"][page], 22, UIKit.INK2, "text", true, 1), 230, 256, 580, 70); return
	g.columns = 3
	for k in Game.BUILDS.keys().slice(page * 6, page * 6 + 6):
		var b: Dictionary = Game.BUILDS[k]; var done := Game.built(k); var c := UIKit.box("Kraft"); c.add_theme_stylebox_override("panel", PatchBox.make("paper_s", 70, 70, Vector4.ZERO, 4)); c.custom_minimum_size = Vector2(338, 234); g.add_child(c); var w := Control.new(); c.add_child(w)
		var ic := UIKit.icon(IC[k], 96); put(w, ic, 14, 14, 96, 96); if not done and not Game.can_build(k): ic.modulate = Color(.85, .8, .75, .75)
		put(w, UIKit.lab(b.name, 22, UIKit.INK, "head", true), 118, 16, 206, 30); var ab := UIKit.lab(b.about, 17, UIKit.INK2, "text", true); ab.add_theme_constant_override("line_spacing", -2); put(w, ab, 118, 48 if b.name.length() < 18 else 72, 204, 70)
		if done: var s := UIKit.icon("seal", 86); put(w, s, 236, 138, 86, 86); s.rotation = -.2; put(w, UIKit.lab("Стоит и радует", 21, UIKit.GREEN, "hand"), 24, 172); continue
		var need := UIKit.v(2); put(w, need, 20, 128); need.add_child(_need("boards", Game.count("boards"), b.boards)); if b.coins > 0: need.add_child(_need("coin", int(Game.s.coins), b.coins))
		var bt := UIKit.btn("Построить", func(): _go(k), "RedButton", "", 20); bt.disabled = not Game.can_build(k); put(w, bt, 168, 164, 156, 52); if first == null and not bt.disabled: first = bt
func _need(i: String, have: int, n: int) -> Control: var r := UIKit.h(6); r.add_child(UIKit.icon(i, 30)); r.add_child(UIKit.lab("%d из %d" % [mini(have, n), n], 20, UIKit.GREEN if have >= n else UIKit.RED, "head")); return r
func _go(k: String) -> void:
	if not Game.build(k): return
	Sound.play("build_hammer"); await get_tree().create_timer(.35).timeout; Sound.play("build_hammer"); _fill(); refocus()
