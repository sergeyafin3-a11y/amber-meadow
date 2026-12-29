extends RefCounted
# верхом и пешком тычемся в заборы, кусты, камни: из каждой точки должен быть выход
func run(t):
	var m = t.main; await t.wait(1); await t.talk([1]); await t.calm(); Game.s.flags["lesson"] = 0; Game.set_flag("met_maya"); seed(7); var D = ["up", "right", "down", "left"]; var hard = 0; var slow = 0; var n = 0
	Game.set_look(1, {"saddle": "9a5a2c"})
	for ride in [true, false]:
		if ride: var a = m.active(); m.player.place(Obstacles.solve(a.pos2() + Vector2(1.2, 0), .3)); m.player.mount(a)
		elif m.player.horse: m.player.dismount(); await t.wait(.3)
		var its = Obstacles.items.duplicate(); its.shuffle()
		for it in its.slice(0, 260):
			var c: Vector2 = it.a if it.has("a") else it.get("p", it.get("c", Vector2.ZERO))
			if it.has("b"): c = c.lerp(it.b, randf())
			var who = m.player.horse if ride else m.player; var s = Obstacles.solve(c + Vector2.from_angle(randf() * TAU) * 2.5, .65)
			if Obstacles.blocked(s, .62): continue
			who.place(s); n += 1
			var to = (c - s).normalized(); var keys = [] # едем прямо в препятствие две секунды
			if to.x > .38: keys.append("right")
			if to.x < -.38: keys.append("left")
			if to.y > .38: keys.append("down")
			if to.y < -.38: keys.append("up")
			for k in keys: t._press(k, true)
			t._press("run", true); await t.wait(2.0); t._press("run", false)
			for k in keys: t._press(k, false)
			var p = who.pos2(); var best = 0.0
			for d in D:
				who.place(p); who.speed = 0; t._press(d, true); await t.wait(1.3); t._press(d, false); best = maxf(best, who.pos2().distance_to(p))
				if best > 1.5: break
			if best < 1.5: hard += 1; t.say(["застрял", "верхом" if ride else "пешком", s.snapped(Vector2(.1, .1)), p.snapped(Vector2(.1, .1)), snappedf(best, .01), it])
			if m.race.on or m.talking: await t.calm()
	t.say(["проверено", n, "застрял", hard])
