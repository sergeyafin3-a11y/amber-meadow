class_name World extends Node3D
# Мир: рельеф, вода, небо, свет дня, расстановка, постройки. Карта рисуется заранее: scripts/world/bake_world.py -> art/tex/world, data/world.json
const T := "res://art/tex/world/"
const OX := -440.0
const OZ := -240.0
const WX := 680
const WZ := 440
var main
var data: Dictionary
var hs: PackedFloat32Array   # высоты по узлам 1 м
var kinds: PackedByteArray   # 0 трава, 1 дорога, 2 вода
var sun := DirectionalLight3D.new()
var env := Environment.new()
var turf := WorldTurf.new()
var scatter := WorldScatter.new()
var quality := 1.0            # густота травы 0.3-1, для меню настроек
var fauna := WorldFauna.new()
var batch: WorldBatch
var actors: WorldActors
var sky: MeshInstance3D
var ink: MeshInstance3D
var paper: CanvasLayer
var ground_mat: ShaderMaterial
var water_mats: Array[ShaderMaterial] = []
var htex: ImageTexture
var lamps := []              # {light, node}
var apple := []              # [точка, узел]
var built := {}              # id -> узел
var before := {}             # id -> узел «как было»
var river := PackedVector2Array()
var night := 0.0
var sun_t := 0.0
var motes: CPUParticles3D
func tx(n: String) -> Texture2D: return load(T + n + ".png")
func common(m: ShaderMaterial) -> void: # общие текстуры карты
	m.set_shader_parameter("brush_tex", load("res://art/tex/brush.png")); m.set_shader_parameter("height_tex", htex); m.set_shader_parameter("color_tex", tx("ground_color")); m.set_shader_parameter("ctl_tex", tx("ground_ctl"))
	for p in [["stroke_tex", "strokes"], ["straw_tex", "straw"], ["veg_tex", "ground_veg"]]: m.set_shader_parameter(p[0], tx(p[1]))
func setup(m) -> void:
	main = m; var t0 := Time.get_ticks_msec()
	data = load("res://data/world.json").data
	var im: Image = load(T + "height.png"); hs = im.get_data().to_float32_array(); Obstacles.land = self
	var hf := Image.create_from_data(WX + 1, WZ + 1, false, Image.FORMAT_RF, im.get_data()); hf.convert(Image.FORMAT_RH); htex = ImageTexture.create_from_image(hf)
	var ki: Image = load(T + "kind.png"); ki.convert(Image.FORMAT_L8); kinds = ki.get_data()
	for p in data.river: river.append(Vector2(p[0], p[1]))
	_ground(); _water(); _sky()
	for o in data.obs:
		match int(o[0]):
			0: Obstacles.add_circle(Vector2(o[1], o[2]), o[3], bool(o[4]), o[5])
			1: Obstacles.add_rect(Vector2(o[1], o[2]), Vector2(o[3], o[4]), o[5], bool(o[6]), o[7])
			2: Obstacles.add_segment(Vector2(o[1], o[2]), Vector2(o[3], o[4]), o[5], bool(o[6]), o[7])
	for a in data.props.get("sunflower_3", []): Obstacles.add_soft(Vector2(a[0], a[1]), -.08)
	var small := {} # камешки и низкие кустики лошадь перешагивает
	for k in [["rock_c", 9.0], ["rock_a", .9], ["rock_b", .66], ["bush", 1.02], ["bush_flowers", 1.0]]:
		for p in data.props.get(k[0], []): if float(p[3]) < k[1]: small[Vector2i(roundi(p[0] * 4), roundi(p[1] * 4))] = 1
	for o in Obstacles.items: if o.t == 0 and o.tag == "" and o.r < .8 and small.has(Vector2i(roundi(o.p.x * 4), roundi(o.p.y * 4))): o.tag = "small"
	Obstacles.enable("race_in", false); Obstacles.enable("race_gate", false) # включает гонка
	var t1 := Time.get_ticks_msec()
	add_child(scatter); scatter.build(self, data.props)
	add_child(turf); turf.setup(self, data.veg, common)
	_apples(); _yards()
	for p in data.lamps: _lamp(self, Vector2(p[0], p[1]))
	add_child(fauna); fauna.setup(self)
	_post(); set_sun(0)
	print("## мир построен за ", Time.get_ticks_msec() - t0, " мс, из них земля ", t1 - t0)
# ---------- земля ----------
func ground(x: float, z: float) -> float: # рельеф без моста
	var fx := clampf(x - OX, 0, WX - .001); var fz := clampf(z - OZ, 0, WZ - .001)
	var i := int(fx); var j := int(fz); fx -= i; fz -= j; var k := j * (WX + 1) + i
	return lerpf(lerpf(hs[k], hs[k + 1], fx), lerpf(hs[k + WX + 1], hs[k + WX + 2], fx), fz)
func _bridge(x: float, z: float) -> float: # середина моста под точкой, по Z; INF, если моста нет
	for b in [Layout.BRIDGE, Layout.BRIDGE2]:
		if absf(x - b.x) < 2.35 and absf(z - b.y) < 8.3: return b.y
	return INF
func on_bridge(x: float, z: float) -> bool: return _bridge(x, z) < INF
func on_pier(x: float, z: float) -> bool: return absf(x - Layout.PIER.x) < 1.35 and z > Layout.PIER.y - .4 and z < Layout.PIER.y + 11.0
func height(x: float, z: float) -> float:
	var g := ground(x, z)
	var bz := _bridge(x, z)
	if bz < INF: var d := (z - bz) / 8.0; return maxf(g, .545 - .45 * d * d)
	if on_pier(x, z): return maxf(g, .34)
	return g
func kind(x: float, z: float) -> String:
	if on_bridge(x, z) or on_pier(x, z): return "wood"
	var i := int(x - OX); var j := int(z - OZ)
	if i < 0 or j < 0 or i >= WX or j >= WZ: return "grass"
	return ["grass", "road", "water"][kinds[j * WX + i]]
func near_river(p: Vector2) -> float:
	var best := 60.0
	for i in river.size(): best = minf(best, river[i].distance_to(p))
	if p.x < -200: best = minf(best, 6 + maxf(0, ((p - Layout.LAKE) / Layout.LAKE_R).length() - 1) * 30)
	return clampf(1.0 - best / 26.0, 0, 1)
func _grid(size: float, step: float) -> ArrayMesh: # квадрат с юбкой по краю (COLOR.r = 1 опускается)
	var n := int(size / step); var v := PackedVector3Array(); var c := PackedColorArray(); var ix := PackedInt32Array(); var w := n + 3
	for j in w:
		for i in w:
			var e := i == 0 or j == 0 or i == w - 1 or j == w - 1
			v.append(Vector3(clampi(i - 1, 0, n) * step - size / 2, 0, clampi(j - 1, 0, n) * step - size / 2)); c.append(Color(1, 0, 0) if e else Color(0, 0, 0))
	for j in w - 1:
		for i in w - 1: var a := j * w + i; ix.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_COLOR] = c; ar[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); return m
func _ground() -> void:
	ground_mat = ShaderMaterial.new(); ground_mat.shader = load("res://shaders/terrain.gdshader"); common(ground_mat)
	var fine := _grid(20, 1); var mid := _grid(20, 2.5); var far := _grid(20, 5)
	for j in WZ / 20:
		for i in WX / 20:
			var c := Vector2(OX + i * 20 + 10, OZ + j * 20 + 10); var lo := 99.0; var hi := -99.0
			for b in range(0, 21, 2):
				for a in range(0, 21, 2): var h := hs[(j * 20 + b) * (WX + 1) + i * 20 + a]; lo = minf(lo, h); hi = maxf(hi, h)
			var inn := (absf(c.x) < 170 and c.y > -150 and c.y < 130) or (c.x < -150 and c.x > -400 and c.y > -100 and c.y < 125)
			for l in ([[fine, 0, 55], [mid, 55, 140], [far, 140, 0]] if inn else [[mid, 0, 140], [far, 140, 0]]):
				var mi := MeshInstance3D.new(); mi.mesh = l[0]; mi.material_override = ground_mat; mi.position = Vector3(c.x, 0, c.y); mi.custom_aabb = AABB(Vector3(-10, lo - 1.5, -10), Vector3(20, hi - lo + 3, 20))
				mi.visibility_range_begin = l[1]; mi.visibility_range_end = l[2]; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if hi - lo > 7 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
func _water() -> void:
	for k in 2:
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/water.gdshader"); common(m); m.set_shader_parameter("cloud_shadow", .5); m.set_shader_parameter("flow", .7 if k == 0 else .06); water_mats.append(m)
	var w := 5.6; var run := 0.0
	for s in range(0, river.size() - 1, 10):
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(s, mini(s + 10, river.size() - 1)):
			var a := river[i]; var b := river[i + 1]; var na := (river[mini(i + 1, river.size() - 1)] - river[maxi(i - 1, 0)]).normalized().orthogonal(); var nb := (river[mini(i + 2, river.size() - 1)] - a).normalized().orthogonal(); var l := a.distance_to(b)
			for q in [[a, na, -1, run], [b, nb, -1, run + l], [b, nb, 1, run + l], [a, na, -1, run], [b, nb, 1, run + l], [a, na, 1, run]]:
				var p: Vector2 = q[0] + q[1] * q[2] * w; st.set_normal(Vector3.UP); st.set_uv(Vector2(q[3], q[2])); st.set_uv2(Vector2(w - .55, 0)); st.add_vertex(Vector3(p.x, -.55, p.y))
			run += l
		var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = water_mats[0]; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var pc := Vector2(data.pond[0], data.pond[1])
	for i in 40:
		for v in [[0.0, 0.0], [TAU * i / 40, 1.0], [TAU * (i + 1) / 40, 1.0]]:
			st.set_normal(Vector3.UP); var q: Vector2 = Vector2(cos(v[0]) * data.pond[2], sin(v[0])) * 7.2 * v[1]; st.set_uv(Vector2(v[0] * 7.0 if v[1] > 0 else TAU * (i + .5) / 40 * 7.0, v[1])); st.set_uv2(Vector2(6.6, 0)); st.add_vertex(Vector3(pc.x + q.x, -.5, pc.y + q.y))
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = water_mats[1]; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	var lk := SurfaceTool.new(); lk.begin(Mesh.PRIMITIVE_TRIANGLES); var sh: Array = data.shore; var c0 := Layout.LAKE # озеро: кольцами, чтобы рябь у берега шла вдоль него
	var acc := 0.0
	for i in sh.size() - 1:
		var a := Vector2(sh[i][0], sh[i][1]); var b := Vector2(sh[i + 1][0], sh[i + 1][1]); var l := a.distance_to(b)
		for v in [[a, 0.0, acc], [b, 0.0, acc + l], [b, .7, acc + l], [a, 0.0, acc], [b, .7, acc + l], [a, .7, acc], [a, .7, acc], [b, .7, acc + l], [b, 1.0, acc + l]]:
			var p: Vector2 = v[0].lerp(c0, v[1]); lk.set_normal(Vector3.UP); lk.set_uv(Vector2(v[2], 1.0 - v[1])); lk.set_uv2(Vector2(27.0, 0)); lk.add_vertex(Vector3(p.x, -.5, p.y))
		acc += l
	var lm := MeshInstance3D.new(); lm.mesh = lk.commit(); lm.material_override = water_mats[1]; lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(lm)
func _sky() -> void:
	sky = MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 390; s.height = 780; s.radial_segments = 32; s.rings = 16; sky.mesh = s; sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; sky.extra_cull_margin = 1000
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/sky.gdshader"); m.set_shader_parameter("clouds_tex", tx("clouds")); m.set_shader_parameter("brush_tex", load("res://art/tex/brush.png")); m.render_priority = -100; sky.material_override = m; add_child(sky)
	env.background_mode = Environment.BG_COLOR; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_energy = 0.0
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 52; sun.shadow_bias = .06; sun.shadow_normal_bias = .7; sun.shadow_blur = 1.4; add_child(sun)
func _post() -> void:
	paper = CanvasLayer.new(); paper.layer = 0; var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/post_paper.gdshader"); m.set_shader_parameter("brush_tex", load("res://art/tex/brush.png")); r.material = m; paper.add_child(r); add_child(paper)
	ink = MeshInstance3D.new(); var q := QuadMesh.new(); ink.mesh = q; ink.custom_aabb = AABB(Vector3(-5000, -5000, -5000), Vector3(10000, 10000, 10000)); ink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var im := ShaderMaterial.new(); im.shader = load("res://shaders/post_ink.gdshader"); im.render_priority = 100; ink.material_override = im; add_child(ink)
func set_post(paper_on: bool, ink_on: bool) -> void: paper.visible = paper_on; ink.material_override.set_shader_parameter("amount", .62 if ink_on else 0.0) # для настроек качества; дымка остаётся
# ---------- мелкие помощники ----------
func item(par: Node, n: String, p: Vector2, yaw := 0.0, s := 1.0, dy := 0.0) -> Node3D:
	if not Env.has(n): return null
	var node := Env.make(n); par.add_child(node); node.position = Vector3(p.x, ground(p.x, p.y) + dy, p.y); node.rotation.y = yaw; node.scale = Vector3.ONE * s; return node
func rail(par: Node, a: Vector2, b: Vector2, n := "fence_rail", tag := "", low := true) -> void: # забор между точками, пролёты по 2 м
	var c := maxi(1, roundi(a.distance_to(b) / 2.0)); var d := (b - a) / c
	for i in c:
		var p := a + d * i; var q := p + d; var nd := item(par, n, (p + q) / 2, -atan2(d.y, d.x))
		if nd: nd.rotation.z = atan2(ground(q.x, q.y) - ground(p.x, p.y), d.length()); nd.scale.x = d.length() / 2
	item(par, "fence_post", b)
	if tag != "": Obstacles.add_segment(a, b, .15, low, tag)
func _lamp(par: Node, p: Vector2) -> void:
	var l := OmniLight3D.new(); l.light_color = Color(1, .66, .30); l.omni_range = 8.5; l.omni_attenuation = .85; l.light_energy = 0; l.visible = false; l.position = Vector3(p.x, ground(p.x, p.y) + 2.5, p.y); var h := _halo(); l.add_child(h); h.position = Vector3(.52, -.63, 0)
	l.distance_fade_enabled = true; l.distance_fade_begin = 45; l.distance_fade_length = 10; par.add_child(l); lamps.append(l)
func _apples() -> void:
	for p in data.apples:
		var q := Vector2(p[0], p[1]); var n := item(self, "apple_tree" if Env.has("apple_tree") else "tree_a", q, q.x * 1.7, 1.0)
		if n: apple.append([q, n])
func shake(p: Vector2) -> void:
	var best = null; var bd := 6.0
	for a in apple:
		if a[0].distance_to(p) < bd: bd = a[0].distance_to(p); best = a[1]
	if best:
		var t := create_tween(); var y: float = best.rotation.y
		t.tween_method(func(v: float): Env.shake(best, v), .16, 0.0, 1.1)
		var u := create_tween()
		for k in 6: u.tween_property(best, "rotation", Vector3(.012 * sin(k * 2.1), y, (.03 if k % 2 == 0 else -.03) * (1.0 - k / 6.5)), .1).set_trans(Tween.TRANS_SINE)
		u.tween_property(best, "rotation", Vector3(0, y, 0), .15)
	main._burst(Vector3(p.x, ground(p.x, p.y) + 3.0, p.y), 14, Color(.62, .66, .28), .16, .8, 1.8, main.shape_tex("dot"), -1.6)
# ---------- постройки ----------
func _node(id: String, src: Dictionary) -> Node3D: var n := Node3D.new(); n.name = id; add_child(n); src[id] = n; return n
func _yards() -> void:
	# загон до ремонта: часть пролётов цела, часть лежит, часть пропала
	var b := _node("fence", before); var P := Layout.PADDOCK; var g := Layout.PADDOCK_GATE; var i := 0
	for s in [[P.position, Vector2(P.end.x, P.position.y)], [Vector2(P.end.x, P.position.y), P.end], [Vector2(P.position.x, P.end.y), P.end], [P.position, g - Vector2(0, 2)], [g + Vector2(0, 2), Vector2(P.position.x, P.end.y)]]:
		var c := roundi(s[0].distance_to(s[1]) / 2.0); var d: Vector2 = (s[1] - s[0]) / c
		for k in c:
			var u := s[0] + d * k as Vector2; i += 1
			match [0, 0, 3, 1, 0, 3, 2, 0, 1, 3, 0, 3][i % 12]:
				0: rail(b, u, u + d, "fence_rail", "pad_old")
				1: item(b, "fence_broken", u + d / 2, -atan2(d.y, d.x))
				2: item(b, "fence_post", u, .3)
				3: if i % 2: item(b, "fence_post", u)
	for k in 3:
		var y := _node("yard_fence_%d" % k, before); item(y, "fence_broken", Story.FENCE_AT[k], [.07, .6, PI / 2][k])
	var b2 := _node("barn2", before)
	for q in [[-3.2, -2.6, "fence_post"], [3.2, -2.6, "fence_post"], [-3.2, 2.6, "fence_post"], [3.2, 2.6, "fence_post"], [-1.0, .4, "plank_pile"], [1.8, 1.4, "crate"], [1.4, -1.6, "stump"]]: item(b2, q[2], Layout.BARN2 + Vector2(q[0], q[1]), q[0])
func set_built(id: String, on: bool) -> void:
	if on == built.has(id): return
	if before.has(id): before[id].visible = not on
	if not on:
		built[id].queue_free(); built.erase(id); fauna.disband(id); Obstacles.enable("b_" + id, false)
		if id == "pond": for m in turf.mats: m.set_shader_parameter("mow", Vector3.ZERO)
		if id == "fence": Obstacles.enable("pad_old", true)
		lamps = lamps.filter(func(l): return is_instance_valid(l) and not l.is_queued_for_deletion()); return
	var n := _node(id, built); var tag := "b_" + id; var fresh := not Obstacles.items.any(func(o): return o.tag == tag); var c := Vector2.ZERO
	Obstacles.enable(tag, true)
	var ot := tag if fresh else ""
	match id:
		"fence":
			Obstacles.enable("pad_old", false); var P := Layout.PADDOCK; var g := Layout.PADDOCK_GATE; c = g
			for s in [[P.position, Vector2(P.end.x, P.position.y)], [Vector2(P.end.x, P.position.y), P.end], [P.end, Vector2(P.position.x, P.end.y)], [g - Vector2(0, 2), P.position], [g + Vector2(0, 2), Vector2(P.position.x, P.end.y)]]: rail(n, s[0], s[1], "fence_rail", ot)
			for s in [-2.0, 2.0]: item(n, "fence_post", g + Vector2(0, s), 0, 1.25)
		"scarecrow": c = Layout.SCARECROW; item(n, "scarecrow", c); if fresh: Obstacles.add_circle(c, .3, false, tag)
		"flowers":
			c = Layout.HOUSE + Vector2(0, 5)
			for q in [[-3.0, 4.2, "flower_bed"], [2.9, 4.2, "flower_bed"], [-4.9, 1.4, "bush_flowers"], [-4.8, -1.0, "bush_flowers"], [4.7, .4, "bush_flowers"], [-2.6, 7.2, "flowers_a"], [2.8, 7.4, "flowers_b"], [-4.4, 5.6, "flowers_b"], [4.6, 5.9, "flowers_a"], [4.9, 3.2, "flowers_a"]]: item(n, q[2], Layout.HOUSE + Vector2(q[0], q[1]), q[0], .9)
		"lanterns":
			c = Vector2(-3, 1)
			for q in [Vector2(-10.6, -8.2), Vector2(3.0, -9.4), Vector2(-3.0, 5.2), Vector2(13.4, .2), Vector2(-3.4, 21.4), Vector2(-19.6, -6.6), Vector2(3.4, 21.6), Vector2(-17.8, 7.0)]:
				item(n, "lantern_post", q); _lamp(n, q)
				if fresh: Obstacles.add_circle(q, .2, false, tag)
		"doghouse": c = Layout.DOGHOUSE; item(n, "doghouse", c, .5); item(n, "bucket", c + Vector2(1.5, .9)); if fresh: Obstacles.add_circle(c, .9, false, tag)
		"barn2": c = Layout.BARN2; item(n, "barn2", c); item(n, "hay_bale", c + Vector2(-5, 2.6), .4); if fresh: Obstacles.add_rect(c, Vector2(4, 3.5), 0, false, tag)
		"mill":
			c = Layout.MILL; var w := item(n, "windmill", c, .35, .55)
			for ap in w.find_children("*", "AnimationPlayer", true, false): for an in ap.get_animation_list(): ap.get_animation(an).loop_mode = Animation.LOOP_LINEAR; ap.play(an, -1, .6)
			for q in [[2.1, .5, "barrel", 1.1], [2.9, .9, "bucket", 1.0], [1.7, 2.1, "trough", 1.0], [-1.9, 1.6, "flowers_a", 1.0]]: item(n, q[2], c + Vector2(q[0], q[1]), q[0], q[3])
			if fresh: Obstacles.add_circle(c, 1.75, false, tag); Obstacles.add_circle(c + Vector2(2.1, .5), .45, false, tag); Obstacles.add_rect(c + Vector2(1.7, 2.1), Vector2(1.0, .45), 0, false, tag)
		"compost":
			c = Layout.COMPOST
			for q in [[-.9, -.6, 0.0], [-.9, .75, 0.0], [-1.6, .1, PI / 2], [.1, .1, PI / 2]]: for y in [.0, .34]: item(n, "log", c + Vector2(q[0] + .2, q[1]), q[2], .5, y)
			item(n, "hay_loose", c + Vector2(-.7, .1), .4, 1.0, .1); item(n, "hay_fork", c + Vector2(.9, -.7), .8); item(n, "pumpkin_2", c + Vector2(.9, .9), .3)
			if fresh: Obstacles.add_circle(c + Vector2(-.6, .1), 1.1, false, tag)
		"hens":
			c = Layout.HENS; item(n, "doghouse", c, .25, 1.25); item(n, "hay_loose", c + Vector2(1.9, .3), .6, .7); item(n, "baskets", c + Vector2(-1.9, .2), .3, .8); item(n, "bucket", c + Vector2(1.5, 1.3), 0)
			for q in [[-2.8, -1.4, 2.8, -1.4], [-2.8, -1.4, -2.8, 1.9], [2.8, -1.4, 2.8, 1.9]]: rail(n, c + Vector2(q[0], q[1]), c + Vector2(q[2], q[3]), "fence_rail", ot)
			fauna.flock(["chicken", c + Vector2(0, 1.6), 5, 1.7, .4], id); if fresh: Obstacles.add_circle(c, 1.1, false, tag)
		"hives":
			c = Layout.HIVES
			for q in [[-1.6, -.4, .2], [0, .1, 0], [1.6, -.3, -.25]]:
				item(n, "beehive", c + Vector2(q[0], q[1]), q[2]); if fresh: Obstacles.add_circle(c + Vector2(q[0], q[1]), .55, false, tag)
			for q in [[-2.6, .9, "flowers_a"], [-.8, 1.4, "flowers_b"], [1.0, 1.3, "flowers_a"], [2.6, .8, "bush_flowers"], [-2.9, -.9, "bush_flowers"], [.4, 2.3, "flowers_b"]]: item(n, q[2], c + Vector2(q[0], q[1]), q[0], .9)
		"feeder":
			c = Layout.FEEDER
			for q in [[-2.2, 0, "trough", 0.0], [0, 0, "trough", 0.0], [2.6, -.5, "hay_round", .3], [-4.2, -.5, "hay_bale", .2], [-4.0, .7, "hay_loose", .5], [4.2, .3, "barrel", 0.0]]: item(n, q[2], c + Vector2(q[0], q[1]), q[3])
			if fresh: Obstacles.add_rect(c + Vector2(-1.1, 0), Vector2(2.1, .5), 0, false, tag); Obstacles.add_circle(c + Vector2(2.6, -.5), .9, false, tag); Obstacles.add_circle(c + Vector2(-4.2, -.4), .8, false, tag); Obstacles.add_circle(c + Vector2(4.2, .3), .4, false, tag)
		"nook":
			c = Layout.NOOK
			for q in [[0, 0, "bench", 0.0, 1.05], [1.5, -.2, "milk_cans", .4, .9], [-1.5, .1, "flowers_a", 0.0, 1.0], [2.3, .5, "flowers_b", 0.0, 1.0], [-1.0, 1.5, "baskets", .3, .8], [-2.1, .9, "bush_flowers", .3, .7]]: item(n, q[2], c + Vector2(q[0], q[1]), q[3], q[4])
			item(n, "lantern_post", c + Vector2(-1.4, -.7)); _lamp(n, c + Vector2(-1.4, -.7))
			if fresh: Obstacles.add_rect(c, Vector2(.85, .4), 0, false, tag); Obstacles.add_circle(c + Vector2(1.5, -.2), .4, false, tag); Obstacles.add_circle(c + Vector2(-1.4, -.7), .2, false, tag)
		"yard_fence_0", "yard_fence_1", "yard_fence_2":
			var k := int(id.right(1)); c = Story.FENCE_AT[k]; var s: Array = [[Vector2(105, 17.2), Vector2(107, 16.9)], [Vector2(125, 14.2), Vector2(127, 12.8)], [Vector2(130, 3), Vector2(130, 1)]][k]; rail(n, s[0], s[1], "fence_rail", ot)
		"fair":
			c = Layout.SQUARE + Vector2(0, 4)
			for q in [[95.5, 8.5, .12, 1.2], [103.4, 15.3, -.5, 1.2], [90, 4.2, 0, 1], [116, 5.2, 0, 1.2], [105, -40.5, 0, 1.4], [97, -40.6, .05, 1.3], [113, -40.6, -.05, 1.3]]: item(n, "flags", Vector2(q[0], q[1]), q[2], q[3])
			for q in [[92.0, 20.8, .1], [98.0, 22.4, 0], [88.0, 19.0, .25]]:
				item(n, "stall", Vector2(q[0], q[1]), q[2]); if fresh: Obstacles.add_rect(Vector2(q[0], q[1]), Vector2(1.5, 1), q[2], false, tag)
			for q in 14: item(n, "sunflower_3", Layout.SQUARE + Vector2(cos(q * .449 + .2) * 10.5, sin(q * .449 + .2) * 8.6), q, 1.0)
			for q in [[94.2, 14.0], [106.6, 9.6], [101.2, 18.6]]: item(n, "pumpkin_3", Vector2(q[0], q[1]), q[0], 1.2); item(n, "hay_bale", Vector2(q[0] + .9, q[1] + .3), .3)
		"oven", "stall_gate", "wash", "jumps", "pond", "swing": c = Yard.raise(id, self, n, tag, fresh)
		_: return
	_glow()
	if main.player and main.in_title == false and main.player.pos2().distance_to(c) < 60: _pop(n, c)
func _pop(n: Node3D, c: Vector2) -> void: # предметы вырастают один за другим, пыль
	var i := 0
	for k in n.get_children():
		if k is Light3D: continue
		var s: Vector3 = k.scale; k.scale = Vector3(s.x * .7, .02, s.z * .7)
		var t := create_tween(); t.tween_interval(minf(i * .035, 1.3)); t.tween_property(k, "scale", s, .55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if i % 5 == 0: var p: Vector3 = k.position; t.parallel().tween_callback(func(): main.dust(p, 7))
		i += 1
# ---------- свет дня ----------
const KEYS := [ # t, азимут солнца (0 восток, 90 юг), высота, солнце, сила, тень, контур, туман, начало, конец, верх неба, горизонт, облако свет, облако тень, хребты
	[0.0, -10.0, 33.0, Color(1, .85, .76), 1.16, Color(.62, .60, 1.0), .6, Color(1.0, .85, .80), 14.0, 190.0, Color(.50, .63, .84), Color(1, .85, .72), Color(1, .90, .80), Color(.73, .66, .80), Color(.68, .64, .78)],
	[.14, 14.0, 36.0, Color(1, .91, .76), 1.16, Color(.56, .61, .98), .45, Color(.97, .90, .79), 24.0, 260.0, Color(.34, .55, .82), Color(.98, .91, .78), Color(1, .95, .86), Color(.70, .70, .84), Color(.62, .66, .78)],
	[.3, 40.0, 47.0, Color(1, .955, .86), 1.18, Color(.51, .60, 1.0), .3, Color(.88, .90, .86), 40.0, 430.0, Color(.23, .47, .77), Color(.88, .91, .86), Color(1, .97, .90), Color(.62, .68, .82), Color(.52, .62, .74)],
	[.6, 128.0, 46.0, Color(1, .94, .82), 1.18, Color(.53, .58, .98), .32, Color(.93, .89, .78), 36.0, 380.0, Color(.25, .47, .75), Color(.95, .90, .76), Color(1, .95, .84), Color(.66, .67, .80), Color(.55, .60, .72)],
	[.72, 160.0, 24.0, Color(1, .85, .64), 1.16, Color(.57, .52, .95), .6, Color(1, .82, .58), 24.0, 260.0, Color(.36, .50, .74), Color(1, .82, .56), Color(1, .87, .64), Color(.76, .60, .68), Color(.62, .54, .66)],
	[.85, 187.0, 12.0, Color(1, .70, .50), 1.0, Color(.50, .45, .88), .7, Color(.96, .60, .46), 18.0, 210.0, Color(.30, .33, .60), Color(1, .60, .40), Color(1, .66, .48), Color(.50, .38, .58), Color(.42, .34, .52)],
	[1.0, 222.0, 44.0, Color(.64, .76, 1.0), 1.12, Color(.19, .25, .52), .5, Color(.10, .19, .46), 20.0, 230.0, Color(.05, .08, .22), Color(.20, .27, .48), Color(.40, .47, .70), Color(.14, .18, .36), Color(.10, .13, .28)]]
func set_sun(t: float) -> void:
	sun_t = t; var a: Array = KEYS[0]; var b: Array = KEYS[0]
	for i in KEYS.size() - 1:
		if t >= KEYS[i][0]: a = KEYS[i]; b = KEYS[i + 1]
	var k := clampf((t - a[0]) / maxf(.0001, b[0] - a[0]), 0, 1); k = k * k * (3 - 2 * k) if a[0] >= .72 else k
	var v := func(i: int): return lerp(a[i], b[i], k)
	var az := deg_to_rad(v.call(1)); var el := deg_to_rad(v.call(2)); var to := Vector3(cos(az) * cos(el), sin(el), sin(az) * cos(el))
	Look.sun_dir = -to; sun.look_at_from_position(to * 50, Vector3.ZERO, Vector3.UP); sun.light_color = v.call(3); sun.light_energy = v.call(4)
	RenderingServer.global_shader_parameter_set("shadow_tint", v.call(5)); RenderingServer.global_shader_parameter_set("rim_power", v.call(6)); RenderingServer.global_shader_parameter_set("wind", .8 + .5 * sin(t * PI))
	var pm: ShaderMaterial = ink.material_override; pm.set_shader_parameter("fog_col", v.call(7)); pm.set_shader_parameter("fog_a", v.call(8)); pm.set_shader_parameter("fog_b", v.call(9)); env.background_color = v.call(11); env.ambient_light_color = v.call(5)
	night = smoothstep(.80, .97, t)
	var sm: ShaderMaterial = sky.material_override
	for p in [["top", 10], ["low", 11], ["cloud_lit", 12], ["cloud_dark", 13], ["hills", 14], ["sun_col", 3]]: sm.set_shader_parameter(p[0], v.call(p[1]))
	sm.set_shader_parameter("sun_dir", to); sm.set_shader_parameter("night", night)
	for m in water_mats: m.set_shader_parameter("sky_col", Color(v.call(11)).lerp(v.call(10), .35))
	pm.set_shader_parameter("wash", .42 * night + .13 * (1.0 - smoothstep(.0, .13, t)))
	if paper: var w := smoothstep(.62, .85, t); paper.get_child(0).material.set_shader_parameter("tint", Vector3(1, .985, .95).lerp(Vector3(1.0, .95, .93), w).lerp(Vector3(.95, .97, 1.0), night))
	_glow()
func _fireflies() -> CPUParticles3D: # вечером вокруг игрока светляки
	var c := CPUParticles3D.new(); c.amount = 26; c.lifetime = 6.0; c.preprocess = 5.0; c.local_coords = false; c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; c.emission_box_extents = Vector3(11, .7, 9)
	c.gravity = Vector3.ZERO; c.direction = Vector3(1, .3, 0); c.spread = 180; c.initial_velocity_min = .15; c.initial_velocity_max = .5; c.scale_amount_min = .07; c.scale_amount_max = .13
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 0)); g.set_color(1, Color(1, 1, 1, 0)); g.add_point(.25, Color.WHITE); g.add_point(.45, Color(1, 1, 1, .15)); g.add_point(.7, Color.WHITE); c.color_ramp = g
	var h := _halo(); var q: QuadMesh = h.mesh; h.free(); q.material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; q.material.vertex_color_use_as_albedo = true; q.material.billboard_keep_scale = true; q.material.albedo_color = Color(1, .86, .35, 1); c.mesh = q
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; c.visible = false; c.emitting = false; add_child(c); return c
func _halo() -> MeshInstance3D: # тёплый ореол у стекла фонаря
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.albedo_color = Color(1, .56, .16, 1); m.render_priority = 20
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, .8)); g.set_color(1, Color(1, 1, 1, 0)); g.add_point(.07, Color(1, 1, 1, .62)); g.add_point(.2, Color(1, 1, 1, .3)); g.add_point(.5, Color(1, 1, 1, .1))
	var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(.5, .5); t.fill_to = Vector2(1, .5); t.width = 64; t.height = 64; m.albedo_texture = t
	var q := QuadMesh.new(); q.size = Vector2(4.4, 4.4); q.material = m; var mi := MeshInstance3D.new(); mi.mesh = q; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return mi
func _glow() -> void:
	var g := smoothstep(.76, .96, sun_t)
	Env.set_glow(.25 + .7 * g)
	for l in lamps:
		if is_instance_valid(l): l.visible = g > .01; l.light_energy = 1.15 * g
# ---------- кадр ----------
func update(dt: float, p: Vector3) -> void:
	if batch == null and main.garden: batch = WorldBatch.new(); add_child(batch); batch.setup(main.garden, Layout.GARDEN.get_center())
	if batch: batch.step(dt)
	if actors == null: actors = WorldActors.new(); actors.main = main; add_child(actors)
	actors.step(dt)
	fauna.step(dt, p)
	var on := sun_t > .82
	if on and motes == null: motes = _fireflies()
	if motes:
		motes.emitting = on; motes.visible = on; motes.global_position = p + Vector3(0, 1.1, -1)
func _process(dt: float) -> void: # трава и небо идут за камерой и на заставке
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	sky.global_position = cam.global_position
	var f := -cam.global_basis.z; var g := ground(cam.global_position.x, cam.global_position.z); var d := 24.0
	if f.y < -.2: d = minf(30, (cam.global_position.y - g) / -f.y)
	var q := cam.global_position + f * d; turf.follow(Vector2(q.x, q.z)); ink.global_position = cam.global_position
	turf.set_density(quality * (.6 if main.in_title else 1.0))
	if main.in_title: fauna.step(dt, cam.global_position + Vector3(0, 0, -14)); sun.directional_shadow_max_distance = 58
	else: sun.directional_shadow_max_distance = clampf(d + 15, 28, 46)
func probe() -> void: var n = load("res://scripts/world/probe.gd").new(); add_child(n); n.run(self)
func autopilot() -> void: var n = load("res://scripts/world/autopilot.gd").new(); add_child(n); n.run(main)
func check_roads() -> String: return load("res://scripts/world/check.gd").ride(main) # для проверки: main.world.check_roads()
