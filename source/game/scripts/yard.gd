class_name Yard extends Node
# Ранчо оживает: яйца, мёд, мука, печь, прилавок, мойка, барьеры, прудик, качели. Ничего не портится и не отнимается, если пройти мимо.
var main
var riding := false          # сидим на качелях
var washing := false
const RECIPES := {
	"pie_apple": {"n": 1, "need": {"apple": 2, "egg": 1, "flour": 1}},
	"pie_pumpkin": {"n": 1, "need": {"pumpkin": 1, "egg": 1, "flour": 1}},
	"honey_cake": {"n": 1, "need": {"honey": 1, "egg": 2, "flour": 1}},
	"cookie": {"n": 3, "need": {"carrot": 1, "millet": 1}}}
const PIES := ["pie_apple", "pie_pumpkin", "honey_cake"]
const BAKE_TIME := 24.0
const BAKES := 3
const RIDES := 3
const FAR := Vector2(9999, 9999)
const NOTES := ["В жестянке записка: «Взяли последнее. Не удержались».", "В жестянке лежит ромашка. Видимо, на сдачу.", "Кто-то нарисовал на бумажке лошадь. Или облако с ногами.", "Записка: «Моя бабушка пекла так же. Спасибо».",
	"Среди монет блестит пуговица. Синяя. Теперь твоя.", "Записка детским почерком: «Я зайду ещё, только мне нужно вырасти до прилавка».", "Монетки сложены башенкой. Кто-то старался.", "Записка: «Проезжали мимо. Теперь будем проезжать нарочно»."]
func y() -> Dictionary: return Game.yard()
func setup(m) -> void:
	main = m
	Game.day_started.connect(func(_n): today()); Game.built_changed.connect(func(_i): today())
func reset() -> void: _run = {}; today()

# ---------- маленькие модели ----------
static func mat(kind: String, c: String) -> ShaderMaterial:
	var o := StandardMaterial3D.new(); o.resource_name = kind; o.albedo_color = Color(c).srgb_to_linear(); return Env.material(o)
static func part(n: Node3D, m: Mesh, p: Vector3, mt: Material, rot := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mt; i.position = p; i.rotation = rot; i.scale = sc; n.add_child(i); return i
static func box(x: float, h: float, z: float) -> BoxMesh: var b := BoxMesh.new(); b.size = Vector3(x, h, z); return b
static func tube(r0: float, r1: float, h: float, seg := 20) -> CylinderMesh: var c := CylinderMesh.new(); c.top_radius = r0; c.bottom_radius = r1; c.height = h; c.radial_segments = seg; c.rings = 1; return c
static func ball(r: float, h := 0.0, half := false) -> SphereMesh: var s := SphereMesh.new(); s.radius = r; s.height = h if h > 0 else r * 2; s.is_hemisphere = half; s.radial_segments = 20; s.rings = 10; return s
static func thing(it: String) -> Node3D: # то, что лежит на прилавке, в гнезде и на столе у печи
	var n := Node3D.new()
	match it:
		"egg":
			for q in [Vector3(-.05, 0, .02), Vector3(.05, 0, -.01), Vector3(.0, 0, .08)]: _egg(n, q)
		"egg1": _egg(n, Vector3.ZERO)
		"flour":
			Treat._lathe(n, [[.0, .30], [.05, .31], [.10, .27], [.07, .235], [.13, .20], [.155, .11], [.14, .02], [.0, .0]], Color("efe3c8")); Treat._lathe(n, [[.075, .245], [.088, .235], [.075, .222]], Color("b98a4a"))
		"honey", "jar":
			Treat._lathe(n, [[.0, .19], [.085, .19], [.095, .17], [.095, .03], [.08, .0], [.0, .0]], Color("e8a32c") if it == "honey" else Color("cfe3d6"))
			if it == "honey": Treat._lathe(n, [[.0, .245], [.075, .24], [.10, .20], [.105, .185], [.085, .185]], Color("c8553d")); Treat._lathe(n, [[.09, .215], [.098, .208], [.09, .20]], Color("f3e6c8"))
			else: Treat._lathe(n, [[.075, .235], [.088, .235], [.088, .19], [.075, .19]], Color("e6efe2"))
		"pie_apple", "pie_pumpkin":
			var fill := Color("d98a3a") if it == "pie_apple" else Color("d9661f")
			Treat._lathe(n, [[.0, .075], [.15, .075], [.165, .095], [.195, .085], [.20, .065], [.155, .0], [.0, .0]], Color("d49a52")); Treat._lathe(n, [[.0, .082], [.150, .078], [.150, .07]], fill)
			for k in 3: for s in [0, 1]: part(n, box(.29 - .06 * absf(k - 1), .012, .026), Vector3((k - 1) * .085 if s else 0.0, .088 + .006 * s, 0.0 if s else (k - 1) * .085), Treat._mat(Color("e7b56c")), Vector3(0, PI / 2 if s else 0.0, 0))
		"honey_cake":
			for k in 5: Treat._lathe(n, [[.0, .042], [.15, .042], [.158, .036], [.158, .008], [.15, .0], [.0, .0]] if k % 2 == 0 else [[.0, .03], [.146, .03], [.146, .0], [.0, .0]], Color("b9793a") if k % 2 == 0 else Color("f2e2bd")); n.get_child(k).position.y = .034 * k
			_egg(n, Vector3(0, .175, 0), "e8a32c", .55)
		"cookie":
			for k in 4: var a := k * 1.7; Treat._lathe(n, [[.0, .026], [.05, .024], [.062, .012], [.055, .0], [.0, .0]], Color("cf9a55")); n.get_child(k).position = Vector3(cos(a) * .06, .02 * k, sin(a) * .06)
		"carrot", "apple", "millet":
			for k in 3:
				var t := Treat.make({"carrot": "tr_carrot", "apple": "tr_apple"}.get(it, "tr_hay")); n.add_child(t); t.scale = Vector3.ONE * 1.7; t.position = Vector3((k - 1) * .11, .06, .03 * (k % 2)); t.rotation = Vector3(PI / 2 if it != "apple" else .2, k * .5, 0)
		"pumpkin": var p := Env.make("pumpkin_3"); n.add_child(p); p.scale = Vector3.ONE * .42
		"sunflower":
			for k in 3:
				var h := Node3D.new(); n.add_child(h); h.position = Vector3((k - 1) * .13, .03, .04 * (k % 2)); h.rotation = Vector3(.5, 0, (k - 1) * -.2)
				Treat._lathe(h, [[.0, .03], [.045, .026], [.05, .0]], Color("5b3a20"), 12)
				for j in 10: Treat._leaf(h, Vector3(cos(j * TAU / 10) * .04, .012, sin(j * TAU / 10) * .04), Vector3(cos(j * TAU / 10) * .07, .008, sin(j * TAU / 10) * .07), .018, Color("f0b429"))
	return n
static func _egg(n: Node3D, at: Vector3, col := "f4e3cb", k := 1.0) -> void:
	Treat._lathe(n, [[.0, .10], [.018, .096], [.034, .078], [.042, .05], [.037, .02], [.020, .003], [.0, .0]].map(func(q): return [q[0] * k, q[1] * k]), Color(col), 14); n.get_child(-1).position = at

# ---------- постройки, зовёт мир ----------
static func raise(id: String, w, n: Node3D, tag: String, fresh: bool) -> Vector2:
	var c := Vector2.ZERO
	match id:
		"oven":
			c = Layout.OVEN; var o := Node3D.new(); n.add_child(o); o.position = Vector3(c.x, w.ground(c.x, c.y), c.y); o.name = "oven"; var st := mat("Stone", "b3a290"); var clay := mat("Plaster", "d9a87c"); var brick := mat("Brick", "b4603f")
			part(o, tube(.98, 1.05, .72, 24), Vector3(0, .36, 0), st); part(o, tube(1.06, 1.06, .09, 24), Vector3(0, .745, 0), brick)
			part(o, ball(.92, .98, true), Vector3(0, .77, -.06), clay); part(o, tube(.15, .19, .95, 14), Vector3(0, 1.85, -.42), clay); part(o, tube(.22, .20, .10, 14), Vector3(0, 2.33, -.42), brick)
			part(o, tube(.41, .41, .36, 24), Vector3(0, 1.08, .74), brick, Vector3(PI / 2, 0, 0)); part(o, box(.98, .10, .55), Vector3(0, .79, .92), st)
			part(o, tube(.30, .30, .02, 24), Vector3(0, 1.08, .925), mat("Soil", "2b1a16"), Vector3(PI / 2, 0, 0))
			var g := part(o, tube(.25, .25, .02, 24), Vector3(0, 1.04, .932), null, Vector3(PI / 2, 0, 0)); g.name = "ember"; g.visible = false; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var gm := StandardMaterial3D.new(); gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; gm.albedo_color = Color("ff9a3c"); g.material_override = gm
			w.item(n, "firewood", c + Vector2(-1.75, -.5), PI / 2 - .2, .34); w.item(n, "crate", c + Vector2(1.55, .35), .25, 1.0); w.item(n, "bucket", c + Vector2(1.5, -.65)); w.item(n, "flowers_a", c + Vector2(-1.5, 1.1), 0, .8)
			for q in [[1.45, .3, "flour"], [1.68, .42, "egg"]]: var t := thing(q[2]); n.add_child(t); t.position = Vector3(c.x + q[0], .76, c.y + q[1])
			if fresh: Obstacles.add_circle(c, 1.08, false, tag); Obstacles.add_circle(c + Vector2(1.55, .35), .5, false, tag); Obstacles.add_circle(c + Vector2(-1.75, -.5), .6, false, tag)
		"stall_gate":
			c = Layout.STALL; w.item(n, "stall", c); w.item(n, "crate", c + Vector2(2.0, .7), .3, .8); w.item(n, "flowers_b", c + Vector2(-1.9, 1.2), 0, .8)
			var tin := thing("jar"); tin.scale = Vector3.ONE * 1.2; n.add_child(tin); tin.name = "tin"
			if fresh: Obstacles.add_rect(c, Vector2(1.5, 1.0), 0, false, tag); Obstacles.add_circle(c + Vector2(2.0, .7), .4, false, tag)
		"wash":
			c = Layout.WASH
			for q in [[-1.2, -1.9, "trough", 0.0, 1.0], [1.0, -1.9, "trough", 0.0, 1.0], [2.7, -2.0, "barrel", 0.0, 1.05], [3.4, -1.4, "bucket", .4, 1.0], [-2.7, -1.6, "bucket", 0.0, 1.0], [-3.5, -2.1, "flowers_a", 0.0, .9]]: w.item(n, q[2], c + Vector2(q[0], q[1]), q[3], q[4])
			for k in 2: var dm: ShaderMaterial = w.water_mats[1].duplicate(); dm.set_shader_parameter("puddle", 6.0); part(n, _disc(1.0), Vector3(c.x + [-1.2, 1.0][k], .50, c.y - 1.9), dm, Vector3.ZERO, Vector3(.80, 1, .30))
			for q in [[-.4, "e98ca0"], [.1, "f3e6c8"], [.55, "8fbfd0"]]: part(n, ball(.09), Vector3(c.x + 2.7 + q[0] * .45, 1.0, c.y - 1.95), Treat._mat(Color(q[1])), Vector3.ZERO, Vector3(1.2, .8, 1))
			if fresh: Obstacles.add_rect(c + Vector2(-.1, -1.9), Vector2(2.1, .45), 0, false, tag); Obstacles.add_circle(c + Vector2(2.7, -2.0), .42, false, tag)
		"jumps":
			c = Layout.JUMPS[1]
			for k in 4:
				var p: Vector2 = Layout.JUMPS[k]
				match k:
					1: for s in [-1.45, 0.0, 1.45]: w.item(n, "hay_bale", p + Vector2(0, s), PI / 2 + .05 * s, .82)
					3: for q in [[0.0, .0], [.42, .0], [.21, .34]]: w.item(n, "log", p + Vector2(q[0] - .2, 0), PI / 2, .92, q[1])
					_: for s in [-1.05, 1.05]: w.item(n, "barrier", p + Vector2(0, s), PI / 2, 1.0)
				for s in [-2.5, 2.5]: w.item(n, "pumpkin_2" if k % 2 else "flowers_b", p + Vector2(0, s), k, .8)
				if fresh: Obstacles.add_rect(p, Vector2(.28, 2.15), 0, true, tag)
			w.item(n, "board_sign", Vector2(8.4, 15.6), .3, .8); if fresh: Obstacles.add_circle(Vector2(8.4, 15.6), .35, false, tag)
		"pond":
			c = Layout.POND; var wm: ShaderMaterial = w.water_mats[1].duplicate(); wm.set_shader_parameter("puddle", 5.0); var r := 2.9
			part(n, _disc(r), Vector3(c.x, .045, c.y), wm).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for k in 19: var a := k * TAU / 19 + .1; w.item(n, ["rock_c", "rock_a", "rock_c"][k % 3], c + Vector2(cos(a), sin(a)) * (r + .12), k * 1.9, [.72, .5, .85][k % 3], -.05)
			for q in [[-2.3, -2.2, "reeds", .75], [-1.2, -2.9, "reeds", .6], [2.5, -1.9, "reeds", .7], [-3.7, .9, "flowers_b", .9], [3.6, 1.3, "flowers_a", .9], [-3.4, -1.9, "bush_flowers", .7], [1.0, -3.7, "bush_flowers", .8]]: w.item(n, q[2], c + Vector2(q[0], q[1]), q[0], q[3])
			for q in [[.9, .8, .30], [1.35, .55, .22], [-1.3, -.7, .26]]: part(n, tube(q[2], q[2], .015, 16), Vector3(c.x + q[0], .065, c.y + q[1]), Treat._mat(Color("6f9a4a"))) # кувшинки
			part(n, ball(.10, .12, true), Vector3(c.x + .9, .075, c.y + .8), Treat._mat(Color("f3c9cf")))
			w.item(n, "bench", c + Vector2(-4.6, 1.6), PI / 2 + .3, 1.0)
			if fresh: Obstacles.add_circle(c, r + .15, false, tag); Obstacles.add_circle(c + Vector2(-4.6, 1.6), .6, false, tag)
			for m in w.turf.mats: m.set_shader_parameter("mow", Vector3(c.x, c.y, r))
		"swing":
			c = Layout.SWING; var wd := mat("Wood", "9a6a42"); w.item(n, "tree_a", c + Vector2(-.3, -2.6), 1.2, 1.0); w.item(n, "flowers_a", c + Vector2(2.0, -.9), 0, .8); w.item(n, "flowers_b", c + Vector2(-2.1, .5), 0, .8)
			for s in [-1.0, 1.0]: for z in [-1.0, 1.0]: part(n, tube(.07, .085, 2.95, 10), Vector3(c.x + 1.25 * s, 1.38, c.y + .38 * z), wd, Vector3(-.26 * z, 0, 0))
			part(n, tube(.085, .085, 3.0, 12), Vector3(c.x, 2.74, c.y), wd, Vector3(0, 0, PI / 2))
			var v := Node3D.new(); v.name = "sw"; n.add_child(v); v.position = Vector3(c.x, 2.72, c.y); var rope := mat("Hay", "c9a467")
			for s in [-.33, .33]: part(v, tube(.018, .018, SEAT, 6), Vector3(s, -SEAT * .5, 0), rope)
			part(v, box(.80, .05, .30), Vector3(0, -SEAT, 0), wd)
			if fresh: for s in [-1.25, 1.25]: Obstacles.add_circle(c + Vector2(s, 0), .3, false, tag)
			if fresh: Obstacles.add_circle(c + Vector2(-.3, -2.6), .45, false, tag)
	return c
const SEAT := 2.24
static func _disc(r: float) -> ArrayMesh: # круг воды: UV.y от середины к краю
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 32:
		for v in [[0.0, 0.0], [TAU * i / 32, 1.0], [TAU * (i + 1) / 32, 1.0]]:
			st.set_normal(Vector3.UP); st.set_uv(Vector2(v[0] * r, v[1])); st.set_uv2(Vector2(r, 0)); st.add_vertex(Vector3(cos(v[0]) * r * v[1], 0, sin(v[0]) * r * v[1]))
	return st.commit()

# ---------- что сегодня лежит, плавает и светится ----------
var _nest := []              # [место, узел]
var _shelf := []
var _jars := []
var _ducks := []
var _flies := []             # {n, a, r, h, s, got}
var _smoke: CPUParticles3D
func today() -> void:
	for a in [_nest.map(func(q): return q[1]), _shelf, _jars, _ducks.map(func(q): return q.n), _flies.map(func(q): return q.n)]: for n in a: if is_instance_valid(n): n.queue_free()
	_nest = []; _shelf = []; _jars = []; _ducks = []; _flies = []
	if Game.built("hens") and y().get("laid", false): _lay()
	_goods(); _lights()
	if Game.built("pond"):
		for k in 4:
			var d := Env.make("duck"); add_child(d); var ap = d.find_children("*", "AnimationPlayer", true, false)
			d.scale = Vector3.ONE * (1.0 if k < 2 else .62); _ducks.append({"n": d, "p": Vector2(cos(k * 1.6), sin(k * 1.6)) * 1.2, "yaw": k * 1.9, "ph": k * 2.1, "eat": 0.0, "ap": ap[0] if ap.size() > 0 else null})
func _lay() -> void: # гнёзда в траве: каждое утро в других местах вокруг курятника
	var r := RandomNumberGenerator.new(); r.seed = int(Game.s.day) * 977 + 13
	for k in 3:
		for tries in 40:
			var a := r.randf() * TAU; var p: Vector2 = Layout.HENS + Vector2(cos(a), sin(a)) * r.randf_range(3.4, 9.5)
			if Obstacles.blocked(p, .55) or Layout.GARDEN.grow(.8).has_point(p) or main.world.kind(p.x, p.y) in ["road", "water", "wood"] or Layout.PADDOCK.grow(.6).has_point(p) or _nest.any(func(q): return q[0].distance_to(p) < 4.0): continue
			var n := Node3D.new(); add_child(n); n.position = Vector3(p.x, main.world.ground(p.x, p.y), p.y); Treat._lathe(n, [[.30, .0], [.29, .09], [.22, .13], [.17, .08], [.10, .045], [.0, .04]], Color("b8873c"), 18); for q in 14: Treat._leaf(n, Vector3(cos(q * .45) * .2, .11, sin(q * .45) * .2), Vector3(cos(q * .45 + .5) * .36, .10 + .05 * (q % 3), sin(q * .45 + .5) * .36), .022, Color("d9b25c")); part(n, ball(.21, .13), Vector3(0, .035, 0), Treat._mat(Color("c99a48"))); var e := thing("egg1"); e.name = "egg"; e.scale = Vector3.ONE * 1.5; e.position = Vector3(0, .085, .02); e.rotation.z = .25; n.add_child(e)
			n.visible = not _took(k); _nest.append([p, n]); break
func _took(k: int) -> bool: return Array(y().get("eggs", [])).any(func(q): return int(q) == k)
func _goods() -> void: # товар на прилавке
	for n in _shelf: if is_instance_valid(n): n.queue_free()
	_shelf = []; if not Game.built("stall_gate"): return
	var st: Array = y().get("stall", [])
	for k in st.size():
		var n := thing(st[k].it); add_child(n); n.position = Vector3(Layout.STALL.x - .75 + .62 * k, COUNTER, Layout.STALL.y + .55); n.scale = Vector3.ONE * 1.25; _shelf.append(n)
	var tin = main.world.built.get("stall_gate"); if tin: tin.get_node("tin").position = Vector3(Layout.STALL.x + 1.1, COUNTER, Layout.STALL.y + .6)
const COUNTER := .98
func _lights() -> void: # баночки со светлячками вокруг прудика
	for n in _jars: if is_instance_valid(n): n.queue_free()
	_jars = []; if not Game.built("pond"): return
	for k in int(y().get("jars", 0)):
		var a := k * TAU / 8 + .55; var p := Layout.POND + Vector2(cos(a), sin(a)) * 3.5; var n := thing("jar"); add_child(n); n.position = Vector3(p.x, 0, p.y); n.scale = Vector3.ONE * 1.5
		var h: MeshInstance3D = main.world._halo(); h.name = "glow"; h.position = Vector3(0, .12, 0); h.scale = Vector3.ONE * .30; h.mesh.material.billboard_keep_scale = true; h.mesh.material.albedo_color = Color(.95, .85, .25); n.add_child(h); _jars.append(n)
func _swarm() -> void:
	if _flies.size() > 0 or int(y().get("jars", 0)) >= 8 or int(y().get("flew", 0)) == int(Game.s.day): return
	for k in 7:
		var h: MeshInstance3D = main.world._halo(); add_child(h); h.scale = Vector3.ONE * .16; h.mesh.material.billboard_keep_scale = true; h.mesh.material.albedo_color = Color(.98, .92, .35); _flies.append({"n": h, "a": k * .9, "r": 3.9 + .5 * (k % 5), "s": (.16 + .05 * (k % 3)) * (1 if k % 2 else -1), "ph": k * 1.7, "got": false})

# ---------- места, где можно что-то сделать ----------
func add_spots() -> void:
	for k in 3: main.spot(func(): return _nest[k][0] if k < _nest.size() and not _took(k) and is_instance_valid(_nest[k][1]) else FAR, 1.7, .8, func(): return "Гнёздышко", func(): return [["act1", "Взять яйцо", func(): _egg_take(k)]])
	_at("hives", Layout.HIVES + Vector2(0, 1.5), 2.2, 1.7, func(): return "Пасека", func(): return [["act1", "Собрать мёд", _honey]] if y().get("honey", false) and not main.player.horse else [])
	_at("mill", Layout.MILL + Vector2(-.3, 2.5), 2.0, 2.2, func(): return "Ветряк", func(): return [["act1", "Смолоть муку", _grind]] if not main.player.horse else [])
	_at("oven", Layout.OVEN + Vector2(0, 1.5), 1.9, 2.0, _oven_name, _oven_acts)
	_at("stall_gate", Layout.STALL + Vector2(0, 1.5), 2.3, 2.6, func(): return "Прилавок", _stall_acts)
	_at("wash", Layout.WASH + Vector2(0, -.9), 2.8, 1.8, func(): return "Мойка", func(): return [["act1", "Помыть табун", wash]] if not main.player.horse and not y().get("washed", false) else [])
	_at("jumps", Vector2(8.4, 16.6), 1.9, 2.0, func(): return "Барьеры" if float(y().get("best", 0)) == 0 else "Лучшее время: %.1f с" % float(y().best), func(): return [["act1", "Как проехать", func(): Game.toast.emit("Верхом, четыре барьера подряд, с любого края. Прыжок: пробел", "jumps")]])
	_at("pond", Layout.POND + Vector2(0, 3.2), 3.2, 1.0, func(): return "Прудик", func(): return [["act1", "Покормить уток", _duck_feed]] if not main.player.horse and not Game.is_evening() and not y().get("ducks", false) else [])
	main.spot(func(): var f := _near_fly(); return FAR if f.is_empty() else Vector2(f.n.position.x, f.n.position.z), 1.9, 1.9, func(): return "Светлячок", func(): return [["act1", "Поймать в ладошки", _catch]])
	_at("swing", Layout.SWING + Vector2(0, .5), 1.7, 1.3, func(): return "Качели", func(): return [["act1", "Покачаться", swing]] if not main.player.horse else [])
func _at(id: String, p: Vector2, r: float, h: float, name: Callable, acts: Callable) -> void: main.spot(func(): return p if Game.built(id) and not riding and not washing else FAR, r, h, name, acts)
func tracker() -> Array:
	var r := []
	if not _run.is_empty(): return [{"t": "Барьеры: %d из 4" % int(_run.n), "h": "Дальше по порядку, не останавливайся", "p": Layout.JUMPS[_run.i]}]
	if int(y().get("tin", 0)) > 0: r.append({"t": "Выручка в жестянке", "h": "Прилавок у ворот опустел за ночь", "p": Layout.STALL + Vector2(0, 1.5)})
	if _ready_now(): r.append({"t": "Достань из печи: %s" % Game.ITEMS[y().bake.it].name.to_lower(), "h": "Пахнет на всё ранчо", "p": Layout.OVEN + Vector2(0, 1.5)})
	if y().get("honey", false): r.append({"t": "Соты полные", "h": "Мёд ждёт на пасеке", "p": Layout.HIVES + Vector2(0, 1.5)})
	return r

# --- яйца, мёд, мука ---
func _egg_take(k: int) -> void:
	var e: Array = y().get("eggs", []); e.append(k); y()["eggs"] = e; var node: Node3D = _nest[k][1]; var egg: Node3D = node.get_node("egg"); var ch := Chores.new(main); await ch.approach(_nest[k][0], .6)
	var up := func(): if is_instance_valid(egg): var g := egg.duplicate(); main.add_child(g); g.global_transform = egg.global_transform; egg.visible = false; ch.lift(g, .75, .3, .8)
	var got := func(): Sound.play("harvest_pop", -5); Game.give("egg"); Game.deed(.008)
	if main.player.horse: await ch.saddle(node.global_position + Vector3(0, .1, 0), 1.7, [[.45, up], [1.05, got]])
	else: await ch.move("pickup", 1.0, 1.3, [[.7, up], [1.15, got]])
	if Array(y().get("eggs", [])).size() == 3: Game.toast.emit("Все три нашлись. Куры делают вид, что прятали не они", "hen")
	await main.get_tree().create_timer(2.0, false).timeout
	if is_instance_valid(node): var t := node.create_tween(); t.tween_property(node, "scale", Vector3.ONE * .01, .5); t.tween_callback(node.hide)
func _honey() -> void:
	y()["honey"] = false; var ch := Chores.new(main); await ch.approach(Layout.HIVES + Vector2(0, .1), 1.15); var at := Vector3(Layout.HIVES.x, .9, Layout.HIVES.y)
	main._burst(at, 12, Color("5a4420"), .07, .7, 2.2, main.shape_tex("dot"), .05); Sound.play("scratch", -16)
	await ch.move("pickup", .8, 1.7, [[1.0, func(): Sound.play("harvest_pop", -5); main._burst(at, 8, Color("f0b43a"), .12, .8, 1.1, main.shape_tex("dot"), -.6)], [1.4, func(): Game.give("honey"); Game.deed(.02)]])
	Game.toast.emit("Пчёлы пожужжали и решили, что тебе можно", "hive")
func _grind() -> void:
	var n := mini(3, Game.count("millet") / 2)
	if n < 1: Game.toast.emit("На мешочек муки нужно два пшена. Оно растёт на грядках", "millet"); return
	Game.take("millet", n * 2); var ch := Chores.new(main); await ch.approach(Layout.MILL + Vector2(-.3, 1.2), 1.2); var at: Vector3 = main.player.position + Vector3(main.player.fwd().x, .9, main.player.fwd().y) * Vector3(.6, 1, .6)
	await ch.move("plant", .9, 2.0, [[.5, func(): Sound.play("scratch", -10)], [1.1, func(): main._burst(at, 16, Color(1, .98, .92, .8), .35, .7, 1.4, main.shape_tex("dot"), .1); Sound.play("scratch", -9)], [1.7, func(): Sound.play("harvest_pop", -5); Game.give("flour", n); Game.deed(.015)]])

# --- печь ---
func _ready_now() -> bool: var b: Dictionary = y().get("bake", {}); return not b.is_empty() and float(b.t) <= 0
func _oven_name() -> String:
	var b: Dictionary = y().get("bake", {}); return "Летняя печь" if b.is_empty() else ("Готово" if _ready_now() else "Печётся: %s" % Game.ITEMS[b.it].name.to_lower())
func _oven_acts() -> Array:
	if main.player.horse: return []
	if _ready_now(): return [["act1", "Достать", _take_out]]
	if Dictionary(y().get("bake", {})).is_empty(): return [["act1", "Испечь", _bake_ask]] if int(y().get("baked", 0)) < BAKES else [["act1", "Погреть руки", func(): Game.toast.emit("Печь отдыхает до утра. Но греет с удовольствием", "oven")]]
	return [["act1", "Принюхаться", func(): Game.toast.emit(["Ещё чуть-чуть. Терпение тоже ингредиент", "Корочка только думает, стать ли золотой", "Бублик уже сидит рядом и очень старается не дышать" if not Game.s.dog.is_empty() else "Даже ветер притих, чтобы не мешать"].pick_random(), "oven")]]
static func can(id: String) -> bool:
	for k in RECIPES[id].need: if Game.count(k) < RECIPES[id].need[k]: return false
	return true
func _bake_ask() -> void:
	Sound.play("ui_open", -4); var r: Variant = await main.ui.show_screen("bake")
	if r != null and can(str(r)): bake(str(r))
func bake(id: String) -> void:
	for k in RECIPES[id].need: Game.take(k, RECIPES[id].need[k])
	y()["bake"] = {"it": id, "n": RECIPES[id].n, "t": BAKE_TIME}; y()["baked"] = int(y().get("baked", 0)) + 1
	var ch := Chores.new(main); await ch.approach(Layout.OVEN + Vector2(0, .6), .85); var t := thing(id); t.scale = Vector3.ONE * .9; main.add_child(t); t.global_position = Vector3(Layout.OVEN.x, 1.0, Layout.OVEN.y + 1.35)
	await ch.move("give" if main.player.ap.has_animation("give") else "pickup", .9, 1.4, [[.4, func(): var w := t.create_tween(); w.tween_property(t, "position:z", Layout.OVEN.y + .85, .7).set_trans(Tween.TRANS_SINE); w.tween_callback(t.queue_free)], [1.0, func(): Sound.play("plant", -8)]])
	Game.toast.emit("Теперь можно погулять. Печь позовёт запахом", "oven"); Game.deed(.02); Game.save()
func _take_out() -> void:
	var b: Dictionary = y().bake; y()["bake"] = {}; var ch := Chores.new(main); await ch.approach(Layout.OVEN + Vector2(0, .6), .85); var t := thing(b.it); main.add_child(t); t.global_position = Vector3(Layout.OVEN.x, .87, Layout.OVEN.y + .8)
	main._burst(t.position + Vector3(0, .2, 0), 8, Color(1, 1, 1, .5), .5, .8, 1.5, main.shape_tex("dot"), .4)
	await ch.move("give" if main.player.ap.has_animation("give") else "pickup", .9, 1.6, [[.3, func(): t.create_tween().tween_property(t, "position", t.position + Vector3(0, .25, .55), .5).set_trans(Tween.TRANS_SINE)], [1.0, func(): ch.lift(t, .6, .3, .9); Sound.play("quest_done", -8)], [1.3, func(): Game.give(b.it, int(b.n))]])
	if not Game.flag("h_pie") and b.it in PIES: Game.set_flag("h_pie"); Game.toast.emit("Пирогом можно угостить соседа. Просто поговори с ним", b.it)
	main.hearts(main.player.position + Vector3(0, 1.7, 0), 3); Game.save()

# --- прилавок ---
func _stall_acts() -> Array:
	var a := []; var st: Array = y().get("stall", [])
	if int(y().get("tin", 0)) > 0: a.append(["act1", "Забрать выручку", _tin])
	elif st.size() < 3: a.append(["act1", "Выложить товар", _put])
	if st.size() > 0: a.append(["act2", "Убрать обратно", _back])
	return a
func _put() -> void:
	var have := ["pie_apple", "pie_pumpkin", "honey_cake", "honey", "pumpkin", "sunflower", "carrot", "millet", "cookie", "egg", "apple", "flour"].filter(func(k): return Game.count(k) > 0)
	if have.is_empty(): Game.toast.emit("Нечего выложить. Прохожие любят пироги, мёд и всё с грядок", "stall"); return
	have = have.filter(func(k): return not y().get("stall", []).any(func(q): return q.it == k))
	if have.is_empty(): Game.toast.emit("Такое на прилавке уже есть. Добавь что-нибудь другое", "stall"); return
	var it: String = await main.ui.pick_item(have, "Что выложить? Утром возьмут на четверть дороже")
	if it == "" or Game.count(it) < 1: return
	var n := mini(5, Game.count(it)); Game.take(it, n); var st: Array = y().get("stall", []); st.append({"it": it, "n": n}); y()["stall"] = st
	if not main.player.horse: await Chores.new(main).move("pickup", 1.2, .9, [[.5, func(): _goods(); Sound.play("plant", -8)]])
	else: _goods(); Sound.play("plant", -8)
	Game.toast.emit("На прилавке: %s, %d шт." % [Game.ITEMS[it].name.to_lower(), n], it); Game.deed(.01)
func _back() -> void:
	var st: Array = y().stall; var q: Dictionary = st.pop_back(); _goods(); Game.give(q.it, int(q.n))
func _tin() -> void:
	var n := int(y().tin); y()["tin"] = 0; Game.earn(n); main.sparkle(Vector3(Layout.STALL.x + 1.1, 1.3, Layout.STALL.y + .6)); main.talking = true; await main.say("", NOTES[int(y().get("note", 0)) % NOTES.size()], ["Приятно"]); main.talking = false

# --- мойка: весь табун в пене ---
func wash() -> void:
	if washing or main.home_why() != "": return
	washing = true; main.talking = true; var pl: Player = main.player; var c := Layout.WASH; await main.ui.fade(1, .5)
	var ids: Array = main.horses.keys(); ids.sort_custom(func(a, b): return Game.dirt(main.horses[a].data) > Game.dirt(main.horses[b].data)); var row := ids.slice(0, 5); var was := {}
	for k in row.size():
		var h: HorseActor = main.horses[row[k]]; was[row[k]] = [h.mode, h.pos2()]; h.mode = "still"; h.speed = 0; h.air = 0; h.yaw = [.35, -.25, .15, -.35, .3][k]; h.place(c + Vector2((k - (row.size() - 1) * .5) * 2.0, .9)); h.look_to = 0
	pl.busy = 999; pl.speed = 0; pl.place(c + Vector2(-(row.size() - 1) * .5 * 2.0 - 1.5, 1.6)); pl.yaw = .9; pl.rotation.y = pl.yaw; pl._clip = ""; pl.clip("water"); pl.tool = Env.make("bucket"); pl.tool_bone.add_child(pl.tool)
	main.view = {"eye": Vector3(c.x + .8, 3.0, c.y + 9.2), "at": Vector3(c.x - .2, 1.05, c.y + .4), "fov": 42}
	var lines := ["Пена летит во все стороны, и никто не против.", "%s фыркает и требует ещё." % main.horses[row[0]].data.name]; var cap: Label = main.rest._caption(main.ui); main.ui.hud.visible = false; cap.text = lines[0]; cap.create_tween().tween_property(cap, "modulate:a", 1.0, .8)
	var foam := []
	for id in row: # клочки пены держатся на спине и сползают
		var h: HorseActor = main.horses[id]
		for k in 26: var b := part(h, ball(.075 + .028 * (k % 4), .12 + .04 * (k % 4)), Vector3(sin(k * 2.4) * .25, 1.50 - .10 * absf(sin(k * 2.4)) - .04 * (k % 3), -.60 + k * .043) * (.75 if h.foal else 1.0), Treat._mat(Color("fbf7ee") if k % 5 else Color("e4eef0"))); b.scale = Vector3.ONE * .01; foam.append(b); b.create_tween().tween_property(b, "scale", Vector3.ONE, .4 + .05 * k).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sound.play("water_pour", -6); await main.ui.fade(0, .6); var t := 0.0; var beat := 0.0; var n := 0; _skip = false; var dirty := {}
	for id in ids: dirty[id] = Game.dirt(main.horses[id].data)
	while t < 8.5:
		await get_tree().process_frame; var dt := get_process_delta_time(); t += dt * (5.0 if _skip else 1.0); beat -= dt
		for id in ids: main.horses[id].data["dirt"] = dirty[id] * (1 - smoothstep(1.0, 5.5, t))
		if beat <= 0:
			beat = .42; var h: HorseActor = main.horses[row[n % row.size()]]; var p := h.position + Vector3(randf_range(-.4, .4), 1.7, randf_range(-.3, .5)); main._burst(p, 9, Color("fffdf4"), .20, 1.5, 1.2, main.shape_tex("dot"), -1.6); main._burst(p, 7, Color("a9d6e6"), .10, 2.4, .8, main.shape_tex("dot"), -6.0)
			if n % 3 == 0: Sound.play("splash", -13, .2)
			if n % 5 == 2: Sound.play("snort", -11, .2); h.look_to = [-.5, .5].pick_random()
			n += 1
			if n == 10: cap.text = lines[1]
		if t > 5.8 and foam.size() > 0:
			for b in foam: if is_instance_valid(b): var w: Tween = b.create_tween().set_parallel(); w.tween_property(b, "position:y", b.position.y - .5, 1.1); w.tween_property(b, "scale", Vector3.ONE * .01, 1.1); w.chain().tween_callback(b.queue_free)
			foam = []; Sound.play("water_pour", -5); Sound.notes(-6)
			for id in row: main.sparkle(main.horses[id].position + Vector3(0, 1.6, 0)); main.hearts(main.horses[id].position + Vector3(0, 2.1, 0), 3)
	await main.ui.fade(1, .5); cap.get_parent().queue_free(); main.ui.hud.visible = true; main.view = {}; if pl.tool: pl.tool.queue_free(); pl.tool = null
	for b in foam: if is_instance_valid(b): b.queue_free()
	for id in ids:
		var d: Dictionary = main.horses[id].data; d["dirt"] = 0.0; if not d.groomed: d.groomed = true; Game.add_trust(int(d.id), 4); Game.add_xp(int(d.id), 6)
	for id in was: var h: HorseActor = main.horses[id]; h.look_to = 0; h.mode = was[id][0]
	y()["washed"] = true; pl.busy = 0; pl._clip = ""; pl.clip("idle"); pl.place(Obstacles.solve(c + Vector2(-(row.size() - 1) * .5 * 2.0 - 1.5, 2.2), .32)); main._look = pl.wpos(); Game.deed(.04); washing = false; Game.save(); await main.ui.fade(0, .5); main.talking = false
	Game.toast.emit("Весь табун блестит. До первой лужи", "wash")

# --- барьеры ---
var _run := {}
var _px := 0.0
func _jumps(dt: float) -> void:
	var h: HorseActor = main.player.horse
	if h == null or h.mode != "ridden" or main.race.on:
		if not _run.is_empty(): _run = {}; Game.changed.emit()
		return
	var p := h.pos2(); var from := _px; _px = p.x
	if not _run.is_empty():
		_run.t += dt
		if _run.t > 45 or p.distance_to(Layout.JUMPS[_run.i]) > 24: _run = {}; Game.changed.emit(); return
	if absf(p.x - from) > 4: return
	for k in 4:
		var j: Vector2 = Layout.JUMPS[k]; if (from - j.x) * (p.x - j.x) > 0 or from == p.x: continue
		var dir := 1 if p.x > from else -1; var over: bool = absf(p.y - j.y) < 2.4 and h.air > .05
		if not over:
			if not _run.is_empty() and k == _run.i and dir == _run.d and absf(p.y - j.y) < 9: _run = {}; Game.toast.emit("Мимо барьера. Не беда, начни с любого края", "jumps"); Game.changed.emit()
			continue
		if (k == 0 and dir == 1) or (k == 3 and dir == -1): _run = {"i": k + dir, "d": dir, "t": 0.0, "n": 1}
		elif not _run.is_empty() and k == _run.i and dir == _run.d: _run.n += 1; _run.i += dir
		else: continue
		main._burst(Vector3(p.x, 1.6, p.y), 10, Color("fff0b0"), .2, 1.4, .9, main.shape_tex("dot"), .1); Sound.play("coin", -16 + _run.n, .0)
		if _run.n == 4: _done()
		Game.changed.emit(); return
func _done() -> void:
	var t: float = _run.t; _run = {}; var best := float(y().get("best", 0)); var n := int(y().get("rides", 0)); var d: Dictionary = main.player.horse.data; y()["rides"] = n + 1
	if n < RIDES: Game.add_xp(int(d.id), 24 if n == 0 else 12); Game.deed(.025)
	Sound.play("quest_done", -6); main.confetti(main.player.wpos()) if best == 0 or t < best else main.sparkle(main.player.wpos() + Vector3(0, 2, 0))
	if best == 0 or t < best: y()["best"] = t; Game.toast.emit(("Чисто! %.1f секунды" if best == 0 else "Новое лучшее время: %.1f секунды") % t, "jumps")
	else: Game.toast.emit("Чисто! %.1f секунды, лучшее %.1f" % [t, best], "jumps")
	if n == RIDES: Game.toast.emit("%s уже всему научилась на сегодня. Дальше просто для радости" % d.name, "horseshoe")

# --- прудик ---
func _duck_feed() -> void:
	var it := "millet" if Game.count("millet") > 0 else ("flour" if Game.count("flour") > 0 else "")
	if it == "": Game.toast.emit("Уткам бы пшена. Горсточку, они не жадные", "millet"); return
	Game.take(it); y()["ducks"] = true; var ch := Chores.new(main); var pl: Vector2 = main.player.pos2(); await ch.approach(Layout.POND + (pl - Layout.POND).normalized() * 2.6, .8); var at: Vector2 = Layout.POND + (main.player.pos2() - Layout.POND).normalized() * 1.7
	await ch.move("plant", .9, 1.6, [[.6, func(): for k in 3: main._burst(Vector3(at.x, .7, at.y), 8, Color("e8c667"), .06, .8, .7, main.shape_tex("dot"), -5.0)], [.9, func(): Sound.play("splash", -16, .2); for d in _ducks: d.eat = 9.0; d.to = at - Layout.POND + Vector2(randf_range(-.5, .5), randf_range(-.4, .4))]])
	Game.deed(.02); main._later(1.6, func(): main.hearts(Vector3(at.x, .6, at.y), 4); Sound.notes(-8)); Game.toast.emit("Утки сплылись. Самая маленькая успела первой", "pond")
func _near_fly() -> Dictionary:
	if riding or washing or main.player.horse: return {}
	var p: Vector2 = main.player.pos2(); var b := {}; var bd := 1.9
	for f in _flies:
		var d := p.distance_to(Vector2(f.n.position.x, f.n.position.z)); if not f.got and d < bd: bd = d; b = f
	return b
func _catch() -> void:
	var f := _near_fly(); if f.is_empty(): return
	f.got = true; var pl: Player = main.player; pl.face(Vector2(f.n.position.x, f.n.position.z)); var from: Vector3 = f.n.position; var to := pl.position + Vector3(pl.fwd().x * .35, 1.15, pl.fwd().y * .35)
	f.n.create_tween().tween_method(func(w: float): f.n.position = from.lerp(to, w); f.n.scale = Vector3.ONE * (.16 + .10 * w), 0.0, 1.0, .5).set_trans(Tween.TRANS_SINE)
	await Chores.new(main).move("give" if pl.ap.has_animation("give") else "pickup", .8, 1.2, [[.5, func(): Sound.notes(-6)]])
	if is_instance_valid(f.n): var t: Tween = f.n.create_tween(); t.tween_property(f.n, "scale", Vector3.ONE * .01, .4)
	var n := int(y().get("flies", 0)) + 1; y()["flies"] = n
	if n >= 5: y()["flies"] = 0; y()["jars"] = int(y().get("jars", 0)) + 1; _lights(); main.sparkle(_jars[-1].position + Vector3(0, .4, 0)); Sound.play("heart", -6); Game.toast.emit("Баночка засветилась. Крышки нет, но никто не улетает", "jar"); Game.deed(.02)
	else: Game.toast.emit("Светлячков в баночке: %d из 5" % n, "jar")
	if _flies.all(func(q): return q.got): y()["flew"] = int(Game.s.day)
	Game.save()

# --- качели: просто качаться ---
var _skip := false
var _pump := false
var _off := false
var _a := 0.0                # угол и скорость качелей
var _w := 0.0
const SWAY := ["На ветке старый след от верёвки. Кто-то качался здесь и раньше.", "Вниз, и живот щекочет. Вверх, и видно крышу.", "Небо то ближе, то совсем рядом.", "Ветер шумит в ушах, как будто рассказывает.", "С верхней точки видно реку. На секунду, но видно."]
func _input(e: InputEvent) -> void:
	if not riding and not washing: return
	if e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton: get_viewport().set_input_as_handled()
	else: return
	if not e.pressed or e.is_echo(): return
	if washing: _skip = true; return
	if e is InputEventMouseButton or e.is_action("jump"): _pump = true
	elif e is InputEventKey or e is InputEventJoypadButton: _off = true
func swing() -> void:
	if riding or main.home_why() != "": return
	riding = true; _off = false; _pump = false; main.talking = true; var pl: Player = main.player; var v: Node3D = main.world.built["swing"].get_node("sw"); await main.ui.fade(1, .4)
	var c := Vector3(Layout.SWING.x, 0, Layout.SWING.y); pl.busy = 999; pl.speed = 0; pl.air = 0; pl.yaw = 0; pl._clip = ""; pl.clip("sit"); main.view = {"eye": c + Vector3(3.6, 2.0, 6.6), "at": c + Vector3(-.1, 1.75, 0), "fov": 44}
	_a = .10; _w = 0.0; var g := 9.8 / SEAT; var top := 0.0; var cap: Label = main.rest._caption(main.ui); main.ui.hud.visible = false; cap.text = "Пробел в такт, чтобы выше. Любая другая клавиша: слезть"; cap.create_tween().tween_property(cap, "modulate:a", 1.0, .6)
	pl.pose = func():
		var b := v.global_basis
		for s in ["L", "R"]:
			var k := 1.0 if s == "L" else -1.0; Touch.hand(pl.sk, s, v.global_transform * Vector3(.33 * k, -SEAT + .62, .02), b.y, b.x * k, 1.0, .5)
			Touch.turn(pl.sk, pl.sk.find_bone("LowerLeg_" + s), Quaternion(Vector3.RIGHT, clampf(-_w * .45, -.75, .55)))
	var sit := func(): v.rotation.x = -_a; pl.rotation = Vector3(-_a, 0, 0); var o := Basis(Vector3.RIGHT, -_a) * Vector3(0, -SEAT - HIP, -.02); pl.position = v.position + o
	sit.call(); await main.ui.fade(0, .5); var t := 0.0; var line := -1; var acc := 0.0; var was := 0.0; var n := 0
	while true:
		await get_tree().process_frame
		if main.paused: continue
		var dt := get_process_delta_time(); t += dt; acc = minf(acc + dt, .1)
		if _pump: # толчок засчитывается в нижней половине дуги, в сторону движения
			_pump = false
			if absf(_a) < maxf(.22, top * .8): _w += .42 * clampf((1.08 - top) * 1.6, 0.0, 1.0) * (signf(_w) if absf(_w) > .05 else 1.0); Sound.play("jump_whoosh", -20, .1)
		while acc > .004: acc -= .004; _w += (-g * sin(_a) - _w * (.10 if absf(_a) < 1.0 else 1.2)) * .004; _a += _w * .004
		if signf(_w) != signf(was): top = absf(_a); if top < .12: _w += .1
		was = _w; sit.call()
		if top > .85 and n == 0: n = 1; main.confetti(pl.position); Game.toast.emit("Выше ветки! Кажется, было видно реку", "swing")
		var q := int((t - 5.0) / 6.5)
		if t > 5 and q != line: line = q; var tw := create_tween(); tw.tween_property(cap, "modulate:a", 0.0, .5); tw.tween_callback(func(): cap.text = SWAY[line % SWAY.size()]); tw.tween_property(cap, "modulate:a", 1.0, .8)
		main.view.at = c + Vector3(-.1, 1.75 + .12 * absf(_a), .25 * _a)
		if _off and t > .4: break
	await main.ui.fade(1, .35); pl.pose = Callable(); pl.rotation = Vector3.ZERO; pl.busy = 0; pl._clip = ""; pl.clip("idle"); pl.place(Vector2(c.x, c.z + 1.0)); create_tween().tween_property(v, "rotation:x", 0.0, 1.2).set_trans(Tween.TRANS_SINE)
	cap.get_parent().queue_free(); main.ui.hud.visible = true; main.view = {}; main._look = pl.wpos(); if t > 8 and int(y().get("swung", 0)) != int(Game.s.day): y()["swung"] = int(Game.s.day); Game.deed(.02)
	riding = false; await main.ui.fade(0, .4); main.talking = false
const HIP := -.02

# ---------- жизнь двора ----------
func _process(dt: float) -> void:
	if main == null or main.in_title or main.paused: return
	var pl: Vector2 = main.player.pos2()
	if Game.built("oven"): _fire(dt)
	if Game.built("jumps") and not main.talking: _jumps(dt)
	if Game.built("pond") and pl.distance_to(Layout.POND) < 40: _water(dt)
var _hot := false
func _fire(dt: float) -> void:
	var b: Dictionary = y().get("bake", {}); var hot := not b.is_empty()
	if hot and float(b.t) > 0:
		b.t = float(b.t) - dt
		if b.t <= 0: b.t = 0.0; Game.toast.emit("Пахнет на всё ранчо: %s" % Game.ITEMS[b.it].name.to_lower(), b.it); Sound.notes(-6); Game.changed.emit()
	var o = main.world.built.get("oven"); if o == null: return
	if not is_instance_valid(_smoke):
		_smoke = CPUParticles3D.new(); add_child(_smoke); _smoke.position = Vector3(Layout.OVEN.x, 2.5, Layout.OVEN.y - .42); _smoke.amount = 14; _smoke.lifetime = 3.4; _smoke.direction = Vector3(.25, 1, 0); _smoke.spread = 9; _smoke.initial_velocity_min = .4; _smoke.initial_velocity_max = .7; _smoke.gravity = Vector3(.12, .08, 0); _smoke.emitting = false
		var q := QuadMesh.new(); q.size = Vector2(.7, .7); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true; m.albedo_texture = main.shape_tex("dot"); m.albedo_color = Color(1, .97, .92, .5); q.material = m; _smoke.mesh = q
		var cv := Curve.new(); cv.add_point(Vector2(0, .35)); cv.add_point(Vector2(1, 1.6)); cv.max_value = 2; _smoke.scale_amount_curve = cv; var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, .0)); gr.add_point(.15, Color(1, 1, 1, .8)); gr.set_color(gr.get_point_count() - 1, Color(1, 1, 1, 0)); _smoke.color_ramp = gr
	var e: MeshInstance3D = o.get_node("oven/ember"); if e.visible != hot: e.visible = hot; _smoke.emitting = hot
	if hot: e.material_override.albedo_color = Color("ff9a3c").lerp(Color("ffcf6a"), .5 + .5 * sin(Time.get_ticks_msec() * .006) * sin(Time.get_ticks_msec() * .0023))
func _water(dt: float) -> void:
	var tm := Time.get_ticks_msec() * .001
	for d in _ducks:
		var to: Vector2 = d.to if d.eat > 0 else Vector2(cos(tm * .13 + d.ph) * 1.7, sin(tm * .19 + d.ph * 1.7) * 1.6); d.eat = maxf(0, d.eat - dt); var v: Vector2 = to - d.p; var sp := .75 if d.eat > 0 else .28; var going := v.length() > .12
		if going: d.yaw = lerp_angle(d.yaw, atan2(v.x, v.y), 1 - exp(-2.5 * dt)); d.p += Vector2(sin(d.yaw), cos(d.yaw)) * minf(sp, v.length()) * dt
		for o in _ducks: if o != d and o.p.distance_to(d.p) < .55: d.p += (d.p - o.p).normalized() * dt * .5
		d.p = d.p.limit_length(2.25); d.n.position = Vector3(Layout.POND.x + d.p.x, -.05 + .012 * sin(tm * 2 + d.ph), Layout.POND.y + d.p.y); d.n.rotation = Vector3(.55 * maxf(0, sin(tm * 3.1 + d.ph)) if d.eat > 0 and not going else 0.0, d.yaw, 0)
	var night: float = smoothstep(.70, .82, main.world.sun_t)
	for j in _jars: j.get_node("glow").visible = night > .02; j.get_node("glow").scale = Vector3.ONE * (.30 + .03 * sin(tm * 1.7 + j.position.x * 3)) * night
	if night > .3: _swarm()
	elif _flies.size() > 0: for f in _flies: f.n.queue_free(); _flies = []
	for f in _flies:
		if f.got: continue
		var a: float = f.a + tm * f.s; var r: float = f.r + .5 * sin(tm * .7 + f.ph); f.n.position = Vector3(Layout.POND.x + cos(a) * r, 1.15 + .3 * sin(tm * 1.1 + f.ph), Layout.POND.y + sin(a) * r); f.n.scale = Vector3.ONE * (.13 + .05 * sin(tm * 2.3 + f.ph * 3))

# ---------- угостить соседа ----------
const THANKS := {
	"tihon": ["Пирог! А я сижу, уху жду. Ну её, уху.", "Половину сейчас, половину рыбам. Ладно, рыбам крошки.", "Хороший пирог, как хороший день: жалко, что кончается."],
	"asya": ["Ого-о-о! Барон, нельзя! Барон! Ну ладно, корочку.", "Я поделю на всех. Нас пятнадцать, если считать уток.", "У меня теперь щёки как у хомяка. Фпафибо!"],
	"marta": ["С корочкой. Под такой пирог и молчать приятно.", "Этот узор на краю я запомню. Вытку когда-нибудь.", "Чай сам себя не выпьет. Садись."],
	"gordey": ["М-м.", "Ежу дам. Немного. Он заслужил.", "Вкусно. Два раза вкусно."],
	"vera": ["Ах ты, господи, с корочкой! Садись, половина твоя. Нет, больше половины.", "Рецепт знакомый. Так пекли здесь, когда я ещё бегала без сапог.", "Оставлю кусочек на вечер. Кого я обманываю."],
	"arkhip": ["Хм. Хороший. Подкову таким не выкуешь, а человека запросто.", "Ставь сюда, на наковальню. Она ещё тёплая.", "Доел бы и молчал, но надо сказать спасибо. Спасибо."],
	"leva": ["Это всё мне? Целый? Я сначала покажу его Пуговке, но не дам!", "Можно я буду есть его кругами, чтобы середина была последней?", "Я вырасту и тоже буду печь. Или есть. Ещё не решил."],
	"maya": ["С ним любая тренировка короче. Спасибо!", "Режу на две части: до заезда и после заезда.", "Моя кобыла смотрит на меня так, будто пирог для неё."]}
const GIFTS := [["boards", 4], ["seed_pumpkin", 2], ["apple", 5], ["flour", 2]]
func treat(id: String) -> void: # после разговора: пирог в сумке пахнет, сосед его уже заметил
	if not THANKS.has(id) or main.player.horse: return
	var gone: Array = y().get("gifts", []); var have := PIES.filter(func(k): return Game.count(k) > 0)
	if id in gone or have.is_empty(): return
	have = have.slice(0, 2); var r: int = await main.say("", "Из сумки пахнет выпечкой. %s." % {"vera": "Вера делает вид, что не замечает", "tihon": "Тихон принюхивается, как к погоде", "asya": "Ася и три козы смотрят не мигая", "marta": "Марта молча ставит вторую чашку", "gordey": "Гордей смотрит на сумку. Долго", "arkhip": "Архип косится на сумку", "leva": "Лёва уже стоит на цыпочках", "maya": "Майя улыбается"}[id], have.map(func(k): return "Угостить: %s" % Game.ITEMS[k].name.to_lower()) + ["Потом"])
	if r >= have.size(): return
	Game.take(have[r]); gone.append(id); y()["gifts"] = gone; if not Game.s.has("friends"): Game.s["friends"] = {}
	var n := int(Game.s.friends.get(id, 0)); Game.s.friends[id] = n + 1; Sound.play("heart"); main.hearts(main.npcs[id].position + Vector3(0, 2.2, 0), 6); Game.deed(.02)
	await main.say(id, THANKS[id][n % THANKS[id].size()], ["На здоровье"])
	if n % 3 == 1: var g: Array = GIFTS[(n / 3 + THANKS.keys().find(id)) % GIFTS.size()]; await main.say(id, "Подожди. И у меня для тебя кое-что припасено.", ["Спасибо"]); Game.give(g[0], g[1])
	Game.save()
