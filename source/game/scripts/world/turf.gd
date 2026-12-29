class_name WorldTurf extends Node3D
# Живая трава: плитки 10x10 м вокруг камеры, общая сетка на слой, всё остальное решает grass.gdshader по карте.
const T := 10.0
const N := 7            # плиток в ряду
const CNT := [600, 150, 95, 360]
const FAR := [330, 85, 65, 240]  # дальше плитки-соседки: реже, шире, в одну травинку-треугольник
var mats: Array[ShaderMaterial] = []
var mms: Array[MultiMesh] = []
var fms: Array[MultiMesh] = []
var slots := []         # [слой][ячейка] -> MultiMeshInstance3D
var at := []            # ячейка -> Vector2i
var veg: Array
var world
var _c := Vector2i(9999, 9999)
func setup(w, v: Array, common: Callable) -> void:
	world = w; veg = v
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	var near := [_tuft(rng, 7, .13, .27, .036, .12, .5, 0, 1), _tuft(rng, 8, .42, .78, .04, .14, .34, 3, 1), _flower(rng, 4), _tuft(rng, 6, .62, .86, .036, .12, .16, 6, 1)]
	for l in 4:
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/grass.gdshader"); common.call(m); m.set_shader_parameter("layer", l); m.set_shader_parameter("reach", (N - 1) * T * .5); mats.append(m)
		var mm := _field(rng, near[l], CNT[l]); mms.append(mm); fms.append(_part(mm, FAR[l])); m.set_shader_parameter("base_n", float(FAR[l]) / CNT[l]); var row := []
		for k in N * N:
			var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visible = false; add_child(mi); row.append(mi)
		slots.append(row)
	for k in N * N: at.append(Vector2i(9999, 9999))
func _field(rng: RandomNumberGenerator, mesh: Mesh, n: int) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = n
	var side := int(ceil(sqrt(n))); var ord := range(n); ord.shuffle() # порядок вперемешку: густоту можно убавить счётчиком, set_density()
	for i in n: # решётка со сдвигом, чтобы ложилась ровно
		var c: int = i * (side * side) / n
		var p := Vector2((c % side + rng.randf()) / side, (c / side + rng.randf()) / side) * T - Vector2(T, T) * .5
		mm.set_instance_transform(ord[i], Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(p.x, .01 * ord[i] / n, p.y))) # высота до сантиметра: очередь травинки для шейдера
	return mm
func _part(a: MultiMesh, n: int) -> MultiMesh: # вдали те же травинки на тех же местах, только меньше
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = a.mesh; mm.instance_count = n
	for i in n: mm.set_instance_transform(i, a.get_instance_transform(i))
	return mm
var density := 1.0
func set_density(k: float) -> void: # 0.3-1, для настройки качества и титула
	if is_equal_approx(k, density): return
	density = k
	for l in 4: mms[l].visible_instance_count = int(CNT[l] * k); fms[l].visible_instance_count = int(FAR[l] * k); mats[l].set_shader_parameter("base_n", float(FAR[l]) * k / CNT[l])
func follow(f: Vector2) -> void:
	for m in mats: m.set_shader_parameter("focus", f)
	var c := Vector2i(floori(f.x / T), floori(f.y / T))
	if c != _c: _move(c)
	for k in N * N: # подробная плитка рядом, редкая дальше 9.5 м: к этому расстоянию лишние травинки уже спрятались
		var a := Vector2(at[k]) * T; var far := f.clamp(a, a + Vector2(T, T)).distance_to(f) > 9.5
		if _far.get(k) == far: continue
		_far[k] = far
		for l in 4: slots[l][k].multimesh = fms[l] if far else mms[l]
var _far := {}
func _move(c: Vector2i) -> void:
	_c = c
	for dj in range(-(N / 2), N / 2 + 1):
		for di in range(-(N / 2), N / 2 + 1):
			var q := c + Vector2i(di, dj); var k := posmod(q.y, N) * N + posmod(q.x, N)
			if at[k] == q: continue
			at[k] = q
			var bits := 0 # какие слои есть: карта записана клетками по 8 м
			for vj in range(floori(q.y * T / 8.0), ceili((q.y + 1) * T / 8.0)):
				for vi in range(floori(q.x * T / 8.0), ceili((q.x + 1) * T / 8.0)):
					if vi >= -55 and vj >= -30 and vi < 30 and vj < 25: bits |= int(veg[(vj + 30) * 85 + vi + 55])
			var ctr := (Vector2(q) + Vector2(.5, .5)) * T; var y: float = world.ground(ctr.x, ctr.y)
			for l in 4:
				var mi: MultiMeshInstance3D = slots[l][k]; mi.visible = bits & (1 << l) != 0
				if mi.visible:
					mi.position = Vector3(ctr.x, 0, ctr.y); mi.rotation.y = ((q.x * 3 + q.y * 5 + l) & 3) * PI * .5
					mi.custom_aabb = AABB(Vector3(-T * .55, y - 3.5, -T * .55), Vector3(T * 1.1, 8, T * 1.1))
# пучок: COLOR.r высота вдоль стебля, g оттенок травинки, b цветок
func _blade(st: SurfaceTool, base: Vector3, dir: Vector3, side: Vector3, h: float, w: float, lean: float, g: float, segs := 2) -> Vector3:
	var pl := Vector3.ZERO; var pr := Vector3.ZERO; var k0 := 0.0; var tip := Vector3.ZERO
	for s in segs + 1:
		var k := float(s) / segs; var c := base + Vector3(0, h * (k - .18 * k * k * lean * 2), 0) + dir * h * lean * k * k
		var ww := w * (1.0 - k * k * .55) * .5
		var a := c - side * ww; var b := c + side * ww
		if s == segs: a = c; b = c; tip = c
		if s > 0:
			_v(st, pl, k0, g); _v(st, pr, k0, g); _v(st, a, k, g)
			if s < segs: _v(st, pr, k0, g); _v(st, b, k, g); _v(st, a, k, g)
		pl = a; pr = b; k0 = k
	return tip
func _v(st: SurfaceTool, p: Vector3, k: float, g: float, b := 0.0) -> void: st.set_color(Color(k, g, b)); st.add_vertex(p)
func _tuft(r: RandomNumberGenerator, n: int, h0: float, h1: float, w: float, spread: float, lean: float, heads: int, segs := 2) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var a := TAU * i / n + r.randf_range(-.4, .4); var d := Vector3(cos(a), 0, sin(a)); var g := r.randf()
		var face := (Vector3(1, 0, 0) + d * .5).normalized(); var h := r.randf_range(h0, h1)
		var tip := _blade(st, d * spread * r.randf(), d, face, h, w, lean * r.randf_range(.5, 1.4), g, segs)
		if i < heads: # колосок
			var e := .11; var ww := .026
			_v(st, tip + Vector3(0, -.03, 0), 1, .9); _v(st, tip + face * ww + Vector3(0, e * .4, 0), 1, 1); _v(st, tip - face * ww + Vector3(0, e * .4, 0), 1, .8)
			_v(st, tip + face * ww + Vector3(0, e * .4, 0), 1, 1); _v(st, tip + d * .03 + Vector3(0, e, 0), 1, 1); _v(st, tip - face * ww + Vector3(0, e * .4, 0), 1, .8)
	return st.commit()
func _flower(r: RandomNumberGenerator, n := 5) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var a := TAU * i / n + r.randf_range(-.5, .5); var d := Vector3(cos(a), 0, sin(a)); var g := r.randf()
		var tip := _blade(st, d * r.randf_range(.02, .24), d, Vector3.RIGHT, r.randf_range(.2, .4), .018, .25, .3, 1)
		var up := (Vector3(0, 1, .55) + d * .3).normalized(); var x := up.cross(Vector3.FORWARD).normalized(); var y := x.cross(up); var R := r.randf_range(.055, .082)
		for k in 5:
			var b0 := TAU * k / 5 + g; var b1 := b0 + TAU / 5 * .86
			_v(st, tip, 1, .2, 1); _v(st, tip + (x * cos(b0) + y * sin(b0)) * R, 1, 1, 1); _v(st, tip + (x * cos(b1) + y * sin(b1)) * R, 1, .7, 1)
		for k in 3:
			var b0 := TAU * k / 3; var b1 := b0 + TAU / 3; var o := up * .008
			_v(st, tip + o + (x * cos(b0) + y * sin(b0)) * R * .36, 1, .5, .7); _v(st, tip + o + (x * cos(b1) + y * sin(b1)) * R * .36, 1, .5, .7); _v(st, tip + o * 2, 1, 1, .7)
		_blade(st, d * .05, d, Vector3.RIGHT, .14, .03, .7, .2, 1)
	return st.commit()
