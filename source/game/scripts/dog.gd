class_name Dog extends Npc
# Бублик: дремлет в будке, носится по двору, садится и высовывает язычок, встречает хозяйку и просит погладить.
var st := "sit"      # sit, run, greet, enter, nap, leave, watch
var _t := 2.0
var _runs := 0
var _cool := 6.0
var _hot := 0.0      # набегался: дышит с язычком
var _calm := 0.0
var tongue: Node3D
var _tm: MeshInstance3D
var _back := "home"
func setup(m, i: String, p: Vector2, node: Node3D, dress := true) -> void:
	super(m, i, p, node, dress); walk_ref = 1.0; run_ref = 3.6
	var sk: Skeleton3D = node.find_children("*", "Skeleton3D", true, false)[0]
	var b := BoneAttachment3D.new(); b.bone_name = "Head"; sk.add_child(b)
	var r := sk.get_bone_global_rest(sk.find_bone("Head")).affine_inverse()
	tongue = Node3D.new(); b.add_child(tongue); tongue.transform = r * Transform3D(Basis(), Vector3(0, .562, .492))
	_tm = MeshInstance3D.new(); _tm.mesh = _shape(); tongue.add_child(_tm); tongue.visible = false
	var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/paint.gdshader"); mt.set_shader_parameter("brush_tex", load("res://art/tex/brush.png")); mt.set_shader_parameter("albedo", Color("ef7f86")); mt.set_shader_parameter("brush_amount", .2); mt.next_pass = Look.outline(1.0, .004); _tm.material_override = mt
static func _shape() -> ArrayMesh: # мягкий язычок: вперёд и вниз, на конце шире
	var st_ := SurfaceTool.new(); st_.begin(Mesh.PRIMITIVE_TRIANGLES); var N := 9; var M := 12
	for i in N + 1:
		var u := float(i) / N; var c := Vector3(0, .004 - .058 * u * u - .012 * u, .040 * sin(u * 1.5)); var w := (.0135 + .0085 * sin(u * 2.2)) * sqrt(maxf(0, 1 - pow(maxf(0, (u - .70) / .30), 2))); var th := .0050 * (1 - .35 * u) * (1.0 if w > .001 else 0.0)
		for j in M:
			var a := TAU * j / M; var groove := -.0016 if absf(cos(a)) < .3 and sin(a) > 0 else 0.0
			st_.set_smooth_group(0); st_.set_color(Color(0, .5, 0, .55)); st_.set_uv(Vector2(u, float(j) / M)); st_.add_vertex(c + Vector3(cos(a) * w, (sin(a) * th + groove) * cos(u * 1.2), (sin(a) * th + groove) * sin(u * 1.2)))
	for i in N:
		for j in M:
			var a := i * M + j; var b := i * M + (j + 1) % M; var c := a + M; var d := b + M
			for q in [a, c, b, b, c, d]: st_.add_index(q)
	st_.generate_normals(); return st_.commit()
func has_house() -> bool: return Game.built("doghouse") and not Game.s.dog.is_empty()
func door(d: float) -> Vector2: return Layout.DOGHOUSE + Vector2(sin(.5), cos(.5)) * d
func busy_in() -> bool: return st in ["enter", "nap", "leave"]
func watch(p: Vector2, y: float) -> void: _back = mode; mode = "still"; st = "watch"; place(p); yaw = y; rotation.y = y; act("sit", 999)
func unwatch() -> void: mode = _back; one_shot = 0; st = "sit"; _t = 3
func to(s: String, time: float) -> void: st = s; _t = time
func _process(dt: float) -> void:
	if main == null: return
	_lick(dt)
	if main.paused or one_shot > 0 or mode != "home":
		if mode == "follow" and one_shot <= 0 and not main.paused: _along(dt)
		else: super(dt)
		return
	var pl: Vector2 = main.player.pos2(); var d := pl.distance_to(pos2()); _t -= dt; _cool -= dt
	if _cool <= 0 and d < (9.0 if st != "nap" else 6.5) and main.player.horse == null and not main.talking and not Game.s.dog.is_empty() and st not in ["enter", "leave", "greet"]: # соскучился
		_cool = randf_range(35, 60)
		if st == "nap": to("leave", 4)
		else: to("greet", 9)
		Sound.play("bark", -12)
	match st:
		"sit": speed = 0; clip("sit" if d > 1.0 else "idle"); if _t <= 0: _runs = randi_range(3, 6); _pick(); to("run", 14)
		"run":
			if pos2().distance_to(target) < .7 or _jam > .25: _runs -= 1; _jam = 0; _pick()
			if _runs <= 0 or _t <= 0:
				if has_house() and randf() < .55: target = door(1.7); to("enter", 12)
				else: to("sit", randf_range(6, 11))
			else: go(target, 4.2 if _runs % 3 != 0 else 2.0, dt); _hot = 9
		"greet":
			if d > 1.5 and _t > 4.5: go(pl, clampf(d * 1.6, 1.4, 5.2), dt); _hot = 9
			elif _t > 4.5: face(pl); act("happy", 3.0); main.hearts(position + Vector3(0, .9, 0), 2); _t = 4.4
			else: speed = 0; yaw = lerp_angle(yaw, atan2(pl.x - position.x, pl.y - position.z), 1 - exp(-5 * dt)); rotation.y = yaw; clip("sit"); if _t <= 0: to("sit", 3)
		"enter":
			if target == door(1.7): # подбежать к двери и зайти внутрь, потом развернуться мордочкой наружу
				if pos2().distance_to(target) < .5 or _t < 6: target = door(.1); _t = 5; place(door(1.7) if _t < 0 else pos2())
				else: go(target, 2.6, dt)
			elif _slide(door(.1), 1.0, dt): face(door(3)); to("nap", randf_range(22, 40)); place(door(.46))
		"nap":
			speed = 0; yaw = lerp_angle(yaw, .5, 1 - exp(-6 * dt)); rotation.y = yaw; clip("sit"); position.y = main.world.height(position.x, position.z) - .17 # лежит на подушке
			if _t <= 0 or not has_house(): to("leave", 4)
		"leave":
			if _slide(door(1.6), 1.6, dt): to("greet" if d < 9 and main.player.horse == null else "run", 9 if d < 9 else 14); _runs = randi_range(3, 5); _pick()
		_: to("sit", 2)
func _pick() -> void: target = Obstacles.solve(home + Vector2.from_angle(randf() * TAU) * randf_range(3, roam), .35)
func _slide(p: Vector2, v: float, dt: float) -> bool: # в будку и обратно: стенки не мешают
	var d := p - pos2()
	if d.length() < .06: return true
	yaw = lerp_angle(yaw, atan2(d.x, d.y), 1 - exp(-10 * dt)); place(pos2() + d.limit_length(v * dt)); clip("walk", v / walk_ref); return false
func _along(dt: float) -> void: # идёт рядом; постояли: сел и отдышался
	var d: float = main.player.pos2().distance_to(pos2())
	if busy_in() and not _slide(door(1.6), 1.8, dt): return
	st = "sit"
	if d > 2.8: _calm = 0; super._process(dt); if speed > 2.4: _hot = 9
	else: _calm += dt; speed = 0; clip("sit" if _calm > 2.5 else "idle")
func _lick(dt: float) -> void:
	_hot -= dt; var on := (_hot > 0 or _clip in ["happy", "sit"]) and st != "nap" and speed < 4.6
	tongue.visible = on or tongue.scale.z > .1
	var k := lerpf(tongue.scale.z, 1.0 if on else 0.02, 1 - exp(-8 * dt)); var p := sin(Time.get_ticks_msec() * .001 * (15.0 if _clip == "happy" else 11.0)); tongue.scale = Vector3(1.0, 1.0 + .12 * p, 1.0) * maxf(k, .02); _tm.rotation.x = .10 * p; _tm.rotation.z = .05 * sin(Time.get_ticks_msec() * .0021)
