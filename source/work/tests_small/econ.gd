extends RefCounted
func run(t):
	var m = t.main; await t.wait(1); await t.talk([1]); await t.wait(1); await t.talk([1]); await t.calm()
	var G = m.get_node("/root/Game"); var St = load("res://scripts/store.gd"); var j0 = JSON.parse_string(FileAccess.get_file_as_string("/tmp/s/farm_save.json")); var o = j0.get("s", j0)
	for q in [[0, {}, []], [1, {"village": 1}, []], [2, {"village": 1, "river": 1}, ["letters"]], [3, {"village": 1, "river": 1, "valley": 1}, ["ending", "grand_ask", "valley_done"]], [3, {"village": 1, "river": 1, "valley": 1, "grand": 1}, ["ending", "grand_ask", "valley_done", "grand_done"]]]:
		var j = JSON.parse_string(JSON.stringify(j0)); var s = j.get("s", j); s.erase("econ"); s.debt_paid = q[0]; s.cups = q[1]
		for k in q[2]: s.flags[k] = true
		for k in ["hens"]: s.built[k] = true
		for k in ["m_pet", "m_feed", "m_ride", "m_vera", "m_plant"]: s.flags[k] = true
		if not "saddle_simple" in s.tack: s.tack.append("saddle_simple")
		for x in s.horses: x.look.saddle = "4e3024"; x.look.shoes = true; x.level = 9
		St.put(G.ranch, JSON.stringify(j)); m.start(false, G.ranch); await t.wait(1.0)
		print("old ", q[0], " -> ", G.s.debt_paid, " left ", G.debt_left(), " coins ", G.s.coins, "=", s.coins, " sheets ", [G.sheet_open(0), G.sheet_open(1), G.sheet_open(2)], " cups ", range(4).map(func(i): return G.cup_blocker(i, int(G.s.active)))); print("    ", m.story.main_step().t, " | ", m.story.main_step().h)
		G.save(); m.start(false, G.ranch); await t.wait(.6); print("    again ", G.s.debt_paid)
	G.new_game(); G.ranch = "x9"; var h = G.horse(1); G.s.tack.append("saddle_simple"); h.look.saddle = "4e3024"; h.look.shoes = true; h.level = 3
	for k in ["m_pet", "m_feed", "m_ride", "m_vera", "m_plant"]: G.set_flag(k)
	for step in 30:
		var g = m.story.main_step(); print(step, " | ", g.t, " | ", g.h)
		if g.t.begins_with("Собери"): G.s.coins += G.next_debt()
		elif g.t.begins_with("Внеси"): G.pay_debt()
		elif g.t.begins_with("Подготовь"): h.level += 1
		elif g.t.begins_with("Выиграй"): G.s.cups[G.CUPS.filter(func(c): return int(G.s.cups.get(c.id, 0)) == 0)[0].id] = 1
		elif g.t.begins_with("Истории"): G.s.flags["ch_asya"] = int(G.s.flags.get("ch_asya", 0)) + 4; G.s.flags["valley_open"] = true
		elif g.t.begins_with("Обрадуй"): G.set_flag("ending")
		elif g.t.begins_with("Загляни"): G.set_flag("grand_ask" if not G.flag("grand_ask") else "grand_done")
		else: break
	G.s["items"]["carrot"] = 25; var c0 = G.s.coins; print("sum25 ", G.sell_sum("carrot", 25)); G.sell("carrot", 7); G.sell("carrot", 18); print("got ", G.s.coins - c0, " one now ", G.sell_one("carrot")); G.next_day(); print("next day ", G.sell_one("carrot"), " market ", G.s.market.map(func(x): return [x.name, x.price, x.get("talent", "")]))
	print("XP ", range(1, 10).map(func(l): return G.need_xp(l)), " ", range(1, 10).reduce(func(a, l): return a + G.need_xp(l), 0))
