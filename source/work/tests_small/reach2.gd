extends RefCounted
func run(t):
	var m = t.main; await t.wait(1); await t.talk([1]); await t.wait(1); await t.talk([1]); await t.calm(); var G = m.get_node("/root/Game"); var v = m.valley
	G.set_flag("valley_open"); v.reset(); await t.wait(.3)
	for r in [.45, .95]:
		var ok := {}; var q := [Vector2i(0, 0)]; ok[q[0]] = true
		while q.size() > 0:
			var c: Vector2i = q.pop_back()
			for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
				var n: Vector2i = c + d
				if ok.has(n) or n.x < -400 or n.x > 160 or n.y < -140 or n.y > 125: continue
				var p := Vector2(n)
				if Obstacles.blocked(p, r) or (m.world.kind(p.x, p.y) == "water" and not Rect2(-294, 23, 6, 13).has_point(p)): continue
				ok[n] = true; q.append(n)
		var pts := []
		for id in v.FOLK:
			if id in v.NEW: pts.append([id, m.npcs[id].home])
			for c in v.list(id): for s in c.steps:
				if s.k == "go" and not s.get("boat", false): for a in s.at: pts.append([c.name, a.p])
				if s.k == "ride": for a in s.pts: pts.append([c.name, a])
				if s.k == "eve": pts.append([c.name, s.p])
				if s.k == "herd": for a in s.at: pts.append([c.name, a[1] if a is Array else a.p])
		for a in v.MINT: pts.append(["mint", a])
		for a in v.BERRY: pts.append(["berry", a])
		for a in [["pier", Layout.PIER + Vector2(0, 9)], ["glade", Layout.GLADE], ["bridge2", Layout.BRIDGE2], ["fold", Layout.FOLD.get_center() + Vector2(12, 0)]]: pts.append(a)
		for p in m.story.PLACES: pts.append([p[0], p[1]])
		var bad := 0
		for p in pts:
			var best := 99.0
			for dx in range(-4, 5): for dz in range(-4, 5):
				var n := Vector2i(roundi(p[1].x) + dx, roundi(p[1].y) + dz)
				if ok.has(n): best = minf(best, Vector2(n).distance_to(p[1]))
			if best > (1.9 if r < .6 else 3.2): bad += 1; print("НЕ ДОЙТИ r%.2f %s %s %.1f" % [r, p[0], p[1], best])
		print("r%.2f точек %d, плохих %d, клеток запад %d" % [r, pts.size(), bad, ok.keys().filter(func(n): return n.x < -165).size()])
