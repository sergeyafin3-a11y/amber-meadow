extends RefCounted
# полная игра ботом: только нажатия
var t; var m; var log := {}; var day0 := 0.0
func S(): return Game.s
func h(): return Game.horse(int(Game.s.active))
func mark(k): if not log.has(k): log[k] = [int(Game.s.day), t.clock, h().level, Game.s.coins]; t.say("★ %s | день %d ур %d монет %d" % [k, Game.s.day, h().level, Game.s.coins])
func st(x): t.say("%s | д%d солнце %.2f монет %d ур %d xp %.0f дов %d | %s" % [x, Game.s.day, Game.sun_goal, Game.s.coins, h().level, h().xp, h().trust, m.story.main_step().t])
func on(b := true): # сесть или слезть
	if b == (m.player.horse != null): return
	if not b: await t.act("Спешиться"); await t.wait(.2); return
	var a = m.active()
	if a.pos2().distance_to(m.player.pos2()) > 7: await t.tap("whistle"); await t.until(func(): return a.mode == "still", 14)
	await near_horse(); await t.act("Сесть"); await t.calm()
func near_horse():
	var a = m.active()
	for i in 4:
		await t.walk(a.pos2() + a.fwd() * .6 + Vector2(cos(a.yaw), -sin(a.yaw)) * .95 * (1 if i % 2 == 0 else -1), false, .5)
		if m.cur_acts.any(func(x): return x[1] == "Сесть верхом"): return
func care():
	await on(false); await near_horse()
	if not h().petted: await t.act("Погладить"); await t.calm()
	if not h().groomed: await t.act("Почистить"); await t.calm()
	for i in 3:
		if int(h().treats) >= 3 or Game.TREATS.keys().filter(func(k): return Game.count(k) > 0).is_empty(): break
		await t.act("Угостить"); await t.wait(.3)
		if m.ui.is_open():
			var o = m.ui.top_screen().opts; var best = 0
			for k in o.size(): if Game.TREAT_XP[o[k]] > Game.TREAT_XP[o[best]] and Game.count(o[k]) > 0: best = k
			await t.press(str(best + 1))
		await t.wait(.3); await t.calm()
func see(id, picks := []):
	var n = m.npcs[id]
	if n.pos2().distance_to(m.player.pos2()) > 2.4: await t.walk(n.pos2() + Vector2(.3, 1.7), true, 1.0)
	if not m.cur_acts.any(func(a): return a[1] == "Поговорить"): await t.wait(.6); await t.walk(n.pos2() + Vector2(.3, 1.4), false, 1.0)
	if not await t.act("Поговорить"): return
	await t.talk(picks); await t.calm()
func plot(i): var c = m.garden.center(i); return c
func garden(crop := "", lim := 8):
	await on(false)
	var n = 0
	for i in 24:
		var p = Game.s.plots[i]
		if n >= lim and p.st != "plant": continue
		if p.st == "grass": continue
		for k in 5:
			var v = m.garden.verb(i)
			if v == "": break
			if v == "Посадить" and Game.CROPS.keys().filter(func(c): return Game.count("seed_" + c) > 0).is_empty(): break
			var c = plot(i)
			if m.garden.at(m.player.pos2() + m.player.fwd() * .55) != i: await t.walk(c + Vector2(0, .2), false, .45)
			if not m.cur_acts.any(func(a): return a[1] == v): await t.walk(c, false, .3)
			await t.act(v, k > 0); await t.wait(.15)
			if m.ui.is_open(): await t.press("1"); await t.wait(.2)
			await t.calm(4)
		if p.st == "plant": n += 1
func sleep():
	await on(false); await t.walk(Vector2(-15, -7.2), true, .6)
	await t.act("Лечь" if Game.is_evening() else "Отдохнуть"); await t.talk([0]); await t.wait(.5); await t.calm(30); st("утро")
func sell(keep := {}):
	await t.act("Лавка"); await t.wait(.3); await t.click("Продать"); await t.wait(.2)
	for k in ["carrot", "millet", "pumpkin", "sunflower", "apple"]:
		var n = Game.count(k) - keep.get(k, 0)
		if n <= 0: continue
		var s = m.ui.top_screen(); s._pick(k); await t.wait(.1)
		for j in n - 1: await t.click("+")
		await t.click("Продать " + "%s за" % "") if false else await t.click("Продать:")
		await t.wait(.1)
	await t.press("Esc"); await t.wait(.4); await t.calm()
func buy(d):
	await t.act("Лавка"); await t.wait(.3)
	for k in d:
		var s = m.ui.top_screen(); s._pick(k); await t.wait(.1)
		for j in d[k] - 1: await t.click("+")
		await t.click("Купить:"); await t.wait(.1)
	await t.press("Esc"); await t.wait(.4); await t.calm()
func errands():
	for id in m.story.WANTS:
		var e = Game.s.get("errands", {}).get(id)
		if e == null or int(e.st) == 2: continue
		if int(e.st) == 0 and (e.to != "" or Game.count(e.item) >= int(e.n)): await on(); await see(id, [0])
	for id in Game.s.get("errands", {}):
		var e = Game.s.errands[id]
		if int(e.st) == 1 and e.to != "": await on(); await see(e.to, [0])
		elif int(e.st) == 1 and Game.count(e.item) >= int(e.n): await on(); await see(id, [0])
func race(i) -> int:
	await on(); await see("maya"); 
	if not await t.act("Скачки"): return 0
	await t.wait(.6); await t.press("E"); await t.wait(.3)
	if m.race.on and m.race.cup != i: t.bad("не тот кубок")
	if not m.race.on: t.bad("скачки не начались " + Game.cup_blocker(i, int(h().id))); await t.press("Esc"); return 0
	var held = {}; var R = m.race; var t0 = t.clock; var pl = m.player
	while R.on and not R.riders.is_empty() and R.riders[0].done == 0.0 and t.clock - t0 < 260:
		var p = pl.horse.pos2(); var a = R.ang(p); var tgt = R.pt(a + .2, 1.0); var d = (tgt - p).normalized(); var want = {}
		if d.x > .38: want.right = 1
		if d.x < -.38: want.left = 1
		if d.y > .38: want.down = 1
		if d.y < -.38: want.up = 1
		if pl.energy > .35 or (held.has("run") and pl.energy > .05): want.run = 1
		for k in held.keys(): if not want.has(k): t._press(k, false); held.erase(k)
		for k in want: if not held.has(k): t._press(k, true); held[k] = 1
		for hd in R.hurdles:
			var g = wrapf(hd.a - a, -PI, PI)
			if g > 0 and p.distance_to(R.pt(hd.a)) < 4.4 and pl.horse.air <= 0: t.tap("jump")
		await t.frames(1)
	for k in held: t._press(k, false)
	var place = R.place_of(R.riders[0]) if not R.riders.is_empty() else 9; var tm = R.clock
	t.say("заезд %d: место %d, время %.1f, чистых %d, соперники %s" % [i, place, tm, R.combo, R.riders.slice(1).map(func(r): return "%s %.2f" % [r.name, r.prog / TAU])])
	await t.until(func(): return m.ui.top_screen() != null, 8); await t.wait(1.2); await t.press("E"); await t.wait(.6); await t.talk(); await t.calm()
	return place
func run(tt):
	t = tt; m = t.main; await t.wait(1.0); if OS.get_environment("PICS") != "": _pics()
	await main_run()
func _pics():
	var k = 0; RenderingServer.render_loop_enabled = false
	while true:
		await t.wait(9.0); k += 1; await t.frames(1); RenderingServer.force_draw(); RenderingServer.force_draw(); m.get_viewport().get_texture().get_image().save_png("/tmp/n/fg/%04d.png" % k); print("## pic %d %d" % [k, int(t.clock)])
func main_run():
	await t.click("Новая игра"); await t.wait(1.0)
	if m.ui.top_screen().name == "ask": await t.click("С первого дня")
	await t.wait(1.2); await t.click("Дальше"); await t.wait(.5); await t.click("На ранчо"); await t.wait(3.0); await t.talk(); st("вступление")
	await near_horse(); await t.act("Погладить"); await t.calm(); await t.act("Угостить"); await t.wait(.3)
	if m.ui.is_open(): await t.press("1")
	await t.wait(.3); await t.calm(); await care(); st("уход"); mark("уход за лошадью")
	await on(); await see("vera"); await see("vera", [0]); mark("Вера и долг")
	await on(); await t.walk(Vector2(-9, 5)); await garden("", 6); st("огород"); mark("огород")
	await on()
	if h().level < 2: await t.walk(Vector2(-67, 19)); st("сад")
	for k in 6:
		var q = Vector2(-84 + 5 + (k % 3) * 11.0, 4 + 7 + (k / 3) * 15.0 + 1.2)
		if k < 3: await t.walk(q, true, 1.0); await t.act("Потрясти"); await t.calm()
	st("яблоки")
	await see("leva", [0]); st("Лёва"); 
	await see("arkhip"); st("Архип"); if "saddle_simple" in Game.s.tack: mark("седло")
	await see("vera"); await see("arkhip", [0]); st("просьбы")
	t.say("трекер " + str(m.story.tracker().map(func(x): return x.t)))
	await t.walk(Vector2(-13, -2)); await sleep(); t.say(str(Game.s.errands)); t.say("ошибок %d" % t.fails)
	await day2()
func day2():
	while int(Game.s.day) < 40 and not Game.flag("ending"):
		await day()
	t.say(str(log)); t.say("ошибок %d" % t.fails)
func planks():
	var bp = m.finds.at; var ks = range(bp.size()).filter(func(q): return not m._picked("boards_found", q) and bp[q].y < 80 and bp[q].y > -70)
	ks.sort_custom(func(a, b): return bp[a].distance_to(m.player.pos2()) < bp[b].distance_to(m.player.pos2()))
	for k in ks.slice(0, 2):
		if m._picked("boards_found", k): continue
		await t.walk(Obstacles.solve(bp[k] + Vector2(.3, 1.0), .5), true, 1.4); await t.act("Собрать"); await t.calm()
func goat():
	await on(); await t.walk(Vector2(-70, -36)); await on(false)
	for i in 25:
		if m.story.goat.mode == "follow": break
		await t.walk(m.story.goat.pos2(), true, 2.4); 
		if m.cur_acts.any(func(a): return a[1] == "Поманить"): await t.tap("act1"); await t.wait(.3)
	if m.story.goat.mode != "follow": t.bad("коза не поймана " + str(m.story.goat.fear)); return
	await on(); await see("leva"); 
	if Game.quest("goat") == 2: mark("козочка")
func trees():
	for k in 6:
		if Game.count("apple") >= 14 or m._picked("apples_picked", k): continue
		var q = Vector2(-84 + 5 + (k % 3) * 11.0, 4 + 7 + (k / 3) * 15.0 + 1.2); await t.walk(q, true, 1.0); await t.act("Потрясти"); await t.calm()
func day():
	await care(); await garden("", 8); st("хозяйство")
	await on()
	if Game.quest("goat") == 1: await goat()
	if Game.quest("goat") == 2 and Game.s.dog.is_empty() and Game.s.coins > 200: await see("leva", [0]); mark("щенок")
	if Game.quest("goat") == 0: await see("leva", [0])
	await trees()
	if Game.quest("fence") == 1:
		await planks()
		for k in 3:
			if not m._picked("fence_fixed", k) and Game.count("boards") > 0: await t.walk(m.story.FENCE_AT[k] + Vector2(-1.2, 1.2), true, 1.0); await t.act("Починить"); await t.wait(.3)
		await see("arkhip"); 
		if Game.quest("fence") == 2: mark("забор Архипа")
	if Game.quest("fence") == 0: await see("arkhip", [0])
	if not "saddle_simple" in Game.s.tack and h().level >= 2: await see("arkhip"); mark("седло")
	await see("vera", [0]); await see("vera", [0])
	if Game.quest("apples") == 2: mark("яблоки Веры")
	if Game.quest("sun") == 2: mark("подсолнухи")
	await sell({"apple": 3, "millet": 3, "carrot": 3, "sunflower": 3 if Game.quest("sun") < 2 else 0})
	var need = {}
	if Game.count("seed_carrot") + Game.count("seed_millet") + Game.count("seed_sunflower") < 5 and Game.s.coins > 70: need = {"seed_carrot": 5}
	if need.size() > 0: await buy(need)
	await errands()
	if not h().look.shoes and h().level >= 3 and Game.s.coins >= 60:
		await see("arkhip"); await t.act("Кузница"); await t.talk([0]); await t.wait(3.0); await t.talk(); await t.calm(); 
		if h().look.shoes: mark("подковы"); FileAccess.open("/tmp/s/race_state.json", FileAccess.WRITE).store_string(JSON.stringify(Game.s))
	for i in 3:
		if int(Game.s.cups.get(Game.CUPS[i].id, 0)) == 0 and Game.cup_blocker(i, int(h().id)) == "":
			for tr in 2:
				if await race(i) == 1: mark(Game.CUPS[i].name); break
		if int(Game.s.debt_paid) == i and Game.s.coins >= Game.DEBT[i]:
			if i == 2 and int(Game.s.cups.get("valley", 0)) == 0: continue
			var was = Game.s.debt_paid; Game.s.flags.erase("debt_ask"); await see("vera", [0]); 
			if Game.flag("ending"): mark("финал"); return
			if Game.s.debt_paid > was: mark("долг %d" % Game.s.debt_paid)
	if int(Game.s.cups.get("valley", 0)) > 0 and not Game.flag("ending"):
		await on(); await see("vera", [0]); t.say(["финал?", Game.flag("ending"), m.ui.top_screen()])
		for k in 9:
			if m.can_move(): break
			await t.press("E"); await t.wait(1.6)
		await t.calm(); t.say(["после финала можно ходить", m.can_move(), m.story.main_step().t]); mark("финал"); await t.walk(Vector2(60, 26)); t.say(str(log)); return
	st("вечер"); await t.walk(Vector2(-13, -3)); await sleep()
