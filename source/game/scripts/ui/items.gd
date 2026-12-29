extends UIScreen
# Выбор вещи из сумки: ряд лоскутков.
var opts := []
func build(a: Variant) -> void:
	opts = a.o; var cols := mini(opts.size(), 7); var w := maxf(560 if a.t.length() > 34 else 480, cols * 130 + 90.0); var ht := 260.0 + 150 * ((opts.size() - 1) / 7); var f := frame(w, ht); panel(f, "Paper", 0, 0, w, ht); put(f, UIKit.lab(a.t, 25, UIKit.INK, "head", false, 1), 20, 26, w - 40, 32); var hb := grid(7, 12); put(f, hb, (w - cols * 130 + 12) / 2, 76); closer(f, w - 58, 12)
	for i in opts.size(): var c := cell({"icon": opts[i], "name": Game.ITEMS[opts[i]].name, "badge": Game.count(opts[i])}, func(): close(opts[i]), 118, 138); hb.add_child(c); if i == 0: first = c
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.physical_keycode >= KEY_1 and e.physical_keycode < KEY_1 + opts.size(): close(opts[e.physical_keycode - KEY_1]); return
	super(e)
func auto(i: int) -> void: close(opts[i] if i < opts.size() else null)
