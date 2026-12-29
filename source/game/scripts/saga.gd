class_name Saga extends Node
# Главная история (тексты и шаги в saga_text.gd). Состояние в Game.s.flags: sg глава, ss шаг (0: ещё не начата), sp сделанное в шаге.
var main
var things := {}    # ключ -> Node3D: камни, бутылки, стол, указатели
var busy := false
var mare: HorseActor
var _hunt := 0.0    # сколько ищем без стрелки
var _part := {}     # недоделанное руками
const FAR := Vector2(9999, 9999)
const ALL := SagaText.ALL
# что остаётся на месте, когда дело сделано
const DONE := {"bale": "bale_ok", "mark": "mark_ok", "mark_foal": "mark_foal_ok", "sign": "sign_ok", "lampoff": "lamp_ok", "ribbon": "ribbon_ok", "kite": "kite_ok", "shoepost": "shoepost", "ring": "ring", "tally": "tally", "nest": "nest"}
const TABLE := Vector2(108.5, 20.8)

const BODY := {"mark": .72, "bale": .6, "bale_ok": .6, "table7": .5, "kite": .1, "sign": .22, "lampoff": .22, "ribbon": .1, "shoepost": .12, "ring": .6, "tally": .5, "book": .45}
func setup(m) -> void:
	main = m; Obstacles.add_rect(TABLE, Vector2(3.0, .55), 0, false, "saga_table"); Obstacles.enable("saga_table", false)
	for c in ALL.size():
		for i in ALL[c].steps.size():
			var q: Dictionary = ALL[c].steps[i]; if q.k != "go": continue
			for k in q.at.size():
				var b: String = str(q.at[k].get("m", "")).trim_suffix("_foal")
				if BODY.has(b): var g := "saga_" + _key(c, i + 1, k); Obstacles.add_circle(q.at[k].p, BODY[b], b == "ring", g); Obstacles.enable(g, false)
func ev(k: String) -> int: return int(Game.s.flags.get(k, 0))
func n() -> int: return ev("sg")
func cur() -> Dictionary: return ALL[n()] if n() < ALL.size() else {}
func step() -> Dictionary: var c := cur(); var s := ev("ss"); return c.steps[s - 1] if not c.is_empty() and s > 0 and s <= c.steps.size() else {}
func ripe() -> bool: return not cur().is_empty() and ev("ss") > cur().steps.size()
func marks() -> Array: return Array(Game.s.flags.get("sp", [])).map(func(x): return int(x))
func over() -> bool: return n() >= ALL.size()
func tx(s: String) -> String: return main.valley.tx(s)
func say(w: String, t: String, c := []) -> int: return await main.say(w, tx(t), c)
func nm(id: String) -> String: return main.story.NAMES[id]

# ---------- ход истории ----------
func why() -> String: # чего не хватает, чтобы глава началась: "" можно начинать
	var d: Dictionary = cur().get("need", {})
	if d.has("tack") and not d.tack in Game.s.tack: return "tack"
	if d.has("cup") and int(Game.s.cups.get(Game.CUPS[d.cup].id, 0)) == 0: return "cup"
	if d.has("flag") and not Game.flag(d.flag): return d.flag
	return ""
func can(id: String) -> bool: return not cur().is_empty() and ev("ss") == 0 and cur().who == id and why() == ""
func _met(s: Dictionary) -> bool: # шаг уже выполнен раньше, другим путём
	if s.has("skip") and Game.flag(s.skip): return true
	return s.k == "west" and main.valley.opened() or s.k == "cup" and int(Game.s.cups.get(Game.CUPS[s.i].id, 0)) > 0
func _settle() -> void:
	if n() == ALL.size() - 1 and Game.flag("grand_done"): Game.s.flags["sg"] = ALL.size(); Game.s.flags["ss"] = 0; Game.s.flags["sp"] = []
	while not step().is_empty() and _met(step()): Game.s.flags["ss"] = ev("ss") + 1; Game.s.flags["sp"] = []; _hunt = 0; _part = {}
	if step().get("k", "") == "west" and ev("west_q") == 0: Game.s.flags["west_q"] = 1
func next() -> void:
	if step().has("set"): Game.set_flag(step().set)
	Game.s.flags["ss"] = ev("ss") + 1; Game.s.flags["sp"] = []; _hunt = 0; _part = {}; _settle(); Sound.play("page_turn", -4); Game.add_xp(main.mine(), 10); Game.touch(); Game.changed.emit(); sync()
	if ripe(): Game.toast.emit("Готово. Вернись и расскажи: %s" % nm(cur().who), "star")
func _mark(k: int) -> void:
	var m := marks()
	if not k in m: m.append(k)
	Game.s.flags["sp"] = m; Game.deed(.02); Game.touch(); sync()
	if m.size() >= (step().at.size() if step().k == "go" else step().to.size()): next()
	Game.changed.emit()
func deliver(id: String) -> bool: # разговор двигает главную историю
	_settle(); var s := step(); var k: String = s.get("k", "")
	if k == "talk" and s.to == id:
		for l in s.say: await say(l[0], l[1])
		next(); if ripe() and cur().who == id: await _finish()
		return true
	if k == "talks" and s.to.has(id) and not s.to.keys().find(id) in marks():
		if s.to[id].any(func(l): return l[0] == ""): Sound.play("page_turn")
		for l in s.to[id]: await say(l[0], l[1])
		_mark(s.to.keys().find(id)); return true
	if k == "bring" and s.to == id and main.valley.has(s.it):
		for a in s.it: main.valley._take(a, s.it[a])
		Sound.play("coin", -8)
		for l in s.say: await say(l[0], l[1])
		next(); return true
	if ripe() and cur().who == id: await _finish(); return true
	return false
func remind(id: String) -> void: # пришла без нужных вещей: сосед сам скажет, чего не хватает
	var s := step()
	if s.get("k", "") == "bring" and s.to == id and not main.valley.has(s.it): await say(id, "Помню про наше дело. Осталось принести: %s." % main.valley.lack(s.it))
func offer(id: String) -> bool:
	_settle()
	if not can(id): return false
	var c := cur(); var a: Array = c.say_won if c.has("say_won") and int(Game.s.cups.get(Game.CUPS[0].id, 0)) > 0 else c.say
	for k in a.size() - 1: await say(id, a[k])
	if await say(id, a[-1], [c.yes, "Чуть позже"]) != 0: return false
	Game.s.flags["ss"] = 1; Game.s.flags["sp"] = []; _hunt = 0; _settle(); Sound.play("quest_done", -6); Game.touch(); sync(); Game.changed.emit()
	Game.toast.emit("Глава %d. %s" % [n() + 1, c.name], "star"); return true
func _finish() -> void:
	var c := cur()
	for l in c.end: await say(c.who, l)
	Game.s.flags["sg"] = n() + 1; Game.s.flags["ss"] = 0; Game.s.flags["sp"] = []
	if c.has("tack") and not c.tack in Game.s.tack: Game.s.tack.append(c.tack); Game.toast.emit("%s теперь у тебя" % Game.TACK[c.tack].name, c.tack)
	Sound.play("quest_done"); main.hearts(main.npcs[c.who].position + Vector3(0, 2.2, 0), 10); main.confetti(main.player.wpos()); Game.earn(c.pay); Game.add_xp(main.mine(), 60); Game.add_trust(main.mine(), 5); Game.deed(.06)
	for g in c.gift: Game.give(g, c.gift[g])
	_settle(); Game.save(); sync(); Game.changed.emit()

# ---------- что писать в заметках ----------
func where() -> Variant:
	var s := step()
	match s.get("k", ""):
		"talk": return main.npcs[s.to].home
		"talks":
			var best: Variant = null; var bd := 99999.0
			for k in s.to.size():
				var d: float = main.player.pos2().distance_to(main.npcs[s.to.keys()[k]].home)
				if not k in marks() and d < bd: bd = d; best = main.npcs[s.to.keys()[k]].home
			return best
		"bring": var so: Variant = null if main.valley.has(s.it) else main.valley._source(s.it); return so if so != null else main.npcs[s.to].home
		"ride": return s.pts[0]
		"scene": return s.p
		"west": return Layout.SCREE + Vector2(6, 0)
		"go":
			if s.get("quiet", false) and _hunt < 150: return null
			if s.get("chain", false): return s.at[marks().size()].p
			var best: Variant = null; var bd := 99999.0
			for k in s.at.size(): if not k in marks() and main.player.pos2().distance_to(s.at[k].p) < bd: bd = main.player.pos2().distance_to(s.at[k].p); best = s.at[k].p
			return best
	return null
func line() -> Dictionary: # строка главной истории; {} когда впереди скачка или глава ещё не готова
	if over() or cur().is_empty(): return {}
	if ev("ss") == 0:
		match why():
			"": return {"t": "Загляни сюда: %s" % nm(cur().who), "h": "Глава %d. «%s»" % [n() + 1, cur().name], "p": main.npcs[cur().who].home}
			"met_maya": return {"t": "Познакомься с Майей", "h": "Она ведёт книгу скачек на ипподроме, по дороге на север от деревни", "p": main.npcs.maya.home}
		return {}
	if ripe(): return {"t": "Вернись и расскажи: %s" % nm(cur().who), "h": "Глава «%s» почти закончена" % cur().name, "p": main.npcs[cur().who].home}
	var s := step(); var m := marks().size()
	if s.is_empty() or s.k == "cup" or _met(s): return {}
	if s.k == "west": return main.valley.west_line()
	var t: String = s.t; var h: String = s.h
	match s.k:
		"talks": t += ": %d из %d" % [m, s.to.size()]
		"go":
			if s.at.size() > 1: t += ": %d из %d" % [m, s.at.size()]
			if s.get("chain", false): h = s.at[m].get("h", s.h)
			if s.get("quiet", false) and _hunt >= 150: h = "Стрелка покажет место, если искать надоело"
		"bring": h = "%s. %s" % [", ".join(s.it.keys().map(func(a): return "%s %d из %d" % [Valley.iname(a), mini(int(s.it[a]), main.valley._n(a)), int(s.it[a])])), s.h]
	return {"t": tx(t), "h": tx(h), "p": where()}

# ---------- точки ----------
func add_spots() -> void:
	for k in 6:
		main.spot(func(): return _pt(k), 2.5, 1.5, func(): return step().at[k].t if step().get("k", "") == "go" and k < step().at.size() else "", func():
			if busy or step().get("k", "") != "go" or k >= step().at.size(): return []
			if step().at[k].get("foot", false) and main.player.horse: return [["act1", "Слезть и подойти", func(): main.player.dismount()]]
			return [["act1", step().at[k].a, func(): _go(k)]])
	main.spot(func(): return step().p if step().get("k", "") == "scene" and not busy else FAR, 4.6, 1.8, func(): return step().get("t", ""), func():
		if main.player.horse: return [["act1", "Слезть с лошади", func(): main.player.dismount()]]
		return [["act1", step().act, _scene]] if Game.is_evening() else [["act1", "Осмотреться", func(): Game.toast.emit("Все соберутся, когда стемнеет. Можно посидеть на лавочке и дождаться", "moon")]])
	main.spot(func(): return step().pts[0] if step().get("k", "") == "ride" and main.tales.ride.is_empty() else FAR, 6.0, 1.8, func(): return step().get("t", ""), func(): return [["act1", "Поехать под флажками", _ride]] if main.player.horse else [["act1", "Осмотреться", func(): Game.toast.emit("Здесь начинается дорога под флажками. Возвращайся верхом", "horseshoe")]])
func _pt(k: int) -> Vector2:
	var s := step(); if busy or s.get("k", "") != "go" or k >= s.at.size() or k in marks(): return FAR
	if s.get("chain", false) and k != marks().size(): return FAR
	return s.at[k].p
func _process(dt: float) -> void:
	if main != null and not main.in_title and not Game.s.is_empty() and main.player: _number()
	if main == null or main.in_title or main.paused or Game.s.is_empty() or main.talking or main.ui.is_open() or main.race.on: return
	if step().get("quiet", false): var was := _hunt; _hunt += dt; if was < 150 and _hunt >= 150: Game.changed.emit()
	for k in things: if things[k].has_meta("lamp") and things[k].get_meta("halo").visible: things[k].get_meta("lamp").light_energy = _lit()
	var kt: Node3D = things.get("k3_4_0")
	if kt and kt.has_meta("fly"): _fly(kt, 1.0)

# ---------- руками ----------
func _walk(p: Vector2, r: float, front := false, near := false, aim := Vector2.ZERO) -> void: # обойти предмет и встать сбоку, чтобы он был виден
	var pl: Player = main.player; var best := pl.pos2(); var bd := 1e9
	for a in ([Vector2(0, -1), Vector2(0, 1)] if front else [Vector2(-.52, .86), Vector2(.52, .86)] if near else []) + [Vector2(-.87, .5), Vector2(.87, .5), Vector2(-1, .1), Vector2(1, .1), Vector2(0, 1), Vector2(0, -1)]:
		var q: Vector2 = p + a.normalized() * r
		if Obstacles.blocked(q, .22): continue
		best = q; break
	var c0 := pl.pos2() - p; var a0 := c0.angle(); var r0 := maxf(c0.length(), .1); var c1 := best - p; var da := wrapf(c1.angle() - a0, -PI, PI); var far := absf(da) * (r0 + r) * .5 + absf(r0 - c1.length())
	pl.busy = 999; pl.speed = 0; var c := Chores.new(main); var time := clampf(far * .5, .15, 2.2); if far > .15: pl._clip = ""; pl.clip("walk", clampf(far / time / 1.3, .6, 1.4))
	var last := [pl.pos2()]
	await c._run(time, func():
		var w := smoothstep(0, time, c.t); var q: Vector2 = p + Vector2.from_angle(a0 + da * w) * lerpf(r0, c1.length(), w); var v: Vector2 = q - last[0]
		if v.length() > .002: pl.yaw = lerp_angle(pl.yaw, atan2(v.x, v.y), .25)
		last[0] = q; pl.place(q); pl.rotation.y = pl.yaw)
	pl.clip("idle"); var y0 := pl.yaw; var turn := wrapf(atan2(p.x + aim.x - best.x, p.y + aim.y - best.y) - y0, -PI, PI)
	await c._run(.35, func(): pl.yaw = y0 + turn * smoothstep(0, .35, c.t); pl.rotation.y = pl.yaw)
func _go(k: int) -> void:
	var s := step(); var q: Dictionary = s.at[k]; var pl: Player = main.player; busy = true; main.talking = true
	if q.has("hold"):
		if not await _work(k, q):
			busy = false; main.talking = false; return
	elif pl.horse: var c := Chores.new(main); await c.saddle(main.valley._v(q.p, .5), 1.8, [[.8, func(): Sound.play("harvest_pop", -4)]])
	elif q.get("m", "") in ["track", "ring", "tally", "shoepost"]: await _regard(q)
	elif q.get("m", "") == "bottle": await _fish(k, q)
	else:
		var c := Chores.new(main); await c.approach(q.p, .85); await c.move("pickup", 1.0, 1.5, [[.7, func(): Sound.play("harvest_pop", -4); main.sparkle(main.valley._v(q.p, .8)); var th = things.get(_key(n(), ev("ss"), k)); if th and not DONE.has(q.get("m", "")): th.visible = false]])
	await say("", q.l); _unlook(); busy = false; main.talking = false
	if step() == s: _mark(k)
var _still := [] # лошади, которые подождут, пока герой занят
func _hush(p: Vector2) -> void: # лошади и собака рядом стоят смирно и не лезут в кадр
	for h in main.horses.values(): if h.mode == "follow" and h.pos2().distance_to(p) < 14 and not h in _still: h.mode = "still"; _still.append(h)
func _unhush() -> void:
	for h in _still: if is_instance_valid(h) and h.mode == "still" and h.data.with_me: h.mode = "follow"
	_still = []
func _seen(a: Vector2, b: Vector2) -> bool: # между камерой и делом нет лошади
	return not main.horses.values().any(func(h): return h != main.player.horse and Geometry2D.get_closest_point_to_segment(h.pos2(), a, b).distance_to(h.pos2()) < 2.1)
func _clear(a: Vector2, b: Vector2) -> void: # если стоит, отходит в сторону
	var d := (b - a).normalized()
	for h in main.horses.values():
		if h == main.player.horse: continue
		var c := Geometry2D.get_closest_point_to_segment(h.pos2(), a - d * 1.5, b)
		if c.distance_to(h.pos2()) < 2.1: var s := signf((h.pos2() - c).dot(Vector2(-d.y, d.x))); h.place(Obstacles.solve(c + Vector2(-d.y, d.x) * (1.0 if s == 0 else s) * 3.8, .7)); h.mode = "still"; if not h in _still: _still.append(h)
var _held: Node3D
func _regard(q: Dictionary) -> void: # подойти и рассмотреть
	var pl: Player = main.player; await _walk(q.p, .95, false, true); _hush(q.p); var v3: Vector3 = main.valley._v(q.p); var side := 1.0 if pl.pos2().x < q.p.x else -1.0; var y: float = {"shoepost": 1.0, "tally": .6}.get(q.m, .1)
	var to := v3 + Vector3(.4 if q.m == "shoepost" else 0.0, y, 0); main.glide(v3 + _eye(q.p, side) * Vector3(.85, 1.1, .85), v3 + Vector3(0, maxf(.45, y * .8), 0), 40, 1.3); var t0 := Time.get_ticks_msec()
	pl.pose = func(): var e := smoothstep(0, 700, Time.get_ticks_msec() - t0); Touch.turn(pl.sk, pl.sk.find_bone("Abdomen"), Quaternion(Vector3.RIGHT, (.34 if y < .5 else .12) * e)); Touch.look(pl.sk, to, e)
	await main.get_tree().create_timer(1.0).timeout
func _fish(k: int, q: Dictionary) -> void: # достать бутылку из камышей и показать её себе
	var pl: Player = main.player; var c := Chores.new(main); await _walk(q.p, .62, false, true); _hush(q.p); var v3: Vector3 = main.valley._v(q.p); var side := 1.0 if pl.pos2().x < q.p.x else -1.0; main.glide(v3 + _eye(q.p, side) * Vector3(.85, 1.05, .85), v3 + Vector3(-.2 * side, .75, 0), 40, 1.2)
	await c.move("pickup", .9, 1.7, [[.8, func():
		Sound.play("harvest_pop", -4); var th = things.get(_key(n(), ev("ss"), k)); if th: th.get_meta("b").visible = false; th.get_meta("glow").visible = false; th.get_meta("hl").visible = false
		_held = SagaThings.make("flask", main); pl.tool_bone.add_child(_held)]])
	pl.busy = 999; var t0 := Time.get_ticks_msec(); var ev: Vector3 = _eye(q.p, side); var y0: float = pl.yaw; var cw := atan2(q.p.x + ev.x * .85 - pl.pos2().x, q.p.y + ev.z * .85 - pl.pos2().y); var y1 := y0 + wrapf(cw - y0, -PI, PI); y1 -= signf(y1 - y0) * minf(absf(y1 - y0), .75)
	pl.pose = func():
		var e := smoothstep(0, 700, Time.get_ticks_msec() - t0); pl.yaw = lerpf(y0, y1, e); pl.rotation.y = pl.yaw; var f := Vector3(sin(pl.yaw), 0, cos(pl.yaw)); var r := Vector3(-f.z, 0, f.x); var at := pl.global_position + f * .34 + r * .06 + Vector3(0, 1.0, 0)
		Touch.hand(pl.sk, "R", at, (f + Vector3(0, .5, 0)).normalized(), (-r * .8 + Vector3(0, .3, 0)).normalized(), e, .5); Touch.look(pl.sk, at, e)
	await main.get_tree().create_timer(.6).timeout
func _unlook() -> void:
	if main.player.pose.is_valid() or _held: main.player.pose = Callable(); main.player.busy = 0; main.player._clip = ""; main.player.clip("idle"); _unhush(); main.unglide(1.2)
	if is_instance_valid(_held): _held.queue_free()
	_held = null
func _eye(p: Vector2, side: float) -> Vector3: # откуда смотреть, чтобы ничего не заслоняло
	for e in [Vector2(1.1, 3.7), Vector2(2.4, 3.1), Vector2(-.6, 3.8), Vector2(-2.0, 3.3), Vector2(3.6, 1.5), Vector2(-3.4, 2.0), Vector2(1.0, 2.7)]:
		var o := Vector2(e.x * side, e.y); var ok := true
		for i in range(3, 13): if Obstacles.blocked(p + o * (i * .1), .3): ok = false; break
		if ok and _seen(p + o, p): return Vector3(o.x, 1.9, o.y)
	return Vector3(1.1 * side, 1.9, 3.0)
func _work(k: int, q: Dictionary) -> bool: # держать клавишу: дело делается руками и видно, как оно меняется
	var pl: Player = main.player; var v3: Vector3 = main.valley._v(q.p); var fx: String = q.get("fx", ""); var hy: float = q.get("hy", 1.0); var key := _key(n(), ev("ss"), k); var st := {"a": 0.0, "e": 0.0, "snd": 0.0, "p": float(_part.get(k, 0.0))}
	var still: bool = q.get("still", false) or q.get("sit", false)
	if not still: await _walk(q.p, {"kite": .45, "moss": 1.04, "branch": .8, "sew": .82, "sign": .6, "lamp": .6, "ribbon": .55, "cloth": .95, "cups": .95}.get(fx, .6), fx in ["sew", "cloth", "cups"], fx == "moss", Vector2(0, .75) if fx == "moss" else Vector2.ZERO)
	else:
		pl.busy = 999; pl.speed = 0; pl.clip("sit" if q.get("sit", false) else "idle")
		if q.get("sit", false): pl.place(q.p + Vector2(-.95, .25)); pl.yaw = 1.25; pl.rotation.y = pl.yaw; _log(pl.pos2(), pl.yaw, _seats)
	_hush(q.p)
	var node: Node3D = things.get(key, things.get("table") if fx in ["cloth", "cups", "flags", "lamp"] else null); var side := 1.0 if pl.pos2().x < q.p.x else -1.0
	match fx:
		"kite": main.glide(v3 + Vector3(3.4, 1.0, 6.2), v3 + Vector3(-1.6, 3.6, -3), 52, 1.6)
		"star": main.glide(v3 + Vector3(-3.6, 1.9, 5.6), v3 + Vector3(1.0, 1.1, -.4), 42, 2.0); _star_in(q.p)
		"cloth", "cups", "flags": main.glide(main.valley._v(TABLE, 2.6) + Vector3(0, 0, 7.4), main.valley._v(TABLE, .9), 46, 1.3)
		"sew": var ey := Vector3(.75 * side, 2.35, 1.75); _clear(q.p + Vector2(ey.x, ey.z), q.p); main.glide(v3 + ey, v3 + Vector3(0, .95, -.25), 40, 1.3)
		_: main.glide(v3 + q.get("eye", _eye(q.p, side)), v3 + Vector3(-.15 * side, minf(hy, 1.0) * .8, 0), 40, 1.2)
	var tool: Node3D = null
	if fx == "sew": tool = SagaThings.make("quill" if q.m == "book" else "needle", main); main.add_child(tool); tool.visible = false
	if not still:
		pl.pose = func():
			var f := Vector3(sin(pl.yaw), 0, cos(pl.yaw)); var r := Vector3(-f.z, 0, f.x); var e: float = st.e; var o: float = st.a
			if hy < 1.0: Touch.turn(pl.sk, pl.sk.find_bone("Abdomen"), Quaternion(Vector3.RIGHT, (1.05 - hy) * .75 * e)); Touch.turn(pl.sk, pl.sk.find_bone("Head_2"), Quaternion(Vector3.RIGHT, -(1.05 - hy) * .2 * e))
			if fx == "moss": # ладонь ведёт по мху и опускается вслед за ним
				var x := .13 * cos(o * 5.5) - .04 * side; var y := lerpf(.60, .16, st.p) + .035 * sin(o * 5.5); var at: Vector3 = v3 + Basis(Vector3.RIGHT, -.12) * (SagaThings._on(x, y, .03) * 1.38); var sd := "R" if side > 0 else "L"
				Touch.turn(pl.sk, pl.sk.find_bone("Abdomen"), Quaternion(Vector3.RIGHT, lerpf(.42, .72, st.p) * e)); Touch.look(pl.sk, at, .9 * e)
				Touch.hand(pl.sk, sd, at, Vector3(.75 * side, .55, -.1).normalized(), Vector3(0, -.1, -1).normalized(), e, .5); return
			if fx == "sew": # игла (или перо) идёт по шву, вторая рука придерживает
				var sm: bool = q.m == "book"; var u: float = clampf((st.p - .22) / .78, 0, 1); var h0 := v3 + Vector3(0, .50 if sm else .87, 0); var w := Vector3(lerpf(-.17, .17, minf(1, u * 2)), 0, 0) if u < .5 else Vector3(0, 0, lerpf(-.17, .17, u * 2 - 1))
				if sm: w = Vector3(lerpf(.14, -.14, u) + .008 * sin(o * 9), 0, .06 + .012 * cos(o * 7))
				var lift := .012 if sm else .015 + .10 * pow(maxf(0, sin(o * 4.2)), 1.5); var tip: Vector3 = h0 + w + Vector3(0, lift, 0); var g := tip + Vector3(0, .085, 0) - f * .03
				Touch.turn(pl.sk, pl.sk.find_bone("Abdomen"), Quaternion(Vector3.RIGHT, (.62 if sm else .30) * e)); Touch.look(pl.sk, h0 + w, 1.0 * e)
				Touch.hand(pl.sk, "R", g, (f * .75 + Vector3(0, -.65, 0)).normalized(), (Vector3.DOWN * .5 - r * .8).normalized(), e, .5); Touch.hand(pl.sk, "L", h0 - r * .23 - f * .08 + Vector3(0, .02, 0), (f + r * .3).normalized(), Vector3.DOWN, e, .5)
				if is_instance_valid(tool): tool.visible = e > .8; tool.global_position = tip; tool.rotation = Vector3(0, pl.yaw, 0); if tool.has_meta("thread"): SagaThings.thread(tool, h0 + w * .8 + Vector3(0, .004, 0))
				return
			var c: Vector3 = pl.global_position + f * (.43 + (.1 if hy < 1.0 else 0.0)) + Vector3(0, hy, 0); var a := Vector3.ZERO; var b := Vector3.ZERO
			match fx:
				"kite": a = Vector3(0, .07 * sin(o * 5), 0); b = -a
				"cloth": a = r * .16 * sin(o * 3.2); b = a
				"branch": a = -f * .05 * sin(o * 5); b = a
				"sign": a = Vector3(0, .02 * sin(o * 9), 0); b = a
				_: a = Vector3(0, .03 * sin(o * 6), 0) + r * .03 * cos(o * 6); b = -a
			Touch.hand(pl.sk, "R", c + r * .12 + a, (f + Vector3(0, .15, 0)).normalized(), (Vector3.DOWN + f * .3).normalized(), e, .4)
			if fx != "lamp" and fx != "cups": Touch.hand(pl.sk, "L", c - r * .12 + b, (f + Vector3(0, .15, 0)).normalized(), (Vector3.DOWN + f * .3).normalized(), e, .4)
			if fx == "kite" and things.has(key): Touch.look(pl.sk, things[key].get_meta("fly").global_position, .8 * e)
	if node: node.get_meta("hl").visible = false
	var hold := Hold.make(main); hold.set_meta("icon", {"kite": "kite", "star": "heart", "sew": "star"}.get(fx, "heart") if ResourceLoader.exists("res://art/ui/icons/%s.png" % {"kite": "kite", "star": "heart", "sew": "star"}.get(fx, "heart")) else "star")
	var ring: Vector3 = {"kite": Vector3(1.7, 1.1, .8), "star": Vector3(0, 2.4, 0), "moss": Vector3(.55 * side, 1.75, 0), "sew": Vector3(1.0, 1.35, -.5)}.get(fx, Vector3(0, maxf(hy, .9) + .75, 0))
	var r := await hold.run(func(): return v3 + ring, q.hold[0], q.hold[1], func(p: float, on: bool, dt: float):
		st.e = move_toward(st.e, 1.0, dt * 3); st.p = p; if on: st.a += dt; st.snd -= dt
		if on and st.snd <= 0: st.snd = .55; Sound.play({"moss": "scratch", "branch": "scratch", "cups": "coin", "sign": "scratch"}.get(fx, "page_turn"), -14) if fx != "star" else null
		if node and is_instance_valid(node): _fx(fx, node, p, st.a)
		if fx == "star": _star(p, q.p), _part.get(k, 0.0))
	hold.done(); _part[k] = minf(r, .95)
	var c := Chores.new(main); var e0: float = st.e; await c._run(.3, func(): st.e = e0 * (1 - minf(1, c.t / .3)))
	if tool: tool.queue_free()
	pl.pose = Callable()
	if r < 1 or not q.get("sit", false): pl._clip = ""; pl.clip("idle"); pl.busy = 0
	if r < 1:
		_rise(); _unhush(); main.unglide(); if fx == "star": _star_out()
		return false
	_part.erase(k); Sound.play("quest_done", -8); if fx != "star": main.sparkle(v3 + Vector3(0, hy, 0)); main.hearts(v3 + Vector3(0, hy + .6, 0), 4)
	_after = fx; main.get_tree().create_timer(.1).timeout.connect(func(): _unview(fx)); return true
var _after := ""
var _seats := []
func _rise() -> void: # встать с бревна
	if _seats.is_empty(): return
	for l in _seats: l.queue_free()
	_seats.clear(); var pl: Player = main.player; pl.busy = 0; pl._clip = ""; pl.clip("idle")
func _unview(fx: String) -> void: # камера возвращается, когда подпись прочитана
	while main.talking and is_inside_tree(): await main.get_tree().process_frame
	_rise(); _unhush(); main.unglide(1.4); if fx == "star": _star_out()
func _fx(fx: String, nd: Node3D, p: float, a: float) -> void:
	match fx:
		"moss":
			var i := 0; var ms := nd.find_children("moss*", "", true, false); ms.sort_custom(func(u, w): return u.position.x * .4 + u.position.y > w.position.x * .4 + w.position.y)
			for m in ms: var w := clampf(p * ms.size() - i, 0, 1); m.scale = m.get_meta("s") * maxf(.001, 1 - w); i += 1
		"sew":
			var i := 0
			for m in nd.find_children("scrap*", "", true, false): var w := clampf(p * 18 - i, 0, 1); m.position = m.get_meta("a").lerp(m.get_meta("b"), smoothstep(0, 1, w)); m.rotation.y = lerpf(m.get_meta("r"), 0, w); i += 1
			var js := nd.find_children("stitch*", "", true, false); for j in js.size(): js[j].visible = p > .22 + .78 * (j + .7) / js.size()
		"kite": _fly(nd, p)
		"cloth", "cups", "flags", "lamp": pass
		"branch": nd.get_child(0).position = Vector3(0, 0, -1.9 * smoothstep(0, 1, p)); nd.get_child(0).rotation.y = .5 * p + .015 * sin(a * 8)
		"sign": nd.get_child(0).rotation.z = lerpf(.42, 0, smoothstep(0, 1, p)) + .012 * sin(a * 9) * (1 - p)
		"ribbon": for m in nd.find_children("red*", "", true, false): m.scale = Vector3.ONE * maxf(.001, smoothstep(0, 1, p))
	if fx in ["cloth", "cups", "flags", "lamp"] and things.has("table"): _lay(things.table, fx, p)
	if fx == "lamp" and nd.has_meta("lamp"): nd.get_meta("lamp").light_energy = _lit() * p; nd.get_meta("halo").visible = p > .6
func _fly(nd: Node3D, p: float) -> void: # змей поднимается и гуляет на ветру, нитка тянется к колышку
	var k: Node3D = nd.get_meta("fly"); var s: MeshInstance3D = nd.get_meta("line"); var t := Time.get_ticks_msec() * .001; var u := smoothstep(0, 1, p)
	var to := Vector3(-3.5 * u - .6 * sin(t * .7) * u, 1.0 + 8.0 * u + .35 * sin(t * 1.3) * u - 1.2 * sin(p * PI * 3) * (1 - p) * u, -6.5 * u + .5 * cos(t * .5) * u)
	k.position = to; k.rotation = Vector3(-.5 + .1 * sin(t * 1.7), .25 * sin(t * .9), .15 * sin(t * 1.3)); var from := Vector3(0, lerpf(1.2, .45, 1.0 if not busy else 0.0), 0); var d := to - from
	s.position = from + d * .5; s.scale = Vector3(1, d.length(), 1); s.quaternion = Quaternion(Vector3.UP, d.normalized())

# ---------- старая кобылка со звёздочкой ----------
var _from := Vector2.ZERO
func _star_in(p: Vector2) -> void:
	_star_out(); var d: Dictionary = Game.make_horse("", "bay", 30, {"blaze_amount": .55, "hair": "8d857c"}); d["id"] = -11; d["dirt"] = 0.0
	mare = HorseActor.new(); main.add_child(mare); _from = Obstacles.solve(p + Vector2(12, -7), .7); mare.setup(main, d, _from); mare.mode = "still"
func _star(p: float, at: Vector2) -> void:
	if mare == null: return
	var u := clampf(p / .72, 0, 1); var to: Vector2 = main.player.pos2() + Vector2(2.0, -.35); var was := mare.pos2(); var q := _from.lerp(to, smoothstep(0, 1, u)); mare.mode = "still"; var v := q - was
	if v.length() > .004: mare.yaw = lerp_angle(mare.yaw, atan2(v.x, v.y), .12); mare.clip("walk", clampf(v.length() / maxf(.01, get_process_delta_time()) / 1.4, .4, 1.3))
	else: mare.clip("idle")
	mare.place(q)
	if u >= 1: mare.nod = .35; mare.yaw = lerp_angle(mare.yaw, atan2(main.player.pos2().x - q.x, main.player.pos2().y - q.y), .06); mare.rotation.y = mare.yaw
func _star_out() -> void:
	if mare == null or not is_instance_valid(mare): mare = null; return
	var m := mare; mare = null; m.nod = 0; m.home = Rect2(_from - Vector2(3, 3), Vector2(6, 6)); m.mode = "free"
	while is_instance_valid(m): # уходит насовсем, только когда её уже не видно
		await get_tree().create_timer(1.5).timeout
		if is_instance_valid(m) and m.pos2().distance_to(main.player.pos2()) > 42: m.queue_free(); return

# ---------- прогулка и вечера ----------
func _ride() -> void:
	var s := step(); var d := 0.0
	for k in range(1, s.pts.size()): d += s.pts[k].distance_to(s.pts[k - 1])
	main.tales.ride = {"pts": s.pts, "i": 0, "t": 0.0, "par": ceilf(d / 7.0), "k": -1, "arm": false, "who": "saga", "title": s.t}; main.tales._gate(); Sound.play("race_bell", -8); Game.toast.emit("Поехали под флажками, без спешки", "flag"); Game.changed.emit()
func rode(ok: bool) -> void:
	if not ok: Game.toast.emit("Флажки подождут до следующего раза", "flag"); return
	main.hearts(main.player.wpos() + Vector3(0, 2.2, 0), 8); Sound.play("quest_done"); Game.deed(.06); Game.add_xp(main.mine(), 24); if step().get("k", "") == "ride": next()
func _scene() -> void:
	var s := step(); busy = true; main.talking = true; await main.ui.fade(1, .9); var back := {}; var at: Vector2 = s.p; var pl: Player = main.player; var lit := []; var tb: bool = s.id == "table"; var hs := {}; var i := 0
	for h in main.horses.values(): if h.pos2().distance_to(at) < 16: hs[h] = [h.pos2(), h.mode]; h.mode = "still"; h.place(Obstacles.solve(at + (Vector2(-7 - i * 2.4, 2.0) if tb else Vector2(6.5 + i * 2.2, 5.0)), .8)); i += 1
	for id in s.who: var q: Npc = main.npcs[id]; back[id] = q.pos2(); q.stand(); q.place(at + s.who[id]); q.face(at + (Vector2(s.who[id].x if id != "maya" else 0.0, -3.0) if tb else Vector2.ZERO)); _seat(q, at + s.who[id], lit, not tb) if q.ap.has_animation("sit") or q.ap.has_animation("sit-loop") else null
	pl.busy = 999; pl.speed = 0; pl.place(at + (Vector2(-.3, -2.0) if tb else Vector2(1.0, 1.35))); pl.face(at + (Vector2(-.3, -3) if tb else Vector2.ZERO)); if not tb: _log(pl.pos2(), pl.yaw, lit)
	pl.position += Vector3(sin(pl.yaw), 0, cos(pl.yaw)) * .17; pl._clip = ""; pl.clip("sit"); main._look = pl.wpos(); Game.sun_goal = .97; Game.sun = .97; main._sun(.97); main.update_music(); Sound.music("mus_evening")
	var v3: Vector3 = main.valley._v(at)
	if tb: main.view = {"eye": v3 + Vector3(3.2, 2.5, 3.4), "at": v3 + Vector3(-.2, .75, -3.0), "fov": 48}
	else:
		main.view = {"eye": v3 + Vector3(-.9, 2.0, 4.3), "at": v3 + Vector3(0, .55, -.3), "fov": 50}
		var f := _fire(); main.add_child(f); f.position = v3; lit.append(f)
	if tb:
		for x in [-2.6, 0.0, 2.6]: var o := _warm(6.5, 1.5); main.add_child(o); o.position = v3 + Vector3(x, 2.1, -2.9); lit.append(o)
	await main.ui.fade(0, 1.2)
	for l in s.say:
		await say(l[0], l[2] if l.size() > 2 and int(Game.s.cups.get("valley", 0)) > 0 else l[1])
	for h in Game.s.horses: Game.add_trust(int(h.id), 4)
	await main.ui.fade(1, 1.0); main.view = {}
	for id in back: var q: Npc = main.npcs[id]; q.mode = "home"; q.one_shot = 0; q._clip = ""; q.place(back[id])
	for h in hs: if is_instance_valid(h): h.place(hs[h][0]); h.mode = hs[h][1]
	for e in lit: e.queue_free()
	pl.busy = 0; pl._clip = ""; pl.clip("idle"); pl.place(Obstacles.solve(at + (Vector2(0, 0) if tb else Vector2(.6, 2.4)), .35)); next(); await main.ui.fade(0, .9)
	if ripe(): Game.changed.emit()
	busy = false; main.talking = false
func _log(p: Vector2, yaw: float, lit: Array) -> void:
	var l := Env.make("log"); l.scale = Vector3(.62, .62, .5); l.rotation.y = yaw; main.add_child(l); l.position = main.valley._v(p) - Vector3(0, .02, 0); lit.append(l)
func _seat(q: Npc, p: Vector2, lit: Array, lg: bool) -> void: # сосед садится
	if lg: _log(p, q.yaw, lit)
	q.position += Vector3(sin(q.yaw), 0, cos(q.yaw)) * .15; q.act("sit", 9999)
func _warm(r: float, e: float) -> OmniLight3D: var o := OmniLight3D.new(); o.light_color = Color(1, .62, .28); o.omni_range = r; o.omni_attenuation = .8; o.light_energy = e; return o
func _fire() -> Node3D:
	var f := Node3D.new(); for k in 5: var l := Env.make("log"); l.scale = Vector3.ONE * .24; l.rotation.y = k * TAU / 5; l.position = Vector3(sin(k * TAU / 5), 0, cos(k * TAU / 5)) * .2; f.add_child(l)
	var fl := Node3D.new(); f.add_child(fl); fl.scale = Vector3.ONE * .6; Tales.flames(fl); var o := _warm(9.0, 1.8); o.position.y = .9; f.add_child(o)
	var h: MeshInstance3D = main.world._halo(); h.position.y = .55; h.scale = Vector3.ONE * 1.1; f.add_child(h); return f

# ---------- соседи вдоль дороги на Большой скачке ----------
const CHEER := {"leva": Vector2(104, -30), "vera": Vector2(104.2, -8.5), "arkhip": Vector2(79.1, 47.6), "tihon": Vector2(38, 62), "asya": Vector2(-57, 30), "marta": Vector2(-90, -52), "gordey": Vector2(20, -57)}
var _fans := {}
func cheer(on: bool) -> void:
	if not on:
		for id in _fans: var q: Npc = main.npcs[id]; q.mode = "home"; q.one_shot = 0; q._clip = ""; q.place(_fans[id])
		_fans = {}; return
	var c: Course = main.race.course
	for id in CHEER:
		if id in Valley.NEW and not main.valley.opened(): continue
		var s := 0; for i in c.pts.size(): if c.pts[i].distance_to(CHEER[id]) < c.pts[s].distance_to(CHEER[id]): s = i
		for l in [5.4, -5.4, 6.6, -6.6, 8.0, -8.0]:
			var p := c.at(s, l); if Obstacles.blocked(p, .4) or main.world.height(p.x, p.y) < main.world.height(c.pts[s].x, c.pts[s].y) - .8: continue
			var q: Npc = main.npcs[id]; _fans[id] = q.pos2(); q.visible = true; q.process_mode = PROCESS_MODE_INHERIT; q.stand(); q.place(p); q.face(c.at(maxf(0, s - 14), 0)); q.act("wave", 9999); break

# ---------- что стоит в мире ----------
func _key(c: int, s: int, k: int) -> String: return "k%d_%d_%d" % [c, s, k]
func _want() -> Dictionary:
	var w := {}; var g := n(); var s := ev("ss")
	for c in ALL.size():
		for i in ALL[c].steps.size():
			var q: Dictionary = ALL[c].steps[i]; if q.k != "go": continue
			for k in q.at.size():
				var m: String = q.at[k].get("m", ""); if m == "": continue
				var past: bool = c < g or c == g and (i + 1 < s or i + 1 == s and k in marks()); var now: bool = c == g and i + 1 == s and not past
				if past: m = DONE.get(m, "")
				elif now and q.get("chain", false) and k != marks().size() and not m.begins_with("mark"): m = ""
				elif not now and not (m.begins_with("mark") and main.valley.opened()): m = ""
				if m.begins_with("kite") and main.valley.cur("leva").get("kite", false) and main.valley.ev("cs_leva") > 0: m = "" # змей в гостях за озером
				if m != "": w[_key(c, i + 1, k)] = [m, q.at[k].p, now and not q.get("quiet", false) and not (q.get("chain", false) and k != marks().size()), q.at[k]]
	if g == 4 and s >= 3 and s <= 4: w["table"] = ["table", TABLE, false, {}]
	return w
func reset() -> void:
	if main.holding: main.hold_out = true
	_still = []; busy = false; _hunt = 0; _part = {}
	for k in things: things[k].queue_free(); Obstacles.enable("saga_" + k, false)
	things.clear()
	if mare: mare.queue_free(); mare = null
	if not Game.s.is_empty():
		if not Game.s.flags.has("sg"): # ранчо из прежних обновлений: следующая скачка остаётся открытой, как была
			Game.s.flags["sg"] = 0; if int(Game.s.day) > 1: Game.s.flags["cup_free"] = Game.s.cups.values().filter(func(x): return int(x) > 0).size() + 1
		_settle()
	sync()
func sync() -> void:
	if Game.s.is_empty(): return
	_settle(); var w := _want()
	for k in things.keys(): if not w.has(k) or things[k].get_meta("m") != w[k][0]: things[k].queue_free(); things.erase(k); Obstacles.enable("saga_" + k, false)
	for k in w:
		if not things.has(k):
			var nd := SagaThings.make(w[k][0], main, w[k][3]); nd.set_meta("m", w[k][0]); main.world.add_child(nd); nd.position = main.valley._v(w[k][1]); things[k] = nd
			var h: MeshInstance3D = main.world._halo(); h.name = "mark"; h.position.y = .9; h.scale = Vector3.ONE * .55; nd.add_child(h); nd.set_meta("hl", h)
			Obstacles.enable("saga_" + k, true)
		things[k].get_meta("hl").visible = w[k][2]
	if things.has("table"):
		var past := ev("ss") > 3; var i := 0; things.table.get_meta("benches").visible = past
		for f in ["cloth", "cups", "flags", "lamp"]: _lay(things.table, f, 1.0 if past or i in marks() else _part.get(i, 0.0)); i += 1
	Obstacles.enable("saga_table", things.has("table"))
var tag: Node3D # седьмой номер на боках лошади
func _number() -> void:
	var h: HorseActor = main.player.horse; var want: bool = h != null and not h.foal and (step().get("num", false) or main.race.on and (n() > 0 or ev("ss") > 4))
	if want and is_instance_valid(tag) and tag.get_meta("h") == h: return
	if is_instance_valid(tag): tag.queue_free()
	tag = null
	if not want: return
	tag = BoneAttachment3D.new(); tag.bone_name = "Torso2"; tag.set_meta("h", h); h.sk.add_child(tag); var b := h.sk.find_bone("Torso2"); var inv := h.sk.get_bone_global_rest(b).affine_inverse()
	for s in [-1, 1]:
		var a := Touch.skin(h, s, 1.30, -.42, "Torso2"); var nd := SagaThings.make("number", main); tag.add_child(nd); var z: Vector3 = a[2]; var x := Vector3.UP.cross(z).normalized(); nd.transform = inv * Transform3D(Basis(x, z.cross(x), z), a[1] + z * .012)
func _lit() -> float: return lerpf(.12, 1.5, smoothstep(.72, .93, Game.sun)) # днём огонёк почти не светит
func _lay(t: Node3D, f: String, p: float) -> void: # длинный стол накрывается понемногу
	match f:
		"cloth": var c: Node3D = t.get_meta("cloth"); c.visible = p > 0; c.scale = Vector3(maxf(.01, p), 1, 1); c.position.x = -2.9 * (1 - p)
		"cups": var i := 0; for c in t.get_meta("cups").get_children(): var u := clampf(p * t.get_meta("cups").get_child_count() - i, 0, 1); c.visible = u > 0; c.scale = Vector3.ONE * 1.25 * lerpf(.3, 1, u); i += 1
		"flags": var c: Node3D = t.get_meta("flags"); c.visible = p > 0; c.position.y = lerpf(-1.6, 0, smoothstep(0, 1, p))
		"lamp": t.get_meta("lamp").light_energy = _lit() * p; t.get_meta("halo").visible = p > .6
