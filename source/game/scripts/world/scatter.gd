class_name WorldScatter extends Node3D
# Расстановка из data/world.json: одинаковые предметы собираются в MultiMesh по квадратам 40 м.
const CH := 40.0
const FAR := {"tree_a": 92, "tree_b": 92, "tree_c": 92, "tree_autumn": 92, "birch": 92, "pine": 92, "house": 0, "barn": 0, "bakery": 0, "stable_yard": 0, "cottage_a": 0, "cottage_b": 0, "hut_fish": 0, "hut_log": 0, "cottage_c": 0, "windmill": 0, "grandstand": 0, "bridge": 0, "cliff_a": 0, "cliff_b": 0, "cliff_c": 0, "race_arch": 0, "fence_rail": 80, "hay_round": 110, "wagon": 90, "crowd_a": 70, "crowd_b": 70, "tent": 0, "flags": 70, "stall": 80, "turn_sign": 80, "finish_line": 70}
const NOSHADOW := ["flowers_a", "flowers_b", "hay_loose", "reeds", "tall_grass", "wheat_patch", "finish_line", "picnic", "bucket", "weed", "crowd_b", "milk_cans", "stump"]
const BLOB := ["tree_a", "tree_b", "tree_c", "tree_autumn", "birch", "pine"]
var world
var blobs := {}
var shadows := {}
static func parts(n: String) -> Array: return Env.meshes(n)
const LEAN := ["log", "bush_flowers", "bush", "wagon", "picnic", "flower_bed", "baskets", "crate", "hay_bale", "hay_round", "stall", "tent", "stump", "firewood", "rock_a", "rock_b", "rock_c", "flowers_a", "flowers_b", "tall_grass", "pumpkin_3", "wheelbarrow", "trough", "beehive"]
static func lean(w, x: float, z: float, r := .8) -> Basis: # на склоне предмет лежит по склону, без щели с нижней стороны
	var n := Vector3(w.ground(x - r, z) - w.ground(x + r, z), 2 * r, w.ground(x, z - r) - w.ground(x, z + r)).normalized()
	return Basis(Quaternion(Vector3.UP, n)) if n.y < .9998 else Basis.IDENTITY
static func xf(w, a: Array, n := "") -> Transform3D: # [x, z, поворот, размер, наклон, подъём]
	var on_deck := n == "bridge"; var b := Basis(Vector3.UP, a[2])
	if n in LEAN and a[5] < .3: b = lean(w, a[0], a[1]) * b
	if a[4] != 0.0: b = b * Basis(Vector3.BACK, a[4])
	return Transform3D(b.scaled_local(Vector3(a[3], a[3], a[3])), Vector3(a[0], 0.0 if on_deck else w.ground(a[0], a[1]) + a[5], a[1]))
func build(w, props: Dictionary) -> void:
	world = w
	for n in props:
		if not Env.has(n): continue
		if n == "windmill": # живая: крылья крутятся
			for a in props[n]:
				var nd := Env.make(n); add_child(nd); nd.transform = xf(w, a, n)
				for ap in nd.find_children("*", "AnimationPlayer", true, false):
					for an in ap.get_animation_list(): ap.get_animation(an).loop_mode = Animation.LOOP_LINEAR; ap.play(an, -1, .6)
			continue
		var by := {}
		for a in props[n]:
			var k := Vector2i(floori(a[0] / CH), floori(a[1] / CH))
			if not by.has(k): by[k] = []
			by[k].append(xf(w, a, n))
		for k in by: put(n, by[k])
func put(n: String, xs: Array) -> Node3D:
	var c := Vector3.ZERO
	for x in xs: c += x.origin
	c /= xs.size(); var root := Node3D.new(); add_child(root); root.position = c; root.set_meta("n", n)
	var far: float = FAR.get(n, 78) # меряется до середины квадрата 40 м, поэтому с запасом: иначе цветы пропадают прямо в кадре
	var sh: Mesh = _shadow(n) if n not in NOSHADOW else null
	for p in parts(n): _mm(root, p[0], xs, p[1], c, 0, far, sh == null and n not in NOSHADOW)
	if sh: _mm(root, sh, xs, Transform3D.IDENTITY, c, 0, far, true); root.get_child(-1).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if n in BLOB: _mm(root, _blob(n), xs, Transform3D.IDENTITY, c, far, 0, false)
	return root
# тень всего предмета одним куском: втрое меньше вызовов отрисовки; у листвы (вырезы, ветер) тень своя
func _shadow(n: String) -> Mesh:
	if shadows.has(n): return shadows[n]
	var st := SurfaceTool.new(); var tot := 0; shadows[n] = null
	for p in parts(n):
		for i in p[0].get_surface_count():
			var m: Material = p[0].surface_get_material(i)
			if m is ShaderMaterial and m.shader.resource_path.contains("foliage"): return null
			st.append_from(p[0], i, p[1]); tot += 1
	if tot < 2: return null
	var a := st.commit_to_arrays(); a[Mesh.ARRAY_NORMAL] = null; a[Mesh.ARRAY_TANGENT] = null; a[Mesh.ARRAY_TEX_UV] = null; a[Mesh.ARRAY_TEX_UV2] = null; a[Mesh.ARRAY_COLOR] = null
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); shadows[n] = am; return am
func _mm(root: Node3D, mesh: Mesh, xs: Array, local: Transform3D, c: Vector3, near: float, far: float, sh: bool) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = xs.size()
	for i in xs.size(): var t: Transform3D = xs[i]; t.origin -= c; mm.set_instance_transform(i, t * local)
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.visibility_range_begin = near; mi.visibility_range_end = far
	if not sh: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
# дальнее дерево: пара мягких комков вместо полутора тысяч треугольников
func _blob(n: String) -> Mesh:
	if blobs.has(n): return blobs[n]
	var col := {"tree_a": "7f9142", "tree_b": "8c9a48", "tree_c": "74873f", "tree_autumn": "c07a36", "birch": "b3a852", "pine": "4d7048"}[n] as String
	var h := 5.5; var wd := 4.0
	for p in parts(n):
		var bb: AABB = p[1] * p[0].get_aabb(); h = maxf(1.0, bb.end.y); wd = maxf(bb.size.x, .5)
		for i in p[0].get_surface_count():
			var m: Material = p[0].surface_get_material(i)
			if m is ShaderMaterial and m.resource_name.begins_with("Foliage") and m.get_shader_parameter("albedo") != null: col = Color(m.get_shader_parameter("albedo")).to_html(false)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = n.hash()
	if n == "pine":
		for l in 3:
			var y0 := h * (.14 + l * .24); var y1 := h * (.55 + l * .225); var R := wd * (.5 - l * .13)
			for k in 7:
				var a := TAU * k / 7; var b := TAU * (k + 1) / 7
				for v in [Vector3(cos(b) * R, y0, sin(b) * R), Vector3(cos(a) * R, y0, sin(a) * R), Vector3(0, y1, 0)]: st.set_normal(Vector3(v.x, R * .6, v.z).normalized() if v.x != 0 or v.z != 0 else Vector3.UP); st.add_vertex(v)
	else:
		for l in 3:
			var c := Vector3([0.0, .2, -.22][l] * wd, h * [.72, .56, .52][l], [0.0, .1, -.08][l] * wd); var R := Vector3(wd * .34, h * .26, wd * .32) * (1.0 if l == 0 else .8)
			for i in 6:
				for j in 4:
					var q := func(ii: int, jj: int) -> Vector3: var a := TAU * ii / 6 + jj * .5; var e := PI * (jj / 4.0 - .5); return Vector3(cos(a) * cos(e), sin(e), sin(a) * cos(e))
					var tri := [q.call(i, j), q.call(i, j + 1), q.call(i + 1, j + 1), q.call(i, j), q.call(i + 1, j + 1), q.call(i + 1, j)]
					for v in tri: st.set_normal(v); st.add_vertex(c + v * R)
		var tw := .12 if n != "birch" else .1
		for k in 2:
			var s := Vector3(tw, 0, 0) if k == 0 else Vector3(0, 0, tw)
			for v in [-s, s, s + Vector3(0, h * .6, 0), -s, s + Vector3(0, h * .6, 0), -s + Vector3(0, h * .6, 0)]: st.set_normal(Vector3(-.4, .5, .7)); st.add_vertex(v)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/blob.gdshader"); m.set_shader_parameter("brush_tex", load("res://art/tex/brush.png")); m.set_shader_parameter("albedo", Color(col)); m.set_shader_parameter("trunk", Color("e8dcc6") if n == "birch" else Color("6b4a33")); m.set_shader_parameter("trunk_h", h * (.36 if n != "pine" else .12))
	st.set_material(m); blobs[n] = st.commit(); return blobs[n]
