extends RefCounted
var t; var m
func run(tt):
	t = tt; m = t.main; await t.wait(1); await t.talk([1]); await t.calm()
	print("## errands ", m.story._ask_line("vera", {"n": 4, "item": "apple"}))
	for i in 3: Game.next_day(); await t.wait(.2); print("## ", Game.s.errands)
	var h = m.active(); Game.set_look(1, {"saddle": "9a5a2c", "shoes": true}); Game.s.tack.append("saddle_simple"); h.data.level = 9
	for f in ["m_pet","m_feed","m_ride","m_vera","m_plant","met_maya"]: Game.set_flag(f)
	Game.s.cups = {"village": 1, "river": 1}; Game.s.debt_paid = 1; Game.s.coins = 900
	m.player.place(m.npcs.vera.pos2() + Vector2(.3, 1.5)); await t.wait(.3); await t.act("Поговорить"); await t.talk([0]); await t.calm(); print("## q ", Game.s.quests)
	await t.act("Поговорить"); await t.talk([0]); await t.calm(); Game.give("pumpkin", 1); Game.give("apple", 9); Game.give("boards", 5); Game.give("carrot", 5); await t.act("Поговорить"); await t.talk([0]); await t.calm(); await t.act("Поговорить"); await t.talk([0]); await t.calm()
	print("## q ", Game.s.quests, m.story.tracker().map(func(x): return x.t))
	for i in 5:
		m.player.place(m.tales.letter_at(i) + Vector2(0, 1.2)); await t.wait(.4); await t.act("Открыть"); await t.talk(); await t.calm()
	print("## letters ", Game.s.quests, Game.s.tack)
	m.player.place(m.npcs.arkhip.pos2() + Vector2(.3, 1.5)); await t.wait(.3); await t.act("Поговорить"); await t.talk([0]); await t.calm()
	for i in 3:
		m.player.place(m.tales.foal.pos2() + Vector2(0, 1.2)); await t.wait(.4); await t.act("Покормить"); await t.wait(2.5); await t.calm(); Game.next_day(); await t.wait(.3)
	m.player.place(m.npcs.arkhip.pos2() + Vector2(.3, 1.5)); await t.wait(.3); await t.act("Поговорить"); await t.talk([0]); await t.calm(); print("## foal ", Game.s.quests, Game.s.horses.map(func(x): return [x.name, x.level, x.get("foal")]))
	for i in 8: Game.next_day(); await t.wait(.1)
	print("## grown ", Game.s.horses.map(func(x): return [x.name, x.level, x.get("foal")]), m.horses.values().map(func(x): return x.scale.x))
	Game.deed(.9); m.player.place(m.tales.CAMP + Vector2(0, 2)); await t.wait(.5); await t.act("Подойти к огню"); await t.wait(3); await t.talk(); await t.calm(); print("## fire ", Game.s.quests)
	Game.next_day(); m.player.mount(m.active()); m.player.horse.place(m.npcs.maya.pos2() + Vector2(.5, 2)); await t.wait(.5); print("## ", m.cur_acts.map(func(a): return a[1])); await t.act("Ленточки"); await t.wait(.5); await t.talk([0]); await t.calm()
	print("## ride ", m.tales.ride)
	for p in m.tales.ROUTES[m.tales.ride.k]: await t.walk(p, true, 3.0)
	await t.wait(.5); print("## ribbons ", Game.s.flags, m.tales.ride); m.ui.open("book"); await t.wait(1); print("## done, fails ", t.fails)
