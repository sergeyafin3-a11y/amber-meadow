extends RefCounted
func run(t):
	var m = t.main; await t.wait(1.5); await t.talk()
	# бедняк: ни монет, ни семян, ни сена. Заработать на яблоках и досках
	Game.s.coins = 0; Game.s["items"] = {}; for k in ["m_pet","m_feed","m_ride","m_vera"]: Game.set_flag(k)
	t.say(m.story.main_step()); await t.walk(Vector2(-79, 12.2)); await t.act("Потрясти"); await t.calm(); t.say(Game.s["items"])
	Game.s.plots[0].st = "till"; m.garden.redraw(0); await t.walk(m.garden.center(0), false, .3); await t.act("Посадить"); await t.wait(.3); t.say(["без семян", m.ui.is_open(), m.can_move()])
	# вороны и пугало
	for i in 6: Game.s.plots[i].st = "plant"; Game.s.plots[i].crop = "pumpkin"; Game.s.plots[i].grow = 1; Game.s.plots[i].wet = true
	await t.walk(Vector2(-15, -7.2), true, .6); await t.act("Отдохнуть"); await t.talk([0]); await t.wait(1); await t.calm()
	t.say(["вороны", m.crows.size(), Game.s.flags, m.story.tracker().map(func(x): return x.t)])
	for c in m.crows.duplicate(): await t.walk(Vector2(c.position.x, c.position.z), true, 2.0); await t.wait(.3)
	t.say(["прогнали", Game.sun_goal]); 
	Game.s.coins = 30; Game.give("boards", 2, true); await t.walk(Vector2(3.5, 19.6)); await t.act("Что построить"); await t.wait(.6); await t.press("E"); await t.wait(1); await t.press("Esc"); await t.wait(.5); t.say([Game.s.built, m.story.tracker().map(func(x): return x.t)])
	# конь: свист, прыжок через забор, перебор кнопок
	await t.tap("whistle"); await t.until(func(): return m.active().mode == "still", 14); t.say(["свист", m.active().pos2().distance_to(m.player.pos2())])
	for k in ["m_plant"]: Game.set_flag(k)
	t.say(["ошибок", t.fails])
