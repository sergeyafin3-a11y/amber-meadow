extends RefCounted
# доски: до каждого места можно дойти, наборы не повторяются, день хранится в сохранении
func run(t):
	var m = t.main; await t.wait(1); await t.talk([1]); await t.calm(); var F = m.finds
	var seen := {}; var q := [Vector2i(-11, -4)]; seen[q[0]] = true; var i := 0
	while i < q.size():
		var c: Vector2i = q[i]; i += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if seen.has(n) or n.x < -150 or n.x > 150 or n.y < -135 or n.y > 118: continue
			if m.world.kind(n.x, n.y) == "water" or Obstacles.blocked(Vector2(n), .62): continue
			seen[n] = true; q.append(n)
	t.say(["клеток", seen.size(), "мест", F.pool.size(), "у воды", F.pool.filter(func(p): return p[1]).size()])
	for p in F.pool:
		var ok := false
		for x in [-1, 0, 1]:
			for y in [-1, 0, 1]: ok = ok or seen.has(Vector2i(p[0].round()) + Vector2i(x, y))
		if not ok: t.bad("не дойти: %s" % p[0])
	var last := []
	for d in 12:
		var a: Array = Game.s.flags.boards_at.duplicate(); if a.any(func(k): return k in last): t.bad("повтор вчерашнего")
		if a.size() < F.COUNT: t.bad("мало мест: %d" % a.size())
		t.say(["день", d, F.at.map(func(p): return Vector2i(p))]); last = a; F.roll(); F.today()
	var b: Array = F.at.duplicate(); Game.save(); F.today(); if F.at != b: t.bad("после загрузки другие места")
	m.player.place(Obstacles.solve(F.at[0] + Vector2(.4, 1.2), .4)); await t.wait(1); t.say(m.cur_acts.map(func(a): return a[1])); await t.act("Собрать"); await t.calm(); t.say(["досок", Game.count("boards"), F.nodes[0].visible])
	m.player.place(Layout.HOUSE + Vector2(3.6, 5.2)); await t.wait(1); t.say(m.cur_acts.map(func(a): return a[1])); await t.act("Рассмотреть"); await t.calm(); m.player.place(Layout.HOUSE + Vector2(0, 5.6)); await t.wait(1); t.say(m.cur_acts.map(func(a): return a[1]))
	t.say("ошибок %d" % t.fails)
