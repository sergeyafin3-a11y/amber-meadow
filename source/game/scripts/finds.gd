class_name Finds extends Node
# Доски, которые за ночь вынесла река или уронил ветер. Каждое утро в новых местах, набор дня лежит в сохранении.
const COUNT := 7
const RIVERSIDE := 4 # сколько из них у воды
const INLAND := [Vector2(-60, -8), Vector2(-34, -46), Vector2(46, -30), Vector2(64, -8), Vector2(-20, -60), Vector2(62, 40), Vector2(-104, 14), Vector2(-46, 42), Vector2(-14, -90), Vector2(12, -88), Vector2(70, -52), Vector2(132, -28), Vector2(-54, -34), Vector2(50, 46), Vector2(-122, -24), Vector2(28, -58), Vector2(-28, 48), Vector2(140, 20), Vector2(-44, -78), Vector2(88, -28)]
var main
var pool := []        # все подходящие места: [точка, у воды]
var at := []          # места сегодняшних досок
var nodes := []
var _t := 0.0
func setup(m) -> void:
	main = m
	for x in range(-116, 128, 11):
		for side in [-1, 1]:
			for off in [2.6, 4.2, 6.0, 8.0]: # первая сухая точка у кромки
				var p := Vector2(x + side * 3.0, _river(x + side * 3.0) + side * (Layout.RIVER_W * .5 + off))
				if _good(p): pool.append([p, true]); break
	for p in INLAND: if _good(p): pool.append([p, false])
	for k in COUNT:
		var n := Env.make("plank_pile"); add_child(n); nodes.append(n)
		main.spot(func(): return at[k] if k < at.size() else Vector2(9999, 9999), 2.0, 1.0, func(): return "Старые доски", func():
			return [] if main._picked("boards_found", k) else [["act1", "Собрать", func(): main._boards(k, nodes[k], at[k])]])
	Game.day_started.connect(func(_n): roll(); today())
func _river(x: float) -> float:
	for i in Layout.RIVER.size() - 1:
		var a: Vector2 = Layout.RIVER[i]; var b: Vector2 = Layout.RIVER[i + 1]
		if x <= b.x: return lerpf(a.y, b.y, clampf(inverse_lerp(a.x, b.x, x), 0, 1))
	return Layout.RIVER[-1].y
func _good(p: Vector2) -> bool: # сухо, просторно, не на дороге и не у чужой двери
	for d in [Vector2.ZERO, Vector2(1.3, 0), Vector2(-1.3, 0), Vector2(0, 1.3), Vector2(0, -1.3)]:
		if main.world.kind(p.x + d.x, p.y + d.y) in ["water", "road", "wood"] or Obstacles.blocked(p + d, .7): return false
	return not main.spots.any(func(s): var q = s.pos.call(); return q is Vector2 and q.distance_to(p) < s.r + 3.0)
func roll() -> void: # новый набор, без вчерашних мест и не кучей
	var f: Dictionary = Game.s.flags; var old: Array = f.get("boards_old", []); var was: Array = f.get("boards_at", []); var got := []; at = []
	var ids := range(pool.size()); ids.shuffle()
	for water in [true, false]:
		var need: int = RIVERSIDE if water else COUNT - RIVERSIDE
		for i in ids:
			if need <= 0: break
			if pool[i][1] != water or was.any(func(q): return int(q) == i) or old.any(func(q): return int(q) == i): continue
			var p: Vector2 = pool[i][0]
			if water and need == RIVERSIDE and (p.y > _river(p.x) or absf(p.x) > 60): continue # хотя бы одна связка на нашем берегу и недалеко
			if at.any(func(q): return q.distance_to(p) < 24): continue
			at.append(p); got.append(i); need -= 1
	f["boards_old"] = was; f["boards_at"] = got; f["boards_v"] = pool.size()
func today() -> void: # разложить по сохранению
	var f: Dictionary = Game.s.flags; var g: Array = f.get("boards_at", [])
	if g.is_empty() or int(f.get("boards_v", 0)) != pool.size(): f.erase("boards_at"); roll(); g = f.boards_at
	at = g.map(func(i): return pool[int(i)][0])
	for k in nodes.size():
		nodes[k].visible = k < at.size() and not main._picked("boards_found", k)
		if k < at.size(): nodes[k].position = Vector3(at[k].x, main.world.height(at[k].x, at[k].y), at[k].y); nodes[k].rotation.y = k * 1.3
func _process(dt: float) -> void: # лёгкий блеск, когда проходишь рядом
	_t -= dt
	if _t > 0 or main.in_title or main.paused: return
	_t = 1.6; var p: Vector2 = main.player.pos2()
	for k in at.size():
		if nodes[k].visible and at[k].distance_to(p) < 18: main._burst(nodes[k].position + Vector3(0, .5, 0), 4, Color("fff0b0"), .14, .8, 1.0, main.shape_tex("dot"), .1)
