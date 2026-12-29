extends RefCounted
# автопилот: NOV=1 новичок (рывок держит всегда, прыгает через раз), иначе обычный игрок
func run(t):
	var m = t.main; var pl = m.player; var nov = OS.get_environment("NOV") == "1"; var mid = OS.get_environment("NOV") == "2"; var dl = int(OS.get_environment("DL"))
	var lv = [3, 6, 9, 10]; var h = Game.s.horses[0]; m.set_process_input(false)
	await t.wait(1.0); await t.talk(); await t.calm()
	if pl.horse == null: pl.mount(m.horses.values()[0])
	await t.wait(1.5)
	for i in (range(4) if OS.get_environment("C") == "" else [int(OS.get_environment("C"))]):
		for rep in (int(OS.get_environment("REP")) if OS.get_environment("REP") != "" else 1):
			var hd = pl.horse.data; hd.level = lv[i] + dl; hd.look.saddle = "4e3024"; hd.look.shoes = true
			seed(i * 10 + rep); m.race.start(i); var R = m.race; var held = {}; var t0 = t.clock; var log = 0.0; var tm = 0; var far = 0.0; var hits = 0; var seen = 0
			while R.on and R.riders[0].done == 0.0 and t.clock - t0 < 260:
				var p = pl.horse.pos2(); var s = R.riders[0].prog; var lane = 0.0; var nd = 99.0
				for o in R.things:
					var d = o.s - s
					if o.k in ["bale", "mud"] and d > -2.6 and d < 18 and d < nd: nd = d; lane = -signf(o.lane) * 1.9
					if o.k == "carrot" and not nov and not (mid and int(o.s) % 2 == 0) and nd > 20 and d > -1 and d < 14: lane = o.lane
				var d = (R.ahead(4.5, lane) - p).normalized(); var want = {}
				if d.x > .38: want.right = 1
				if d.x < -.38: want.left = 1
				if d.y > .38: want.down = 1
				if d.y < -.38: want.up = 1
				if nov or pl.energy > .45 or (held.has("run") and pl.energy > .12): want.run = 1
				for k in held.keys(): if not want.has(k): t._press(k, false); held.erase(k)
				for k in want: if not held.has(k): t._press(k, true); held[k] = 1
				for o in R.things:
					var g = o.s - s
					if o.k in ["hurdle", "log", "water"] and g > 0 and g < 3.4 and pl.horse.air <= 0 and not (nov and (int(o.s) % 2 == 0)) and not (mid and int(o.s) % 4 == 0): t.tap("jump")
				if t.clock - t0 > 190 and log == 0.0:
					log = 1; for r in R.riders: var q = r.actor.pos2(); t.say(["СТОИТ", r.name, int(r.prog), q.round(), snappedf(r.actor.speed, .1), "замок", R.locked, "ход", m.can_move(), "рядом", Obstacles.near(q, 1.2).map(func(o): return o.tag)])
				far = maxf(far, R.off(p, s)); if R.tired > 2.75: tm += 1
				await t.frames(1)
			for k in held: t._press(k, false)
			if R.riders.is_empty(): t.say("конец без финиша"); continue
			var place = R.place_of(R.riders[0]); var ck = R.clock
			t.say(["кубок", i, "место", place, "время", snappedf(ck, .1), "мой путь", int(R.riders[0].prog), "из", int(R.course.length), "мимо", snappedf(far, .1), "чистых", R.combo, "соперники", R.riders.slice(1).map(func(r): return "%s %d" % [r.name, r.prog])])
			if R.riders.is_empty() or R.riders[0].done == 0.0: R.stop(); await t.wait(1.0); continue
			await t.until(func(): return m.ui.top_screen() != null, 8); await t.wait(1.2); await t.press("E"); await t.wait(.6); await t.talk(); await t.calm(); await t.wait(1.0)
			if R.on or not m.can_move(): t.say(["ВИСИТ", R.on, m.talking, m.ui.is_open()])
	t.say("всё")
