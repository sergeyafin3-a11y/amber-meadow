extends RefCounted
func run(t):
	var m = t.main; await t.wait(1); await t.talk(); var h = m.active(); var bad := 0
	for dt in [.016, .07, .15, .3]:
		for k in 40:
			var a: float = TAU * k / 40.0; h.yaw = PI / 2 - a + .0
			h.place(m.race.pt(a)); var o: Vector2 = m.race.pt(a, 3) - m.race.pt(a); h.yaw = atan2(o.x, o.y)
			if absf(wrapf(a, -PI, PI)) < .2: continue
			h.speed = 14.0
			for i in int(1.6 / dt): h.speed = 14.0; h.steer(o.normalized(), 14.0, dt)
			if m.race.off(h.pos2()) > 6.5: bad += 1
		print("## шаг ", dt, " сквозь забор: ", bad)
	t.fails += bad
