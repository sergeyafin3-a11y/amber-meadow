extends RefCounted
# Проверка для студии: лошадь едет по всем дорогам и тропам; вернуть список мест, где застряла. Вызов: eval main.world.check_roads()
static func ride(main) -> String:
	var h: HorseActor = main.horses.values()[0]; var out := ""; var n := 0
	var ways: Array = Layout.ROADS.duplicate(true)
	for t in main.world.data.trails: ways.append(t.map(func(p): return Vector2(p[0], p[1])))
	for w in ways.size():
		for back in 2:
			var pts: Array = ways[w].duplicate(); if back: pts.reverse()
			h.mode = "ridden"; h.speed = 0; h.air = 0; h.vy = 0; h.place(Obstacles.solve(pts[0], .62)); var i := 1; var best := 1e9; var idle := 0.0; var time := 0.0; var jumps := 0
			while i < pts.size():
				var to: Vector2 = pts[i] - h.pos2(); var d := to.length()
				if d < 2.0: i += 1; best = 1e9; idle = 0; continue
				h.steer(to.normalized(), 6.5, .05); time += .05
				if d < best - .05: best = d; idle = 0
				else: idle += .05
				if h.air <= 0 and h.speed > 2.5 and Obstacles.blocked(h.pos2() + h.fwd() * 1.3, .6) and h.jump(): jumps += 1
				if idle > 4.0: out += "\nпуть %d%s: застряла у (%.1f, %.1f) к точке %s" % [w, "'" if back else "", h.pos2().x, h.pos2().y, pts[i]]; i += 1; best = 1e9; idle = 0; if i < pts.size(): h.place(pts[i - 1])
			n += 1
	return "проехано путей: %d%s" % [n, out if out != "" else ", нигде не застряла"]
