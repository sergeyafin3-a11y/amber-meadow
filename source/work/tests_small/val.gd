extends RefCounted
# логика долины: завал, четыре жителя, все главы, праздник
var t; var m; var v; var bad := []
func ck(ok: bool, s: String): if not ok: bad.append(s); print("!! ", s)
func acts_at(p: Vector2, horse := false): 
	m.player.place(p); await t.wait(.35); return m.cur_acts.map(func(a): return a[1])
func press(l: String) -> bool:
	for a in m.cur_acts: if a[1] == l: a[2].call(); return true
	return false
func talks(n := 60): # дождаться конца разговоров, выбирая первый ответ
	for i in n:
		await t.wait(.15)
		if m.talking: await t.talk([0])
		elif not v.busy: return
func pull(k): # держим клавишу, пока куча не разобрана
	for i in 400:
		t._press("act1", m.holding); await t.wait(.25)
		if v.ev("west_pull") > k: break
	t._press("act1", false); print("## куча ", k, " ", v.ev("west_pull")); await t.wait(.5); await talks(200)
func meet(id): m._talk(id); await t.wait(.1); await talks()
func run(tt):
	t = tt; m = t.main; await t.wait(1); await t.talk([1]); await t.wait(1); await t.talk([1]); await t.calm(); v = m.valley; m.get_node("/root/Game").s.flags["sg"] = 7
	var G = m.get_node("/root/Game")
	for f in ["m_pet","m_feed","m_ride","m_vera","m_plant","met_maya"]: G.s.flags[f] = 1
	G.s.tack.append("saddle_simple"); for q in ["apples","sun","fence","goat"]: G.s.quests[q] = 2
	G.s.cups[G.CUPS[0].id] = 1; for q in ["letters","fire","foal"]: G.s.quests[q] = 2
	G.set_flag("west_told"); v._find()
	print("tracker ", v.tracker().map(func(x): return x.t))
	for k in 3:
		m.active().place(v.PILES[k] + Vector2(6, 1)); await acts_at(v.PILES[k] + Vector2(2.8, 0)); print(k, " ", m.cur_acts.map(func(a): return a[1])); ck(press(["Привязать верёвку", "Поддеть валун жердью", "Снять камни с бревна"][k]), "нет верёвки %d" % k); await pull(k)
	ck(v.opened(), "долина не открылась"); 
	for id in v.NEW: await meet(id); ck(G.flag("met_" + id), "не знаком " + id)
	print("tracker ", v.tracker().map(func(x): return x.t))
	for round in 60:
		G.s.day += 1; G.s.errands = {}; G.day_started.emit(0); await t.wait(.1); var moved := false
		for id in v.FOLK:
			if v.cur(id).is_empty(): continue
			for guard in 14:
				if v.cur(id).is_empty() or v.ev("cd_" + id) == int(G.s.day): break
				var s = v.step(id); var c0 = [v.ev("ch_" + id), v.ev("cs_" + id), v.marks(id).size()]
				if v.ripe(id): await meet(id)
				elif s.is_empty():
					if not v.can(id): break
					await meet(id); print("d", G.s.day, " ", id, ": ", v.cur(id).get("name", "?"))
				else:
					ck(not v.line(id).is_empty() and v.line(id).t != "", "пустая строка " + id)
					match s.k:
						"bring":
							for a in s.it: G.give(a.split("|")[0], int(s.it[a]))
							await meet(id)
						"talk": await meet(s.to)
						"go":
							if s.get("boat", false) and not v.on_isle: await acts_at(Layout.PIER + Vector2(1, 5.4)); ck(press("На островок"), "нет лодки: %s" % str(m.cur_acts.map(func(a): return a[1]))); await t.wait(1); await talks(300); ck(v.on_isle, "не на острове")
							for k in s.at.size():
								if k in v.marks(id): continue
								var p: Vector2 = s.at[k].p; var q := Obstacles.solve(p + Vector2(0, 1.0), .35); ck(q.distance_to(p) < 2.3, "%s точка %d далеко %.1f" % [id, k, q.distance_to(p)])
								await acts_at(q); ck(press(s.at[k].a), "нет действия %s %s: %s" % [id, s.at[k].a, str(m.cur_acts.map(func(a): return a[1]))]); await t.wait(.5); await talks(200)
							if v.on_isle: await acts_at(v.ISLE); ck(press("Плыть обратно"), "нет обратно"); await t.wait(1); await talks(300)
						"fish":
							await acts_at(Layout.PIER + Vector2(0, 9.2)); if s.get("old", false): G.sun_goal = .97; G.sun = .97; await t.wait(.3)
							ck(press("Порыбачить"), "нет рыбалки " + str(m.cur_acts.map(func(a): return a[1]))); var n0 = v.ev("cs_" + id)
							for i in 1800:
								await t.wait(.1)
								if not v.fishing: break
								if i > 5 and v.ev("cs_" + id) != n0: v._out = true
								if v.test_dip > .15: v._hit = true
							await talks(100)
						"ride":
							var h = m.active(); h.place(s.pts[0]); m.player.place(s.pts[0] + Vector2(1.4, 0)); await t.wait(.2); if m.player.horse == null: m.player.mount(h)
							await t.wait(1.4); var ok := press("Начать"); ck(ok, "нет Начать " + id + str(m.cur_acts.map(func(a): return a[1])))
							if ok:
								for q in s.pts: 
									if m.tales.ride.is_empty(): break
									m.player.horse.place(q); m.player.place(q); await t.wait(.12)
								if not m.tales.ride.is_empty(): print("   ride stuck at ", m.tales.ride.i); m.tales._end_ride(true)
							m.player.dismount(); await t.wait(.8)
						"herd":
							for k in 3:
								for j in 5: if v.strays.has(k) and v.strays[k].mode == "flee": v._lure(k)
								v.strays[k].place(Layout.FOLD.get_center() + Vector2(12, k)); await t.wait(.3)
						"eve":
							G.sun_goal = .97; G.sun = .97; await acts_at(Obstacles.solve(s.p, .35)); await t.wait(.3); ck(press(s.act), "нет вечера " + id + str(m.cur_acts.map(func(a): return a[1]))); await t.wait(1); await talks(400)
						"tame":
							G.give("apple", 1); await acts_at(v.dymka.pos2() + Vector2(0, 1.6)); ck(press("Протянуть яблоко"), "нет яблока"); await t.wait(1); await talks(200); if v.step(id) == s: moved = true; break
				await talks(); var c1 = [v.ev("ch_" + id), v.ev("cs_" + id), v.marks(id).size()]
				if c0 == c1: ck(false, "застряли %s шаг %s" % [id, str(s.get("k", "итог"))]); break
				moved = true
		if v.FOLK.all(func(x): return v.cur(x).is_empty()): print("всё пройдено, день ", G.s.day); break
		if not moved and round > 3: ck(false, "нет движения"); break
	print("flags ", G.flag("rod"), G.flag("boat"), G.flag("sheep"), G.flag("cloud"), G.flag("dymka"), G.flag("feast"), " coins ", G.s.coins, " horses ", G.s.horses.map(func(h): return h.name))
	m.start(false, G.ranch); await t.wait(1.5); ck(Obstacles.west, "west после загрузки"); print("## done, fails ", bad.size())
