extends RefCounted
func run(t):
	var m = t.main; await t.wait(1); await t.talk([1]); await t.wait(1); await t.talk([1]); await t.calm()
	for f in ["m_pet","m_feed","m_ride","m_vera","m_plant","met_maya"]: Game.set_flag(f)
	Game.s.coins = 2000
	for id in Game.BUILDS: Game.s.built[id] = true; m.world.set_built(id, true)
	for k in ["apple","pumpkin","egg","flour","honey","carrot","millet","sunflower"]: Game.give(k, 9)
	Game.next_day(); await t.wait(.5)
	var acts = func(): return m.cur_acts.map(func(a): return a[1])
	print("## yard ", Game.yard()); print("## nests ", m.yard._nest.map(func(q): return q[0])); print("## track ", m.story.tracker().map(func(x): return x.t))
	for k in m.yard._nest.size(): m.player.place(m.yard._nest[k][0] + Vector2(0, 1.0)); await t.wait(.4); await t.act("Взять яйцо"); await t.wait(2.5); await t.calm()
	print("## eggs ", Game.count("egg"), Game.yard().get("eggs"))
	Game.yard()["honey"] = true; m.player.place(Layout.HIVES + Vector2(0, 1.7)); await t.wait(.4); print("## ", acts.call()); await t.act("Собрать мёд"); await t.wait(2.5); await t.calm()
	m.player.place(Layout.MILL + Vector2(-.3, 2.8)); await t.wait(.4); print("## ", acts.call()); await t.act("Смолоть"); await t.wait(3); await t.calm(); print("## honey ", Game.count("honey"), " flour ", Game.count("flour"), " millet ", Game.count("millet"))
	for id in ["pie_apple","honey_cake","cookie"]:
		m.player.place(Layout.OVEN + Vector2(0, 1.7)); await t.wait(.4); print("## ", acts.call(), m.yard._oven_name()); 
		if id == "pie_apple":
			await t.act("Испечь"); await t.wait(.6); m.ui.top_screen().auto(0); await t.wait(3); await t.calm()
		else: await m.yard.bake(id)
		await t.wait(.3); print("## ", acts.call(), m.yard._oven_name()); Game.yard().bake.t = .2; await t.wait(.6); print("## ", acts.call(), m.story.tracker()[0].t); await t.act("Достать"); await t.wait(3); await t.calm(); print("## got ", id, Game.count(id))
	print("## ", acts.call())
	m.player.place(Layout.STALL + Vector2(0, 1.7)); await t.wait(.4); print("## ", acts.call())
	for i in 3: await t.act("Выложить"); await t.wait(.6); m.ui.top_screen().auto(0) if m.ui.top_screen().has_method("auto") else m.ui.close(); await t.wait(2); await t.calm(); print("## stall ", Game.yard().get("stall"))
	await t.act("Убрать"); await t.wait(.3); print("## stall ", Game.yard().stall, acts.call())
	m.player.place(Layout.WASH + Vector2(0, -.3)); 
	for h in m.horses.values(): h.data["dirt"] = .9
	await t.wait(.4); print("## ", acts.call()); await t.act("Помыть"); await t.wait(1); for i in 60: 
		if not m.yard.washing: break
		await t.wait(.5)
	print("## washed ", m.horses.values().map(func(h): return [h.data.dirt, h.mode, h.pos2()]), m.player.busy, m.talking)
	await t.wait(1); m.player.place(Layout.POND + Vector2(0, 3.6)); await t.wait(.4); print("## ", acts.call()); await t.act("Покормить уток"); await t.wait(3); await t.calm()
	m.player.place(Layout.SWING + Vector2(0, 1.0)); await t.wait(.4); print("## ", acts.call()); await t.act("Покачаться"); await t.wait(2); var top = 0.0
	for i in 200:
		await t.frames(1); var a = m.world.built.swing.get_node("sw").rotation.x; top = maxf(top, absf(a)); if absf(a) < .15: m.yard._pump = true
	print("## swing top ", top); m.yard._off = true; await t.wait(2); print("## off ", m.yard.riding, m.talking, m.player.busy, m.player.pos2())
	var h = m.active(); m.player.mount(h); h.data.level = 6
	for dir in [1, -1]:
		h.place(Vector2(8.5 if dir == 1 else 45.0, 17.7)); await t.wait(.6); print("## ", acts.call()); var key = "right" if dir == 1 else "left"; t._press(key, true); t._press("run", true); var tm = 0.0
		while tm < 9 and (h.pos2().x - (44.0 if dir == 1 else 9.0)) * dir < 0:
			await t.frames(1); tm += .05
			for j in Layout.JUMPS: 
				var dd = (j.x - h.pos2().x) * dir
				if dd > .6 and dd < 2.4 and h.air <= 0: t._press("jump", true); await t.frames(1); t._press("jump", false)
		t._press(key, false); t._press("run", false); print("## run t ", tm, " x ", h.pos2(), " sp ", h.speed, " best ", Game.yard().get("best"), " ", Game.yard().get("rides"), m.yard._run); await t.wait(1)
	m.player.dismount() if m.player.has_method("dismount") else null; await t.wait(1.5)
	Game.give("pie_pumpkin", 3); m.player.place(m.npcs.vera.pos2() + Vector2(.3, 1.4)); await t.wait(.4); print("## ", acts.call()); await t.act("Поговорить"); await t.wait(.5); await t.talk([0]); await t.calm(); print("## friends ", Game.s.get("friends"), Game.yard().get("gifts"), Game.count("pie_pumpkin"))
	var c0 = Game.s.coins; Game.next_day(); await t.wait(.5); print("## next ", Game.yard(), " coins ", Game.s.coins - c0); m.player.place(Layout.STALL + Vector2(0, 1.7)); await t.wait(.4); await t.act("Забрать"); await t.wait(.5); await t.talk([0]); await t.calm(); print("## tin ", Game.s.coins - c0)
	Game.deed(.9); await t.wait(1); m.player.place(Layout.POND + Vector2(0, 4.2)); for i in 40:
		if m.yard._flies.size() > 0: break
		await t.wait(.5)
	print("## eve ", Game.is_evening(), m.yard._flies.size(), " sun ", m.world.sun_t)
	for i in 6:
		for f in m.yard._flies: 
			if not f.got: m.player.place(Vector2(f.n.position.x, f.n.position.z) + Vector2(0, .6)); break
		await t.wait(.2); await t.act("Поймать"); await t.wait(1.6); await t.calm()
	print("## jars ", Game.yard().get("jars"), Game.yard().get("flies"))
	Game.save(); m.start(false, Game.ranch); await t.wait(2); print("## reload ", Game.yard(), " built ", m.world.built.keys().size())
	print("## done, fails ", t.fails)
