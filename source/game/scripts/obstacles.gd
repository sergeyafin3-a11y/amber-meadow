class_name Obstacles
# Простые столкновения на плоскости XZ. Круги, прямоугольники, отрезки. low=true можно перепрыгнуть верхом.
static var cells := {}
static var items := []
static var rev := 0     # меняется, когда что-то построено или убрано
const C := 8.0
const SOFT := ["soft", "small"] # лошадь проходит насквозь: стебли, камешки, низкие кустики
static func clear() -> void: cells.clear(); items.clear(); rev += 1
static func _put(o: Dictionary, a: Vector2, b: Vector2) -> void:
	items.append(o); rev += 1
	for x in range(floori(a.x / C), floori(b.x / C) + 1):
		for y in range(floori(a.y / C), floori(b.y / C) + 1):
			var k := Vector2i(x, y)
			if not cells.has(k): cells[k] = []
			cells[k].append(o)
static func add_circle(p: Vector2, r: float, low := false, tag := "") -> void:
	var e := Vector2(r + 1.5, r + 1.5); _put({"t": 0, "p": p, "r": r, "low": low, "tag": tag, "on": true}, p - e, p + e)
static func add_rect(c: Vector2, half: Vector2, yaw := 0.0, low := false, tag := "") -> void: # yaw как rotation.y узла
	var r := half.length() + 1.5; _put({"t": 1, "p": c, "h": half, "yaw": yaw, "low": low, "tag": tag, "on": true}, c - Vector2(r, r), c + Vector2(r, r))
static func add_segment(a: Vector2, b: Vector2, r := 0.15, low := false, tag := "") -> void: # забор, берег
	var e := Vector2(r + 1.5, r + 1.5); _put({"t": 2, "a": a, "b": b, "r": r, "low": low, "tag": tag, "on": true}, a.min(b) - e, a.max(b) + e)
static func add_soft(p: Vector2, r: float) -> void: # стебель: пешком его огибают вплотную, лошадь проходит, он клонится
	var e := Vector2(1, 1); _put({"t": 0, "p": p, "r": r, "low": true, "tag": "soft", "on": true}, p - e, p + e)
static func enable(tag: String, on: bool) -> void:
	rev += 1
	for o in items:
		if o.tag == tag: o.on = on
# сдвинуть точку наружу; air=true пропускает низкие препятствия
static func solve(p: Vector2, rad: float, air := false) -> Vector2:
	for pass_i in 2:
		for o in cells.get(Vector2i(floori(p.x / C), floori(p.y / C)), []):
			if not o.on or (air and o.low) or (rad > .45 and o.tag in SOFT): continue
			match o.t:
				0:
					var d: Vector2 = p - o.p; var m: float = o.r + rad
					if d.length_squared() < m * m: p = o.p + (d.normalized() if d.length() > 0.001 else Vector2.RIGHT) * m
				1:
					var q: Vector2 = (p - o.p).rotated(o.yaw)
					var h: Vector2 = o.h
					var n := q.clamp(-h, h)
					var d := q - n
					if d.length_squared() > 0.000001:
						if d.length() < rad: q = n + d.normalized() * rad; p = o.p + q.rotated(-o.yaw)
					elif absf(q.x) < h.x and absf(q.y) < h.y:
						if h.x - absf(q.x) < h.y - absf(q.y): q.x = signf(q.x) * (h.x + rad)
						else: q.y = signf(q.y) * (h.y + rad)
						p = o.p + q.rotated(-o.yaw)
				2:
					var n := Geometry2D.get_closest_point_to_segment(p, o.a, o.b)
					var d := p - n; var m: float = o.r + rad
					if d.length_squared() < m * m: p = n + (d.normalized() if d.length() > 0.0001 else (o.b - o.a).orthogonal().normalized()) * m
	return edge(p)
# край мира: старый прямоугольник, а когда завал разобран, ещё и долина за ним
static var west := false
static func edge(p: Vector2) -> Vector2:
	var q := p.clamp(Layout.MIN + Vector2(3, 3), Layout.MAX - Vector2(3, 3))
	if not west and p.x < q.x and p.x > -175 and absf(p.y - 48) < 5: return Vector2(maxf(p.x, -159.8), q.y) # к последней куче можно подойти вплотную
	if q == p or p.x > -100 or (not west and p.x > -175): return q # кто уже в долине (соседи), остаётся в ней и до разбора завала
	if Geometry2D.is_point_in_polygon(p, Layout.WEST): return p
	var best := q; var top := q.distance_squared_to(p); var n := Layout.WEST.size()
	for i in n:
		var c := Geometry2D.get_closest_point_to_segment(p, Layout.WEST[i], Layout.WEST[(i + 1) % n]); var d := c.distance_squared_to(p)
		if d < top: top = d; best = c
	return best
# длинный шаг при редких кадрах проходим частями, чтобы не проскочить сквозь тонкий забор
static func sweep(from: Vector2, to: Vector2, rad: float, air := false) -> Vector2:
	var n := clampi(ceili(from.distance_to(to) / .45), 1, 16); var d := (to - from) / n; var p := from
	for i in n: p = _climb(p, solve(p + d, rad, air))
	return p
static func blocked(p: Vector2, rad: float, air := false) -> bool: return cliff(p) or solve(p, rad, air).distance_to(p) > 0.02
# отвесные скалы: вверх не забраться ни шагом, ни прыжком; можно только обойти. Спуститься вниз можно, чтобы не застрять наверху
static var land: Object = null  # мир с рельефом
static var walls := 0.0         # когда в последний раз упирались в скалу
const STEEP := .95
static func grad(p: Vector2) -> Vector2: return Vector2(land.ground(p.x + .5, p.y) - land.ground(p.x - .5, p.y), land.ground(p.x, p.y + .5) - land.ground(p.x, p.y - .5))
static func cliff(p: Vector2) -> bool: return land != null and grad(p).length_squared() > STEEP * STEEP and not land.on_bridge(p.x, p.y)
static func _climb(a: Vector2, b: Vector2) -> Vector2:
	if land == null: return b
	var g := grad(b)
	if g.length_squared() < STEEP * STEEP or land.on_bridge(b.x, b.y): return b
	var n := g.normalized(); var up := (b - a).dot(n)
	if up <= 0: return b
	walls = Time.get_ticks_msec() * .001
	var c := b - n * up # вдоль подножия
	return c if land.ground(c.x, c.y) <= land.ground(a.x, a.y) + .12 else a
static func near(p: Vector2, r: float) -> Array: # что мешает рядом (для проверок)
	return cells.get(Vector2i(floori(p.x / C), floori(p.y / C)), []).filter(func(o): return o.on and (o.p.distance_to(p) - (o.r if o.t == 0 else o.h.length()) if o.t < 2 else Geometry2D.get_closest_point_to_segment(p, o.a, o.b).distance_to(p) - o.r) < r)
