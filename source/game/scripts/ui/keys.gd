extends UIScreen
func build(_a: Variant) -> void:
	var f := frame(640, 640); panel(f, "Paper", 0, 30, 640, 610); put(f, banner("Управление", 360), 140, 0); closer(f, 582, 40); var y := 100
	for r in [[["W", "A", "S", "D"], "идти или ехать, стрелки тоже"], [["Shift"], "бежать, верхом галоп" + (": нажми один раз" if Sound.run_lock else "")], [["Пробел"], "прыжок, пешком и верхом"], [["E", "F", "R", "C"], "дела рядом с тобой"], [["Q"], "свистнуть лошади или табуну"], [["Tab"], "блокнот: задания, табун, сумка, карта"], [["M"], "карта; щелчок по домику вернёт домой"], [["Esc"], "передышка"]]:
		var h := UIKit.h(5); for k in r[0]: h.add_child(ui.keycap(k, 38))
		h.alignment = 2; put(f, h, 30, y, 210, 40); var l := UIKit.lab(r[1], 21, UIKit.INK, "text"); put(f, l, 262, y + 4); y += 49
	put(f, UIKit.lab("Колесо мыши приближает. Кнопки на экране тоже нажимаются.", 18, UIKit.INK2, "it", false, 1), 20, y + 4, 600, 26); first = UIKit.btn("Понятно", func(): close(), "RedButton"); put(f, first, 130, 552, 160, 52)
	if not main.in_title: put(f, UIKit.btn("Показать обучение", func(): ui.close(); main.ui.hud.lesson.begin(true), "Button", "", 20), 308, 552, 230, 52)
