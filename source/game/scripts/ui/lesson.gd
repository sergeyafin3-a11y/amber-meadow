extends Control
# Маленькое обучение: карточка сверху, один шаг за раз. Шаг хранится в Game.s.flags.lesson (1..8), 0 или нет: выключено.
var ui
var main
var box: PanelContainer
var _step := 0
var _t := 0.0
var _done := false
var _run := false
var _hop := false
const STEPS := [ # что сделать, клавиши, заголовок, пояснение
	["move", [["W", "A", "S", "D"]], "Пройдись немного", "Стрелки тоже подойдут"],
	["run", [["Shift"], ["Пробел"]], "Пробегись и подпрыгни", "Shift держи на ходу, пробел нажми один раз"],
	["pet", [["E"]], "Погладь лошадь", "Подойди к ней поближе, появится подсказка"],
	["feed", [["R"]], "Угости её", "Ладонь с угощением прямо к губам"],
	["ride", [["F"]], "Сядь верхом", "Встань сбоку от лошади. Слезть можно той же кнопкой"],
	["gallop", [["Shift"], ["Пробел"]], "Проскачи и прыгни верхом", "Через низкий забор тоже можно"],
	["whistle", [["F"], ["Q"]], "Слезь, отойди и свистни", "Лошадь прибежит к тебе откуда угодно"],
	["book", [["Tab"]], "Открой блокнот", "Там задания, табун, сумка и карта. Щелчок по домику на карте вернёт домой"]]
var _seen := {}
func setup(u) -> void:
	ui = u; main = u.main; mouse_filter = MOUSE_FILTER_IGNORE; UIKit.full(self)
	Game.changed.connect(func(): _sync.call_deferred())
func step() -> int: return int(Game.s.get("flags", {}).get("lesson", 0))
func begin(again := false) -> void: Game.s.flags["lesson"] = 1; Game.s.flags["lesson_again"] = again; Game.touch(); _sync()
func stop() -> void: Game.s.flags["lesson"] = 0; Game.touch(); _sync(); Sound.play("page_turn", -8)
func _sync() -> void:
	if step() == _step: return
	_step = step(); _t = 0; _run = false; _hop = false; _done = false
	if box: box.queue_free(); box = null
	if _step < 1 or _step > STEPS.size(): return
	_seen = main.story.seen.duplicate(); var d: Array = STEPS[_step - 1]; box = UIKit.box("Paper"); add_child(box); var v := UIKit.v(4); box.add_child(v); var r := UIKit.h(14); v.add_child(r)
	for g in d[1]: var k := UIKit.h(4); r.add_child(k); for c in g: k.add_child(ui.keycap(c, 40))
	var tv := UIKit.v(0); r.add_child(tv); tv.add_child(UIKit.lab(d[2], 25, UIKit.RED, "head")); tv.add_child(UIKit.lab(d[3], 18, UIKit.INK, "text"))
	var b := UIKit.h(8); v.add_child(b); b.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in STEPS.size(): var h := UIKit.icon("heart" if i < _step - 1 else "heart_empty", 17); b.add_child(h)
	b.add_child(UIKit.gap(10))
	if Game.flag("lesson_again"): var nx := UIKit.btn("Дальше", func(): if not _done: _done = true; _next(), "Button", "", 15); nx.focus_mode = FOCUS_NONE; b.add_child(nx)
	var s := UIKit.btn("Пропустить обучение", stop, "Button", "", 15); s.focus_mode = FOCUS_NONE; b.add_child(s)
	box.reset_size(); _place(); UIKit.pop(box)
func _place() -> void: if box: box.position = Vector2((size.x - box.size.x) / 2, 14); box.pivot_offset = box.size / 2
func _process(dt: float) -> void:
	if box: box.visible = not main.race.on
	if _step == 0 or _step > STEPS.size() or box == null or not is_visible_in_tree(): return
	_place(); var pl = main.player; var ok := false; var k: String = STEPS[_step - 1][0]; var again := Game.flag("lesson_again")
	var did := func(e: String) -> bool: return int(main.story.seen.get(e, 0)) > int(_seen.get(e, 0))
	match k:
		"move":
			if pl.input_dir() != Vector2.ZERO and main.can_move(): _t += dt
			ok = _t > 1.0
		"run":
			if pl.horse == null and pl.speed > 4.6: _run = true
			if pl.horse == null and pl.air > 0: _hop = true
			ok = _run and _hop
		"gallop":
			if pl.horse and pl.horse.speed > 6.5: _run = true
			if pl.horse and pl.horse.air > 0: _hop = true
			ok = _run and _hop
		"pet": ok = did.call("pet") or not again and Game.flag("m_pet")
		"feed": ok = did.call("feed") or not again and Game.flag("m_feed")
		"ride": ok = pl.horse != null
		"whistle": ok = did.call("whistle")
		"book": ok = Game.flag("h_book") if not again else main.ui.stack.size() > 0
	if not again and (k in ["move", "run"] and (Game.flag("m_pet") or pl.horse) or k in ["gallop", "whistle"] and Game.flag("m_vera")): ok = true # уже занялся делом: не держать карточку
	if ok and not _done: _done = true; _next()
func _next() -> void:
	Sound.play("harvest_pop", -6); var n := _step; await get_tree().create_timer(.7).timeout
	if step() != n: return
	if n < STEPS.size(): Game.s.flags["lesson"] = n + 1; Game.touch(); _sync(); return
	Game.s.flags["lesson"] = 0; Game.touch(); _sync(); Sound.play("quest_done", -4); main.sparkle(main.player.wpos() + Vector3(0, 2, 0)); Game.toast.emit("Вот и всё обучение! Следуй за стрелкой: она ведёт к текущему делу" if Game.flag("m_vera") else "Вот и всё обучение! Теперь садись верхом и поезжай в деревню к Вере, стрелка покажет дорогу", "star")
