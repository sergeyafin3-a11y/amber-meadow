extends RefCounted
func run(t):
	var out := []
	for i in 3:
		var c := Course.get_course(i); var bad := []
		for s in range(0, int(c.length)):
			for l in [-3.0, 0.0, 3.0]: if Obstacles.blocked(c.at(s, l), .62): bad.append([s, l, str(c.at(s, l).round())])
		var bend := 0.0
		for s in range(3, int(c.length) - 3): bend = maxf(bend, absf(c.tan_at(s - 3).angle_to(c.tan_at(s + 3))))
		t.say(["трасса", i, int(c.length), "поворот на 6 м", rad_to_deg(bend), "мешает", bad.slice(0, 8), bad.size()])
		out.append({"p": Array(c.pts).map(func(p): return [p.x, p.y]), "o": c.things.map(func(o): return [o.k, o.p.x, o.p.y])})
	FileAccess.open("/tmp/crs.json", FileAccess.WRITE).store_string(JSON.stringify(out))
