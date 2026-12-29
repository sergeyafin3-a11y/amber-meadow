class_name Race extends Node3D
# Скачки: у каждого кубка своя трасса (course.gd). Путь считается в метрах от старта, срезать нельзя.
var main
var on := false
var locked := false
var train := false     # тренировка: без кубка и монет
var cup := 0
var course: Course
var riders := []      # {actor, rider, prog, lane, pace, name, done}
var things := []      # препятствия: {node, k, s, lane, p, t, got}
var clock := 0.0
var finished := []
var combo := 0
var tired := 0.0      # сколько ещё отдышаться
var sprint := false
var winded := false   # выдохлась: пока держишь рывок, ждёт, чтобы сил набралось побольше
var puffs := 0
var _lost := 0.0
var _hidden := []     # что убрано с дороги: [MultiMesh, номер, как стояло]
var _offs := []
var _dressed := {}
var arrows: MultiMeshInstance3D
const HALF := Course.W * .5
const ARENA := Rect2(60, -100, 90, 60)
const VALLEY := Rect2(-120, -110, 270, 230)
var rect := ARENA
var wide := []        # у большой скачки: сколько места слева и справа на каждом метре
var _far := PackedFloat32Array() # у большой скачки: до дороги от каждого метра долины
var _sun0 := -1.0
var _spot := 0
var _away := []       # чьи лошади на время скачки убраны с дороги
var herd := []        # дикие лошади бегут рядом через луг
func setup(m) -> void: main = m
func off(p: Vector2, s: float) -> float: return p.distance_to(course.at(s)) # насколько далеко от середины трассы
func ahead(d := 6.0, lane := 0.0) -> Vector2: return course.at(minf(riders[0].prog + d, course.length + 4), lane) # для проверок
func _wet(p: Vector2) -> String: # во что наступила: "", "mud", "water"
	for o in things:
		if o.k not in ["mud", "water"]: continue
		var v: Vector2 = p - o.p; var al: float = v.dot(o.t); var ac: float = v.dot(Vector2(-o.t.y, o.t.x))
		if o.k == "mud" and absf(al) < 3.6 and absf(ac) < 1.9: return "mud"
		if o.k == "water" and absf(al) < 1.5 and absf(ac) < 4.4: return "water"
	return ""
func surface(p: Vector2, air := false, frog := false) -> float:
	var k := 1.0 if off(p, riders[0].prog) < HALF + .7 else .6
	if air: return k
	var w: float = {"": 1.0, "mud": .55, "water": .5}[_wet(p)]
	return k * (lerpf(w, 1.0, .75) if frog else w)
func puff() -> void: puffs += 1; main.ui.race({"note": "Запыхалась…"}); Sound.play("snort_1")
# --- ипподром под трассу ---
func _dress() -> void:
	rect = VALLEY if course.wild else ARENA
	var img := Image.create(int(rect.size.x * 4), int(rect.size.y * 4), false, Image.FORMAT_RGBA8); img.fill(Color(0, 0, 0, 1))
	var tr := _brush(roundi((HALF + .5) * 4), Color(1, 0, 0)); var md := _brush(9, Color(1, 1, 0)); var ew := _brush(11, Color(1, .75, 0))
	for p in course.field: _stamp(img, tr, p)
	for o in course.things:
		var side := Vector2(-o.t.y, o.t.x)
		if o.k == "mud":
			for j in [-2.0, -.7, .7, 2.0]: _stamp(img, md, o.p + o.t * j + side * .4 * sin(j * 3.0))
		if o.k == "water":
			for j in [-3.4, -1.7, 0.0, 1.7, 3.4]: _stamp(img, ew, o.p + side * j)
	var tex := ImageTexture.create_from_image(img)
	for m in main.world.turf.mats + [main.world.ground_mat]:
		m.set_shader_parameter("track_tex", tex); m.set_shader_parameter("track_rect", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y)); m.set_shader_parameter("track_k", 1.0)
	if course.wild: _open_valley()
	# внутренняя ограда и мелочи, стоящие на пути, убраны на время заезда
	for g in main.world.find_children("*", "MultiMeshInstance3D", true, false):
		var n: String = str(g.get_parent().get_meta("n", "")); if n not in ["barrier", "turn_sign", "flags", "hay_round", "hay_loose", "tall_grass", "bush_flowers", "flowers_a", "flowers_b", "bush"] or (not course.wild and (n in ["flowers_a", "flowers_b", "bush"] or g.global_position.distance_to(Vector3(105, 0, -70)) > 70)): continue
		for i in g.multimesh.instance_count:
			var t: Transform3D = g.multimesh.get_instance_transform(i); var w: Vector3 = g.global_transform * t.origin; var p := Vector2(w.x, w.z)
			if (_in_arena(p) or course.wild and n not in ["barrier", "flags", "bush"]) and _on_way(p, HALF + (3.2 if n == "flags" else (1.3 if _in_arena(p) else .5))): _hidden.append([g.multimesh, i, t]); g.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * .001), t.origin))
	_trim_fence()
	for o in Obstacles.items: # рулоны сена, которые обычно лежат на поле
		if o.t == 0 and o.on and o.tag == "" and o.r < 1.0 and _in_arena(o.p) and _on_way(o.p, HALF + 1.0): o.on = false; _offs.append(o)
	var tag := "race_c%d" % cup
	if not _dressed.has(cup):
		_dressed[cup] = true
		for o in Obstacles.items.duplicate():
			if o.tag == "race_in" and o.t == 2 and not _on_way((o.a + o.b) * .5, HALF + 1.3) and not _nofence.any(func(q): return q.distance_to((o.a + o.b) * .5) < 1.4): Obstacles.add_segment(o.a, o.b, o.r, o.low, tag)
		for o in course.things:
			if o.k == "bale" and not o.has("src"):
				var side := Vector2(-o.t.y, o.t.x)
				for j in [-.95, .95]: Obstacles.add_circle(o.p + side * j, .85, false, tag)
	Obstacles.enable(tag, true); Obstacles.enable("race_gate", not course.wild) # большая скачка выходит через южные ворота
	for o in course.things: _thing(o)
	# знаки у крутых поворотов, снаружи
	var s := 12.0
	while s < course.length - 10:
		var b := course.tan_at(s - 4).angle_to(course.tan_at(s + 5))
		if absf(b) > .6:
			var t := course.tan_at(s - 3); var p := course.at(s, 0) + course.tan_at(s - 4) * (HALF + 1.6)
			if not Obstacles.blocked(p, .5) and not _on_way(p, HALF + .4): var n := Env.make("turn_sign"); add_child(n); n.position = _v(p); n.rotation.y = atan2(-t.x, -t.y); things.append({"node": n, "k": "sign", "s": s})
			s += 14
		s += 1
	if not course.wild: # флажки вдоль петель по полю: видно, куда повернёт дорожка
		var f := 6
		while f < course.length - 6:
			if ((course.pts[f] - Layout.FAIR) / Layout.TRACK_R).length() < .93:
				for d in [-1.0, 1.0]:
					var p := course.at(f, d * (HALF + .7))
					if not Obstacles.blocked(p, .3) and not _on_way(p, HALF + .3) and not things.any(func(q): return q.k == "sign" and q.node.position.distance_to(_v(p)) < 3.0): things.append({"node": _pennant(p, f / 8 % 3), "k": "sign", "s": float(f)})
			f += 8
	_arrows()
func _undress() -> void:
	for m in main.world.turf.mats + [main.world.ground_mat]: m.set_shader_parameter("track_k", 0.0)
	for h in _hidden: h[0].set_instance_transform(h[1], h[2])
	_hidden = []
	for o in _offs: o.on = true
	_offs = []
	for o in things: if is_instance_valid(o.node): o.node.queue_free()
	for h in herd: if is_instance_valid(h.a): h.a.queue_free()
	for a in _away: if is_instance_valid(a): a.visible = true; a.process_mode = PROCESS_MODE_INHERIT
	_away = []; herd = []; wide = []; _far = PackedFloat32Array()
	if _sun0 >= 0: main.world.set_sun(Game.sun); _sun0 = -1.0
	things = []; Obstacles.enable("race_c%d" % cup, false); Obstacles.enable("race_gate", false)
	if arrows: arrows.queue_free(); arrows = null
func _v(p: Vector2, y := 0.0) -> Vector3: return Vector3(p.x, main.world.height(p.x, p.y) + y, p.y)
func _trim_fence() -> void: # от внутренней ограды остаются только длинные ровные куски: одинокие столбики и ограда в луже ни к чему
	var left := []
	for g in main.world.find_children("*", "MultiMeshInstance3D", true, false):
		if str(g.get_parent().get_meta("n", "")) != "barrier": continue
		for i in g.multimesh.instance_count:
			var t: Transform3D = g.multimesh.get_instance_transform(i); var w: Vector3 = g.global_transform * t.origin; var p := Vector2(w.x, w.z)
			if t.basis.get_scale().x > .01 and _in_arena(p): left.append([p, g.multimesh, i, t, -1])
	var drop := func(e: Array): _hidden.append([e[1], e[2], e[3]]); e[1].set_instance_transform(e[2], Transform3D(Basis.from_scale(Vector3.ONE * .001), e[3].origin)); e[4] = -2; _nofence.append(e[0])
	_nofence = []
	for e in left: for o in course.things: if o.k in ["water", "mud"] and o.p.distance_to(e[0]) < 7.0: drop.call(e); break
	for e in left:
		if e[4] != -1: continue
		var run := [e]; e[4] = 1; var k := 0
		while k < run.size():
			for o in left: if o[4] == -1 and o[0].distance_to(run[k][0]) < 3.4: o[4] = 1; run.append(o)
			k += 1
		if run.size() < 5: for o in run: drop.call(o)
var _nofence := []
func _in_arena(p: Vector2) -> bool: return ((p - Layout.FAIR) / (Layout.TRACK_R - Vector2(2, 2))).length() < 1.0
func _on_way(p: Vector2, r: float) -> bool:
	if not _far.is_empty():
		var c := Vector2i(p - rect.position); return c.x >= 0 and c.y >= 0 and c.x < int(rect.size.x) and c.y < int(rect.size.y) and _far[c.y * int(rect.size.x) + c.x] < r
	for q in course.pts: if q.distance_squared_to(p) < r * r: return true
	return false
# --- большая скачка: дорога через всю долину ---
func _open_valley() -> void:
	var w := int(rect.size.x); _far.resize(w * int(rect.size.y)); _far.fill(99.0)
	for q in course.pts:
		var c := Vector2i(q - rect.position)
		for y in range(maxi(0, c.y - 7), mini(int(rect.size.y), c.y + 8)):
			for x in range(maxi(0, c.x - 7), mini(w, c.x + 8)): _far[y * w + x] = minf(_far[y * w + x], q.distance_to(rect.position + Vector2(x + .5, y + .5)))
	for s in course.pts.size():
		var r := [0.0, 0.0]
		for d in 2:
			while r[d] < 3.0 and not Obstacles.blocked(course.at(s, (r[d] + .5) * (d * 2 - 1)), .75): r[d] += .5
		wide.append(r)
	for a in main.world.fauna.all: # коровы и куры смотрят с обочины
		if a.k == "fly" or not _on_way(a.p, HALF + 1.6): continue
		for k in 24:
			var q: Vector2 = a.p + Vector2(cos(k * .8), sin(k * .8)) * (2.0 + k * .4)
			if not _on_way(q, HALF + 1.8) and not Obstacles.blocked(q, .8): a.p = q; a.to = q; a.wait = 200.0; main.world.fauna._place(a); break
	for n in main.npcs.values(): if _on_way(n.pos2(), HALF + .8): n.visible = false; n.process_mode = PROCESS_MODE_DISABLED; _away.append(n)
	for l in [main.wild, main.market]: # чужие лошади уступают дорогу
		for a in l: if a.visible: a.visible = false; a.process_mode = PROCESS_MODE_DISABLED; _away.append(a)
	_sun0 = minf(Game.sun, .5); _spot = 0; main.world.set_sun(_sun0)
	# флажки вдоль дороги и соседи, которые вышли поболеть
	var s := 214
	while s < course.length - 200:
		for d in [-1.0, 1.0]:
			for off_r in [HALF + 1.0, HALF + 1.8, HALF + .4]:
				var p := course.at(s, d * off_r)
				if Obstacles.blocked(p, .5) or _on_way(p, HALF + .1) or absf(main.world.height(p.x, p.y) - main.world.height(course.pts[s].x, course.pts[s].y)) > .9: continue
				things.append({"node": _pennant(p, s / 14 % 3), "k": "sign", "s": float(s)}); break
		s += 14
	for q in [[238, 1], [262, -1], [290, 1], [392, 1], [522, -1], [536, 1], [548, -1], [594, 1], [612, -1], [936, -1], [1004, 1]]: _fans(q[0], q[1])
func _fans(s: int, side: int) -> void: # соседи вышли к дороге поболеть
	for k in [0, 3, -3, 6, -6, 9, -9, 12]:
		for d in [side, -side]:
			for l in [HALF + 1.6, HALF + 2.6, HALF + 3.8]:
				var t := course.tan_at(s + k); var p := course.at(s + k, d * l); var free := not _on_way(p, HALF + 1.0)
				for j in [-2.0, -1.0, 0.0, 1.0, 2.0]: if Obstacles.blocked(p + t * j, .4) or absf(main.world.height((p + t * j).x, (p + t * j).y) - main.world.height(p.x, p.y)) > .25: free = false
				if not free: continue
				var n := Env.make("crowd_a" if s % 4 == 0 else "crowd_b"); add_child(n); n.position = _v(p); var f := course.at(s + k) - p; n.rotation.y = atan2(f.x, f.y); things.append({"node": n, "k": "sign", "s": float(s + k), "fans": true}); return
func _wild_run(dt: float, me: Dictionary) -> void: # на диком лугу табун пристраивается рядом и провожает до леса
	if herd.is_empty() and me.prog > 706 and me.prog < 760:
		for k in 5:
			var d := Game.make_horse("", ["black", "palomino", "blue", "bay", "white"][k], 0, {"hair": ["2a262b", "efe0bf", "2a262b", "3a2620", "efe0bf"][k], "sock_amount": .2 * (k % 3)}); var a := HorseActor.new(); add_child(a)
			var l: float = [6.6, -6.8, 8.6, -9.0, 7.4][k]; 
			if k < main.wild.size(): d = main.wild[k].data.duplicate(true)
			a.setup(main, d, course.at(744 + k * 3, l)); a.mode = "race"; var t := course.tan_at(744); a.yaw = atan2(t.x, t.y); a.place(a.pos2()); herd.append({"a": a, "s": 744.0 + k * 3, "l": l, "off": [2.5, 1.0, -1.5, -4.0, 5.0][k], "go": false})
	for h in herd:
		if not is_instance_valid(h.a): continue
		var a: HorseActor = h.a; var p := a.pos2(); h.s = course.near(p, h.s); var gap: float = me.prog + h.off - h.s
		if gap > -10: h.go = true
		if h.s < 800: a.steer((course.at(h.s + 5, h.l) - p).normalized(), clampf(maxf(main.player.horse.speed, 4.5) + gap * .6, 3.0, 14.0) if h.go else 0.0, dt, 1.7)
		else: a.steer((course.tan_at(800) + course.at(800, h.l) - course.at(800)).normalized() , 9.0, dt); if p.distance_to(me.actor.pos2()) > 34: a.queue_free()
		if is_instance_valid(a): a.gait(dt)
func _pennant(p: Vector2, k: int) -> Node3D: # шест с флажком
	var n := Node3D.new(); add_child(n); n.position = _v(p); var c := CylinderMesh.new(); c.top_radius = .035; c.bottom_radius = .05; c.height = 1.9; c.radial_segments = 6
	var a := MeshInstance3D.new(); a.mesh = c; a.position.y = .95; a.material_override = _flat("e9d3a6"); n.add_child(a)
	var pr := PrismMesh.new(); pr.size = Vector3(.55, .8, .03); var b := MeshInstance3D.new(); b.mesh = pr; b.rotation.z = -PI / 2; b.position = Vector3(.42, 1.6, 0); b.material_override = _flat(["c8473a", "e8b045", "5f86a8"][k]); n.add_child(b); n.rotation.y = .2 * sin(p.x); return n
var _mats := {}
func _flat(c: String) -> Material:
	if not _mats.has(c): var m := StandardMaterial3D.new(); m.albedo_color = Color(c); m.roughness = 1.0; m.emission_enabled = true; m.emission = Color(c); m.emission_energy_multiplier = .42; _mats[c] = m
	return _mats[c]
func _brush(r: int, c: Color) -> Image:
	var i := Image.create(r * 2 + 1, r * 2 + 1, false, Image.FORMAT_RGBA8)
	for y in r * 2 + 1:
		for x in r * 2 + 1: i.set_pixel(x, y, Color(c.r, c.g, c.b, smoothstep(r, r - 3.0, Vector2(x - r, y - r).length())))
	return i
func _stamp(img: Image, b: Image, p: Vector2) -> void:
	var c := Vector2i((p - rect.position) * 4.0); img.blend_rect(b, Rect2i(Vector2i.ZERO, b.get_size()), c - b.get_size() / 2)
func _thing(o: Dictionary) -> void:
	if o.has("src"): # второй проход мимо того же препятствия
		for q in things: if q.get("p") == o.p: things.append({"node": q.node, "k": o.k, "s": o.s, "lane": o.lane, "p": o.p, "t": o.t, "got": false, "again": true}); return
	var n := Node3D.new(); add_child(n); n.position = _v(o.p); n.rotation.y = atan2(o.t.x, o.t.y); var r := {"node": n, "k": o.k, "s": o.s, "lane": o.lane, "p": o.p, "t": o.t, "got": false}; things.append(r)
	match o.k:
		"hurdle": n.add_child(Env.make("hurdle"))
		"log": # три бревна поперёк дорожки
			for j in 3: var l := Env.make("log"); n.add_child(l); l.position = Vector3((j - 1) * 2.75, -.05, [.1, -.12, .08][j]); l.scale = Vector3(1.32, 1.0, 1.0); l.rotation.y = [.05, -.04, .06][j]
		"bale":
			for j in 2: var l := Env.make("hay_round"); n.add_child(l); l.position = Vector3((j - .5) * 1.9, 0, 0); l.rotation.y = [.3, 1.9][j]
			var l2 := Env.make("hay_bale"); n.add_child(l2); l2.position = Vector3(0, 0, -1.15); l2.rotation.y = .4; l2.scale = Vector3.ONE * .8
		"carrot": var l: Node3D = Treat.make("tr_carrot"); n.add_child(l); l.scale = Vector3.ONE * 5.0; l.position.y = .95; l.rotation.z = .55
		"water":
			var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in 28:
				for v in [[0.0, 0.0], [TAU * i / 28, 1.0], [TAU * (i + 1) / 28, 1.0]]:
					var w: float = 1.0 + .07 * sin(v[0] * 3.0 + 1.0) + .05 * sin(v[0] * 5.0); var q: Vector2 = Vector2(cos(v[0]) * 4.7, sin(v[0]) * 1.85) * v[1] * w
					st.set_normal(Vector3.UP); st.set_uv(Vector2(v[0] * 3.0, v[1])); st.set_uv2(Vector2(3, 0)); st.add_vertex(Vector3(q.x, 0, q.y))
			var mi := MeshInstance3D.new(); mi.mesh = st.commit(); var m: ShaderMaterial = main.world.water_mats[1].duplicate(); m.set_shader_parameter("puddle", 7.0); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(mi); mi.position.y = .05
func _arrows() -> void: # меловые стрелки бегут впереди и показывают, куда дальше
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[-1.0, -.6], [0.0, .5], [0.0, 1.05], [-1.0, -.6], [0.0, 1.05], [-1.0, -.05], [1.0, -.6], [0.0, 1.05], [0.0, .5], [1.0, -.6], [1.0, -.05], [0.0, 1.05]]: st.set_normal(Vector3.UP); st.add_vertex(Vector3(q[0], 0, q[1]))
	var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.albedo_color = Color(1, .97, .84, .92); mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.cull_mode = BaseMaterial3D.CULL_DISABLED; mat.vertex_color_use_as_albedo = true
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = st.commit(); mm.instance_count = 9
	arrows = MultiMeshInstance3D.new(); arrows.multimesh = mm; arrows.material_override = mat; arrows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; arrows.custom_aabb = AABB(Vector3(rect.position.x, -6, rect.position.y), Vector3(rect.size.x, 20, rect.size.y)); add_child(arrows)
func _guide() -> void:
	var me: float = riders[0].prog; var first := ceilf((me + 3.5) / 5.0) * 5.0
	for i in 9:
		var s := first + i * 5.0; var t := course.tan_at(minf(s, course.length)); var p := course.at(minf(s, course.length)); var a := smoothstep(3.0, 7.0, s - me) * (1.0 - smoothstep(26.0, 46.0, s - me))
		if s > course.length - 2: a = 0.0
		for o in things: if o.k in ["log", "hurdle", "water", "sign"] and absf(o.s - s) < 2.2 and o.k != "sign": a = 0.0
		arrows.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, atan2(t.x, t.y)), _v(p, .06))); arrows.multimesh.set_instance_color(i, Color(1, 1, 1, a))
func start(i: int, practice := false) -> void:
	cup = i; train = practice; var c: Dictionary = Game.CUPS[i]
	course = Course.get_course(i); on = true; locked = true; clock = 0; finished = []; riders = []; combo = 0; tired = 0; sprint = false; winded = false; puffs = 0; _lost = 0
	main.npcs.maya.visible = false # сама скачет
	_dress(); var t0 := course.tan_at(2); var yaw0 := atan2(t0.x, t0.y)
	var me: HorseActor = main.player.horse
	me.mode = "race"; me.speed = 0; me.yaw = yaw0; me.place(course.at(1.5, 3.0))
	main.player.energy = 1.0
	riders.append({"actor": me, "prog": 1.5, "lane": 3.0, "name": Game.s.me.name, "done": 0.0, "me": true, "pace": 0.0})
	var ease := 1.0 - .018 * mini(9, int(Game.s.flags.get("lost_" + c.id, 0))) # после неудач соперники чуть мягче, вслух не говорим
	var foes := [["Майя", "white", "maya", 1.0], ["Савва", "chestnut", "arkhip", .965], ["Лена", "grey", "vera", .87]]
	for k in 3:
		var hd: Dictionary = Game.make_horse(foes[k][0], foes[k][1], 60, {"hair": ["efe0bf", "b2602c", "c9cdd6"][k], "saddle": "4e3024", "blanket": ["8d7bb0", "567a45", "3f6c94"][k], "shoes": true, "bridle": ["simple", "field", "dress"][k], "bridle_color": ["4e3024", "7a4526", "3f5578"][k]})
		var h := HorseActor.new(); add_child(h); h.setup(main, hd, course.at(1.5, 1.0 - k * 2.0)); h.mode = "race"; h.yaw = yaw0; h.place(h.pos2())
		var r: Node3D
		if k == 0: r = load("res://art/models/maya.glb").instantiate(); Look.dress(r); Look.shade(r.find_children("*", "Skeleton3D", true, false)[0])
		else: r = Hero.build([{}, {"sex": "boy", "skin": 2, "hair": "curly_b", "hair_color": 1, "body": "plaid", "hat": "hat_cowboy"}, {"sex": "girl", "skin": 0, "hair": "bun", "hair_color": 4, "freckles": true, "body": "rider", "hat": "hat_helmet"}][k])
		h.saddle_point.add_child(r); var rs: Skeleton3D = r.find_children("*", "Skeleton3D", true, false)[0]; Look.anim(r).mixer_applied.connect(func(): Touch.spread(rs, h))
		if k > 0:
			for mm in Look.mats(r, "Plaid") + Look.mats(r, "Coat_"): mm.set_shader_parameter("albedo", Color(["567a45", "3f6c94"][k - 1]))
		riders.append({"actor": h, "rider": Look.anim(r), "prog": 1.5, "lane": 1.0 - k * 2.0, "home": 1.0 - k * 2.0, "name": foes[k][0], "done": 0.0, "me": false, "pace": float(c.pace) * ease * foes[k][3], "wob": randf() * 9, "k": k})
	if i == 3 and not practice: main.saga.cheer(true)
	Sound.music("mus_race", 1.0)
	await get_tree().create_timer(.6).timeout
	for n in 3:
		main.ui.race({"count": 3 - n}); Sound.play("ui_tap"); await get_tree().create_timer(.8).timeout
	main.ui.race({"count": 0}); Sound.play("race_bell"); locked = false
	await get_tree().create_timer(1.2).timeout
	if on: main.ui.race({"note": "Тренировка" if train else ["Бег тратит силы", "Береги силы к финишу", "Обходи грязь", "Путь неблизкий!"][cup]})
func jumped() -> void:
	if not on: return
	# чистый прыжок у самого препятствия возвращает силы
	for h in things:
		if h.k not in ["hurdle", "log", "water"] or h.got: continue
		var d: float = h.s - float(riders[0].prog)
		if d < 5.4 and d > .4:
			h.got = true; main.player.energy = minf(1, main.player.energy + .16); combo += 1
			main.ui.race({"note": ["Чисто!", "Отлично!", "Красиво!"].pick_random()}); return
func place_of(r) -> int:
	var n := 1
	for o in riders:
		if o != r and (o.done > 0 and (r.done == 0 or o.done < r.done) or (o.done == 0 and r.done == 0 and o.prog > r.prog)): n += 1
	return n
func _process(dt: float) -> void:
	if not on or main.paused: return
	if not locked: clock += dt
	for r in riders:
		var a: HorseActor = r.actor; var p := a.pos2()
		var before: float = r.prog; var s := course.near(p, before)
		if off(p, s) < 8.0: r.prog = s
		for h in things: # задетое препятствие сбивает ход, вода и грязь брызгают
			if h.k in ["hurdle", "log"] and before < h.s and r.prog >= h.s and off(p, h.s) < HALF + 1.0 and a.air < .35:
				var soft: bool = r.me and Game.has_talent(a.data, "jump"); a.speed *= .75 if soft else .35
				if r.me: Sound.play("land_thump"); main.ui.race({"note": "Задели, но удержались" if soft else "Ой, задели"}); create_tween().tween_property(h.node, "rotation:x", .0, .5).from(.35)
			if h.k == "carrot" and r.me and not h.got and p.distance_to(h.p) < 1.7:
				h.got = true; main.player.energy = minf(1, main.player.energy + .3); tired = 0; Sound.play("eat_carrot_1"); main.ui.race({"note": "Морковка!"})
				var t := create_tween(); t.tween_property(h.node, "scale", Vector3.ONE * .01, .2); t.tween_callback(h.node.hide)
		var wet := _wet(p) if a.air < .3 else ""
		if wet != "" and a.speed > 2.5 and clock > float(r.get("spl", 0)):
			r.spl = clock + .16; main._burst(a.position + Vector3(0, .15, 0), 7, Color(.72, .86, .9, .8) if wet == "water" else Color(.30, .18, .10, .85), .22, 2.6, .5, main.shape_tex("dot"), -7)
			if r.me and clock > float(r.get("sps", 0)): r.sps = clock + .5; Game.soil(a.data, .07 if wet == "mud" else .01); Sound.play("splash", -5 if wet == "water" else -12)
		if r.prog >= course.length - 1.5 and r.done == 0.0:
			r.done = clock; finished.append(r)
			if r.me: _finish(); return
		if r.me: continue
		if locked: a.steer(Vector2.ZERO, 0, dt); a.gait(dt)
		else: _rival(r, a, p, wet, dt)
		var rc: String = {"walk": "ride_walk", "trot": "ride_trot", "gallop": "ride_gallop"}.get(a._clip, "ride_idle")
		if r.rider.current_animation != rc: r.rider.play(rc, .2)
		r.rider.speed_scale = a.ap.speed_scale
	for h in things: if h.k == "carrot": h.node.rotation.y += dt * 1.6
	if not locked: _apart(dt)
	_guide(); var me = riders[0]
	if course.wild and not locked: _valley(dt, me)
	if not locked: # сбились с пути: подсказать, а если совсем далеко, вернуть на трассу
		_lost = _lost + dt if off(me.actor.pos2(), me.prog) > HALF + 2.5 else 0.0
		if _lost > 1.2 and fmod(_lost, 3.0) < dt * 1.01 + .0 or (_lost > 1.2 and _lost - dt <= 1.2): main.ui.race({"note": "Ой, стрелки там"})
		if _lost > 7.0: _lost = 0; me.actor.place(course.at(me.prog)); me.actor.speed = 0; var t := course.tan_at(me.prog); me.actor.yaw = atan2(t.x, t.y)
	main.ui.race({"place": place_of(me), "of": riders.size(), "left": maxf(0, course.length - 1.5 - me.prog), "tired": tired > 0, "energy": main.player.energy, "time": clock, "progress": clampf(me.prog / course.length, 0, 1), "all": riders.map(func(x): return clampf(x.prog / course.length, 0, 1))})
func _apart(dt: float) -> void: # лошади не проходят друг сквозь друга: соперник мягко принимает в сторону
	for i in range(1, riders.size()):
		var a: HorseActor = riders[i].actor; var p := a.pos2(); var mv := Vector2.ZERO
		for j in riders.size():
			if j == i: continue
			var v: Vector2 = p - riders[j].actor.pos2(); var fw := course.tan_at(riders[i].prog); var sd := Vector2(-fw.y, fw.x); var ds := absf(v.dot(fw)); var dl := v.dot(sd)
			if ds < 2.5 and absf(dl) < 1.05: mv += sd * (signf(dl) if absf(dl) > .03 else (1.0 if i > j else -1.0)) * (1.05 - absf(dl)) * (1.0 - ds / 2.9)
		if mv != Vector2.ZERO: a.place(Obstacles.sweep(p, p + mv.limit_length(1.0) * minf(1.0, dt * 6.0), .62, a.air > .45))
func _rival(r: Dictionary, a: HorseActor, p: Vector2, wet: String, dt: float) -> void:
	var s: float = r.prog; var want: float = r.home + sin(clock * .5 + r.wob) * .6
	var near_d := 99.0
	for h in things:
		var d: float = h.s - s
		if h.k in ["bale", "mud"] and d > -2.6 and d < 17.0 and d < near_d and not (h.k == "mud" and r.k == 2): # Лена скачет прямо по лужам
			near_d = d; r.side = -signf(h.lane)
			if (want - h.lane) * -signf(h.lane) < 3.0: want = h.lane - signf(h.lane) * (3.2 + r.k * .55)
		if h.k in ["hurdle", "log"] or (h.k == "water" and r.k != 2):
			if d > 0 and d < 3.0 and a.air <= 0: a.jump()
	for o in riders:
		if o == r or near_d < 17: continue # у препятствия важнее объехать его
		var ds: float = o.prog - s; var dl: float = r.lane - float(o.get("lane", 0.0)); if ds > -1.2 and ds < 3.0 and absf(dl) < 1.4: want = r.lane + (signf(dl) if absf(dl) > .02 else (1.0 if r.wob > o.get("wob", 0.0) else -1.0)) * 1.4 * (1.0 - absf(ds) / 3.4)
	var lo := -3.0; var hi := 3.0
	if not wide.is_empty():
		for d in [0, 3, 6]: var w: Array = wide[clampi(int(s) + d, 0, wide.size() - 1)]; lo = maxf(lo, -w[0]); hi = minf(hi, w[1])
	r.lane = move_toward(r.lane, clampf(want, lo, hi), dt * 3.6)
	var tgt := course.at(minf(s + 4.5, course.length + 3), r.lane)
	if not r.has("mk") or clock - r.mk[0] > .9: # скорость у упёршейся лошади обманчива, поэтому меряем путь
		r.jam = 1.0 if r.has("mk") and s - r.mk[1] < 1.1 and clock > 2.5 and r.done == 0 and clock > float(r.get("back", 0)) + .6 else 0.0; r.mk = [clock, s]
	if r.jam > .7: # упёрлась: шаг назад и к другой стороне, а если не вышло, просто обойти
		r.jam = 0.0; r.back = clock + .8; r.side = -float(r.get("side", 1.0)); r.tries = int(r.get("tries", 0)) + 1 if absf(float(r.get("at", -99)) - s) < 9 else 1; r.at = s
		if r.tries > 2: r.back = 0.0; r.tries = 0; a.place(course.at(s + 3.5, clampf(0, lo, hi))); r.prog = s + 3.5; s = r.prog
	if clock < float(r.get("back", 0)): tgt = course.at(maxf(0, s - 2.5), float(r.get("side", 1.0)) * 2.6)
	if s > course.length - 6: tgt = p + course.tan_at(course.length - 1) * 5.0
	var gap: float = s - riders[0].prog
	var burst := 1.0 + .13 * smoothstep(.55, .8, sin(clock * .62 + r.wob)) - .05 # тоже берегут силы и делают рывки
	if course.length - s < 70: burst = 1.07
	var pace: float = r.pace * clampf(1.0 - gap * .002, .95, 1.03) * burst * {"": 1.0, "mud": .62, "water": .6}[wet]
	if off(p, s) > HALF + 1.2: pace *= .75
	for o in riders: # впереди кто-то совсем рядом: придержать, а не скакать насквозь
		if o == r: continue
		var v: Vector2 = o.actor.pos2() - p; var fw := course.tan_at(s); var ah := v.dot(fw)
		if ah > .2 and ah < 3.6 and absf(v.dot(Vector2(-fw.y, fw.x))) < 1.05: pace = minf(pace, maxf(2.0, o.actor.speed * (.90 if ah < 2.8 else 1.0)))
	if r.done > 0: pace = maxf(0, 5.0 - (clock - r.done) * 2.2)
	a.steer((tgt - p).normalized(), pace, dt, 1.7); a.gait(dt)
	if a.speed < .15: a.clip("idle")
func _valley(dt: float, me: Dictionary) -> void:
	if _spot < course.spots.size() and me.prog >= course.spots[_spot][0]: main.ui.race({"note": course.spots[_spot][1]}); _spot += 1
	_wild_run(dt, me)
	for h in things:
		if h.get("fans", false) and me.prog > h.s - 8: h.fans = false; Sound.play("crowd_cheer_soft", -7)
	main.world.set_sun(lerpf(_sun0, .79, smoothstep(.1, 1.0, me.prog / course.length))) # за скачку солнце доходит до заката
func _finish() -> void:
	var c: Dictionary = Game.CUPS[cup].duplicate(); var pl := place_of(riders[0]); locked = true
	var again: bool = int(Game.s.cups.get(c.id, 0)) > 0; c.train = train; c.puffs = puffs # кубок уже дома: бежим ради удовольствия и приза поменьше
	Sound.play("crowd_cheer_soft"); if pl == 1: Sound.play("quest_done")
	var xp: int = ([30, 24, 20, 16] if again else [70, 50, 40, 30])[pl - 1]; c.gain = 0
	if train: var n := int(Game.s.flags.get("trained", 0)); Game.s.flags["trained"] = n + 1; xp = 18 if n < 3 else 6 # лошадь учится, но больше трёх кругов в день ей уже скучно
	else:
		if int(Game.s.fair.day) == int(Game.s.day) and int(Game.s.fair.wait) == Game.FAIR_GAP and pl > 1: xp = 14 # повтор в тот же день
		c.gain = Game.fair_pay(cup, pl); Game.earn(c.gain)
	Game.add_xp(int(main.player.horse.data.id), xp); Game.add_trust(int(main.player.horse.data.id), 6)
	Game.soil(main.player.horse.data if main.player.horse else main.active().data, .08); Game.set_flag("raced"); Game.deed(.12 if train else .25)
	if pl == 1:
		var won := 0
		for k in Game.s.cups: won += int(Game.s.cups[k])
		Game.s.flags["n_wins"] = int(Game.s.flags.get("n_wins", won)) + 1
	if course.wild: Game.s.sun = maxf(float(Game.s.sun), .78); Game.sun_goal = Game.s.sun; Game.sun = Game.s.sun
	if train: pass
	elif pl == 1: Game.s.cups[c.id] = 1
	else: Game.s.flags["lost_" + c.id] = int(Game.s.flags.get("lost_" + c.id, 0)) + 1
	main.confetti(main.player.wpos())
	await get_tree().create_timer(1.6).timeout
	await main.ui.race_result(pl, c, clock)
	stop(); main.story.after_race(cup, pl, train)
func stop() -> void:
	on = false; locked = false; main.npcs.maya.visible = true
	for r in riders:
		if not r.me: r.actor.queue_free()
	riders = []; _undress(); main.saga.cheer(false); tired = 0
	if main.player.horse: main.player.horse.mode = "ridden"; main.player.horse.yaw = 0; main.player.horse.place(Layout.FAIR + Vector2(0, Layout.TRACK_R.y + 9))
	main.ui.race({}); Sound.now = ""; main.update_music()
