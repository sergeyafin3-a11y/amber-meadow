class_name Way
# Дорога к герою для лошадей и собаки: волна по клеткам от героя наружу, в обход воды, домов и заборов.
# Низкий забор можно перемахнуть, но это «дороже», чем калитка рядом. Считается по чуть-чуть за кадр.
const S := .8                 # клетка, м
const LIMIT := 480            # длина пути в десятых клетки (~38 м по прямой)
const LOW := 90               # цена прыжка через забор
static var kinds := {}        # клетка -> 0 свободно, 1 нельзя, 2 только прыжком
static var rev := -1
static var next := {}         # готовая волна: клетка -> следующая клетка к герою
static var cost := {}
static var ready := false
static var from := Vector2.INF
static var _n := {}; static var _c := {}; static var _b := {}; static var _at := 0; static var _left := 0
static var _busy := false; static var _from := Vector2.INF; static var _want := {}; static var _ask := false
static func cell(p: Vector2) -> Vector2i: return Vector2i(roundi(p.x / S), roundi(p.y / S))
static func at(c: Vector2i) -> Vector2: return Vector2(c) * S
static func reset() -> void: kinds.clear(); next = {}; cost = {}; ready = false; _busy = false; _want = {}; from = Vector2.INF; rev = Obstacles.rev
static func kind(c: Vector2i) -> int:
	var k = kinds.get(c)
	if k == null:
		var p := at(c); k = 0 if not Obstacles.blocked(p, .64) else (2 if not Obstacles.blocked(p, .64, true) else 1); kinds[c] = k
	return k
static func clear(a: Vector2, b: Vector2, rad := .62) -> bool: # по прямой ничего не мешает
	var n := ceili(a.distance_to(b) / .5)
	for i in range(1, n): if Obstacles.blocked(a.lerp(b, float(i) / n), rad): return false
	return true
static func ask(p: Vector2, who: Vector2) -> void: # нужна дорога от who к герою в точке p
	if rev != Obstacles.rev: reset()
	_want[cell(who)] = true; _ask = true
	if _busy or (ready and from.distance_to(p) < 2.0 and cost.has(cell(who))): return
	if ready and from.distance_to(p) < .5: return # уже искали отсюда: пути нет
	_busy = true; _from = p; _n = {}; _c = {}; _b = {}; _at = 0; _left = 0
	var s := cell(Obstacles.solve(p, .66)); var ok := false
	for tight in [true, false]: # ближайшая свободная для лошади клетка; если герой в тесноте, подойти хотя бы рядом
		for r in (4 if tight else 10):
			if ok: break
			for x in range(-r, r + 1):
				for y in range(-r, r + 1):
					if maxi(absi(x), absi(y)) != r: continue
					var c := s + Vector2i(x, y)
					if kind(c) == 0 and (not tight or clear(p, at(c), .3)): _put(c, c, 0); ok = true
static func _put(c: Vector2i, to: Vector2i, v: int) -> void:
	if _c.has(c) and _c[c] <= v: return
	_c[c] = v; _n[c] = to
	if not _b.has(v): _b[v] = []
	_b[v].append(c); _left += 1
static func tick(us := 2500) -> void:
	if not _busy: return
	var t := Time.get_ticks_usec()
	while _left > 0 and _at <= LIMIT:
		if not _b.has(_at): _at += 1; continue
		var l: Array = _b[_at]
		while not l.is_empty():
			var c: Vector2i = l.pop_back(); _left -= 1
			if _c[c] != _at: continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
				var q: Vector2i = c + d; var k := kind(q)
				if k == 1: continue
				if d.x != 0 and d.y != 0 and (k == 2 or kind(c + Vector2i(d.x, 0)) == 1 or kind(c + Vector2i(0, d.y)) == 1): continue
				_put(q, c, _at + (10 if d.x == 0 or d.y == 0 else 14) + (LOW if k == 2 and kind(c) != 2 else 0))
			if Time.get_ticks_usec() - t > us: return
		_b.erase(_at); _at += 1
		if _at > 60 and _want.keys().all(func(w): return _c.has(w) and _c[w] < _at): break
	_busy = false; next = _n; cost = _c; from = _from; ready = true; _want = {}
# куда бежать сейчас: {"to": точка, "jump": впереди низкий забор}; пусто, если дороги (пока) нет
static func step(p: Vector2) -> Dictionary:
	var c := cell(p); var ok := cost.has(c)
	if not ok:
		for r in [1, 2]:
			for x in range(-r, r + 1):
				for y in range(-r, r + 1):
					var q := c + Vector2i(x, y)
					if not ok and cost.has(q) and kind(q) == 0: c = q; ok = true
	if not ok: return {}
	var best := at(c); var i := 0
	while i < 14 and next[c] != c:
		c = next[c]; i += 1
		if kind(c) == 2: # до забора дойти ровно, а потом через него
			var land := c; var g := 0
			while kind(land) == 2 and next[land] != land and g < 8: land = next[land]; g += 1
			if i > 3: return {"to": best, "jump": false}
			return {"to": at(land), "jump": true}
		if not clear(p, at(c)): return {"to": best, "jump": false}
		best = at(c)
	return {"to": best, "jump": false}
static func done_for(p: Vector2) -> bool: return ready and not _busy and from.distance_to(p) < 3.0
# откуда выйти: место, до которого есть дорога, лучше за кадром
static func spawn(main, p: Vector2, near := 13.0, far := 30.0) -> Vector2:
	var best := Vector2.INF; var top := -1e9
	for c in cost:
		if kind(c) != 0: continue
		var q := at(c); var d := q.distance_to(p); if d > far: continue
		var y: float = main.world.height(q.x, q.y); var seen: bool = main.cam.is_position_in_frustum(Vector3(q.x, y + .3, q.y)) or main.cam.is_position_in_frustum(Vector3(q.x, y + 2.2, q.y))
		var v: float = (0.0 if seen else 60.0) + minf(d, near) * 2.0 - maxf(0, d - near) * .4 - cost[c] * .04 + randf() * 3
		if v > top: top = v; best = q
	return best
