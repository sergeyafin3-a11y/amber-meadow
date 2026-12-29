extends UIScreen
# Что испечь: четыре карточки, на каждой видно, чего хватает.
const FROM := {"apple": "сад или лавка", "egg": "курятник или лавка", "flour": "ветряк или лавка", "pumpkin": "грядки", "honey": "пасека", "carrot": "грядки", "millet": "грядки"}
func build(_a: Variant) -> void:
	var f := frame(1120, 470); panel(f, "Board", 0, 36, 1120, 424); put(f, banner("Летняя печь", 400), 360, 0); closer(f, 1068, 6); var left := Yard.BAKES - int(Game.yard().get("baked", 0))
	put(f, UIKit.halo(UIKit.lab("Сегодня в печь ещё %s" % ["", "один раз", "два раза", "три раза"][clampi(left, 1, 3)], 20, UIKit.CREAM, "hand"), UIKit.DARK, 6), 40, 66)
	var g := grid(4, 14); put(f, g, 34, 100); var ids := Yard.RECIPES.keys()
	for id in ids:
		var r: Dictionary = Yard.RECIPES[id]; var it: Dictionary = Game.ITEMS[id]; var ok: bool = Yard.can(id); var c := UIKit.box("Kraft"); c.add_theme_stylebox_override("panel", PatchBox.make("paper_s", 70, 70, Vector4.ZERO, 4)); c.custom_minimum_size = Vector2(252, 336); g.add_child(c); var w := Control.new(); c.add_child(w)
		var ic := UIKit.icon(id, 96); put(w, ic, 78, 14, 96, 96); if not ok: ic.modulate = Color(.88, .84, .8, .8)
		put(w, UIKit.lab(it.name + (" ×%d" % r.n if r.n > 1 else ""), 21 if r.n == 1 else 18, UIKit.INK, "head", true, 1), 8, 112, 236, 30); var y := 152.0
		for k in r.need:
			var have := Game.count(k); put(w, UIKit.icon(k, 34), 20, y, 34, 34); put(w, UIKit.lab("%d из %d" % [mini(have, r.need[k]), r.need[k]], 19, UIKit.GREEN if have >= r.need[k] else UIKit.RED, "head"), 62, y + 4)
			if have < r.need[k]: put(w, UIKit.lab(FROM[k], 16, UIKit.INK2, "hand"), 122, y + 7)
			y += 38
		var b := UIKit.btn("В печь", func(): close(id), "RedButton", "", 20); b.disabled = not ok; put(w, b, 46, 274, 160, 48); if first == null and ok: first = b
	put(f, foot([["E", "испечь"], ["Esc", "выйти"]]), 24, 468)
func auto(i: int) -> void: close(Yard.RECIPES.keys()[i] if i < Yard.RECIPES.size() else null)
