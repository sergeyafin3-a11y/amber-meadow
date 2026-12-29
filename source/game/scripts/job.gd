class_name Job extends RefCounted
# Дело соседа: у каждого своё место и движение рук. Подойдёшь, он отложит дело и повернётся.
var n: Npc
var sk: Skeleton3D
var at := Vector2.ZERO      # где стоит
var yaw := 0.0
var hands := Callable()     # (t, w) -> расставить руки
var w := 0.0                # насколько сейчас в деле, 0..1
var t := 0.0
var left := randf_range(9, 26)            # сколько ещё работать до передышки
var tool: Node3D
var rest := Transform3D()   # где инструмент лежит, пока руки опущены
func _tool(x: Transform3D, k: float) -> void: tool.global_transform = rest.interpolate_with(x, k)
static func give(npc: Npc, p: Vector2, facing: float, f: Callable) -> Job:
	var j := Job.new(); j.n = npc; j.at = p; j.yaw = facing; j.hands = f; npc.job = j; npc.home = p; npc.target = p; npc.yaw = facing; npc.place(p)
	j.sk = npc.model.find_children("*", "Skeleton3D", true, false)[0]
	npc.ap.mixer_applied.connect(func(): if j.w > .01: j.hands.call(j.t, smoothstep(0.0, 1.0, j.w)))
	return j
func step(dt: float, busy: bool) -> void:
	w = move_toward(w, 1.0 if busy else 0.0, dt * 2.2); if busy: t += dt; left -= dt
	if tool and w <= .01: tool.global_transform = rest
# --- сами дела ---
static func net(npc: Npc, node: Node3D) -> Job: # Тихон чинит сеть: одна рука держит ячейку, другая ведёт челнок
	var b := node.global_basis.orthonormalized(); var o := node.global_position; var p := o + b * Vector3(.15, 0, -.50)
	return give(npc, Vector2(p.x, p.z), atan2(b.z.x, b.z.z), func(t, w):
		var j: Job = npc.job; var s := fmod(t * .55, 1.0); var row := floorf(t * .55); var x := .1 + .28 * sin(row * 2.1); var y := 1.02 + .12 * sin(row * 1.3)
		var pull := sin(s * PI)
		Touch.hand(j.sk, "L", o + b * Vector3(x + .13, y + .05, -.05), Vector3.UP * .5 + b * Vector3(-.6, 0, .6), b * Vector3(-.4, 0, 1), w)
		Touch.hand(j.sk, "R", o + b * Vector3(x - .10 - .10 * pull, y - .02 + .10 * pull, -.06 - .16 * pull), Vector3.UP * .4 + b * Vector3(.5, 0, .7), b * Vector3(.4, 0, 1), w)
		Touch.look(j.sk, o + b * Vector3(x, y, 0), w))
static func loom(npc: Npc, node: Node3D) -> Job: # Марта ткёт: челнок туда и обратно, потом прибивает нить
	var b := node.global_basis.orthonormalized(); var o := node.global_position; var p := o + b * Vector3(0, 0, -.52)
	return give(npc, Vector2(p.x, p.z), atan2(b.z.x, b.z.z), func(t, w):
		var j: Job = npc.job; var s := fmod(t * .42, 1.0); var side := 1.0 if int(t * .42) % 2 == 0 else -1.0; var y := 1.03
		var go := smoothstep(.05, .5, s); var beat := sin(clampf((s - .6) / .3, 0, 1) * TAU * 1.0); var lead := side * lerpf(-.40, .40, go); var beatdown := absf(beat) * .10 if s > .6 else 0.0
		Touch.hand(j.sk, "R", o + b * Vector3(clampf(lead, -.42, .12) - .02, y + .10 - beatdown, -.05), b * Vector3(.35, .1, 1), Vector3.DOWN, w)
		Touch.hand(j.sk, "L", o + b * Vector3(clampf(lead, -.12, .42) + .02, y + .10 - beatdown, -.05), b * Vector3(-.35, .1, 1), Vector3.DOWN, w)
		Touch.look(j.sk, o + b * Vector3(lead * .6, y, 0), w))
static func carve(npc: Npc, o: Vector3, ry: float) -> Job: # Гордей стругает лошадку: длинные ровные движения ножом
	var b := Basis(Vector3.UP, ry); var p := o + b * Vector3(-.05, 0, -.62)
	var j := give(npc, Vector2(p.x, p.z), atan2(b.z.x, b.z.z), func(t, w):
		var j: Job = npc.job; var s := fmod(t * .6, 1.0); var k := smoothstep(0.0, .62, s) - smoothstep(.62, 1.0, s); var lift := .05 * sin(clampf((s - .62) / .38, 0, 1) * PI)
		Touch.hand(j.sk, "L", o + b * Vector3(.14, 1.18, -.03), b * Vector3(-.25, -.35, 1), Vector3.DOWN, w)
		var q := o + b * Vector3(lerpf(.02, -.20, k), 1.10 + lift, -.12 - lift); var F := (b * Vector3(.62, -.25, .74)).normalized(); var N := (b * Vector3(-.25, -.75, .6)); N = (N - F * N.dot(F)).normalized()
		Touch.hand(j.sk, "R", q, F, N, w)
		if j.tool: j._tool(Transform3D(Basis(F.cross(N), N, F.cross(N).cross(N)), j.sk.global_transform * j.sk.get_bone_global_pose(j.sk.find_bone("Hand_R")).origin + F * .072 + N * .034), w)
		Touch.look(j.sk, o + b * Vector3(0, 1.1, 0), w))
	var kn := Node3D.new(); kn.top_level = true; npc.add_child(kn); j.tool = kn; j.rest = Transform3D(b * Basis(Vector3.UP, .9) * Basis(Vector3.RIGHT, PI / 2), o + b * Vector3(.24, .585, -.16))
	for v in [[Vector3(.085, .022, .026), Vector3(-.015, 0, 0), Color("6b4226")], [Vector3(.10, .016, .006), Vector3(.075, 0, 0), Color("cdd3d0")]]:
		var m := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = v[0]; m.mesh = bx; m.position = v[1]; var mt := StandardMaterial3D.new(); mt.albedo_color = v[2]; mt.roughness = .8; m.material_override = mt; kn.add_child(m)
	return j
static func fork(npc: Npc, o: Vector3, ry: float) -> Job: # Ася ворошит сено вилами
	var b := Basis(Vector3.UP, ry); var p := o + b * Vector3(0, 0, -1.05)
	var j := give(npc, Vector2(p.x, p.z), atan2(b.z.x, b.z.z), func(t, w):
		var j: Job = npc.job; var s := fmod(t * .45, 1.0); var dip := 1.0 - smoothstep(.0, .3, s) + smoothstep(.7, 1.0, s); var toss := sin(clampf((s - .3) / .4, 0, 1) * PI)
		# черенок: нижний конец у сена, верхний у правого плеча
		var lo := o + b * Vector3(.05 + .18 * toss, .18 + .42 * (1.0 - dip) + .12 * toss, -.18 - .10 * (1.0 - dip)); var hi := o + b * Vector3(-.26, 1.18 - .10 * (1.0 - dip), -1.12)
		var d := (hi - lo).normalized(); var x := d.cross(Vector3.UP).normalized()
		if j.tool: j._tool(Transform3D(Basis(x, d, x.cross(d)), lo), w)
		Touch.hand(j.sk, "L", lo + d * .62, x, -x.cross(d), w); Touch.hand(j.sk, "R", lo + d * 1.02, -x * -1.0, -x.cross(d), w)
		Touch.look(j.sk, lo.lerp(hi, .55), w * .4))
	j.rest = Transform3D(b * Basis(Vector3.BACK, .22), o + b * Vector3(.42, .42, .1))
	return j
static func toy(w: Node, o: Vector3, ry: float) -> void: # вырезанная лошадка стоит на пне: та же порода, что и наши лошади, только из липы
	var m: Node3D = load("res://art/models/horse.glb").instantiate(); w.add_child(m); m.position = o + Vector3(0, .56, 0); m.rotation.y = ry + PI / 2; m.scale = Vector3.ONE * .34
	var k: Dictionary = Game.s.horses[0].look.duplicate(); for q in k: if q.ends_with("_amount"): k[q] = 0.0
	k.merge({"coat": "wood", "coat_color": "d9a366", "points_color": "a8713f", "mane_color": "a8713f", "saddle": "", "blanket": "", "bridle": "", "shoes": false, "head": "", "mane": "short", "hair": "b57a42"}, true)
	Look.dress(m); Look.horse(m, k)
