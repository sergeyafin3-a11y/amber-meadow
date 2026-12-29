class_name Course
# Трассы ипподрома. Трасса собрана из кусков: дуга большого круга или петля по полю внутри него. Счёт пути идёт в метрах от старта.
const W := 7.6
const PATHS := { # петли по полю: ведут с востока на запад, обратные трассы проходят их задом наперёд
	"snake": [Vector2(131, -84.5), Vector2(118, -84), Vector2(110, -77), Vector2(100, -75.5), Vector2(91, -83), Vector2(81, -84), Vector2(73, -81.5)],
	"back": [Vector2(137.6, -57.6), Vector2(134.5, -61.2), Vector2(125, -61.3), Vector2(117.4, -67), Vector2(114, -76), Vector2(106, -84.4), Vector2(95, -84.8), Vector2(84, -83), Vector2(73, -80.5)],
	"dive": [Vector2(94.5, -87.5), Vector2(95.5, -79), Vector2(95.2, -69), Vector2(90, -62.8), Vector2(83, -60.1), Vector2(75.5, -61), Vector2(71, -58.6)],
	"wave": [Vector2(136, -66.5), Vector2(130.5, -72.5), Vector2(123, -76.5), Vector2(115, -73), Vector2(109, -66), Vector2(100, -62.6), Vector2(92, -66), Vector2(86, -73.5), Vector2(79.5, -79.6), Vector2(72, -79)],
	"valley": [Vector2(84, -50), Vector2(91, -49.3), Vector2(97.6, -47), Vector2(103, -42.6), Vector2(105.2, -35.7), Vector2(105.2, -28.8), Vector2(103, -22.4), Vector2(102.8, -15.4), Vector2(104.2, -8.5), Vector2(105, -1.9), Vector2(101.7, 4.2), Vector2(99.2, 10.7), Vector2(95, 16.5), Vector2(93.6, 23.6), Vector2(93.4, 30.6), Vector2(93.2, 37.6), Vector2(92.4, 44.1), Vector2(86, 46.5), Vector2(79.1, 47.6), Vector2(72.2, 49), Vector2(66.2, 52.2), Vector2(62.6, 58.4), Vector2(55.2, 59.6), Vector2(48.2, 59), Vector2(41.1, 58.9), Vector2(33.6, 60.3), Vector2(29.6, 66.3), Vector2(30.1, 73.5), Vector2(30.2, 80.5), Vector2(30.9, 87.5), Vector2(32.7, 94.3), Vector2(35, 100.8), Vector2(41.8, 102.4), Vector2(48.7, 103.5), Vector2(53.3, 98.9), Vector2(55.2, 92.3), Vector2(50.5, 87.4), Vector2(43.6, 87.1), Vector2(37.8, 91), Vector2(31.9, 90.8), Vector2(30.3, 84.1), Vector2(30, 77.1), Vector2(29.9, 70), Vector2(29.5, 63), Vector2(28.8, 56), Vector2(28.7, 49), Vector2(28.8, 42), Vector2(28.4, 35), Vector2(22.1, 32.5), Vector2(15.1, 31.9), Vector2(8.1, 31.4), Vector2(1.3, 30.1), Vector2(-4.5, 27.4), Vector2(-10.9, 29.7), Vector2(-17.8, 30.6), Vector2(-24.9, 30.5), Vector2(-31.8, 29.2), Vector2(-38.6, 27.4), Vector2(-45.5, 26.3), Vector2(-52.5, 26.5), Vector2(-58.8, 29.6), Vector2(-63.8, 34.6), Vector2(-70, 38), Vector2(-76.8, 37.9), Vector2(-83.7, 36.4), Vector2(-90.6, 35.1), Vector2(-94, 29.2), Vector2(-96.3, 22.5), Vector2(-96.9, 15.6), Vector2(-97.2, 8.5), Vector2(-97.5, 1.5), Vector2(-95.5, -4.9), Vector2(-91.3, -10.5), Vector2(-87.7, -16.4), Vector2(-85.9, -23.2), Vector2(-85.6, -30.2), Vector2(-87.7, -36.6), Vector2(-87.2, -43.6), Vector2(-86.8, -50.8), Vector2(-88.2, -57.9), Vector2(-93.3, -63), Vector2(-97.2, -68.8), Vector2(-98.3, -75.6), Vector2(-95.5, -82), Vector2(-90.9, -87.3), Vector2(-84.4, -89.6), Vector2(-77.5, -88.7), Vector2(-71.2, -85.6), Vector2(-65.5, -81.5), Vector2(-59.2, -78.5), Vector2(-52.2, -77.9), Vector2(-45.3, -76.5), Vector2(-38.6, -74.4), Vector2(-32, -74.6), Vector2(-25, -75), Vector2(-18.1, -73.5), Vector2(-11.8, -70.5), Vector2(-4.7, -68), Vector2(-3.2, -61.6), Vector2(-3.6, -55), Vector2(-0.5, -48.8), Vector2(5.5, -45.2), Vector2(12.3, -44.7), Vector2(19.2, -46.2), Vector2(24.1, -51), Vector2(29.6, -53.8), Vector2(36.6, -53.4), Vector2(43.3, -51.6), Vector2(49.8, -48.7), Vector2(55.8, -45.1), Vector2(61.4, -40.9), Vector2(67.2, -37.5), Vector2(73.7, -36.9), Vector2(72.9, -29.9), Vector2(73.4, -22.9), Vector2(79.1, -20.5), Vector2(86.1, -20.9), Vector2(93.1, -21.4), Vector2(99.8, -23.2), Vector2(103.6, -29.1), Vector2(103.7, -36.1), Vector2(106.8, -42.3), Vector2(112, -47)], # через всю долину: деревня, мост, подсолнухи, ранчо, сад, дикий луг, лес, холм
}
# [кусок, препятствия]; дуга: [от, до] в радианах от старта. Препятствие: [где на куске 0..1, что, в стороне]
const ALL := [
	{"rev": false, "p": [
		[[0.0, 2.05], [[.3, "hurdle", 0], [.55, "carrot", 2], [.78, "bale", -2.2]]],
		["snake", [[.3, "carrot", -1.5], [.55, "log", 0]]],
		[[4.78, TAU], [[.35, "bale", 2.2], [.62, "carrot", 0]]],
		[[0.0, .84], []],
		["back", [[.2, "carrot", 1.5], [.42, "log", 0], [.74, "bale", 2.2]]],
		[[4.78, TAU], []]]},
	{"rev": false, "p": [
		[[0.0, .84], [[.7, "carrot", -1]]],
		["back", [[.4, "water", 0], [.62, "carrot", 2]]],
		[[4.78, TAU], [[.15, "bale", -2.2], [.7, "bale", 2.2]]],
		[[0.0, 3.25], [[.36, "hurdle", 0], [.5, "carrot", 2.4], [.62, "mud", 2], [.84, "water", 0]]],
		["dive", [[.36, "log", 0], [.62, "carrot", 0]]],
		[[TAU - .88, TAU], []],
		[[0.0, 2.05], [[.76, "bale", 2.2]]],
		["snake", [[.28, "mud", -2], [.5, "log", 0], [.66, "carrot", 1.6]]],
		[[4.78, TAU], []]]},
	{"rev": true, "p": [
		[[4.78, TAU], [[.3, "hurdle", 0], [.7, "bale", 2.2]]],
		["snake", [[.24, "carrot", 1.5], [.48, "log", 0], [.7, "water", 0]]],
		[[0.0, 2.05], [[.12, "mud", -2], [.28, "bale", -2.2], [.56, "bale", 2.2], [.7, "carrot", -1.2], [.86, "hurdle", 0]]],
		[[TAU - .88, TAU], []],
		["dive", [[.3, "carrot", 1.5], [.52, "water", 0]]],
		[[0.0, 3.25], [[.62, "mud", -2], [.75, "log", 0]]],
		[[4.78, TAU], []],
		["back", [[.3, "mud", 1.8], [.56, "log", 0], [.74, "carrot", -1.5]]],
		[[0.0, .84], [[.35, "hurdle", 0]]],
		[[4.78, TAU], [[.75, "carrot", 2]]],
		["wave", [[.2, "log", 0], [.5, "mud", 2], [.72, "water", 0]]],
		[[0.0, 1.25], [[.8, "carrot", -1.5]]]]},
	{"rev": false, "wild": true, "p": [ # Большая скачка: круг по ипподрому, вся долина и последний круг
		[[0.0, 2.05], [[.3, "hurdle", 0], [.55, "carrot", 2], [.78, "bale", -2.2]]],
		["snake", [[.3, "carrot", -1.5], [.55, "log", 0]]],
		[[4.78, 5.62], []],
		["valley", [[0.023, "carrot", -1.5], [0.058, "hurdle", 0], [0.086, "carrot", 1.5], [0.118, "bale", 2.2], [0.153, "log", 0], [0.189, "mud", -2], [0.200, "carrot", 1.5], [0.256, "hurdle", 0], [0.284, "carrot", -1.5], [0.306, "bale", -2.2], [0.373, "log", 0], [0.400, "hurdle", 0], [0.417, "carrot", 0], [0.448, "bale", 2.2], [0.467, "water", 0], [0.501, "log", 0], [0.522, "carrot", -1.5], [0.555, "mud", 2], [0.583, "hurdle", 0], [0.625, "bale", -2.2], [0.641, "carrot", 1.5], [0.674, "water", 0], [0.707, "log", 0], [0.732, "mud", -2], [0.744, "carrot", 1.5], [0.770, "log", 0], [0.790, "bale", 2.2], [0.816, "hurdle", 0], [0.838, "carrot", 0], [0.895, "water", 0], [0.930, "carrot", 1], [0.951, "log", 0], [0.981, "hurdle", 0]]],
		[[.3, .84], []],
		["back", [[.2, "carrot", 1.5], [.42, "water", 0], [.74, "bale", 2.2]]],
		[[4.78, TAU], []]]},
]
const SPOTS := [[Vector2(103, -28), "Вся долина впереди!"], [Vector2(104, -8), "Деревня!"], [Vector2(80, 48), "Вдоль реки"], [Vector2(30, 70), "Мост!"], [Vector2(42, 102), "Подсолнухи!"], [Vector2(20, 32), "Родное ранчо!"], [Vector2(-57, 30), "Старый сад"], [Vector2(-90, -58), "Дикий луг"], [Vector2(-32, -75), "Лесная тропа"], [Vector2(26, -53), "На холм!"], [Vector2(104, -36), "Последний круг!"]]
static var _made := {}
var pts := PackedVector2Array()   # через метр
var field := PackedVector2Array() # только то, что идёт по полю
var things := []                  # {k, s, lane, p, t}
var length := 0.0
var wild := false                 # трасса уходит с ипподрома в долину
var spots := []                   # [метр, что сказать]
static func get_course(i: int) -> Course:
	if not _made.has(i): _made[i] = Course.new(); _made[i]._build(ALL[i])
	return _made[i]
static func oval(a: float, lane := 0.0) -> Vector2:
	return Layout.FAIR + Vector2(sin(a) * (Layout.TRACK_R.x + lane), cos(a) * (Layout.TRACK_R.y + lane))
func _build(c: Dictionary) -> void:
	var raw := PackedVector2Array(); var own := [] # own: номер куска у каждой точки
	var ps: Array = c.p
	for k in ps.size():
		var w: Array = []
		if ps[k][0] is String:
			w = PATHS[ps[k][0]].duplicate()
		else:
			var n := maxi(2, ceili(absf(ps[k][0][1] - ps[k][0][0]) / .12))
			for j in n + 1: w.append(oval(lerpf(ps[k][0][0], ps[k][0][1], float(j) / n)))
		if c.rev: w.reverse()
		for p in w:
			if raw.is_empty() or raw[-1].distance_to(p) > .5: raw.append(p); own.append(k)
	var dense := PackedVector2Array(); var od := []
	for i in raw.size() - 1: # мягкая кривая через точки
		var a := raw[maxi(i - 1, 0)]; var b := raw[i]; var d := raw[i + 1]; var e := raw[mini(i + 2, raw.size() - 1)]
		for j in 24: dense.append(b.cubic_interpolate(d, a, e, j / 24.0)); od.append(own[i] if j < 12 else own[i + 1])
	dense.append(raw[-1]); od.append(own[-1])
	var run := 0.0; var from := {}; var to := {}; pts.append(dense[0])
	for i in range(1, dense.size()):
		var l := dense[i - 1].distance_to(dense[i]); var was := run; run += l
		while pts.size() <= run and l > 0: pts.append(dense[i - 1].lerp(dense[i], (pts.size() - was) / l))
		if not from.has(od[i]): from[od[i]] = was
		to[od[i]] = run
	length = run - .5
	wild = c.get("wild", false)
	for i in pts.size():
		var e := ((pts[i] - Layout.FAIR) / Layout.TRACK_R).length()
		if e < .97 or wild and e > 1.04: field.append(pts[i])
	if wild:
		var j := 0
		for q in SPOTS:
			while j < pts.size() - 1 and pts[j].distance_to(q[0]) > 9.0: j += 1
			if j < pts.size() - 1: spots.append([j, q[1]])
	for k in ps.size():
		for o in ps[k][1]:
			var s: float = lerpf(from[k], to[k], o[0])
			if o[1] != "carrot":
				for d in [0, 2, -2, 4, -4, 6, -6, 8, -8, 10, -10, 13, -13, 16, -16]: # не ставить туда, где трасса пересекает сама себя
					if _clear(s + d) and not things.any(func(q): return q.k != "carrot" and absf(q.s - s - d) < (19 if q.lane * o[2] < 0 else 9)): s += d; break
			things.append({"k": o[1], "s": s, "lane": float(o[2]), "p": at(s, o[2]), "t": tan_at(s)})
	for o in things.duplicate(): # трасса проходит тут не один раз: препятствие встретится снова
		if o.k == "carrot": continue
		var i := 0
		while i < pts.size():
			if absf(i - o.s) < 25 or pts[i].distance_to(o.p) > 5.2: i += 1; continue
			var best := i; var j := i
			while j < pts.size() and pts[j].distance_to(o.p) <= 5.2:
				if pts[j].distance_to(o.p) < pts[best].distance_to(o.p): best = j
				j += 1
			var t := tan_at(best); things.append({"k": o.k, "s": float(best), "lane": (o.p - pts[best]).dot(Vector2(-t.y, t.x)), "p": o.p, "t": o.t, "src": o, "turn": absf(t.dot(o.t))}); i = j + 1
func _clear(s: float) -> bool:
	var p := at(s); var t := tan_at(s)
	for i in range(0, pts.size(), 2): if absf(i - s) > 25 and pts[i].distance_to(p) < 8.5 and (absf(t.dot(tan_at(i))) < .93 or pts[i].distance_to(p) > 1.5 and _side(p, i) > 1.6): return false
	return true
func _side(p: Vector2, i: int) -> float:
	var t := tan_at(i); return absf((p - pts[i]).dot(Vector2(-t.y, t.x)))
func at(s: float, lane := 0.0) -> Vector2: # lane > 0 вправо по ходу
	var i := clampi(floori(s), 0, pts.size() - 2); var p := pts[i] + (pts[i + 1] - pts[i]) * (s - i); var t := tan_at(s)
	return p + Vector2(-t.y, t.x) * lane
func tan_at(s: float) -> Vector2:
	var i := clampi(roundi(s), 1, pts.size() - 2); return (pts[i + 1] - pts[i - 1]).normalized()
func near(p: Vector2, s: float) -> float: # где на трассе точка p, если недавно была на s
	var best := 1e9; var r := s
	for i in range(maxi(0, floori(s) - 8), mini(pts.size() - 1, floori(s) + 12)):
		var q := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1]); var d := p.distance_squared_to(q)
		if d < best: best = d; r = i + q.distance_to(pts[i])
	return r
func hard() -> int: return things.filter(func(o): return o.k != "carrot" and not o.has("src")).size() # морковка не помеха, повторы не считаем
