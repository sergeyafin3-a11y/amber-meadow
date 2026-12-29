class_name WorldFauna extends Node3D
# Живность для уюта: куры, утки, коровы, овцы, бабочки. Считаются только рядом с игроком.
var world
var all := []
func setup(w) -> void:
	world = w
	for g in [["chicken", Vector2(1.5, -8), 4, 4.0, .5], ["chicken", Vector2(94, 4.6), 3, 3.0, .5], ["chicken", Vector2(108, 36), 3, 3.0, .5], ["duck", Vector2(data_pond().x, data_pond().y), 4, 4.2, .35], ["duck", Vector2(100, 36), 2, 3.0, .4], ["cow", Vector2(86, -21), 4, 7.0, .5], ["sheep", Vector2(-40, 1), 5, 5.0, .5], ["sheep", Vector2(60, 28), 3, 4.0, .5], ["duck", Vector2(62, 66.6), 3, 2.6, .35]]:
		flock(g)
	if Env.has("butterfly"):
		for i in 7:
			var n := Env.make("butterfly"); add_child(n); n.visible = false
			all.append({"n": n, "k": "fly", "p": [Vector2(-18, -5), Vector2(-9, 18), Vector2(-28, 44), Vector2(-66, 18), Vector2(36, 90), Vector2(-70, -60), Vector2(98, 20)][i], "ph": i * 2.3, "ap": null, "clip": ""})
func flock(g: Array, of := "") -> void: # стайка; of: постройка, с которой она уйдёт
	if not Env.has(g[0]): return
	for i in g[2]:
		var n := Env.make(g[0]); add_child(n); var p: Vector2 = g[1] + Vector2(cos(i * 2.4), sin(i * 2.4)) * g[3] * (.35 + .16 * i); var ap = n.find_children("*", "AnimationPlayer", true, false)
		var a := {"n": n, "k": g[0], "home": g[1], "r": g[3], "p": p, "to": p, "yaw": i * 1.9, "v": g[4], "wait": 1.0 + i, "ap": ap[0] if ap.size() > 0 else null, "clip": "", "swim": g[0] == "duck" and world.kind(g[1].x, g[1].y) == "water", "ph": i * 1.7, "of": of}
		n.visible = false; all.append(a); _place(a); _thin(n)
func disband(of: String) -> void:
	for a in all.filter(func(a): return a.get("of", "") == of): a.n.queue_free(); all.erase(a)
func _thin(n: Node) -> void: # тень отбрасывает только туловище
	var ms := n.find_children("*", "MeshInstance3D", true, false); var top := 0.0
	for m in ms: top = maxf(top, m.mesh.get_aabb().get_longest_axis_size())
	for m in ms:
		if m.mesh.get_aabb().get_longest_axis_size() < top * .95: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func data_pond() -> Vector2: return Vector2(world.data.pond[0], world.data.pond[1])
func _place(a: Dictionary) -> void:
	var y: float = -.62 + .03 * sin(Time.get_ticks_msec() * .002 + a.ph) if a.swim else world.ground(a.p.x, a.p.y)
	a.n.position = Vector3(a.p.x, y, a.p.y); a.n.rotation.y = a.yaw
func _clip(a: Dictionary, c: String) -> void:
	if a.ap == null or a.clip == c: return
	a.clip = c
	if not a.ap.has_animation(c): c = "idle"
	if a.ap.has_animation(c): a.ap.get_animation(c).loop_mode = Animation.LOOP_LINEAR; a.ap.play(c, .25)
func step(dt: float, pp: Vector3) -> void:
	var pl := Vector2(pp.x, pp.z); var t := Time.get_ticks_msec() * .001
	for a in all:
		var d: float = pl.distance_to(a.p); var near := d < 32
		if a.n.visible != near:
			a.n.visible = near
			if a.ap: a.ap.active = near
		if not near: continue
		if a.k == "fly":
			var s: float = t * .5 + a.ph; var q: Vector2 = a.p + Vector2(sin(s) + .5 * sin(s * 2.3), cos(s * .8) + .5 * sin(s * 1.7)) * 2.6
			a.n.position = Vector3(q.x, world.ground(q.x, q.y) + .9 + .35 * sin(s * 3.1), q.y); a.n.rotation.y = -s * 1.3; a.n.scale = Vector3(.55 + .45 * absf(sin(t * 11 + a.ph)), 1, 1); a.n.visible = world.sun_t < .8; continue
		var big: bool = a.k in ["cow", "sheep"]; var shy := 2.4 if big else 2.6; var v: float = a.v
		if d < shy: a.to = a.p + (a.p - pl).normalized() * 3.0; a.wait = 0; v = 2.2 if big else 3.2
		a.wait -= dt
		if a.wait > 0:
			_clip(a, a.get("rest", "eat"))
			if a.swim: _place(a)
			elif a.ap == null: a.n.rotation.x = maxf(0, sin(t * 2.0 + a.ph)) * .22
			continue
		var to: Vector2 = a.to - a.p
		if to.length() < .25 or a.wait < -9:
			a.wait = randf_range(3, 9); a.rest = ["eat", "eat", "idle"].pick_random(); var an := randf() * TAU; a.to = a.home + Vector2(cos(an), sin(an)) * a.r * sqrt(randf()); a.n.rotation.x = 0; continue
		a.yaw = lerp_angle(a.yaw, atan2(to.x, to.y), 1 - exp(-4 * dt)); var q: Vector2 = a.p + Vector2(sin(a.yaw), cos(a.yaw)) * v * dt
		if not a.swim: q = Obstacles.solve(q, .7 if big else .25)
		elif world.kind(q.x, q.y) != "water": a.to = a.home; continue
		a.p = q; _clip(a, "walk"); _place(a)
		if a.ap: a.ap.speed_scale = clampf(v / a.v, 1, 3)
		elif not a.swim: a.n.position.y += absf(sin(t * 9 + a.ph)) * .05
