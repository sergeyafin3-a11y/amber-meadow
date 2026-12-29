class_name HorseActor extends Node3D
# Лошадь: походка, прыжок, поведение на воле. Управляет ей игрок (drive), гонка или она сама.
var data := {}
var main
var mode := "free"          # free пасётся, follow идёт следом, come бежит на свист, ridden, race, still
var speed := 0.0
var yaw := 0.0
var air := 0.0
var vy := 0.0
var home := Rect2(0, -8, 12, 8)
var model: Node3D
var foal := false
var ap: AnimationPlayer
var saddle_point: BoneAttachment3D
var sk: Skeleton3D
var look_to := 0.0          # куда повернуть голову, рад. (к герою)
var nod := 0.0              # опустить морду
var _ct := 0.0
var chew := 0.0             # жуёт: секунды
var _look := 0.0
var _nod := 0.0
var target := Vector2.ZERO
var wait := 0.0
var slot := 0               # место в строю
var nervous := 0.0          # для диких
var one_shot := 0.0
var scare := 0.0            # дикая: сколько ещё не пугаться заново
var _clip := ""
var _hoof := 0.0
var bump := 0.0
const WALK := 2.0
const TROT := 5.6
const GALLOP := 11.0

func setup(m, d: Dictionary, p: Vector2) -> void:
	main = m; data = d
	_build()
	yaw = randf() * TAU; wait = randf_range(0, 4)
	place(p); clip("idle"); ap.seek(randf() * 2.0)
func _build() -> void:
	foal = Tales.is_foal(data)
	model = load("res://art/models/%s.glb" % ("foal" if foal else "horse")).instantiate(); add_child(model)
	Look.dress(model); Look.horse(model, data.look)
	ap = Look.anim(model)
	sk = model.find_children("*", "Skeleton3D", true, false)[0]
	saddle_point = BoneAttachment3D.new(); saddle_point.bone_name = "SaddlePoint"; sk.add_child(saddle_point)
	scale = Vector3.ONE * Tales.size_of(data); ap.mixer_applied.connect(_neck)
func grow() -> void: # новый день: подрасти, а в свой срок стать взрослой
	if foal and not Tales.is_foal(data): remove_child(model); model.queue_free(); _coat = []; soil = -1; _clip = ""; _build(); clip("idle")
	else: scale = Vector3.ONE * Tales.size_of(data)
func _neck() -> void: # голова к герою, жевание
	var dt := get_process_delta_time(); _look = lerpf(_look, look_to, 1 - exp(-5 * dt)); _nod = lerpf(_nod, nod, 1 - exp(-5 * dt)); _ct = _ct + dt if chew > 0 else 0.0; chew = maxf(0, chew - dt)
	if absf(_look) < .004 and absf(_nod) < .004 and chew <= 0: return
	var c := minf(chew * 2, 1); var t := _ct * 9.0
	for b in ["Neck2", "Neck3", "Head"]:
		var k := .3 if b != "Head" else .4
		Touch.turn(sk, sk.find_bone(b), Quaternion(Vector3.UP, _look * k) * Quaternion(Vector3.RIGHT, _nod * k))
	if c > 0: Touch.turn(sk, sk.find_bone("Head"), Quaternion(Vector3.RIGHT, sin(t) * .055 * c) * Quaternion(Vector3.FORWARD, cos(t * .5) * .06 * c))
func refresh() -> void: Look.horse(model, data.look)
var soil := -1.0
var _coat := []
func _soil(dt: float) -> void: # сколько на ней пыли и грязи; под щёткой сходит на глазах
	var d := 0.0 if main.in_title else float(data.get("dirt", 0.0)); var was := soil # на заставке все начищены
	if main.in_title: soil = 0.0
	soil = d if soil < 0 else move_toward(soil, d, dt * .28)
	if absf(was - soil) < .0005 and not _coat.is_empty(): return
	if _coat.is_empty() or not is_instance_valid(_coat[0]): _coat = Look.mats(model, "Coat")
	for m in _coat: m.set_shader_parameter("dirt", soil)
func pos2() -> Vector2: return Vector2(position.x, position.z)
func place(p: Vector2) -> void:
	position = Vector3(p.x, main.world.height(p.x, p.y) + air, p.y); rotation.y = yaw
func fwd() -> Vector2: return Vector2(sin(yaw), cos(yaw))
func clip(c: String, spd := 1.0) -> void:
	if _clip != c: ap.play(c, 0.22); _clip = c
	ap.speed_scale = spd
	if foal and c in ["walk", "trot", "gallop"]: ap.speed_scale = spd * 1.35 # ножки короче, шаг чаще
func act(c: String, t: float) -> void: _clip = ""; clip(c); one_shot = t
# движение к направлению dir (мировое, длина 0..1) со скоростью want
func steer(dir: Vector2, want: float, dt: float, turn := 1.0) -> void:
	if dir.length() > 0.1:
		var goal := atan2(dir.x, dir.y)
		var diff := wrapf(goal - yaw, -PI, PI)
		var rate := lerpf(4.6, 2.5, clampf(speed / GALLOP, 0, 1)) * turn
		yaw += clampf(diff, -rate * dt, rate * dt)
		if absf(diff) > 1.4: want = minf(want, 2.4)
	else: want = 0.0
	var acc := 5.5 if want > speed else (11.0 if want < 0.1 else 7.0)
	speed = move_toward(speed, want, acc * dt)
	var p := pos2() + fwd() * speed * dt
	var q := Obstacles.sweep(pos2(), p, 0.62, air > 0.45)
	if q.distance_to(p) > 0.02 and speed > 3.0:
		var hit := (q - p).normalized().dot(-fwd())
		if hit > 0.7 and bump <= 0.0:
			bump = 0.6; if mode == "ridden" or (mode == "race" and self == main.player.horse): Sound.play("snort", -4)
		speed = move_toward(speed, speed * clampf(1.0 - hit, 0.15, 1.0), 40 * dt)
	if mode == "ridden" and dir.length() > .1 and q.distance_to(p) > 0.5 * speed * dt and speed < 3.0: # упёрлись в столбик наискось: обойти, а не стоять
		var nn := (q - p).normalized(); var c := nn.cross(dir.normalized())
		q = Obstacles.solve(q + nn.orthogonal() * -(signf(c) if absf(c) > .08 else (1.0 if int(Time.get_ticks_msec() / 4000) % 2 == 0 else -1.0)) * 2.4 * dt, 0.62, air > 0.45)
	bump = maxf(0, bump - dt)
	if air > 0.0 or vy > 0.0:
		vy -= 11.5 * dt; air = maxf(0.0, air + vy * dt)
		if air <= 0.0:
			vy = 0.0; Sound.play("land_thump", -6); main.dust(position, 6)
	place(q)
func jump() -> bool:
	if air > 0.0 or speed < 2.5: return false
	vy = 4.1; air = 0.02
	_clip = ""; clip("jump", 1.9); one_shot = 0.72
	Sound.play("jump_whoosh", -6); return true
func gait(dt: float) -> void:
	if one_shot > 0.0:
		one_shot -= dt; if one_shot > 0.0: return
	if speed < 0.15: return
	if speed < 3.0: clip("walk", clampf(speed / 1.25, 0.5, 1.9))
	elif speed < 7.0: clip("trot", clampf(speed / 3.6, 0.8, 1.7))
	else: clip("gallop", clampf(speed / 7.6, 0.8, 1.5))
	_hoof -= dt * (1.0 if speed < 3.0 else 2.0)
	if _hoof <= 0.0 and air <= 0.0 and main.cam_near(position, 26):
		_hoof = 0.42 if speed < 3.0 else (0.56 if speed < 7.0 else 0.44)
		var k: String = main.world.kind(position.x, position.z)
		Sound.play("hoof_" + {"road": "dirt", "wood": "wood"}.get(k, "grass"), (-9 if mode == "ridden" else -17), .1)
		if speed > 6.2 and main.cam_near(position, 30) and k != "wood": main.dust(position - Vector3(fwd().x, 0, fwd().y) * (1.25 if mode == "ridden" else .9), 4 if mode in ["ridden", "race"] else 2, k)
func _process(dt: float) -> void:
	if main == null or main.paused: return
	rotation.y = yaw; _soil(dt)
	match mode:
		"free": _free(dt)
		"follow": _follow(dt)
		"come": _come(dt)
		"still":
			speed = move_toward(speed, 0, 8 * dt)
			if one_shot > 0: one_shot -= dt
			elif _clip not in ["idle", "idle2", "eat", "sleep_stand"]: clip("idle")
	if mode not in ["ridden", "race"]: gait(dt)
func _pick() -> void:
	target = Vector2(randf_range(home.position.x, home.end.x), randf_range(home.position.y, home.end.y))
func _free(dt: float) -> void:
	if one_shot > 0.0: speed = 0.0; return
	if nervous > 0.0 and data.has("wild_i"):
		pass
	wait -= dt
	if wait > 0.0:
		speed = move_toward(speed, 0, 4 * dt)
		if speed < 0.15 and _clip not in ["eat", "idle", "idle2", "sleep_stand"]:
			clip("sleep_stand" if Game.sun > 0.85 else ["eat", "eat", "eat", "idle", "idle2"].pick_random())
		if speed > 0.15: place(Obstacles.sweep(pos2(), pos2() + fwd() * speed * dt, .6))
		return
	var to := target - pos2()
	if target == Vector2.ZERO or to.length() < 1.2:
		wait = randf_range(5, 14); _pick(); return
	if to.length() > 34 and pos2().distance_to(main.player.pos2()) > 48 and target.distance_to(main.player.pos2()) > 30: place(Obstacles.solve(target, .6)); return # дошла домой, пока никто не видит
	if not home.grow(3).has_point(pos2()) and to.length() > 12: steer(_around(to), TROT, dt)
	else: steer(_around(to), WALK if nervous < 0.9 else GALLOP * .8, dt)
	if bump > 0.0 or (speed > 0.5 and _stuck(dt)): _pick(); wait = randf_range(1, 4)
var _last := Vector2.ZERO
var _st := 0.0
func _stuck(dt: float) -> bool:
	_st += dt
	if _st < 1.0: return false
	_st = 0.0; var d := pos2().distance_to(_last); _last = pos2(); return d < 0.35
func _around(to: Vector2) -> Vector2: # обойти препятствие перед носом
	var d := to.normalized()
	for a in [0.0, .5, -.5, 1.0, -1.0, 1.6, -1.6]:
		var t := d.rotated(a)
		if not Obstacles.blocked(pos2() + t * 1.6, .6) and not Obstacles.blocked(pos2() + t * 3.0, .6): return t
	return d
var _aim := Vector2.INF     # куда бежать по дороге к герою
var _aim_t := 0.0
var _leap := false
var _lost := 0.0            # сколько секунд не получается подойти
func _road(goal: Vector2, dt: float) -> Vector2: # направление к цели в обход воды и заборов; ноль: подождать
	_aim_t -= dt
	if air > 0: return fwd()
	if _aim_t <= 0 or _aim == Vector2.INF or pos2().distance_to(_aim) < .7:
		_aim_t = .3; _leap = false
		var pl: Vector2 = main.player.pos2()
		if pos2().distance_to(goal) < 34 and Way.clear(pos2(), goal): _aim = goal
		else:
			Way.ask(pl, pos2()); var w := Way.step(pos2()) if Way.ready and Way.from.distance_to(pl) < 14 else {}
			if w.is_empty():
				_aim = Vector2.INF
				if Way.done_for(pl): _arrive(pl)
				return Vector2.ZERO
			_aim = w.to; _leap = w.jump
	var d := _aim - pos2()
	if _leap and speed > 3.2 and d.normalized().dot(fwd()) > .9 and Obstacles.blocked(pos2() + fwd() * (speed * .2 + .3), .62) and not Obstacles.blocked(pos2() + fwd() * (speed * .2 + .3), .62, true): jump()
	return d.normalized()
func _arrive(pl: Vector2) -> void: # дороги отсюда нет: выйти оттуда, откуда она есть
	var q := Way.spawn(main, pl)
	if q == Vector2.INF: return
	place(q); var d := pl - q; yaw = atan2(d.x, d.y); speed = TROT; _aim = Vector2.INF; _lost = 0
func _patience(dt: float, d: float) -> void: # не выходит подойти: выбрать дорогу заново, но никогда не проходить насквозь
	if speed > .6: _lost = maxf(0, _lost - dt * 2)
	else: _lost += dt
	if _stuck(dt): _aim = Vector2.INF
	if _lost > 5.0 and d > 5: Way.ask(main.player.pos2(), pos2()); if Way.ready: _arrive(main.player.pos2())
func _follow(dt: float) -> void:
	var lead: Vector2 = main.player.pos2()
	var lf: Vector2 = main.player.fwd()
	var side := (1 if slot % 2 == 0 else -1)
	var goal := lead - lf * (3.4 + (slot / 2) * 2.6) + lf.orthogonal() * side * 1.7
	if Obstacles.blocked(goal, .62): goal = lead - lf * 2.6
	var to := goal - pos2(); var d := to.length()
	if d > 52: Way.ask(lead, pos2()); if Way.done_for(lead): _arrive(lead)
	var want := 0.0
	if d > 14: want = GALLOP * 1.12
	elif d > 5: want = maxf(main.player.speed_now(), TROT) * 1.1
	elif d > 1.6: want = maxf(main.player.speed_now(), WALK)
	if want < 0.1:
		_lost = 0
		speed = move_toward(speed, 0, 6 * dt)
		if speed < 0.15 and _clip not in ["idle", "eat", "idle2"]: clip(["idle", "eat", "idle2"].pick_random())
		return
	var dir := _road(goal, dt)
	if dir == Vector2.ZERO:
		speed = move_toward(speed, 0, 8 * dt)
		if speed < .15 and _clip not in ["idle", "eat", "idle2"]: clip("idle")
	else: steer(dir, maxf(want, 4.4) if _leap else want, dt)
	_patience(dt, d)
func _come(dt: float) -> void:
	var pl: Vector2 = main.player.pos2(); var d := pl.distance_to(pos2())
	if d > 55 and air <= 0: # издалека: выбежать с той стороны, откуда есть дорога
		speed = 0; Way.ask(pl, pos2()); if Way.done_for(pl): _arrive(pl)
		return
	var near := d < 2.6 and (d < 1.9 or Way.clear(pos2(), pl, .2))
	if near or (d < 8.0 and _lost > 1.6): # пришла; или ближе лошади не подойти, встанет тут
		speed = move_toward(speed, 0, 14 * dt)
		if speed < 0.2: mode = "still"; _lost = 0; _aim = Vector2.INF; act("nuzzle", 1.6); Sound.play("snort", -6); main.hearts(position + Vector3(0, 2.1, 0), 2)
		else: place(Obstacles.sweep(pos2(), pos2() + fwd() * speed * dt, .6))
		return
	var dir := _road(pl, dt)
	if dir == Vector2.ZERO:
		speed = move_toward(speed, 0, 9 * dt)
		if speed < .15 and _clip not in ["idle", "idle2"]: clip("idle")
	else: steer(dir, maxf(4.4, TROT) if _leap else GALLOP if d > 9 else TROT if d > 5 else WALK * 1.4, dt, 1.5)
	_patience(dt, d)
