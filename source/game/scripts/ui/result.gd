extends UIScreen
func build(a: Variant) -> void:
	can_close = false; var pl: int = a.pl; var c: Dictionary = a.c; var f := frame(720, 600); var g := UIKit.pic("garland", Vector2(1000, 190)); g.position = Vector2(-140, -40); f.add_child(g); panel(f, "Paper", 40, 40, 640, 540); put(f, banner("Тренировка" if c.train else c.name, 460), 130, 12); var cup: bool = pl == 1 and not c.train
	var ic := UIKit.icon("cup_" + c.id if cup else "horseshoe", 210); put(f, ic, 255, 92, 210, 210); ic.pivot_offset = Vector2(105, 190); ic.scale = Vector2(.2, .2); create_tween().tween_property(ic, "scale", Vector2.ONE, .8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if pl == 1:
		for k in 8: var s := UIKit.icon("star", 38); var an := -PI * .95 + PI * .9 * k / 7.0; put(f, s, 341, 200, 38, 38); s.pivot_offset = Vector2(19, 19); s.modulate.a = 0; var t := s.create_tween(); t.tween_interval(.35 + k * .05); t.tween_property(s, "modulate:a", 1.0, .1); t.parallel().tween_property(s, "position", Vector2(341 + cos(an) * 190, 215 + sin(an) * 120), .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	put(f, UIKit.lab(["Первое место!", "Второе место", "Третье место", "Четвёртое место"][clampi(pl - 1, 0, 3)], 40, UIKit.RED if pl == 1 else UIKit.INK, "title", false, 1), 60, 310, 600, 50)
	put(f, UIKit.lab(["Первая на тренировке! Осталось повторить в день скачек." if c.train and Game.s.me.sex == "girl" else "Первый на тренировке! Осталось повторить в день скачек." if c.train else "Кубок твой. Трибуна ещё долго хлопает.", "Совсем рядом с победой. Лошадь довольна, а это главное.", "Хороший заезд. Чистые прыжки сохранят силы для финиша.", "Бывает. Сегодня можно выйти на старт ещё раз."][clampi(pl - 1, 0, 3)] if pl == 1 or int(c.get("puffs", 0)) < 3 else "Лошадь часто сбивала дыхание. Отпускай рывок раньше, чем полоска сил покраснеет.", 22, UIKit.INK2, "it", true, 1), 100, 362, 520, 56)
	var r := UIKit.h(26); r.alignment = 1; 
	if c.gain > 0: var p := UIKit.price(c.gain, 28); p.get_child(1).text = "+" + p.get_child(1).text; r.add_child(p)
	elif not c.train: r.add_child(UIKit.lab("приз сегодня уже получен", 20, UIKit.INK2, "text"))
	r.add_child(UIKit.lab("время " + load("res://scripts/ui/race_hud.gd").clock(a.t), 24, UIKit.INK, "bold")); put(f, r, 100, 432, 520, 40)
	first = UIKit.btn("Отлично" if pl == 1 else "Дальше", func(): close(), "RedButton", "", 24); put(f, first, 260, 486, 200, 60)
