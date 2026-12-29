extends RefCounted
# главная история: env C0 первая глава (0..6), C1 последняя, SHOT=1 снимки, SEX=boy
var HS := Array(OS.get_environment("HS").split(",") if OS.has_environment("HS") else ["18"]).map(func(x): return int(x))
var t; var m; var sg; var G; var bad := []; var pic := false; var np := 0; var pre := ""
func ck(ok: bool, s: String): if not ok: bad.append(s); print("!! ", s)
func shot(n: String): if pic: np += 1; await t.shot("/tmp/n/%s%d_%02d_%s.png" % [pre, sg.n() + 1, np, n])
func acts_at(p: Vector2): m.player.place(p); await t.wait(.9 if pic else .35); return m.cur_acts.map(func(a): return a[1])
func press(l: String) -> bool:
	for a in m.cur_acts: if a[1] == l: a[2].call(); return true
	return false
func talks(n := 60):
	for i in n:
		await t.wait(.15)
		if m.talking and not m.holding: await t.talk([0])
		elif not sg.busy and not m.talking: return
func meet(id): m._talk(id); await t.wait(.1); await talks()
func state(): return [sg.n(), sg.ev("ss"), sg.marks().size()]
func hold(nm: String):
	var i := 0; var seen := false; var s0 = state()
	while i < 260:
		i += 1; t._press("act1", m.holding); await t.wait(.2); seen = seen or m.holding
		if m.holding and i in (HS): await shot(nm + "_h%d" % i)
		if seen and not m.holding: break
	t._press("act1", false); ck(seen, "не держится " + nm); await t.wait(.3); await shot(nm + "_end"); await talks(200); await t.wait(1.2); ck(state() != s0, "дело не засчитано " + nm)
func run(tt):
	t = tt; m = t.main; await t.wait(1); await t.talk([1]); await t.wait(1); await t.talk([1]); await t.calm(); sg = m.saga; G = m.get_node("/root/Game"); pic = OS.get_environment("SHOT") == "1"; pre = OS.get_environment("PRE") if OS.has_environment("PRE") else "s"
	var c0 := int(OS.get_environment("C0")); var c1 := int(OS.get_environment("C1")) if OS.has_environment("C1") else 6
	if OS.get_environment("SEX") == "boy": G.s.me.sex = "boy"
	for f in ["m_pet","m_feed","m_ride","m_vera","m_plant"]: G.s.flags[f] = 1
	G.s.coins = 0; G.s.tack.append("saddle_simple"); for q in ["apples","sun","fence","goat"]: G.s.quests[q] = 2
	if c0 > 0: G.set_flag("met_maya"); G.s.cups[G.CUPS[0].id] = 1; G.s.flags["sg"] = c0
	if c0 > 1: G.set_flag("valley_open"); for id in Valley.NEW: G.set_flag("met_" + id)
	if c0 > 3: G.s.cups[G.CUPS[1].id] = 1
	if c0 > 4: G.s.cups[G.CUPS[2].id] = 1
	var s1 := 99
	if OS.has_environment("MK"): G.s.flags["sp"] = range(int(OS.get_environment("MK")))
	if OS.has_environment("SS"): G.s.flags["ss"] = int(OS.get_environment("SS")); s1 = int(OS.get_environment("SE"))
	m.valley.reset(); sg.reset(); await t.wait(.3)
	print("начало: ", m.story.tracker().map(func(x): return x.t))
	for guard in 90:
		if sg.over() or sg.n() > c1 or (s1 < 99 and (sg.ev("ss") > s1 or sg.n() > c0)): break
		var s = sg.step(); var was = state(); var l = sg.line()
		if sg.ev("ss") == 0:
			if l.is_empty(): 
				print("ждём: ", sg.why()); if sg.why() == "grand_ask": G.set_flag("grand_ask"); G.s.debt_paid = 6; G.set_flag("ending"); G.s.cups[G.CUPS[2].id] = 1
				if sg.why() == "cup": G.s.cups[G.CUPS[sg.cur().need.cup].id] = 1
				continue
			print("[%s | %s]" % [l.t, l.h]); if G.next_debt() > 0: G.s.coins = 0
			await meet("maya" if sg.why() == "met_maya" else sg.cur().who); print("— ", sg.cur().name, " ", state()); ck(sg.ev("ss") > 0, "глава не началась")
		elif sg.ripe(): print("[%s]" % l.t); await meet(sg.cur().who)
		else:
			if s.k != "cup": ck(not l.is_empty() and l.t != "", "пустая строка"); print("[%s | %s] %s" % [l.get("t"), l.get("h"), l.get("p")])
			match s.k:
				"talk": await meet(s.to)
				"talks": await meet(s.to.keys().filter(func(x): return not s.to.keys().find(x) in sg.marks())[0])
				"bring": for a in s.it: G.give(a.split("|")[0], int(s.it[a])); await meet(s.to)
				"west": G.set_flag("west_told"); print("   завал ", sg.ev("west_q")); G.set_flag("valley_open"); m.valley.reset(); sg._settle(); G.changed.emit()
				"cup": var gt = m.story._goal(); print("   цель: ", gt.get("t"), " ок ", G.saga_ok(s.i), " нужно ", G.cup_needs(s.i, int(G.s.active))); ck(G.saga_ok(s.i), "кубок закрыт"); ck(s.i == 3 or not G.saga_ok(s.i + 1), "следующий открыт"); G.s.cups[G.CUPS[s.i].id] = 1; sg._settle()
				"go":
					var k = 0; while k in sg.marks(): k += 1
					var p: Vector2 = s.at[k].p; var q := Obstacles.solve(p + Vector2(.6, .9), .35); ck(q.distance_to(p) < 2.0, "точка %d далеко %.1f" % [k, q.distance_to(p)])
					var a = await acts_at(q); await shot("at%d" % k); ck(press(s.at[k].a), "нет действия %s: %s" % [s.at[k].a, str(a)])
					if s.at[k].has("hold"): await hold("d%d" % k)
					else: await t.wait(5.0 if pic else 1.2); await shot("do%d" % k); await talks(200)
				"ride":
					var h = m.active(); h.place(s.pts[0]); m.player.place(s.pts[0] + Vector2(1.4, 0)); await t.wait(.2); if m.player.horse == null: m.player.mount(h)
					await t.wait(1.6); await shot("ride"); ck(press("Поехать под флажками"), "нет поездки " + str(m.cur_acts.map(func(a): return a[1])))
					for q in s.pts:
						if m.tales.ride.is_empty(): break
						ck(not Obstacles.blocked(q, .8), "флажок в препятствии %s" % q); m.player.horse.place(q); m.player.place(q); await t.wait(.12)
					if not m.tales.ride.is_empty(): print("   ride stuck ", m.tales.ride.i); m.tales._end_ride(true)
					m.player.dismount(); await t.wait(.8)
				"scene":
					await acts_at(Obstacles.solve(s.p, .35)); ck(G.is_evening() or press("Осмотреться"), "днём нет подсказки"); G.sun_goal = .97; G.sun = .97; await t.wait(.6); ck(press(s.act), "нет вечера " + str(m.cur_acts.map(func(a): return a[1]))); await t.wait(3.2); await shot("scene"); await talks(400)
		await talks(); if state() == was: ck(false, "застряли %s %s" % [str(was), s.get("k", "-")]); break
	print("конец ", state(), " монет ", G.s.coins, " попона ", "blanket_star" in G.s.tack, " трекер ", m.story.tracker().map(func(x): return x.t))
	if pic: m.view = {}
	print("ИТОГ плохо: ", bad.size(), " ", bad)
