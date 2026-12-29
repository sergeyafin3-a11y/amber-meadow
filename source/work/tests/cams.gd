extends RefCounted
# камера при каждом деле: далеко ли уходит взгляд от героя, как далеко отъезжает
var t; var m; var on := false; var off := 0.0; var hi := 0.0; var lo := 99.0; var jump := 0.0; var pl := Vector3.ZERO; var worst := 0.0
func watch() -> void:
	while on:
		await t.get_tree().process_frame
		var p: Vector3 = m.player.wpos(); var d := Vector2(m._look.x - p.x, m._look.z - p.z).length()
		off = maxf(off, d); hi = maxf(hi, m._dist); lo = minf(lo, m._dist); jump = maxf(jump, m._look.distance_to(pl)); pl = m._look
func seg(name: String, f: Callable, lim := 2.6, far := 14.0) -> void:
	await t.wait(.6); off = 0; hi = 0; lo = 99; jump = 0; pl = m._look
	await f.call(); await t.calm(12); await t.wait(1.6)
	var ok := off <= lim and hi <= far
	t.say("%s %-34s взгляд от героя %.1f, камера %.1f–%.1f, шаг кадра %.2f" % ["ok " if ok else "!!!", name, off, lo, hi, jump])
	if not ok: t.fails += 1
func near(n, d := 1.2): m.player.place(n.pos2() + Vector2(d, .3)); m._look = m.player.wpos(); await t.wait(.5)
func run(tt):
	t = tt; m = t.main; await t.wait(1); await t.talk([1]); await t.calm(); for k in ["m_pet","m_feed","m_ride","m_vera","m_plant","met_maya"]: Game.set_flag(k)
	Game.s.errands = {}; Game.s.tack.append("saddle_simple"); Game.set_look(1, {"saddle": "9a5a2c", "shoes": true}); Game.s.debt_paid = 1; Game.s.built["barn2"] = true; Game.give("bone", 3, true); Game.give("apple", 9, true); Game.give("carrot", 5, true); Game.give("boards", 9, true)
	var a = m.active(); on = true; watch()
	a.mode = "still"; a.place(Vector2(-8, 2)); await near(a, 1.6)
	await seg("погладить лошадь", func(): await t.act("Погладить"))
	await seg("почистить", func(): await t.act("Почистить"))
	await seg("угостить", func(): await t.act("Угостить"); await t.wait(.8); await t.press("E"))
	# лошадь далеко, а я со щенком: далеко
	Game.s.dog = {"name": "Бублик", "petted": false, "fed": false}; var dog = m.dog_actor(); dog.mode = "home"; dog.place(Layout.DOGHOUSE + Vector2(2, 2)); m.world.set_built("doghouse", false)
	a.place(Vector2(90, 40)); await near(dog)
	await seg("погладить щенка, лошадь далеко", func(): await t.act("Погладить"))
	await near(dog); await seg("косточка щенку", func(): await t.act("Дать косточку"))
	await near(dog); await seg("щенок гулять со мной", func(): await t.act("Гулять со мной"))
	await seg("свист, лошадь на другом краю", func(): await t.tap("whistle"); await t.wait(6))
	a.mode = "still"; a.place(m.player.pos2() + Vector2(2, 0)); await t.wait(.4)
	await seg("сразу после: погладить лошадь", func(): await t.act("Погладить"))
	await seg("сесть верхом", func(): await t.act("Сесть верхом"), 3.0, 15.6)
	await seg("щенок верхом: домой", func(): await t.act("Домой", true), 4.0, 15.6)
	await seg("слезть", func(): await t.act("Спешиться"), 3.0, 15.6)
	Game.set_quest("goat", 2); m.story._sync_goat(); await t.wait(.3)
	if m.story.goat: a.place(Vector2(-40, -20)); await near(m.story.goat); await seg("почесать козочку", func(): await t.act("Почесать за ушком"))
	Game.set_quest("foal", 1); m.tales.sync(); await t.wait(.3)
	await near(m.tales.foal); await seg("Росинка: из рук", func(): await t.act("Покормить из рук"))
	await near(m.tales.foal); await seg("Росинка: погладить", func(): await t.act("Погладить"))
	for id in ["vera", "arkhip", "leva", "maya"]:
		await near(m.npcs[id], 1.8); await seg("разговор: " + id, func(): await t.act("Поговорить"); await t.wait(.4); await t.talk(); await t.calm())
	await near(m.npcs.vera, 1.8); await seg("лавка Веры", func(): await t.act("Лавка"); await t.wait(1); await t.press("Esc"))
	await near(m.npcs.arkhip, 1.8); await seg("снаряжение", func(): await t.act("Снаряжение"); await t.wait(1); await t.press("Esc"))
	t.goto(Layout.BOARD + Vector2(0, 2)); await seg("чертежи", func(): await t.act("Что построить"); await t.wait(1); await t.press("Esc"))
	t.goto(Vector2(-11, -3)); await seg("блокнот", func(): await t.press("Tab"); await t.wait(.8); await t.press("Esc"))
	Game.set_quest("letters", 1); Game.s.flags["letter"] = 0; m.tales.sync(); t.goto(m.tales.letter_at(0) + Vector2(1.2, 0)); await seg("шкатулка с письмом", func(): await t.act("Открыть"); await t.wait(.3); await t.talk(); await t.calm())
	# сон: утром лошадь рядом с домом, камера с героем
	Game.s.errands = {}; t.goto(Layout.HOUSE + Vector2(0, 6.4)); await seg("сон до утра", func(): await t.act("Отдохнуть"); await t.talk([0]); await t.wait(4), 5.0)
	var h0: float = m._dist; await t.wait(2); t.say("утром камера %.1f, увеличение %.2f" % [m._dist, m.zoom])
	for i in 30: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_WHEEL_DOWN; e.pressed = true; e.factor = 1.0; Input.parse_input_event(e); await t.frames(1)
	await t.wait(2); t.say("колесо до упора: камера %.1f, увеличение %.2f" % [m._dist, m.zoom])
	m.zoom = 1.0; on = false; await t.wait(.3); t.say("ошибок %d" % t.fails)
