class_name Npc extends Node3D
# Сосед, собака или козочка: стоит на месте, немного гуляет, идёт следом.
var main
var id := ""
var home := Vector2.ZERO
var roam := 2.5
var model: Node3D
var ap: AnimationPlayer
var yaw := 0.0
var speed := 0.0
var mode := "home"   # home, follow, still
var wait := 1.0
var target := Vector2.ZERO
var walk_ref := 1.1
var run_ref := 3.6
var _clip := ""
var one_shot := 0.0
var fear := 0.0
var bout := 0.0
var _jam := 0.0
var job: Job              # дело, которым занят, пока никто не подошёл
# рост взрослых: все выше героини и шире в плечах, Лёва остаётся маленьким
const TALL := {"vera": [1.12, 1.17], "arkhip": [1.13, 1.17], "maya": [1.09, 1.10], "tihon": [1.15, 1.17], "marta": [1.15, 1.17], "gordey": [1.13, 1.19], "asya": [1.20, 1.22]}
static func size(n: Node3D, who: String) -> void: var k: Array = TALL.get(who, [1.0, 1.0]); n.scale = Vector3(k[1], k[0], k[1])
func setup(m, i: String, p: Vector2, node: Node3D, dress := true) -> void:
	main = m; id = i; home = p; model = node; add_child(node); size(node, id); walk_ref *= TALL.get(id, [1.0])[0]
	if dress: Look.dress(node)
	if not self is Dog: for q in node.find_children("*", "Skeleton3D", true, false): if q.find_bone("UpperArm_L") >= 0: Look.shade(q)
	var a := node.find_children("*", "AnimationPlayer", true, false)
	if a.size() > 0: ap = a[0]
	target = p; place(p); clip("idle")
func pos2() -> Vector2: return Vector2(position.x, position.z)
func place(p: Vector2) -> void: position = Vector3(p.x, main.world.height(p.x, p.y), p.y); rotation.y = yaw
func clip(c: String, spd := 1.0) -> void:
	if ap == null: return
	if not ap.has_animation(c): c = "walk" if c == "run" and ap.has_animation("walk") else "idle"
	if not ap.has_animation(c): return
	if _clip != c: ap.play(c, .2); _clip = c
	ap.speed_scale = spd
func stand() -> void: mode = "still"; speed = 0; one_shot = 0; _clip = ""; clip("idle")
func act(c: String, t: float) -> void: _clip = ""; clip(c); one_shot = t
func face(p: Vector2) -> void: var d := p - pos2(); yaw = atan2(d.x, d.y); rotation.y = yaw
func go(to: Vector2, want: float, dt: float) -> void:
	var d := to - pos2()
	speed = move_toward(speed, want, 9 * dt)
	yaw = lerp_angle(yaw, atan2(d.x, d.y), 1.0 - exp(-8 * dt))
	var was := pos2(); place(Obstacles.solve(was + Vector2(sin(yaw), cos(yaw)) * speed * dt, .3))
	_jam = _jam + dt if was.distance_to(pos2()) < speed * dt * .3 else maxf(0, _jam - dt * 2) # упёрся в забор: не шагать на месте
	if _jam > .3: speed = 0; clip("idle"); target = pos2(); if _jam > .9: _jam = 0
	if _jam > .3: return
	if speed > 2.2: clip("run", speed / run_ref)
	else: clip("walk", clampf(speed / walk_ref, .6, 2))
	if ap == null: model.position.y = absf(sin(Time.get_ticks_msec() * .012)) * .12 * minf(1, speed)
func _process(dt: float) -> void:
	if main == null: return
	if main.paused: if _clip in ["walk", "run"]: speed = 0; clip("idle") # мир замер: не шагать на месте
	if main.paused: return
	if one_shot > 0: one_shot -= dt; if job: job.step(dt, false)
	if one_shot > 0: return
	var pl: Vector2 = main.player.pos2()
	if job:
		var there := mode == "home" and pos2().distance_to(job.at) < .25 and home == job.at; var near := pl.distance_to(pos2()) < 3.4
		job.step(dt, there and not near and job.left > 0 and absf(wrapf(yaw - job.yaw, -PI, PI)) < .25)
		if there and not near and job.left > 0: speed = 0; clip("idle"); yaw = lerp_angle(yaw, job.yaw, 1 - exp(-5 * dt)); rotation.y = yaw; return
		if job.w > .05 and mode == "home": speed = 0; clip("idle"); return # сначала опустить руки
		if mode == "home" and job.left <= 0 and not near:
			if job.left > -.5: target = home - Vector2(sin(job.yaw), cos(job.yaw)).rotated(randf_range(-.9, .9)) * randf_range(1.2, roam); wait = 0; job.left = -1.0
			job.left -= dt; if job.left < -9.0: target = home; wait = 0
			if job.left < -9.0 and pos2().distance_to(home) < .6: place(pos2().move_toward(home, dt * .8)); if pos2().distance_to(home) < .06: job.left = randf_range(16, 30)
	match mode:
		"follow":
			var d := pl.distance_to(pos2())
			if d > 45: place(Obstacles.solve(pl - main.player.fwd() * 16, .3))
			elif d > 2.8: go(pl, clampf(d * 1.4, 1.2, 12.0), dt)
			else: speed = 0; clip("idle")
		"flee": # козочка: пробежит, оглянется, подпустит
			var d := pl.distance_to(pos2())
			var t := fmod(bout, 3.4); bout += dt
			if d < 6.0 and fear > 0 and t < 1.9: go(pos2() + (pos2() - pl).normalized().rotated(sin(Time.get_ticks_msec() * .001) * .7) * 5, 4.6 * fear, dt)
			else: speed = 0; clip("idle")
		"home":
			if pl.distance_to(pos2()) < 4.0 and id != "dog":
				speed = 0; clip("idle"); yaw = lerp_angle(yaw, atan2(pl.x - position.x, pl.y - position.z), 1 - exp(-5 * dt)); rotation.y = yaw; return
			wait -= dt
			if wait > 0: speed = 0; clip("idle"); return
			if pos2().distance_to(target) < .4 or wait < -6: wait = randf_range(4, 10); target = home + Vector2(randf_range(-roam, roam), randf_range(-roam, roam)); return
			go(target, 1.0 if id != "dog" else 1.8, dt)
		_: speed = 0; clip("idle")
