class_name Shape
# Сложение лошади: одно плавное поле сдвигает все точки в позе покоя, поэтому грива, седло и уздечка всегда сидят по фигуре.
const KEYS := [["weight", "Вес", ["стройнее", "круглее"]], ["neck", "Шея", ["тоньше", "крепче"]], ["muz_w", "Мордочка", ["уже", "шире"]], ["muz_l", "Нос", ["короче", "длиннее"]], ["prof", "Профиль", ["курносый", "с горбинкой"]], ["cheeks", "Щёки", ["меньше", "пухлее"]], ["eyes", "Глаза", ["меньше", "больше"]], ["ears", "Ушки", ["меньше", "больше"]]]
# цвет глаз: первый это прежние тёмные глаза
const EYES := [["", "2a1d1a"], ["6b3c1e", "7a4522"], ["a8702c", "b87a30"], ["5d7a3a", "6d8a45"], ["3f7fa6", "4a8fb8"], ["8a94a0", "98a4b0"], ["7a5a94", "8a68a6"]]
static var _cache := {}
static var _order := []
static func random(k := .55) -> Dictionary: # немного другая, но всегда милая: глаза чаще большие, нос чаще короткий
	var r := {}
	for q in KEYS: r[q[0]] = snappedf(randf_range(-k, k), .05)
	r.eyes = snappedf(randf_range(-.2, 1.2) * k, .05); r.muz_l = snappedf(randf_range(-1.2, .7) * k, .05); r.weight = snappedf(randf_range(-.7, 1.0) * k, .05)
	return r
static func random_eye() -> String: return EYES[[0, 0, 0, 1, 1, 2, 2, 3, 4, 5].pick_random()][0]
static func key(s: Dictionary) -> String:
	var r := PackedStringArray(); var any := false
	for q in KEYS: var v := clampf(float(s.get(q[0], 0)), -1, 1); any = any or absf(v) > .001; r.append("%.2f" % v)
	return ",".join(r) if any else ""
static func apply(model: Node, s: Dictionary) -> void:
	var body := model.find_child("Horse", true, false) as MeshInstance3D
	if body == null or body.mesh.get_aabb().size.y < 1.7: return # жеребёнок растёт сам, сложение видно у взрослой
	var k := key(s)
	for m in body.get_parent().get_children():
		if not (m is MeshInstance3D) or m.mesh == null or not (m.visible or m.has_meta("shape")): continue
		if not m.has_meta("src"):
			if k == "": continue
			m.set_meta("src", m.mesh)
		if m.get_meta("shape", "") == k: continue
		var keep := []; for i in m.mesh.get_surface_count(): keep.append(m.get_surface_override_material(i))
		m.mesh = m.get_meta("src") if k == "" else _mesh(m.get_meta("src"), k, s); m.set_meta("shape", k)
		for i in keep.size(): m.set_surface_override_material(i, keep[i])
static func _mesh(src: ArrayMesh, k: String, s: Dictionary) -> ArrayMesh:
	var id := "%d|%s" % [src.get_instance_id(), k]
	if _cache.has(id): return _cache[id]
	var v := PackedFloat32Array(); for q in KEYS: v.append(clampf(float(s.get(q[0], 0)), -1, 1))
	var r := ArrayMesh.new(); r.blend_shape_mode = src.blend_shape_mode
	for i in src.get_blend_shape_count(): r.add_blend_shape(src.get_blend_shape_name(i))
	for i in src.get_surface_count():
		var a := src.surface_get_arrays(i); var o: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n := bend(o, v); a[Mesh.ARRAY_VERTEX] = n
		var bs := src.surface_get_blend_shape_arrays(i)
		for b in bs:
			var bv: PackedVector3Array = b[Mesh.ARRAY_VERTEX]
			for j in bv.size(): bv[j] = n[j] + (bv[j] - o[j])
			b[Mesh.ARRAY_VERTEX] = bv
		r.add_surface_from_arrays(src.surface_get_primitive_type(i), a, bs); r.surface_set_material(i, src.surface_get_material(i))
	_cache[id] = r; _order.append(id)
	if _order.size() > 90: _cache.erase(_order.pop_front())
	return r
static func point(p: Vector3, s: Dictionary) -> Vector3:
	if key(s) == "": return p
	var v := PackedFloat32Array(); for q in KEYS: v.append(clampf(float(s.get(q[0], 0)), -1, 1))
	return bend(PackedVector3Array([p]), v)[0]
const EYE := Vector3(.107, 1.729, 1.271)
static func bend(src: PackedVector3Array, v: PackedFloat32Array) -> PackedVector3Array:
	var r := src.duplicate(); var we := v[0]; var ne := v[1]; var mw := v[2]; var ml := v[3]; var pr := v[4]; var ch := v[5]; var ey := v[6]; var ea := v[7]
	var fat := we * (.24 if we > 0 else .15)
	for i in r.size():
		var p := r[i]
		if p.z > .95 and p.y > 1.3: # голова
			var h := smoothstep(.98, 1.12, p.z + (p.y - 1.6) * .25)
			if ey != 0.0:
				var c := EYE; if p.x < 0: c.x = -c.x
				var q := p - c; var d := q.length()
				if d < .09: p = c + q * (1.0 + ey * (.34 if ey > 0 else .12) * (1.0 - smoothstep(.028, .09, d)))
			if ea != 0.0 and p.y > 1.79:
				var c := Vector3(.08 if p.x > 0 else -.08, 1.80, 1.10); var m := smoothstep(1.79, 1.85, p.y) * smoothstep(1.02, 1.07, p.z) * (1.0 - smoothstep(1.17, 1.22, p.z)) * smoothstep(.02, .05, absf(p.x))
				p = c + (p - c) * (1.0 + ea * m * (.38 if ea > 0 else .25))
			var y := p.y - 1.70; var z := p.z - 1.18; var t := y * -.64 + z * .77; var n := y * .77 + z * .64
			var mz := smoothstep(.10, .27, t) * h
			var dn := 0.0
			if mw != 0.0: p.x *= 1.0 + mw * mz * (.34 if mw > 0 else .20); dn += n * mw * mz * .14
			if ch != 0.0:
				var c := (1.0 - smoothstep(.05, .17, absf(t - .05))) * (1.0 - smoothstep(-.02, .06, n)) * h; p.x *= 1.0 + ch * c * .24; dn -= ch * c * .018
			if pr != 0.0: dn += pr * .024 * (1.0 - smoothstep(.0, .11, absf(t - .17))) * smoothstep(-.02, .05, n) * h
			var dt := ml * mz * (.065 if ml > 0 else .055)
			p.y += dn * .77 - dt * .64; p.z += dn * .64 + dt * .77
		if ne != 0.0 and p.z > .35 and p.y > .95: # шея
			var y := p.y - 1.10; var z := p.z - .62; var t := y * .813 + z * .582; var n := y * -.582 + z * .813
			var m := smoothstep(.02, .30, t) * (1.0 - smoothstep(.52, .74, t)); var g := ne * m * (.22 if ne > 0 else .15)
			p.x *= 1.0 + g; p.y += -.582 * n * g * .55; p.z += .813 * n * g * .55
		if fat != 0.0 and p.z < .95:
			var f := 1.0 - smoothstep(.55, .90, p.z)
			var b := smoothstep(.74, 1.0, p.y) * (1.0 - .55 * smoothstep(1.28, 1.5, p.y)) * f
			var lg := 1.0 - smoothstep(.70, .98, p.y); var ax := absf(p.x)
			if lg > 0 and ax > .02: p.x += signf(p.x) * (ax - .17) * fat * .8 * lg
			p.x *= 1.0 + fat * b
			p.y -= fat * .42 * smoothstep(-.44, -.12, p.z) * (1.0 - smoothstep(.26, .50, p.z)) * (1.0 - smoothstep(.82, 1.25, p.y)) * smoothstep(.55, .75, p.y)
		r[i] = p
	return r
