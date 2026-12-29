class_name SagaThings
# Предметы главной истории: камни с подковкой, бутылки, змей, длинный стол, указатели, следы той ночи.
static func make(k: String, main, o := {}) -> Node3D:
	var n := Node3D.new()
	match k:
		"mark", "mark_ok", "mark_foal", "mark_foal_ok": _stone(n, "foal" in k, not k.ends_with("ok"), o)
		"needle": _seg(n, Vector3.ZERO, Vector3(.01, .11, -.03), .004, Yard.mat("Metal", "dfe3ea")).material_override.next_pass = null; var th := _seg(n, Vector3.ZERO, Vector3(0, .1, 0), .0035, Yard.mat("Cloth", "fbf3e2")); th.material_override.next_pass = null; th.top_level = true; n.set_meta("thread", th)
		"quill": _seg(n, Vector3.ZERO, Vector3(.05, .10, -.05), .004, Yard.mat("Wood", "e9dfc8")).material_override.next_pass = null; for i in 7: Treat._leaf(n, Vector3(.05, .10, -.05) + Vector3(.012, .028, -.012) * i, Vector3(.05 * (1 if i % 2 else -1), .05, -.02), .022, Color("f6efe0"))
		"flask": _flask(n)
		"number": Yard.part(n, Yard.box(.27, .27, .012), Vector3.ZERO, Yard.mat("Cloth", "c23f35")); Yard.part(n, Yard.box(.235, .235, .004), Vector3(0, 0, .006), Yard.mat("Cloth", "cf4a3d")); for q in [[Vector2(-.065, .085), Vector2(.065, .085)], [Vector2(.065, .085), Vector2(-.02, -.085)]]: _seg(n, Vector3(q[0].x, q[0].y, .012), Vector3(q[1].x, q[1].y, .012), .017, Yard.mat("Cloth", "fbf3e2")).scale.z = .4
		"bale": _bale(n, true)
		"bale_ok": _bale(n, false)
		"table7": _sew(n)
		"bottle": _bottle(n, main)
		"kite", "kite_ok": _kite(n)
		"sign", "sign_ok": var h := Node3D.new(); n.add_child(h); h.add_child(Env.make("signpost")); h.rotation.z = .42 if k == "sign" else 0.0
		"lampoff", "lamp_ok": _lamp(n, main, k == "lamp_ok")
		"branch": _branch(n)
		"ribbon", "ribbon_ok": _ribbon(n, k == "ribbon_ok")
		"track": var h := Node3D.new(); n.add_child(h); h.scale = Vector3(1.75, 1.4, 1.75); h.position.y = .03; _track(h)
		"shoepost": _shoe(n)
		"ring": _ring(n)
		"tally": _tally(n)
		"nest": _nest(n)
		"book": _book(n)
		"table": _table(n, main)
	return n
static func thread(n: Node3D, to: Vector3) -> void: # нитка от иглы к шву
	var t: MeshInstance3D = n.get_meta("thread"); var a := n.global_position + Vector3(.01, .11, -.03).rotated(Vector3.UP, n.rotation.y); var d := to - a; t.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(1, d.length() / .1035, 1)), a + d * .5)
static func _seg(n: Node3D, a: Vector3, b: Vector3, r: float, m: Material, nm := "") -> MeshInstance3D: # палочка между двумя точками
	var d := b - a; var i := Yard.part(n, Yard.tube(r, r, d.length() + r, 8), (a + b) * .5, m); i.quaternion = Quaternion(Vector3.UP, d.normalized()) if absf(d.normalized().y) < .999 else Quaternion.IDENTITY
	if nm != "": i.name = nm
	return i
static func _text(n: Node3D, s: String, p: Vector3, size: float, c: Color, rot := Vector3.ZERO) -> Label3D:
	var l := Label3D.new(); l.text = s; l.font = UIKit.font("head"); l.font_size = 96; l.pixel_size = size / 96.0; l.modulate = c; l.outline_size = 0; l.position = p; l.rotation = rot; l.shaded = true; l.double_sided = false; n.add_child(l); return l

const FOAL := [Vector2(-.19, -.20), Vector2(-.17, -.02), Vector2(-.20, .08), Vector2(-.27, .02), Vector2(-.20, .10), Vector2(-.05, .10), Vector2(.05, .12), Vector2(.10, .24), Vector2(.13, .30), Vector2(.15, .25), Vector2(.26, .18), Vector2(.24, .14), Vector2(.15, .16), Vector2(.13, .02), Vector2(.17, -.10), Vector2(.14, -.20), Vector2(.10, -.04), Vector2(-.08, -.04), Vector2(-.12, -.20)]
static func _rock(u: Vector3) -> Vector3: # полевой валун: широкий, неровный, чуть приплюснутый сверху
	var r := 1.0 + .07 * sin(u.x * 3.1 + 1.0) * cos(u.y * 2.7) + .06 * sin(u.z * 4.3 + u.x * 2.0) + .05 * cos(u.y * 5.0 + u.z * 3.0); var v := u * r; return Vector3(v.x * .68, maxf(-.02, .26 + v.y * .52 - .06 * maxf(0, v.y) * v.y + .05 * v.x), v.z * .46)
static func _on(x: float, y: float, o := .0) -> Vector3: # точка на передней стороне валуна
	var u := Vector3(x / .68, (y - .36) / .52, 0); u.z = sqrt(maxf(.02, 1.0 - u.x * u.x - u.y * u.y)); u = u.normalized(); return _rock(u) + Vector3(u.x * .5, u.y * .6, u.z).normalized() * o
static func _stone(n: Node3D, foal: bool, moss: bool, o := {}) -> void: # turn: куда смотрит подковка, градусы по часовой от верха
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0); var f := Node3D.new(); n.add_child(f); f.rotation.x = -.12; f.scale = Vector3.ONE * 1.38
	for i in 12: for j in 22:
		var q := func(a, b): return _rock(Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b)))
		var a0 := PI * i / 12.0; var a1 := PI * (i + 1) / 12.0; var b0 := TAU * j / 22.0; var b1 := TAU * (j + 1) / 22.0; Treat._quad(st, q.call(a0, b1), q.call(a0, b0), q.call(a1, b0), q.call(a1, b1))
	Treat._add(f, st, Color("9c9284")); f.get_child(0).material_override = Yard.mat("Stone", "a39a8c"); var w := Yard.mat("Cloth", "f6f1e4")
	if foal:
		for i in FOAL.size() - 1: _seg(f, _on(FOAL[i].x, FOAL[i].y * .85 + .36, .0), _on(FOAL[i + 1].x, FOAL[i + 1].y * .85 + .36, .0), .014, w)
	else:
		var l := []
		for i in 13: var a := -2.35 + i * .392; l.append(Vector2(sin(a) * .17, cos(a) * .18).rotated(-deg_to_rad(o.get("turn", 0))) + Vector2(0, .37))
		for i in 12: _seg(f, _on(l[i].x, l[i].y), _on(l[i + 1].x, l[i + 1].y), .026, w)
		for i in [1, 3, 5, 7, 9, 11]: Yard.part(f, Yard.ball(.011), _on(l[i].x, l[i].y, .027), Yard.mat("Metal", "6b625a"))
	var ch := Yard.mat("Cloth", "f3efe6")
	if o.get("chalk", "") == "bird": # птичка, нацарапанная рядом
		for q in [[Vector2(.27, .52), Vector2(.33, .57)], [Vector2(.33, .57), Vector2(.375, .53)], [Vector2(.375, .53), Vector2(.42, .575)], [Vector2(.42, .575), Vector2(.48, .53)]]: _seg(f, _on(q[0].x, q[0].y), _on(q[1].x, q[1].y), .010, ch)
	if o.get("chalk", "") == "arrow": # меловая стрелка в сторону
		for q in [[Vector2(-.24, .47), Vector2(-.50, .47)], [Vector2(-.50, .47), Vector2(-.43, .53)], [Vector2(-.50, .47), Vector2(-.43, .41)]]: _seg(f, _on(q[0].x, q[0].y), _on(q[1].x, q[1].y), .014, ch)
	for i in 9: var a := i * 1.4 + .5; Treat._leaf(n, Vector3(cos(a) * .92, .0, sin(a) * .64), Vector3(cos(a) * .10, .18 + .05 * (i % 3), sin(a) * .10), .028, [Color("7fa552"), Color("9aa556")][i % 2])
	for i in 5: Yard.part(f, Yard.ball(.05 + .015 * (i % 2)), _on(-.44 + i * .05, .16 + .07 * (i % 3), -.01), Yard.mat("Cloth", ["76834c", "68773f"][i % 2]), Vector3.ZERO, Vector3(1.3, 1, .4)).material_override.next_pass = null # пятнышко мха остаётся
	if not moss: return
	var g := ["6b7a40", "7d8a4b", "5d6d3a", "8a9354"]
	for i in 120:
		var a := i * 2.39996; var r := sqrt((i + .5) / 120.0); var m := Yard.part(f, Yard.ball(.046 + .013 * (i % 3)), _on(cos(a) * r * .31, .37 + sin(a) * r * .27, .004), Yard.mat("Cloth", g[i % 4]), Vector3(0, 0, i), Vector3(1.2, .9, .42)); m.name = "moss%d" % i; m.material_override.next_pass = null; m.set_meta("s", m.scale)
		if i % 5 == 0: var tip := Node3D.new(); tip.name = "moss_t%d" % i; f.add_child(tip); tip.position = m.position; Treat._leaf(tip, Vector3.ZERO, Vector3(.03 * cos(a), .09, .06), .016, Color("8d9b58")); tip.set_meta("s", Vector3.ONE)
static func _bale(n: Node3D, red: bool) -> void: # два тюка, из щели торчит уголок красного платка
	n.add_child(Env.make("hay_bale")); var e := Env.make("hay_bale"); n.add_child(e); e.position = Vector3(.06, .52, -.03); e.rotation.y = .16; e.scale = Vector3.ONE * .94
	if not red: return
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var p := [Vector3(.10, .535, .40), Vector3(.33, .53, .385), Vector3(.12, .50, .475), Vector3(.30, .50, .47), Vector3(.17, .43, .485), Vector3(.25, .435, .48), Vector3(.20, .36, .475)]
	for k in [[0, 1, 3], [0, 3, 2], [2, 3, 5], [2, 5, 4], [4, 5, 6]]: for o in [[0, 1, 2], [0, 2, 1]]: for i in o: st.set_color(Color.WHITE); st.set_uv(Vector2(p[k[i]].x, p[k[i]].y)); st.add_vertex(p[k[i]])
	Treat._add(n, st, Color("a83a34"), false); _seg(n, p[2] + Vector3(0, 0, .004), p[3] + Vector3(0, 0, .004), .006, Yard.mat("Cloth", "f3e2c0"))
static func _desk(n: Node3D, w: float, d: float, h: float, c := "b98a57") -> void:
	var m := Yard.mat("Wood", c); var m2 := Yard.mat("Wood", "9a6e42"); var k := maxi(3, int(d / .2))
	for i in k: Yard.part(n, Yard.box(w, .05, d / k - .012), Vector3(0, h, -d / 2 + (i + .5) * d / k), m if i % 2 == 0 else Yard.mat("Wood", "c2945f"))
	for x in [-1, 1]:
		for z in [-1, 1]: Yard.part(n, Yard.tube(.035, .045, h, 10), Vector3(x * (w / 2 - .1), h / 2, z * (d / 2 - .08)), m2)
		Yard.part(n, Yard.box(.05, .08, d - .16), Vector3(x * (w / 2 - .1), h - .08, 0), m2)
static func _sew(n: Node3D) -> void:
	_desk(n, 1.15, .62, .82); var red := Yard.mat("Cloth", "c23f35"); var w := Yard.mat("Cloth", "fbf3e2"); var q := .15 # квадратики 2 на 2, на каждом кусочек семёрки
	var bars := [[[Vector2(-.10, .11), Vector2(0, .11)]], [[Vector2(0, .11), Vector2(.10, .11)], [Vector2(.10, .11), Vector2(.05, 0)]], [[Vector2(0, -.08), Vector2(-.03, -.13)]], [[Vector2(.05, 0), Vector2(0, -.08)]]]
	var at := [Vector3(-.30, 0, -.16), Vector3(.28, 0, -.17), Vector3(-.28, 0, .17), Vector3(.29, 0, .16)]; var to := [Vector2(-q / 2, q / 2), Vector2(q / 2, q / 2), Vector2(-q / 2, -q / 2), Vector2(q / 2, -q / 2)]
	for i in 4:
		var s := Node3D.new(); s.name = "scrap%d" % i; n.add_child(s); s.scale = Vector3(1.25, 1, 1.25); var b := Vector3(to[i].x * 1.25, .858, -to[i].y * 1.25); s.position = at[i] + Vector3(0, .858, 0); s.rotation.y = [.5, -.7, 1.1, -.4][i]; s.set_meta("a", s.position); s.set_meta("b", b); s.set_meta("r", s.rotation.y)
		Yard.part(s, Yard.box(q, .012, q), Vector3.ZERO, red)
		for l in bars[i]: var a: Vector2 = l[0] - to[i]; var c: Vector2 = l[1] - to[i]; _seg(s, Vector3(a.x, .009, -a.y), Vector3(c.x, .009, -c.y), .013, w).scale.z = .35
	for i in 14: var g := (i % 7 - 3) * .048; var e := Yard.part(n, Yard.box(.030 if i < 7 else .034, .006, .034 if i < 7 else .030) if false else Yard.box(.010 if i < 7 else .034, .006, .034 if i < 7 else .010), Vector3(g if i < 7 else 0.0, .869, 0.0 if i < 7 else g), Yard.mat("Cloth", "f6d9a0")); e.name = "stitch%02d" % i; e.material_override.next_pass = null; e.visible = false
	Yard.part(n, Yard.tube(.035, .035, .07, 12), Vector3(.47, .89, -.02), Yard.mat("Cloth", "5b86a8")); Yard.part(n, Yard.tube(.045, .045, .012, 12), Vector3(.47, .93, -.02), Yard.mat("Wood", "d9b27c"))
	var jar := Node3D.new(); n.add_child(jar); jar.position = Vector3(-.48, .85, -.02); Treat._lathe(jar, [[.0, .13], [.05, .13], [.055, .02], [.0, .0]], Color("c9713a"))
static func _glass(b: Node3D) -> void:
	Treat._lathe(b, [[.0, .50], [.035, .50], [.035, .38], [.10, .30], [.115, .24], [.115, .03], [.0, .0]], Color("6fae8e")); Yard.part(b, Yard.tube(.032, .028, .08, 10), Vector3(0, .53, 0), Yard.mat("Wood", "c99b63"))
	var pp := Yard.part(b, Yard.tube(.05, .05, .20, 10), Vector3(.075, .17, .03), Yard.mat("Cloth", "f7ecd2")); pp.material_override.next_pass = null
static func _flask(n: Node3D) -> void: # в руке
	var b := Node3D.new(); n.add_child(b); b.scale = Vector3.ONE * .62; b.position = Vector3(0, -.10, 0); _glass(b)
static func _bottle(n: Node3D, main) -> void:
	var b := Node3D.new(); n.add_child(b); b.rotation = Vector3(.25, .6, 1.12); b.position = Vector3(.05, .13, .12); n.set_meta("b", b); _glass(b)
	var r := Env.make("reeds"); n.add_child(r); r.position = Vector3(-.15, 0, -.45); r.scale = Vector3.ONE * .62
	var h: MeshInstance3D = main.world._halo(); h.position.y = .3; h.scale = Vector3.ONE * .25; n.add_child(h); n.set_meta("glow", h)
static func _kite(n: Node3D) -> void:
	var w := Yard.mat("Wood", "a8794a"); Yard.part(n, Yard.tube(.03, .045, .6, 8), Vector3(0, .28, 0), w); Yard.part(n, Yard.tube(.07, .07, .16, 12), Vector3(0, .45, 0), Yard.mat("Cloth", "f3e6c8"), Vector3(PI / 2, 0, 0))
	var k := Node3D.new(); n.add_child(k); k.position = Vector3(.5, .35, .1); n.set_meta("fly", k); var st := SurfaceTool.new()
	var p := [Vector3(0, .72, 0), Vector3(.5, .16, -.10), Vector3(0, -.72, 0), Vector3(-.5, .16, -.10)]; var cs := ["d2483c", "c23f35", "e8b94a", "d2483c"]
	for i in 4:
		st.clear(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q in [[Vector3(0, .16, .02), p[i], p[(i + 1) % 4]], [Vector3(0, .16, .02), p[(i + 1) % 4], p[i]]]: for v in q: st.set_color(Color.WHITE); st.set_uv(Vector2(v.x, v.y)); st.add_vertex(v)
		Treat._add(k, st, Color(cs[i]), false)
	_seg(k, p[0], p[2], .014, w); _seg(k, p[1], p[3], .014, w)
	for i in 6: var t := Yard.part(k, Yard.box(.20, .08, .015), Vector3(.10 * sin(i * 1.3), -.86 - i * .20, -.05 * i), Yard.mat("Cloth", ["e8b94a", "fbf3e2", "5b86a8"][i % 3]), Vector3(0, i, .5 if i % 2 else -.5)); t.material_override.next_pass = null
	var l := Yard.part(n, Yard.tube(.006, .006, 1.0, 5), Vector3.ZERO, Yard.mat("Cloth", "fbf3e2")); l.material_override.next_pass = null; l.scale = Vector3(1, .01, 1); n.set_meta("line", l)
static func _lamp(n: Node3D, main, on: bool) -> void:
	n.add_child(Env.make("lantern_post")); var o := OmniLight3D.new(); o.light_color = Color(1, .66, .3); o.omni_range = 7.0; o.light_energy = 1.4 if on else 0.0; o.position = Vector3(.5, 1.9, 0); n.add_child(o); o.distance_fade_enabled = true; o.distance_fade_begin = 40
	var h: MeshInstance3D = main.world._halo(); h.position = Vector3(.5, 1.95, 0); h.scale = Vector3.ONE * .9; n.add_child(h); h.visible = on; n.set_meta("lamp", o); n.set_meta("halo", h)
static func _branch(n: Node3D) -> void: # большая ветка с листьями
	var h := Node3D.new(); n.add_child(h); var m := Yard.mat("Wood", "74603f"); var pts := []
	for i in 11: var u := i / 10.0; pts.append(Vector3(-1.7 + 3.3 * u, .13 + .22 * u + .05 * sin(u * 9), .16 * sin(u * 4.2) + .04 * sin(u * 13)))
	for i in 10: _seg(h, pts[i], pts[i + 1], .095 - .0075 * i, m)
	for i in 13:
		var o: Vector3 = pts[2 + int(i * .62)]; var a := i * 2.4; var d := Vector3(.42 + .1 * cos(a), .20 + .17 * sin(a), .52 * cos(a)) * (1.15 - .035 * i); var mid := o + d * .55 + Vector3(0, .05, 0); _seg(h, o, mid, .030, m); _seg(h, mid, o + d, .017, m)
		for j in 9: var q := a + j * 2.1; Treat._leaf(h, o + d * (.38 + .08 * j) + Vector3(0, .02, 0), Vector3(cos(q) * .15 + .05, .07 + .06 * sin(q * 2), sin(q) * .16), .052, [Color("7f9f48"), Color("b9a044"), Color("92a94f"), Color("c98d3c")][(i + j) % 4])
static func _ribbon(n: Node3D, ok: bool) -> void:
	Yard.part(n, Yard.tube(.05, .06, 1.5, 10), Vector3(0, .75, 0), Yard.mat("Wood", "a07a50")); Yard.part(n, Yard.ball(.065), Vector3(0, 1.5, 0), Yard.mat("Wood", "b58a5c"))
	for r in [["pale", 1.12, "e9dfcf"], ["red", 1.28, "cf4338"]]:
		var g := Node3D.new(); g.name = r[0]; n.add_child(g); g.position = Vector3(0, r[1], 0); var m := Yard.mat("Cloth", r[2])
		Yard.part(g, Yard.tube(.068, .068, .07, 14), Vector3.ZERO, m); Yard.part(g, Yard.ball(.035), Vector3(0, 0, .08), m)
		for s in [-1, 1]: Yard.part(g, Yard.ball(.075), Vector3(.085 * s, .035, .08), m, Vector3(0, 0, .4 * s), Vector3(1, .6, .35)); Yard.part(g, Yard.box(.045, .30, .012), Vector3(.05 * s, -.16, .085), m, Vector3(0, 0, .2 * s))
		if r[0] == "red" and not ok: g.scale = Vector3.ONE * .001
static func _horseshoe(n: Node3D, p: Vector3, k: float, c := "8b8f98") -> void:
	var m := Yard.mat("Metal", c); var l := []
	for i in 11: var a := -2.4 + i * .48; l.append(p + Vector3(sin(a) * .13, cos(a) * -.15, 0) * k)
	for i in 10: _seg(n, l[i], l[i + 1], .024 * k, m)
static func _shoe(n: Node3D) -> void:
	var w := Yard.mat("Wood", "7f6547"); _seg(n, Vector3.ZERO, Vector3(.05, 1.35, 0), .065, w); _seg(n, Vector3(.04, 1.05, 0), Vector3(.55, 1.42, .06), .035, w); _seg(n, Vector3(.35, 1.27, .03), Vector3(.42, 1.55, -.05), .02, w)
	_seg(n, Vector3(.5, 1.38, .06), Vector3(.5, 1.18, .06), .008, Yard.mat("Cloth", "e7d5b0")); _horseshoe(n, Vector3(.5, .98, .06), 1.35); _text(n, "7", Vector3(.5, .98, .075), .2, Color("5a4630"))
	for i in 5: Treat._leaf(n, Vector3(.5, 1.40, .05), Vector3(cos(i * 1.4) * .16, .08, sin(i * 1.4) * .16), .05, Color("a3b557"))
static func _ring(n: Node3D) -> void: # старый очаг: внутри земляника
	for i in 10: var a := i * TAU / 10 + .1 * sin(i * 3.0); var e := Env.make(["rock_a", "rock_b", "rock_c"][i % 3]); n.add_child(e); e.position = Vector3(cos(a) * .55, -.02, sin(a) * .55); e.rotation.y = i * 1.7; e.scale = Vector3.ONE * _fit(e, .27 + .05 * (i % 3))
	for i in 7: var a := i * 2.4; var r := .10 * sqrt(i); _berry(n, Vector3(cos(a) * r, .0, sin(a) * r), i)
static func _fit(e: Node3D, w: float) -> float: # масштаб, чтобы модель стала шириной w
	var b := AABB(); for q in e.find_children("*", "MeshInstance3D", true, false): b = b.merge(q.get_aabb()) if b.size != Vector3.ZERO else q.get_aabb()
	return w / maxf(.01, maxf(b.size.x, b.size.z))
static func _berry(n: Node3D, p: Vector3, k: int) -> void: # кустик земляники: тройные листья на стебельках, ягоды и цветок
	for i in 4:
		var a := i * 1.57 + k; var top := p + Vector3(cos(a) * .07, .10 + .02 * (i % 2), sin(a) * .07); Treat._stalk(n, p, p.lerp(top, .5) + Vector3(0, .03, 0), top, .004, Color("6b8a43"))
		for j in 3: var b := a + (j - 1) * 1.1; Treat._leaf(n, top, Vector3(cos(b) * .075, -.01, sin(b) * .075), .032, [Color("5f8f48"), Color("73a052")][(i + k) % 2])
	for i in 2: var a := i * 2.6 + k * 1.3; var q := p + Vector3(cos(a) * .11, .055, sin(a) * .11); Yard.part(n, Yard.ball(.026), q, Treat._mat(Color("cf3b34")), Vector3.ZERO, Vector3(1, 1.25, 1)); Treat._leaf(n, q + Vector3(0, .03, 0), Vector3(.03, .008, 0), .02, Color("6b8a43"))
static func _tally(n: Node3D) -> void:
	n.add_child(Env.make("stump")); var b := Node3D.new(); n.add_child(b); b.position = Vector3(.02, .60, .10); b.rotation = Vector3(-1.05, .12, 0); Yard.part(b, Yard.box(.50, .28, .045), Vector3(0, .1, 0), Yard.mat("Wood", "b8935f"))
	for i in 3: _seg(b, Vector3(-.13 + i * .13, .02, .024), Vector3(-.11 + i * .13, .19, .024), .011, Yard.mat("Wood", "5a3f28"))
static func _nest(n: Node3D) -> void: # примятая лёжка: сухая трава, папоротник по краю
	for i in 90: # трава уложена по кругу
		var a := i * 2.4; var r := .72 * sqrt((i + .5) / 90.0); var t := a + 1.7 + .5 * sin(i * 1.9); Treat._leaf(n, Vector3(cos(a) * r, .02 + .10 * r * r + .02 * (i % 3), sin(a) * r), Vector3(cos(t) * .34, .03, sin(t) * .34), .022, [Color("b59a5c"), Color("a58752"), Color("c4ab6c"), Color("8f8a4e")][i % 4])
	for i in 9: # папоротник
		var a := i * .7 + .4; if a > 4.0 and a < 5.4: continue
		var p := Vector3(cos(a) * .88, 0, sin(a) * .8); var d := Vector3(cos(a + .5) * .30, .42, sin(a + .5) * .30)
		for j in 7: var q := p + d * (j / 7.0) - Vector3(0, .10 * j * j / 49.0, 0); var w := .17 * (1.0 - j / 8.0); for s in [-1, 1]: var e: Vector3 = Vector3(-d.z, 0, d.x).normalized() * s * w + d.normalized() * w * .5; Treat._leaf(n, q, e, .022, [Color("5f8a45"), Color("71994f")][i % 2])
		Treat._stalk(n, p, p + d * .5, p + d - Vector3(0, .1, 0), .006, Color("6b8a43"))
static func _book(n: Node3D) -> void:
	_desk(n, .9, .56, .84, "a87648"); var b := Node3D.new(); n.add_child(b); b.position = Vector3(0, .875, .0); b.rotation = Vector3(.10, PI, 0); Yard.part(b, Yard.box(.62, .018, .42), Vector3.ZERO, Yard.mat("Cloth", "7d4636"))
	for s in [-1, 1]:
		Yard.part(b, Yard.box(.285, .035, .38), Vector3(.148 * s, .02, 0), Yard.mat("Cloth", "fbf3e2"), Vector3(0, 0, -.05 * s)).material_override.next_pass = null
		for i in 6: Yard.part(b, Yard.box(.20 if i % 3 else .15, .003, .010), Vector3(.148 * s, .041, -.13 + i * .05), Yard.mat("Cloth", "8a6d54"), Vector3(0, 0, -.05 * s)).material_override.next_pass = null
	var j := Node3D.new(); n.add_child(j); j.position = Vector3(.36, .865, -.12); Treat._lathe(j, [[.0, .08], [.025, .08], [.045, .05], [.05, .0]], Color("3d4a63")); _seg(n, Vector3(.36, .93, -.12), Vector3(.44, 1.22, -.16), .008, Yard.mat("Cloth", "fbf3e2")); Treat._leaf(n, Vector3(.40, 1.05, -.14), Vector3(.07, .26, -.03), .035, Color("f3ead8"))
static func _table(n: Node3D, main) -> void:
	for x in [-1.95, 0.0, 1.95]: var t := Node3D.new(); n.add_child(t); t.position.x = x; _desk(t, 1.93, 1.0, .82)
	var c := Node3D.new(); n.add_child(c); n.set_meta("cloth", c); var cr := Yard.mat("Cloth", "f8efdc"); var bl := Yard.mat("Cloth", "4f7f9c"); Yard.part(c, Yard.box(5.96, .02, 1.12), Vector3(0, .862, 0), cr); Yard.part(c, Yard.box(5.96, .30, .015), Vector3(0, .715, .565), cr); Yard.part(c, Yard.box(5.96, .025, .018), Vector3(0, .585, .567), bl)
	for i in 10: # птицы, крыло к крылу
		var x := -2.66 + i * .592; var y := .70
		for s in [-1, 1]: _seg(c, Vector3(x, y, .578), Vector3(x + .13 * s, y + .065, .578), .014, bl); _seg(c, Vector3(x + .13 * s, y + .065, .578), Vector3(x + .24 * s, y + .025, .578), .011, bl)
		Yard.part(c, Yard.ball(.028), Vector3(x, y + .012, .58), bl)
	var bs := Node3D.new(); n.add_child(bs); n.set_meta("benches", bs)
	for z in [-1.0, 1.0]: for x in [-1.95, 0.0, 1.95]: var bn := Node3D.new(); bs.add_child(bn); bn.position = Vector3(x, 0, z); _desk(bn, 1.85, .34, .44, "b08450")
	var u := Node3D.new(); n.add_child(u); n.set_meta("cups", u); var cs := ["c8604a", "5b86a8", "e0ab45", "7fa06a", "f3ead8"]
	for i in 10:
		var q := Node3D.new(); u.add_child(q); q.position = Vector3(-2.55 + (i % 5) * 1.27 + (.3 if i > 4 else 0.0), .875, .30 if i > 4 else -.30); Treat._lathe(q, [[.0, .02], [.05, .02], [.062, .10], [.07, .10], [.055, .0], [.0, .0]], Color(cs[i % 5])); q.scale = Vector3.ONE * 1.25; Treat._lathe(q, [[.0, .012], [.10, .018], [.10, .008], [.0, .0]], Color("f3ead8")); _seg(q, Vector3(.07, .08, 0), Vector3(.10, .045, 0), .010, Yard.mat("Cloth", cs[i % 5]))
	for it in [["pie_apple", -1.9], ["pie_pumpkin", -.1], ["honey_cake", 1.0], ["egg", 2.1], ["honey", -1.0]]:
		var d := Yard.thing(it[0]); u.add_child(d); d.position = Vector3(it[1], .875, 0); d.scale = Vector3.ONE * 1.25
	var g := Node3D.new(); n.add_child(g); n.set_meta("flags", g); var f := Env.make("flags"); g.add_child(f); f.position = Vector3(0, .1, -2.5); f.scale = Vector3.ONE * 1.5
	var p := Env.make("lantern_post"); n.add_child(p); p.position = Vector3(4.2, 0, -.6); p.rotation.y = PI; var o := OmniLight3D.new(); o.light_color = Color(1, .66, .3); o.omni_range = 8.0; o.light_energy = 0; o.position = Vector3(3.7, 1.95, -.6); n.add_child(o); n.set_meta("lamp", o)
	var h: MeshInstance3D = main.world._halo(); h.position = Vector3(3.7, 1.95, -.6); n.add_child(h); h.visible = false; n.set_meta("halo", h)
static func _track(n: Node3D) -> void: # следы на примятой земле: две пары маленьких копыт
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var e := func(i, k): var a: float = TAU * i / 28.0; var r: float = 1.0 * k * (1.0 + .16 * sin(a * 3 + 1) + .10 * sin(a * 7)); return Vector3(sin(a) * r * .42, .035 * (1.0 - k * k * .9), cos(a) * r * 1.0)
	for i in 28: for k in 3: Treat._quad(st, e.call(i, k / 3.0), e.call(i, (k + 1) / 3.0), e.call(i + 1, (k + 1) / 3.0), e.call(i + 1, k / 3.0))
	Treat._add(n, st, Color("7c6a45"), false); var dk := Yard.mat("Soil", "4a3a26"); dk.next_pass = null
	for k in 4:
		var c := Vector3(.13 * (1 if k % 2 else -1), .034 - .010 * absf(k - 1.5), .60 - k * .40); var l := []
		for i in 10: var a := -2.5 + i * .5556; l.append(c + Vector3(sin(a) * .075, 0, -cos(a) * .092))
		for i in 9: _seg(n, l[i], l[i + 1], .017, dk).scale.z = .5
