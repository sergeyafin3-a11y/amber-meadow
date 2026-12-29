extends RefCounted
func run(t):
	var m = t.main; await t.wait(1); await t.talk([1]); await t.calm(); for k in ["m_pet","m_feed","m_ride","m_vera","m_plant","met_maya"]: Game.set_flag(k)
	Game.s.tack.append("saddle_simple"); Game.s.errands = {}
	m.player.place(Obstacles.solve(m.npcs.arkhip.pos2() + Vector2(1.4, .8), .3)); await t.wait(.6); t.say(["одна лошадь", m.cur_acts.map(func(a): return a[1])])
	Game.s.coins = 1000; var p0 = int(Game.s.market[0].price); var nm = Game.s.market[0].name; Game.buy_horse(0); await t.wait(.5); var h = Game.s.horses[1]; t.say(["купили", nm, p0, "продать", Game.sell_price(h)]); if Game.sell_price(h) >= p0: t.bad("перепродажа выгодна")
	for w in ["Гроза"]: var g = Game.s.wild[0]; Game.s.wild.erase(g); Game.add_horse(g); g.level = 6; g.trust = 100; g.look.saddle = "9a5a2c"; g.look.shoes = true
	for i in 2: Game.add_horse(Game.make_horse(["Клён", "Мята"][i], "bay", 20))
	await t.wait(1); t.say(Game.s.horses.map(func(x): return [x.name, x.level, Game.sell_price(x), Game.can_sell(x)])); var c0 = Game.s.coins
	m.player.place(Obstacles.solve(m.npcs.arkhip.pos2() + Vector2(1.4, .8), .3)); await t.wait(.6); t.say(m.cur_acts.map(func(a): return a[1])); await t.shot("/tmp/s/s1.png")
	await t.act("Продать"); await t.wait(1.5); await t.shot("/tmp/s/s2.png"); await t.talk([1, 0]); await t.wait(1.6); await t.talk(); await t.calm(); t.say(["монеты", c0, Game.s.coins, Game.s.horses.map(func(x): return x.name), m.horses.keys(), "свободен", m.can_move()]); await t.shot("/tmp/s/s3.png")
	await t.act("Продать"); await t.talk([3 - 1 + 1]); await t.calm(); t.say(["передумали", Game.s.horses.size()])
	Game.save(); Game.load_game(); await t.wait(1); t.say(["загрузка", Game.s.horses.map(func(x): return x.name), Game.s.sold, Game.s.coins])
	Game.restock_market(); t.say(Game.s.market.map(func(x): return x.name))
