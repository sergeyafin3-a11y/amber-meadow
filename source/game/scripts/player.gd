class_name Player extends Node3D
# Героиня: ходьба, езда, анимации дел.
var main
var model: Node3D
var ap: AnimationPlayer
var horse: HorseActor = null
var yaw := 0.0
var speed := 0.0
var busy := 0.0
var _clip := ""
var _step := 0.0
var air := 0.0             # прыжок пешком
var vy := 0.0
var _land := 0.0
var _jdir := Vector2.ZERO  # прыжок летит туда, куда оттолкнулись: в воздухе не повернуть
var _jspeed := 0.0
var tool: Node3D
var tool_bone: BoneAttachment3D
var energy := 1.0
var sk: Skeleton3D
var pose := Callable()     # поза дела поверх анимации (Care)
func setup(m, p: Vector2) -> void:
	main = m
	rebuild(); place(p)
func rebuild() -> void: # собрать героя заново по Game.s.me
	if model: model.queue_free(); remove_child(model)
	model = Hero.build(Game.s.me); add_child(model); ap = Look.anim(model)
	for q in model.find_children("*", "MeshInstance3D", true, false): q.set_meta("rider", true)
	sk = model.find_children("*", "Skeleton3D", true, false)[0]
	Look.shade(sk); tool_bone = BoneAttachment3D.new(); tool_bone.bone_name = "Tool_R"; sk.add_child(tool_bone)
	var hb := sk.find_bone("Head_2")
	if hb >= 0: ap.mixer_applied.connect(func(): # камера смотрит сверху: подбородок чуть выше, чтобы лицо было видно
		if _clip in ["idle", "walk", "run"] or _clip.begins_with("ride"): sk.set_bone_pose_rotation(hb, sk.get_bone_pose_rotation(hb) * Quaternion(Vector3.RIGHT, -.32)))
	else: push_warning("нет кости головы")
	ap.mixer_applied.connect(func():
		if pose.is_valid(): pose.call()
		elif horse: Touch.spread(sk, horse)
		elif horse == null and (air > 0 or _land > 0): _hop())
	_clip = ""; clip("idle")
func pos2() -> Vector2: return horse.pos2() if horse else Vector2(position.x, position.z)
func fwd() -> Vector2: return horse.fwd() if horse else Vector2(sin(yaw), cos(yaw))
func speed_now() -> float: return horse.speed if horse else speed
func wpos() -> Vector3: return horse.position if horse else position
func place(p: Vector2) -> void:
	if horse: return # в седле место героя задаёт лошадь: иначе всадник улетает с неё
	position = Vector3(p.x, main.world.height(p.x, p.y) + air, p.y); rotation.y = yaw
func clip(c: String, spd := 1.0, blend := 0.18) -> void:
	if _clip != c: ap.play(c, blend); _clip = c
	ap.speed_scale = spd
func face(p: Vector2) -> void:
	var d := p - pos2()
	if d.length() > .05 and horse == null: yaw = atan2(d.x, d.y); rotation.y = yaw
func act(c: String, time: float, spd := 1.0, tool_name := "") -> void: # проиграть дело и дождаться
	busy = time; speed = 0.0; _clip = ""; clip(c, spd)
	if tool_name.begins_with("tr_"): tool = Treat.make(tool_name); tool_bone.add_child(tool)
	elif tool_name != "" and Env.has(tool_name):
		tool = Env.make(tool_name); tool_bone.add_child(tool)
	await main.get_tree().create_timer(time, false).timeout
	if tool: tool.queue_free(); tool = null
	busy = 0.0
func _hop() -> void: # поза прыжка: колени поджаты, руки в стороны; при приземлении присесть
	var up := clampf(air / .4, 0, 1); var low := _land / .13 if air <= 0 else 0.0
	var q := func(b, a, x := Vector3.RIGHT): Touch.turn(sk, sk.find_bone(b), Quaternion(x, a))
	q.call("UpperLeg_L", -.75 * up - .5 * low); q.call("LowerLeg_L", 1.15 * up + .9 * low); q.call("UpperLeg_R", -.35 * up - .5 * low); q.call("LowerLeg_R", .95 * up + .9 * low)
	q.call("UpperArm_L", .75 * up, Vector3.BACK); q.call("UpperArm_R", -.75 * up, Vector3.BACK); q.call("Abdomen", .08 * up + .22 * low)
	model.position.y = -.07 * low
var _fast := false
var _still := 0.0
func input_dir() -> Vector2:
	var d := Input.get_vector("left", "right", "up", "down")
	return d if d.length() > .15 else Vector2.ZERO
func mount(h: HorseActor) -> void:
	horse = h; h.mode = "ridden"; h.wait = 0; h.one_shot = 0
	main.reparent_keep(self, h.saddle_point); _clip = ""; clip("ride_idle")
	h.clip("idle")
func dismount() -> void:
	if horse == null: return
	var h := horse; horse = null
	yaw = h.yaw; air = 0; vy = 0; h.speed = 0.0; h.mode = "still"; h.air = 0; h.vy = 0
	var side := Vector2(cos(h.yaw), -sin(h.yaw))
	var p := h.pos2()
	for o in [side, -side, -h.fwd() * 1.5, h.fwd() * 1.6]: # не слезать через забор
		var ok := true
		for k in 5: if Obstacles.blocked(h.pos2() + o * 1.25 * (k + 1) / 5.0, .3): ok = false
		if ok: p = h.pos2() + o * 1.25; break
	get_parent().remove_child(self); main.add_child(self); transform = Transform3D.IDENTITY
	place(Obstacles.solve(p, .3)); _clip = ""; clip("idle"); h.clip("idle")
	Sound.play("step_grass", -4)
func _jump_off(dir: Vector2) -> void: # толчок: дальше летим по прямой и смотрим туда же
	vy = 5.6; air = .01; _jspeed = speed if dir == Vector2.ZERO else maxf(speed, 3.4)
	if dir != Vector2.ZERO: yaw = atan2(dir.x, dir.y)
	_jdir = Vector2(sin(yaw), cos(yaw))
var _rim_t := 0.0
var _rim_wait := 0.0
var _rim_p := Vector2.ZERO
func _rim(dir: Vector2, dt: float) -> void: # упёрлись в край мира или в скалу: мягко подсказать
	_rim_wait -= dt
	var q := pos2() + dir * 1.5; var out := dir != Vector2.ZERO and Obstacles.edge(q) != q
	if dir != Vector2.ZERO and not out and (pos2() - _rim_p).dot(dir.normalized()) < 1.2 * dt: var ahead := pos2() + dir * (33 if dir.y < -.5 else 15); out = Obstacles.edge(ahead) != ahead # край близко, и камни не пускают
	_rim_p = pos2()
	if out and not Obstacles.west and pos2().distance_to(Rubble.AT[1]) < 12: return # это завал, у него своё дело
	var wall := dir != Vector2.ZERO and Time.get_ticks_msec() * .001 - Obstacles.walls < .15 and absf((horse.speed if horse else speed)) < 9
	if not out and not wall: _rim_t = maxf(0, _rim_t - dt * 2); return
	_rim_t += dt
	if _rim_t < .5 or _rim_wait > 0 or main.race.on: return
	_rim_wait = 25.0; _rim_t = 0
	main.ui.toast("Скала слишком крутая. Лучше поискать обход." if not out else "Дальше обрыв и дикие места. Пора поворачивать к дому." if dir.y > .5 else "Дальше только дикие скалы. Тропинок там нет, пора назад.", "map")
func _process(dt: float) -> void:
	if main == null or main.paused: return
	var dir := input_dir() if main.can_move() else Vector2.ZERO
	_rim(dir, dt)
	var fast := Input.is_action_pressed("run")
	if Sound.run_lock: # одно нажатие включает бег, второе или остановка выключает
		if Input.is_action_just_pressed("run") and main.can_move(): _fast = not _fast
		_still = 0.0 if dir != Vector2.ZERO else _still + dt
		if _still > .6 and not (horse and horse.mode == "race"): _fast = false
		fast = _fast
	else: _fast = false
	if horse:
		if horse.mode == "race" and main.race.locked: dir = Vector2.ZERO
		var cap: float = HorseActor.GALLOP * float(horse.data.get("speed", 1.0)) * (0.90 + 0.018 * float(horse.data.get("level", 1)))
		if horse.data.look.saddle == Game.TACK.saddle_race.v: cap *= 1.03
		var tal: String = horse.data.get("talent", ""); cap *= {"wind": 1.05, "true": 1.025}.get(tal, 1.0); var thrift: float = {"deep": .72, "true": .85}.get(tal, 1.0)
		var want := HorseActor.TROT
		if horse.mode == "race":
			var R: Race = main.race # рывок быстро тратит силы; выдохлась: пока не отдышится, бежит медленно
			if R.tired > 0.0: R.tired -= dt; want = cap * .56; energy = minf(1, energy + dt * .10)
			elif fast and dir != Vector2.ZERO and (energy > (.6 if R.winded else .22) or (R.sprint and energy > 0.0)):
				R.sprint = true; R.winded = false; want = cap * 1.17; energy = maxf(0, energy - dt * .2 * thrift)
				if energy <= 0.0: R.tired = 2.8; R.sprint = false; R.winded = true; R.puff()
			else: R.sprint = false; R.winded = R.winded and fast; want = cap * .8; energy = minf(1, energy + dt * .05)
			want *= R.surface(horse.pos2(), horse.air > .3, tal == "frog")
		elif fast: # без седла галоп короткий
			if horse.data.look.saddle != "": want = cap
			elif energy > .05: want = cap * .82; energy = maxf(0, energy - dt * .28 * thrift)
		if horse.mode == "ridden" and not (fast and horse.speed > 7): energy = minf(1, energy + dt * .16)
		if Input.is_action_just_pressed("jump") and main.can_move() and horse.jump():
			Game.add_xp(int(horse.data.id), .6); main.race.jumped()
		horse.steer(dir, want * minf(1, dir.length()), dt)
		horse.gait(dt)
		if horse.speed < .15 and horse.one_shot <= 0 and horse._clip not in ["idle", "idle2"]: horse.clip("idle")
		var c: String = {"walk": "ride_walk", "trot": "ride_trot", "gallop": "ride_gallop"}.get(horse._clip, "ride_idle")
		clip(c, horse.ap.speed_scale)
		if c != "ride_idle" and ap.has_animation(c): ap.seek(fmod(horse.ap.current_animation_position, ap.current_animation_length), false)
		RenderingServer.global_shader_parameter_set("player_pos", horse.position)
		if horse.mode == "ridden": Game.deed(horse.speed * dt * 0.00016); Game.add_xp(int(horse.data.id), horse.speed * dt * .05); Game.soil(horse.data, horse.speed * dt * .00002)
		return
	RenderingServer.global_shader_parameter_set("player_pos", position)
	if busy > 0.0: air = 0; vy = 0; return
	if air <= 0.0 and Input.is_action_just_pressed("jump") and main.can_move(): _jump_off(dir);  Sound.play("jump_whoosh", -12); Game.set_flag("h_hop")
	if air > 0.0: # короткий прыжок: невысокий забор или кустик можно перемахнуть
		vy -= 25.0 * dt; air = maxf(0.0, air + vy * dt)
		if air <= 0.0: vy = 0; _land = .13; Sound.play("land_thump", -14); main.dust(position, 3)
	else: _land = maxf(0, _land - dt)
	var want := (5.6 if fast else 3.9) * dir.length()
	if air > 0: dir = _jdir if _jspeed > 0 else Vector2.ZERO; speed = _jspeed
	else: speed = move_toward(speed, want, 26 * dt)
	if air <= 0 and dir != Vector2.ZERO: yaw = lerp_angle(yaw, atan2(dir.x, dir.y), 1.0 - exp(-14 * dt))
	if speed > .1:
		place(Obstacles.sweep(pos2(), pos2() + (dir if dir != Vector2.ZERO else fwd()).normalized() * speed * dt, .32, air > .2))
		if air > 0: clip("run", .25)
		elif speed < 2.4: clip("walk", speed / 1.3)
		else: clip("run", speed / 3.9)
		_step -= dt * speed
		if _step <= 0 and air <= 0: _step = 1.35; Sound.play("step_grass" if main.world.kind(position.x, position.z) != "wood" else "hoof_wood", -14)
	else: clip("idle"); place(pos2())
