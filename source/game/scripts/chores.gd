class_name Chores
# Дела руками: прополоть, вскопать, посадить, полить, собрать, потрясти яблоню. Всё неспешно: подойти, взяться, сделать, выпрямиться.
# Итог появляется вместе с движением, а не после него; под конец уже можно идти дальше.
var main; var pl: Player; var t := 0.0
func _init(m) -> void: main = m; pl = m.player
# шагнуть на удобное место и повернуться к делу
func approach(c: Vector2, dist := .62) -> void:
	if pl.horse: return
	pl.busy = 9; pl.speed = 0
	var from := pl.pos2(); var d := from - c
	d = d.normalized() if d.length() > .18 else -pl.fwd()
	var to := c + d * dist; if Obstacles.blocked(to, .25): to = from
	var y0 := pl.yaw; var turn := wrapf(atan2(c.x - to.x, c.y - to.y) - y0, -PI, PI); var far := from.distance_to(to)
	var time := maxf(clampf(far * .42, .0, .55), absf(turn) * .13)
	if time < .04: return
	if far > .12: pl.clip("walk", clampf(far / time / 1.3, .6, 1.2), .2)
	await _run(time, func(): var w := smoothstep(0, time, t); pl.yaw = y0 + turn * w; pl.place(from.lerp(to, w)))
func _run(time: float, tick: Callable) -> void:
	t = 0
	while t < time:
		await main.get_tree().process_frame
		if not main.paused: t += main.get_process_delta_time()
		tick.call()
# движение целиком; ev: [[момент, что случается], ...]; free: когда уже можно идти
func move(clip: String, spd: float, free: float, ev: Array, tool_name := "", tick := Callable()) -> void:
	pl.busy = 9; pl.speed = 0; pl._clip = ""; pl.clip(clip, spd, .3)
	if tool_name != "": pl.tool = Env.make(tool_name); pl.tool_bone.add_child(pl.tool); _grow(pl.tool, .22)
	var n := [0]
	await _run(free, func():
		while n[0] < ev.size() and t >= ev[n[0]][0]: ev[n[0]][1].call(); n[0] += 1
		if tick.is_valid(): tick.call())
	while n[0] < ev.size(): ev[n[0]][1].call(); n[0] += 1
	if pl.tool: pl.tool.queue_free(); pl.tool = null
	pl.clip("idle", 1.0, .38); pl.busy = 0
var left := false # тянется левой рукой
func palm() -> Vector3:
	return pl.sk.global_transform * pl.sk.get_bone_global_pose(pl.sk.find_bone("Hand_L")).origin if left else pl.tool_bone.global_position
# то же, не слезая с лошади: остановиться, наклониться в сторону и протянуть руку к точке; ev как в move
func saddle(at: Vector3, time: float, ev: Array, shake := 0.0) -> void:
	pl.busy = 9; var n := [0]; t = 0; left = (pl.sk.global_transform.affine_inverse() * at).x > 0; var g := 1.0 if left else -1.0
	pl.pose = func():
		Touch.spread(pl.sk, pl.horse); var e := smoothstep(0, .5, t) * (1 - smoothstep(time - .5, time, t)); var low := at.y < pl.sk.global_position.y + .6
		if low: Touch.turn(pl.sk, pl.sk.find_bone("Abdomen"), Quaternion(Vector3.BACK, -g * .42 * e)); Touch.turn(pl.sk, pl.sk.find_bone("Abdomen"), Quaternion(Vector3.RIGHT, .22 * e))
		var from: Vector3 = pl.sk.global_transform * pl.sk.get_bone_global_pose(pl.sk.find_bone("UpperArm_L" if left else "UpperArm_R")).origin; var d := (at - from).normalized()
		d += pl.sk.global_basis.x.normalized() * g * .35; if not low: d = Vector3(d.x * .5, 1.0, d.z * .5)
		d = (d + Vector3(0, shake * sin(t * 11) * smoothstep(.5, .7, t), 0)).normalized()
		Touch.hand(pl.sk, "L" if left else "R", from + d * .52, d, Vector3.UP.cross(d).normalized() if low else Vector3(sin(pl.horse.yaw), 0, cos(pl.horse.yaw)), e, .3)
	await _run(time, func():
		while n[0] < ev.size() and t >= ev[n[0]][0]: ev[n[0]][1].call(); n[0] += 1)
	pl.pose = Callable(); pl.busy = 0
func _grow(n: Node3D, time: float) -> void:
	var s := n.scale; n.scale = s * .05; n.create_tween().tween_property(n, "scale", s, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
# вещь тянется за рукой и тает
func lift(n: Node3D, time: float, up := .35, small := 1.0) -> void:
	var from := n.global_transform; if n.get_parent(): n.get_parent().remove_child(n)
	main.add_child(n); n.global_transform = from; var s := n.scale; var tw := n.create_tween()
	tw.tween_method(func(w: float):
		n.global_position = from.origin.lerp(palm(), smoothstep(0, .55, w)) + Vector3(0, up * sin(w * PI * .5), 0) * smoothstep(.4, 1, w); n.scale = s * lerpf(1.0, small, smoothstep(0, .4, w)) * (1.0 - smoothstep(.62, 1, w)), 0.0, 1.0, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(n.queue_free)
# --- лейка: наклонить, струйка из носика, выпрямить ---
func pour(wet: Callable) -> void:
	var tip := Vector3.ZERO; var rain := CPUParticles3D.new(); main.add_child(rain); rain.emitting = false; var s := [null]
	rain.amount = 90; rain.lifetime = .42; rain.direction = Vector3.DOWN; rain.spread = 14; rain.initial_velocity_min = .5; rain.initial_velocity_max = 1.0; rain.gravity = Vector3(0, -7.5, 0); rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; rain.emission_sphere_radius = .06
	var q := SphereMesh.new(); q.radius = .0075; q.height = .05; q.radial_segments = 6; q.rings = 3; var mm := StandardMaterial3D.new(); mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mm.albedo_color = Color("a9d6e6", .75); q.material = mm; rain.mesh = q
	Sound.play("water_pour", -9)
	await move("water", 1.0, 1.95, [[.55, func(): rain.emitting = true], [.62, wet], [1.5, func(): rain.emitting = false]], "watering_can", func():
		if pl.tool == null: return
		if tip == Vector3.ZERO: tip = _tip(pl.tool)
		var a := .62 * smoothstep(.25, .62, t) * (1 - smoothstep(1.45, 1.85, t)); var b := pl.tool_bone.global_basis.orthonormalized(); var side := Vector3(cos(pl.yaw), 0, -sin(pl.yaw))
		var sc := pl.tool.scale; pl.tool.basis = (b.inverse() * Basis(side, a + .03 * sin(t * 5) * a) * b).scaled(sc)
		rain.global_position = pl.tool.global_transform * tip)
	main._later(1.0, rain.queue_free)
func _tip(n: Node3D) -> Vector3: # носик: самая дальняя от ручки точка
	var best := Vector3.ZERO
	for m in n.find_children("*", "MeshInstance3D", true, false):
		for v in m.mesh.get_faces(): var p: Vector3 = m.transform * v; if p.y > best.y: best = p
	return best
# --- яблоня: упереться ладонями в ствол и мягко покачать, яблоки падают в траву и в корзину ---
func tree(p: Vector2, got: Callable) -> void:
	if pl.horse: await saddle(Vector3(p.x, pl.wpos().y + 3.2, p.y), 1.7, [[.6, func(): main.world.shake(p); Sound.play("harvest_pop", -10)], [.85, func(): _apples(p, got)]], .16); return
	await approach(p, .80)
	var c := Care.new(main, pl, null); var y0: float = pl.position.y; var n := [0]
	await c.play(2.3, func():
		var e := c._env(); var f := Vector3(sin(pl.yaw), 0, cos(pl.yaw)); var sd := Vector3(f.z, 0, -f.x); var sway := sin(maxf(0, c.t - .35) * 5.4) * smoothstep(.35, .7, c.t) * (1 - smoothstep(1.5, 1.9, c.t))
		c._lean((.12 + .07 * sway) * e)
		for h in ["R", "L"]:
			var g := -1.0 if h == "R" else 1.0; var at := Vector3(p.x, y0 + 1.16 + .05 * g, p.y) - f * (.19 - .03 * sway) + sd * g * .10
			Touch.hand(pl.sk, h, at, Vector3.UP * .9 + f * .2, f, e, .5)
		if n[0] == 0 and c.t > .55: n[0] = 1; main.world.shake(p); Sound.play("harvest_pop", -10)
		if n[0] == 1 and c.t > .85: n[0] = 2; _apples(p, got))
func _apples(p: Vector2, got: Callable) -> void:
	var f := pl.fwd(); if pl.horse: f = (p - pl.pos2()).normalized()
	var sd := Vector2(f.y, -f.x)
	for i in 3:
		var a := Env.make("apple") if Env.has("apple") else Treat.make("tr_apple"); main.add_child(a); var q: Vector2 = p - f * (.5 + .25 * i) + sd * [-.75, .8, -1.05][i]; var y: float = main.world.height(q.x, q.y)
		a.position = Vector3(q.x, y + 2.3 + .2 * i, q.y); a.rotation = Vector3(i, i * 2, 0); var tw := a.create_tween(); tw.tween_interval(.16 * i)
		tw.tween_property(a, "position:y", y + .07, .62).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); tw.parallel().tween_property(a, "rotation:z", 2.0, .6)
		tw.tween_interval(.55 - .1 * i); tw.tween_method(func(w: float): a.position = a.position.lerp(pl.wpos() + Vector3(0, 1.9 if pl.horse else .9, 0), w * w); a.scale = Vector3.ONE * (1 - .8 * w), 0.0, 1.0, .45); tw.tween_callback(func(): a.queue_free(); if i == 2: got.call())
