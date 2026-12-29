extends UIScreen
# Доска скачек: четыре афиши на верёвке с флажками.
func build(_a: Variant) -> void:
	var f := frame(1236, 640); var gl := UIKit.pic("garland", Vector2(1236, 200)); gl.position = Vector2(0, -34); put(f, banner("Скачки сегодня!" if Game.fair_open() else "Скачки %s" % Game.fair_when(), 520), 358, 0); f.add_child(gl); f.move_child(gl, 0); closer(f, 1190, 8).move_to_front.call_deferred()
	var h: Variant = main.player.horse.data if main.player.horse else null
	for i in 4:
		var c: Dictionary = Game.CUPS[i]; var x := 4 + i * 309.0; var why: String = Game.cup_short(i, int(h.id) if h else -1); var day := Game.fair_open(); var tr: bool = Game.can_train(int(h.id) if h else -1) == ""; var pz: Array = Game.prizes(i); var won: bool = int(Game.s.cups.get(c.id, 0)) > 0; var w := Control.new(); put(f, w, x, 112, 300, 510); w.pivot_offset = Vector2(150, 0); w.rotation = [-.01, .006, -.005, .011][i]
		panel(w, "Paper", 0, 0, 300, 510); var pg := UIKit.pic("peg", Vector2(30, 50)); pg.position = Vector2(135, -26); w.add_child(pg)
		var ic := UIKit.icon("cup_" + c.id, 132); put(w, ic, 84, 26, 132, 132); if won: var s := UIKit.icon("seal", 74); put(w, s, 196, 92, 74, 74); s.rotation = .2
		put(w, UIKit.lab(c.name, 25, UIKit.INK, "head", false, 1), 10, 164, 280, 34); put(w, UIKit.lab(c.about, 17, UIKit.INK2, "text", true, 1), 22, 200, 256, 48)
		var inf := UIKit.h(8); inf.alignment = 1; inf.add_child(UIKit.icon("flag", 26)); inf.add_child(UIKit.lab("%d м" % (roundi(Course.get_course(i).length / 10.0) * 10), 19, UIKit.INK, "bold")); inf.add_child(UIKit.gap(4)); inf.add_child(UIKit.icon("fence", 26)); inf.add_child(UIKit.lab("%d %s" % [Course.get_course(i).hard(), UIKit.plural(Course.get_course(i).hard(), "препятствие", "препятствия", "препятствий")], 19, UIKit.INK, "bold")); put(w, inf, 10, 256, 280, 30); put(w, UIKit.stitch(), 24, 290, 252, 12)
		for k in 4: var pr := UIKit.v(0); pr.add_child(UIKit.lab("%d место" % (k + 1), 14, UIKit.INK2, "bold", false, 1)); pr.add_child(UIKit.price(pz[k], 17 if pz[0] < 1000 else 15)); put(w, pr, 19 + k * 66, 304, 64, 56)
		put(w, UIKit.stitch(), 24, 366, 252, 12); var ok := why == ""
		var note := UIKit.h(8); note.alignment = 1; note.add_child(UIKit.icon("check" if ok else "lock", 26)); var nl := UIKit.lab((("Скачки %s" % Game.fair_when()) if not day else "Можно ещё раз" if won else "Всё готово к старту") if ok else why, 18, UIKit.GREEN if ok else UIKit.RED, "bold", true); nl.custom_minimum_size.x = 206; nl.vertical_alignment = 1; note.add_child(nl); put(w, note, 24, 374, 252, 50)
		var b := UIKit.btn("На старт", func(): close(i), "RedButton", "", 23) if day and (ok or not tr) else UIKit.btn("Тренировка", func(): close(i + 10), "Button", "", 23); b.disabled = not (tr or day and ok); put(w, b, 50, 440, 200, 54); if not b.disabled and (first == null or day and ok): first = b
	var fav := Game.horse(int(Game.s.active)); var who := "Чтобы выйти на старт, приезжай верхом" if h == null else "Скачет %s, уровень %d" % [h.name, int(h.level)]
	if h != null and int(h.id) != int(fav.get("id", 0)): who += ". Любимица, %s, сегодня отдыхает" % fav.get("name", "")
	put(f, UIKit.halo(UIKit.lab(who, 22, UIKit.CREAM, "bold", false, 1)), 318, 612, 600, 30)
	var st := UIKit.halo(UIKit.lab("Приз один за день, но пробовать можно, пока не победишь" if Game.fair_open() else "А пока трасса свободна: на тренировке нет призов, зато лошадь учится", 20, UIKit.CREAM, "bold", false, 1)); put(f, st, 218, 640, 800, 26)
	put(f, foot([["E", "на старт"], ["Esc", "выйти"]]), 24, 638)
func auto(i: int) -> void: close(i if i < 4 and Game.fair_open() and main.player.horse and Game.cup_blocker(i, int(main.player.horse.data.id)) == "" else null)
