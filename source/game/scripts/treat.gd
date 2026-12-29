class_name Treat
# Угощения на ладони: яблоко, морковь, пучок сена. Начало координат в середине.
static func make(k: String) -> Node3D:
	var n := Node3D.new()
	match k:
		"tr_apple":
			_lathe(n, [[.0, .026], [.012, .036], [.026, .037], [.040, .028], [.047, .008], [.044, -.016], [.032, -.036], [.016, -.041], [.0, -.034]], Color("c8372a"))
			_lathe(n, [[.0, .058], [.0028, .057], [.002, .024], [.0, .023]], Color("5a3b22"), 6)
			_leaf(n, Vector3(0, .042, 0), Vector3(.034, .012, .008), .010, Color("6f9440"))
		"tr_carrot":
			_lathe(n, [[.0, .062], [.012, .064], [.021, .056], [.0215, .044], [.019, .028], [.0195, .024], [.016, .0], [.0155, -.006], [.010, -.036], [.005, -.064], [.0, -.076]], Color("ea7b25"))
			for i in 7: _leaf(n, Vector3(0, .058, 0), Vector3(sin(i * 2.4) * .024, .052 + .012 * (i % 3), cos(i * 2.4) * .024), .008, Color("6a9340") if i % 2 else Color("83aa4c"))
		"tr_cookie": _lathe(n, [[.0, .012], [.024, .012], [.034, .007], [.034, -.004], [.026, -.009], [.0, -.009]], Color("cf9a55")); for q in [[.012, .008], [-.014, .004], [.002, -.016]]: _lathe(n, [[.0, .005], [.004, .003], [.005, .0]], Color("e07a2c"), 8); n.get_child(-1).position = Vector3(q[0], .011, q[1])
		_:
			var r := RandomNumberGenerator.new(); r.seed = 5; var cols := [Color("e3bd58"), Color("d3a442"), Color("f0d47c")]
			for i in 26:
				var a := i * 2.4; var d := sqrt(i / 26.0) * .020; var o := Vector3(cos(a) * d, 0, sin(a) * d); var t := Vector3(cos(a) * d * 1.5 + r.randf_range(-.012, .012), 0, sin(a) * d * 1.5 + r.randf_range(-.012, .012)); var h := r.randf_range(.062, .092)
				_stalk(n, o - t - Vector3(0, h, 0), o, o + t + Vector3(0, h * r.randf_range(.85, 1.1), 0), .0024, cols[i % 3])
			_lathe(n, [[.022, .006], [.0255, .004], [.0255, -.004], [.022, -.006]], Color("a9742c"))
	for c in n.get_children(): c.scale = Vector3.ONE * {"tr_apple": 1.15, "tr_carrot": 1.35}.get(k, 1.15)
	return n
static func _mat(c: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/paint.gdshader"); m.set_shader_parameter("brush_tex", load("res://art/tex/brush.png")); m.set_shader_parameter("albedo", c); m.set_shader_parameter("brush_amount", .35); m.next_pass = Look.outline(1.0, .003); return m
static func _add(n: Node3D, st: SurfaceTool, c: Color, line := true) -> void:
	st.generate_normals(); st.index(); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = _mat(c); n.add_child(mi)
	if not line: mi.material_override.next_pass = null
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for v in [a, b, c, a, c, d]: st.set_color(Color.WHITE); st.set_uv(Vector2(v.x, v.y) * 6); st.add_vertex(v)
static func _lathe(n: Node3D, p: Array, c: Color, seg := 18) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0)
	for i in p.size() - 1:
		for j in seg:
			var a := j * TAU / seg; var b := (j + 1) * TAU / seg; var q := func(r, y, t): return Vector3(cos(t) * r, y, sin(t) * r)
			_quad(st, q.call(p[i + 1][0], p[i + 1][1], a), q.call(p[i + 1][0], p[i + 1][1], b), q.call(p[i][0], p[i][1], b), q.call(p[i][0], p[i][1], a))
	_add(n, st, c)
static func _stalk(n: Node3D, a: Vector3, m: Vector3, b: Vector3, r: float, c: Color) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var pts := [a, m, b]
	for i in 2:
		for j in 3:
			var u := Vector3(cos(j * TAU / 3), 0, sin(j * TAU / 3)) * r; var v := Vector3(cos((j + 1) * TAU / 3), 0, sin((j + 1) * TAU / 3)) * r
			_quad(st, pts[i + 1] + u, pts[i + 1] + v, pts[i] + v, pts[i] + u)
	_add(n, st, c, false)
static func _leaf(n: Node3D, at: Vector3, d: Vector3, w: float, c: Color) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var s := d.cross(Vector3.UP).normalized() * w if absf(d.normalized().y) < .95 else Vector3(w, 0, 0); var m := at + d * .5 + Vector3(0, .004, 0)
	for k in [1, -1]: _quad(st, at, m + s * k, at + d, at + d * .5) if k > 0 else _quad(st, at, at + d * .5, at + d, m + s * k)
	for k in [1, -1]: _quad(st, at, m - s * k, at + d, at + d * .5) if k > 0 else _quad(st, at, at + d * .5, at + d, m - s * k)
	_add(n, st, c, false)
