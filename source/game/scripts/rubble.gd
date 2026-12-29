class_name Rubble extends Node3D
# Завал на старой дороге. Камни и брёвна здесь настоящие: у них есть вес, они катятся, цепляются и ложатся там, куда скатились.
# Три кучи разбираются по-разному: верёвкой с лошадью, жердью, и руками, а потом снова лошадью.
const AT := [Vector2(-153.4, 48.1), Vector2(-157.0, 48.0), Vector2(-160.8, 47.9)] # одна за другой вдоль дороги
# что где лежит (место уже после того, как всё улеглось): вид, размер, место от середины кучи, поворот
const BUILD := [
	[["rock_a", .85, Vector3(-.95, .5, .5)], ["rock_a", 0.72, Vector3(.7, .4, -.9)], ["rock_a", .7, Vector3(.75, .4, .75)], ["rock_a", 0.58, Vector3(-.2, .4, 1.3)], ["log", 1.5, Vector3(-.25, 1.0, -.1), Vector3(0, 1.25, 0)], ["rock_a", .5, Vector3(-1.2, .5, -.7)]],
	[["rock_b", 1.0, Vector3(.35, .8, -.5), Vector3(0, .3, 0)], ["rock_b", .74, Vector3(-.75, .8, .95), Vector3(0, -.5, 0)], ["rock_a", 0.65, Vector3(1.35, .4, .75)], ["rock_a", .5, Vector3(-1.3, .5, -.6)]],
	[["log", 1.4, Vector3(.42, .62, .1), Vector3(0, 1.6, 0)], ["log", 1.2, Vector3(-.40, .60, -.1), Vector3(0, 1.52, 0)], ["rock_a", .66, Vector3(0, 1.45, -.85)], ["rock_a", .6, Vector3(.03, 1.25, .1), Vector3(0, .8, 0)], ["rock_a", 0.61, Vector3(0, .98, .95), Vector3(0, 1.57, 0)], ["rock_a", 0.58, Vector3(1.25, .3, .5)], ["rock_a", .7, Vector3(-1.2, .5, .4)]]]
const Lie = preload("res://scripts/rubble_set.gd")
static var raw := false # для укладки: взять черновые места
var main; var k := 0; var bodies: Array[RigidBody3D] = []; var ground: StaticBody3D; var _thud := 0.0; var prog := 0.0; var prt := {}; var done := {} # сколько уже протянули и что уже убрано: можно отойти и вернуться
func setup(m, n: int) -> void:
	main = m; k = n; m.world.add_child(self); position = Vector3(AT[k].x, m.world.ground(AT[k].x, AT[k].y), AT[k].y)
	for i in BUILD[k].size():
		var b: Array = BUILD[k][i]; var rb := _body(b[0], b[1]); add_child(rb); bodies.append(rb)
		var s: Array = Lie.S.get("%d/%d" % [k, i], []) # улёгшееся положение
		if s.is_empty() or raw: rb.position = b[2]; rb.rotation = b[3] if b.size() > 3 else Vector3(0, i * 1.7, 0)
		else: rb.position = Vector3(s[0], s[1], s[2]); rb.quaternion = Quaternion(s[3], s[4], s[5], s[6]).normalized()
	var bush := Env.make("bush"); add_child(bush); bush.position = Vector3(-1.5, m.world.ground(position.x - 1.5, position.z - .6 + .5 * k) - position.y, -.6 + .5 * k); bush.scale = Vector3.ONE * .5
static func sides(m) -> void: # валуны и кусты по бокам дороги: остаются навсегда, между ними проезд
	for q in [["rock_b", -1.2, -4.0, 1.25, .4], ["rock_a", .3, -2.9, 1.0, 1.9], ["bush", 1.0, -4.4, .9, 0.0], ["rock_b", .2, 4.1, 1.15, 2.6], ["rock_a", -1.1, 3.1, .9, .5], ["bush", 1.3, 4.9, .8, 1.0], ["bush", -1.6, 4.6, .9, 2.0]]:
		var n := Env.make(q[0]); m.world.add_child(n); var p: Vector2 = AT[2] + Vector2(q[1], q[2]); n.position = Vector3(p.x, m.world.ground(p.x, p.y) - .08, p.y); n.rotation.y = q[4]; n.scale = Vector3.ONE * q[3]
	Obstacles.add_segment(AT[2] + Vector2(-.6, -5.6), AT[2] + Vector2(-.2, -3.4), .8, false, "sides"); Obstacles.add_segment(AT[2] + Vector2(-.4, 3.6), AT[2] + Vector2(0, 6.4), .8, false, "sides")
static func _body(n: String, s: float) -> RigidBody3D:
	var rb := RigidBody3D.new(); rb.freeze = true; rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC; rb.set_meta("kind", n)
	var mi: MeshInstance3D = null; var e := Env.make({"rock_a": "cobble", "rock_b": "boulder"}.get(n, n)) # камни в куче целые со всех сторон
	for x in e.find_children("*", "MeshInstance3D", true, false) + ([e] if e is MeshInstance3D else []): if mi == null or x.mesh.get_aabb().size.length() > mi.mesh.get_aabb().size.length(): mi = x
	var bb := mi.mesh.get_aabb(); var c := bb.get_center(); if n == "log": c = Vector3(0, .31, 0)
	rb.add_child(e); e.scale = Vector3.ONE * s; e.position = -c * s
	var cs := CollisionShape3D.new(); rb.add_child(cs); rb.move_child(cs, 1); var pm := PhysicsMaterial.new(); pm.friction = .7; pm.bounce = .04; rb.physics_material_override = pm
	if n == "log":
		var cy := CylinderShape3D.new(); cy.radius = .31 * s; cy.height = 2.2 * s; cs.shape = cy; cs.rotation.z = PI / 2; rb.mass = 60 * s * s; rb.linear_damp = .25; rb.angular_damp = .6
	else:
		var cv := ConvexPolygonShape3D.new(); var pts := PackedVector3Array(); for v in (mi.mesh.create_convex_shape(true, true) as ConvexPolygonShape3D).points: pts.append((v - c) * s)
		cv.points = pts; cs.shape = cv; rb.mass = 90 * bb.size.x * bb.size.y * bb.size.z * s * s * s; rb.linear_damp = .12; rb.angular_damp = .35
	return rb
func wake(list: Array) -> void: # земля под кучей и сами камни начинают жить по весу
	for q in main.valley.piles: if q[0] != self: for b in q[0].bodies: b.collision_layer = 0; b.collision_mask = 0 # соседние кучи уже разобраны или ещё ждут
	for b in bodies: b.collision_layer = 1; b.collision_mask = 1
	if ground == null:
		ground = StaticBody3D.new(); add_child(ground); ground.global_position = Vector3(-152, 0, 52); var hm := HeightMapShape3D.new(); hm.map_width = 37; hm.map_depth = 29; var d := PackedFloat32Array()
		for z in 29: for x in 37: d.append(main.world.ground(-152 - 18 + x, 52 - 14 + z))
		hm.map_data = d; var cs := CollisionShape3D.new(); cs.shape = hm; ground.add_child(cs); var pm := PhysicsMaterial.new(); pm.friction = .75; ground.physics_material_override = pm
	for b in list:
		if not b.freeze: continue
		b.freeze = false; b.contact_monitor = true; b.max_contacts_reported = 2; b.body_entered.connect(func(_o): _hit(b)); b.sleeping = false
func _hit(b: RigidBody3D) -> void: # стук и пыль там, где камень упал
	var v := b.linear_velocity.length(); var now := Time.get_ticks_msec() * .001
	if v < .9 or now < _thud: return
	_thud = now + .16; var w := clampf(b.mass / 90.0, .2, 1.2)
	if b.global_position.y < -.55: Sound.play("splash", -8 + 4 * w, .1); main._burst(Vector3(b.global_position.x, -.4, b.global_position.z), 14, Color("d6eef2"), .22, 2.6, .7, main.shape_tex("dot"), -4.0)
	else: Sound.play("land_thump", -16 + 9 * w, .12); main.dust(b.global_position - Vector3(0, .2, 0), 2 + int(3 * w))
func log_end(b: RigidBody3D, toward: Vector3) -> Vector3: # за какой конец бревна вяжем верёвку (в осях бревна)
	var h: float = b.get_child(1).shape.height * .5 - .18; var a := b.global_transform * Vector3(h, 0, 0); var c := b.global_transform * Vector3(-h, 0, 0)
	return Vector3(h, 0, 0) if a.distance_to(toward) < c.distance_to(toward) else Vector3(-h, 0, 0)
func rest() -> void: # улеглось: дальше просто лежит
	for b in bodies: b.freeze = true
# ---------- разбор ----------
func _w(p: Vector2, up := 0.0) -> Vector3: return Vector3(p.x, main.world.height(p.x, p.y) + up, p.y)
var _phys := Callable() # тяга верёвки; если кучу убрали посреди дела (загрузка другого ранчо), отпускаем
func _exit_tree() -> void: if _phys.is_valid() and get_tree().physics_frame.is_connected(_phys): get_tree().physics_frame.disconnect(_phys); main.player.pose = Callable()
func _wait(sec: float) -> void: await get_tree().create_timer(sec, false).timeout
func _logs() -> Array: return bodies.filter(func(b): return b.get_meta("kind") == "log")
func clear() -> bool: # true: куча разобрана
	var ok := false
	match k:
		0: ok = await _haul(_logs()[0], [AT[0] + Vector2(4.6, .2), Vector2(-144.6, 48.9), Vector2(-139.4, 50.6)])
		1:
			_aside(); ok = true
			for i in [1, 0]: # сперва меньший, он мешает большому
				if ok and not done.has(i): ok = await _lever(i)
				if ok: done[i] = true
		2:
			ok = true; if done.size() < 3: _aside()
			for i in [4, 3, 2]:
				if ok and not done.has(i): ok = await _toss(bodies[i])
				if ok: done[i] = true
			if ok: var two := _logs(); two.sort_custom(func(a, b): return a.position.x > b.position.x); ok = await _haul(two[0], [AT[2] + Vector2(4.6, .3), Vector2(-152.2, 49.2), Vector2(-145.4, 52.2)], two[1])
	return ok
func _aside() -> void: # лошадь отходит на обочину и ждёт, чтобы не стоять под рукой
	var h: HorseActor = main.player.horse if main.player.horse else main.active(); if h == null: return
	if main.player.horse: main.dismount(); await _wait(1.0)
	h.mode = "still"; var a := h.pos2(); var b: Vector2 = AT[k] + Vector2(5.4, -5.2); if a.distance_to(AT[k]) > 13 or a.distance_to(b) < 1.2: return
	var t := 0.0; var time := a.distance_to(b) / 2.0; h.yaw = atan2(b.x - a.x, b.y - a.y)
	while t < time and h.mode == "still": await get_tree().process_frame; t += get_process_delta_time(); h.one_shot = .2; h.clip("walk", 1.1); h.place(a.lerp(b, minf(1, t / time))); h.rotation.y = h.yaw
	h._clip = ""; h.one_shot = 0; h.clip("idle")
# --- лошадь тянет, пока держишь повод ---
func _haul(lg: RigidBody3D, way: Array, second: RigidBody3D = null) -> bool: # second: второе бревно в той же связке
	var pl: Player = main.player; var h: HorseActor = pl.horse if pl.horse else main.active(); var ui = main.ui
	await ui.fade(1, .35); if pl.horse: pl.dismount(); await get_tree().process_frame
	pl.busy = 999; pl.speed = 0; h.mode = "still"; h.speed = 0; h.air = 0; h.vy = 0; h.one_shot = 0
	var path := Curve2D.new(); path.add_point(way[0]); path.add_point(way[1], (way[0] - way[2]) * .16, (way[2] - way[0]) * .16); path.add_point(way[2]); var full := path.get_baked_length()
	var st := {"s": prog, "v": 0.0, "pull": 0.0, "clip": "", "len": 2.1, "drag": 0.0}
	var put := func():
		var a := path.sample_baked(st.s); var d := (path.sample_baked(minf(full, st.s + .4)) - path.sample_baked(maxf(0, minf(full, st.s + .4) - .8))).normalized(); h.yaw = atan2(d.x, d.y); h.place(a); h.rotation.y = h.yaw
		pl.yaw = h.yaw; pl.place(a + d * .9 + Vector2(-d.y, d.x) * 1.05)
	put.call(); h._clip = ""; h.clip("idle"); pl._clip = ""; pl.clip("idle")
	var tie := log_end(lg, h.position); var rope := Rope.new(); main.add_child(rope); var loop := Yard.part(lg, Yard.tube(.31 * lg.get_child(1).shape.radius / .31 + .02, .31 * lg.get_child(1).shape.radius / .31 + .02, .1, 14), tie * .96, Yard.mat("Cloth", "c9a874"), Vector3(0, 0, PI / 2))
	var tie2 := log_end(second, h.position) if second else Vector3.ZERO; var gap := 0.0
	if second: gap = (lg.global_transform * tie).distance_to(second.global_transform * tie2); Yard.part(second, loop.mesh, tie2 * .96, Yard.mat("Cloth", "c9a874"), Vector3(0, 0, PI / 2)).name = "loop2"
	var chest := func() -> Vector3: return h.global_position + Vector3(-sin(h.yaw) * 1.3, .74, -cos(h.yaw) * 1.3)
	var fy := func(x, z): return main.world.ground(x, z)
	var knot := func() -> Vector3: return lg.global_transform * (tie * 1.04)
	var bind := Rope.new() if second else null; if bind: main.add_child(bind)
	var draw := func():
		var a: Vector3 = chest.call(); var b: Vector3 = knot.call(); rope.span(a, b, clampf((st.len - a.distance_to(b)) * .55, 0, .9), fy)
		if bind: bind.span(b, second.global_transform * (tie2 * 1.04), .0, fy)
	var band := _harness(h); draw.call(); wake(bodies)
	var lead := Rope.new(); main.add_child(lead); var lips := Touch.lips(h)
	var grip := func() -> Vector3: var f := Vector3(sin(pl.yaw), 0, cos(pl.yaw)); return pl.global_position + f * .30 + Vector3(f.z, 0, -f.x) * .26 + Vector3(0, 1.02, 0)
	pl.pose = func(): # левая рука держит повод
		var f := Vector3(sin(pl.yaw), 0, cos(pl.yaw)); var q := Vector3(f.z, 0, -f.x); var p: Vector3 = grip.call(); Touch.hand(pl.sk, "L", p, (q * .6 + f * .5 + Vector3(0, .2, 0)).normalized(), Vector3.DOWN, 1.0, .4)
		lead.span(p, Touch.at(h, lips) + Vector3(0, .05, 0), .10, fy)
	var phys := func():
		var a: Vector3 = chest.call(); var b: Vector3 = knot.call(); var d := a - b; var x: float = d.length() - st.len; st.pull = 0.0
		if x > 0: var n := d.normalized(); var v := (lg.linear_velocity + lg.angular_velocity.cross(b - lg.global_position)).dot(n); var F := clampf(x * (5200 if second else 3400) - v * 260, 0, 9000 if second else 3200); st.pull = F; lg.apply_force(n * F, b - lg.global_position)
		lg.apply_central_force(-lg.linear_velocity * 60)
		if second: # верёвка обхватывает оба конца
			var p1: Vector3 = lg.global_transform * tie; var p2: Vector3 = second.global_transform * tie2; var e := p1 - p2; var y := e.length() - gap
			if y > 0: var u := e.normalized(); var f := clampf(y * 5200 + (lg.linear_velocity - second.linear_velocity).dot(u) * 220, 0, 4500); lg.apply_force(-u * f, p1 - lg.global_position); second.apply_force(u * f, p2 - second.global_position)
			second.apply_central_force(-second.linear_velocity * 45)
	get_tree().physics_frame.connect(phys); _phys = phys
	var look := func() -> Array: var c: Vector3 = (h.global_position * .55 + lg.global_position * .45); return [c + Vector3(1.5, 4.6, 10.5), c + Vector3(0, .5, 0)]
	var l0: Array = look.call(); main.view = {"eye": l0[0], "at": l0[1], "fov": 36}; main.ui.hud.note.visible = false; await ui.fade(0, .4)
	var hold := Hold.make(main); hold.set_meta("icon", "horseshoe"); var nm: String = h.data.name
	await hold.run(func(): return h.global_position + Vector3(0, 2.5, 0), "Тянуть вместе" , 0, func(p: float, on: bool, dt: float):
		var want := 1.35 * clampf(1.0 - st.pull / (6500.0 if second else 3000.0), .12, 1.0) if on else 0.0
		st.v = lerpf(st.v, want, 1 - exp(-(3.0 if on else 6.0) * dt)); st.s = minf(full, st.s + st.v * dt); put.call(); draw.call()
		if st.v > .08: h.clip("walk", clampf(st.v / 1.25, .35, 1.2)); pl.clip("walk", clampf(st.v / 1.15, .35, 1.2))
		else: h.clip("idle"); pl.clip("idle")
		h.one_shot = .2; var tight := clampf(st.pull / (3600.0 if second else 1800.0), 0, 1); h.model.rotation.x = lerpf(h.model.rotation.x, .035 * tight, 1 - exp(-4 * dt)); pl.model.rotation.x = lerpf(pl.model.rotation.x, .16 * tight if on else 0.0, 1 - exp(-5 * dt))
		var sl := lg.linear_velocity.length(); st.drag += sl * dt
		if st.drag > .5: st.drag = 0.0; Sound.play("dig", -15 + 4 * minf(sl, 1), .1); main.dust(lg.global_position - Vector3(0, .2, 0), 2)
		var l: Array = look.call(); main.view = {"eye": main.view.eye.lerp(l[0], 1 - exp(-3 * dt)), "at": main.view.at.lerp(l[1], 1 - exp(-3 * dt)), "fov": 36}
		return st.s / full)
	hold.done(); prog = st.s; pl.pose = Callable(); lead.queue_free(); h._clip = ""; h.clip("idle"); pl._clip = ""; pl.clip("idle"); h.model.rotation.x = 0; pl.model.rotation.x = 0
	Sound.play("snort", -8); main.hearts(h.position + Vector3(0, 2.3, 0), 5); var t := 0.0
	while t < .9: await get_tree().process_frame; t += get_process_delta_time(); draw.call()
	get_tree().physics_frame.disconnect(phys); rope.queue_free(); if bind: bind.queue_free()
	loop.queue_free(); if second and second.has_node("loop2"): second.get_node("loop2").queue_free()
	band.queue_free(); rest(); main.ui.hud.note.visible = true
	pl.busy = 0; h.one_shot = 0; h.mode = "follow"; main._look = pl.wpos() + Vector3(0, .9, -.7); main.unglide(); return prog >= full * .999
func _harness(h: HorseActor) -> Node3D: # широкая лямка через грудь
	var n := Node3D.new(); h.add_child(n); var mt := Yard.mat("Cloth", "9c5a3c"); var pts := []
	for i in 13: var a := lerpf(-2.45, 2.45, i / 12.0); pts.append(Vector3(sin(a) * .39, 1.12 + .05 * cos(a), cos(a) * .56 + .22))
	for i in 12: var d: Vector3 = pts[i + 1] - pts[i]; var s := Yard.part(n, Yard.box(.05, 1.0, .15), (pts[i] + pts[i + 1]) * .5, mt); var up := d.normalized(); var side := up.cross(Vector3.UP).normalized(); s.basis = Basis(side, up, side.cross(up)) * Basis.from_scale(Vector3(1, d.length() * 1.1, 1))
	var tb := Yard.tube(.024, .024, 1.0, 7); var rp := Yard.mat("Cloth", "c9a874"); Yard.part(n, Yard.tube(.045, .045, .74, 9), Vector3(0, .74, -1.3), Yard.mat("Wood", "8a6a48"), Vector3(0, 0, PI / 2))
	for q in [-1.0, 1.0]: # две постромки от лямки к перекладине за хвостом
		var ps := [Vector3(q * .40, 1.10, .10), Vector3(q * .47, .98, -.55), Vector3(q * .34, .74, -1.3)]
		for i in 2: var d: Vector3 = ps[i + 1] - ps[i]; var s := Yard.part(n, tb, (ps[i] + ps[i + 1]) * .5, rp); s.basis = Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(1, d.length(), 1))
	return n
# --- валун поддеваем жердью: держишь, он качается и наконец перекатывается вниз ---
func _lever(i: int) -> bool:
	var b := bodies[i]; var pl: Player = main.player; if pl.horse: main.dismount(); await _wait(1.0)
	var c := Vector2(b.global_position.x, b.global_position.z); var r: float = 1.0 if i == 0 else .78; var side := Vector2(.25, -1).normalized() if i == 0 else Vector2(1, -.22).normalized()
	pl.busy = 999; pl.speed = 0; var spot := c + side * (r * .72 + 2.42); var from := pl.pos2(); var go := from.distance_to(spot)
	main.glide(_w(c, 0) + (Vector3(8.6, 3.6, 1.6) if i == 0 else Vector3(2.6, 3.4, 9.4)), _w(c, .75) + (Vector3(0, 0, -.7) if i == 0 else Vector3(1.2, 0, 0)), 36, 1.0)
	if go > .15: # подойти своими ногами
		pl.clip("walk", 1.0); var t := 0.0; var time := go / 1.9
		while t < time: await get_tree().process_frame; t += get_process_delta_time(); pl.yaw = lerp_angle(pl.yaw, atan2(spot.x - from.x, spot.y - from.y), .2); pl.place(from.lerp(spot, minf(1, t / time)))
	pl.yaw = atan2(-side.x, -side.y); pl.place(spot); pl.clip("idle")
	var pole := Yard.part(main, Yard.tube(.045, .07, 2.8, 10), Vector3.ZERO, Yard.mat("Wood", "8a6a48")); var prop := Env.make("rock_c"); main.add_child(prop); prop.scale = Vector3.ONE * .85
	var under := _w(c + side * r * .72, .10); var fulc := _w(c + side * (r * .72 + .58), .36); prop.position = fulc - Vector3(0, .32, 0)
	var x0 := b.global_transform; var axis := Vector3(-side.y, 0, side.x).normalized(); if axis.cross(Vector3.UP).dot(Vector3(-side.x, 0, -side.y)) < 0: axis = -axis
	var pivot := _w(c - side * r * .62, .02); var st := {"a": 0.0, "n": 0}
	var hold := Hold.make(main); hold.set_meta("icon", "stone" if ResourceLoader.exists("res://art/ui/icons/stone.png") else "horseshoe")
	var pose := func():
		var d := (fulc - under).normalized(); var tip := under + d * 2.72; var g := pl.sk.global_basis.x.normalized()
		var f := Vector3(sin(pl.yaw), 0, cos(pl.yaw)); var q := Quaternion(Vector3.RIGHT, clampf(.12 + st.a * 3.4, 0, .95))
		Touch.turn(pl.sk, pl.sk.find_bone("Abdomen"), q); Touch.turn(pl.sk, pl.sk.find_bone("Head_2"), Quaternion(Vector3.RIGHT, -.2))
		Touch.hand(pl.sk, "R", tip - d * .12, (f - g * .5).normalized(), Vector3.DOWN, 1.0, .5); Touch.hand(pl.sk, "L", tip - d * .42, (f + g * .5).normalized(), Vector3.DOWN, 1.0, .5)
	var setp := func():
		var lift: float = st.a; b.global_transform = Transform3D(Basis(axis, lift), Vector3.ZERO) * Transform3D(x0.basis, x0.origin - pivot); b.global_position += pivot
		under = _w(c + side * r * .72, minf(.10 + lift * r * 1.15, .29)); var d := (fulc - under).normalized(); pole.position = under + d * 1.4; pole.basis = Basis(Quaternion(Vector3.UP, d))
	setp.call(); pl.pose = pose
	await hold.run(func(): return b.global_position + Vector3(0, 1.25, 0), "Навалиться", 3.6 if i == 0 else 2.6, func(p: float, on: bool, dt: float):
		var w := p * .27 + (sin(p * 26) * .02 * (1 - p) if on else -.03 * p); st.a = lerpf(st.a, maxf(0, w), 1 - exp(-9 * dt)); setp.call()
		if int(p * 5) > st.n: st.n = int(p * 5); Sound.play("dig", -14, .12); main.dust(pivot, 1), prt.get(i, 0.0))
	hold.done(); prt[i] = minf(hold.p, .95)
	if hold.p < 1: # отошла: валун тихо садится на место
		var b1 := b.global_transform; var u := 0.0; pl.pose = Callable(); pl._clip = ""; pl.clip("idle"); pole.queue_free(); prop.queue_free()
		while u < .4: await get_tree().process_frame; u += get_process_delta_time(); b.global_transform = b1.interpolate_with(x0, minf(1, u / .4))
		pl.busy = 0; main.unglide(); return false
	wake(bodies); var roll := Vector3(-side.x, 0, -side.y) if i == 0 else Vector3(-.55, 0, .83); b.linear_velocity = roll * 1.5 + Vector3(0, .5, 0); b.angular_velocity = axis * 2.2; Sound.play("jump_whoosh", -14)
	var t := 0.0; pl.pose = Callable(); pl._clip = ""; pl.clip("idle"); pole.queue_free(); prop.queue_free()
	while t < 2.6:
		await get_tree().process_frame; var dt := get_process_delta_time(); t += dt; if b.linear_velocity.length() < 2.4 and t < 1.6: b.apply_central_force(roll * b.mass * 3.2)
		if not main.view.is_empty(): var q := 1 - exp(-1.6 * dt); main.view.at = main.view.at.lerp(b.global_position, q * .8); main.view.eye += (b.global_position - main.view.at) * q * .25
	pl.busy = 0; rest(); if i == 0: main._look = pl.wpos() + Vector3(0, .9, -.7); main.unglide()
	return true
# --- камень поменьше снимаем руками и бросаем под откос ---
func _toss(b: RigidBody3D) -> bool:
	var pl: Player = main.player; if pl.horse: main.dismount(); await _wait(1.0)
	var c := Vector2(b.global_position.x, b.global_position.z); var ch := Chores.new(main); pl.busy = 999; pl.speed = 0
	var spot := Vector2(AT[k].x + 1.75, c.y); var from := pl.pos2(); var go := from.distance_to(spot); main.glide(_w(AT[k], 3.4) + Vector3(5.4, 0, 7.6), _w(AT[k], .8) + Vector3(.7, 0, .6), 38, 1.0)
	if go > .15:
		pl.clip("walk", 1.0); await ch._run(go / 1.9, func(): pl.yaw = lerp_angle(pl.yaw, atan2(spot.x - from.x, spot.y - from.y), .2); pl.place(from.lerp(spot, clampf(ch.t / (go / 1.9), 0, 1))))
	pl.place(spot); pl.clip("idle"); var y0 := pl.yaw; var turn := wrapf(-PI / 2 - y0, -PI, PI); var hold := Hold.make(main); hold.set_meta("icon", "horseshoe")
	var x0 := b.global_transform; var st := {"p": 0.0, "out": 0.0, "rel": 0.0}; var rad := .30
	var mid := func() -> Vector3: # путь камня: с бревна к груди
		var f := Vector3(sin(pl.yaw), 0, cos(pl.yaw)); var up := pl.global_position + f * .46 + Vector3(0, .98, 0); var w := smoothstep(.35, 1.0, st.p); return x0.origin.lerp(up, w) + Vector3(0, .12 * sin(w * PI), 0) + f * st.out * .35
	var pose := func():
		var e: float = smoothstep(0, .3, st.p) * (1 - smoothstep(.45, 1.0, st.rel)); var m: Vector3 = mid.call() + Vector3(sin(pl.yaw), 0, cos(pl.yaw)) * .10 * sin(minf(st.rel * 2, 1) * PI / 2) + Vector3(0, -.35 * st.rel * st.rel, 0); var low := clampf((pl.global_position.y + 1.0 - m.y) * .7 + (Vector2(m.x, m.z).distance_to(pl.pos2()) - .45) * .55, 0, .95); var g := pl.sk.global_basis.x.normalized(); var f := Vector3(sin(pl.yaw), 0, cos(pl.yaw))
		Touch.turn(pl.sk, pl.sk.find_bone("Abdomen"), Quaternion(Vector3.RIGHT, low * e)); Touch.turn(pl.sk, pl.sk.find_bone("Head_2"), Quaternion(Vector3.RIGHT, -low * .4 * e))
		for s in ["R", "L"]: var q := -1.0 if s == "R" else 1.0; Touch.hand(pl.sk, s, m + g * q * (rad - .04) - Vector3(0, .10, 0), (f + Vector3(0, .35, 0) - g * q * .25).normalized(), -g * q, e, .5)
	pl.pose = pose; pl.yaw = y0 + turn; pl.rotation.y = pl.yaw
	await hold.run(func(): return x0.origin + Vector3(0, 1.0, 0), "Поднять камень", 1.7, func(p: float, _on: bool, _dt: float): st.p = p; b.global_position = mid.call(), prt.get(b, 0.0))
	prt[b] = minf(hold.p, .95)
	if hold.p < 1:
		hold.done(); var p0: float = st.p; await ch._run(.45 * p0 + .1, func(): st.p = p0 * (1 - minf(1, ch.t / (.45 * p0 + .1))); b.global_position = mid.call())
		b.global_transform = x0; pl.pose = Callable(); pl.busy = 0; main.unglide(); return false
	hold.done(); var y1 := pl.yaw; var tr := wrapf(.75 - y1, -PI, PI)
	await ch._run(.75, func(): var w := smoothstep(0, .6, ch.t); pl.yaw = y1 + tr * w; pl.rotation.y = pl.yaw; st.out = smoothstep(.55, .75, ch.t); b.global_position = mid.call())
	wake([b]); var f2 := Vector3(sin(pl.yaw), 0, cos(pl.yaw)); b.linear_velocity = f2 * 3.4 + Vector3(0, 2.0, 0); b.angular_velocity = Vector3(5, 0, 1.5); Sound.play("jump_whoosh", -12)
	await ch._run(.4, func(): st.rel = minf(1, ch.t / .4)); pl.pose = Callable(); pl.busy = 0; await _wait(.35); return true
# --- верёвка: провисает, пока не натянута ---
class Rope extends Node3D:
	var seg: Array = []; const N := 9
	func _init() -> void:
		var mt := Yard.mat("Cloth", "c9a874"); var tb := Yard.tube(.028, .028, 1.0, 7)
		for i in N: seg.append(Yard.part(self, tb, Vector3.ZERO, mt))
	func span(a: Vector3, b: Vector3, slack: float, floor_y: Callable) -> void:
		var pts := []; for i in N + 1: var w := float(i) / N; var q := a.lerp(b, w); q.y = maxf(q.y - slack * 4 * w * (1 - w), minf(q.y, floor_y.call(q.x, q.z) + .04)); pts.append(q)
		for i in N: var d: Vector3 = pts[i + 1] - pts[i]; seg[i].position = (pts[i] + pts[i + 1]) * .5; seg[i].basis = Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(1, d.length() * 1.04, 1)) if d.length() > .001 else Basis()
