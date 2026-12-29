class_name Touch
# Касания: рука героя тянется к настоящей точке на лошади, лошадь поворачивает голову и жуёт. Правит кости поверх готовых анимаций.
static func turn(sk: Skeleton3D, b: int, q: Quaternion) -> void: # повернуть кость в осях модели, дети следом
	var p := sk.get_bone_parent(b); var pg := sk.get_bone_global_pose(p).basis.get_rotation_quaternion() if p >= 0 else Quaternion.IDENTITY
	sk.set_bone_pose_rotation(b, pg.inverse() * q * pg * sk.get_bone_pose_rotation(b))
static func set_basis(sk: Skeleton3D, b: int, g: Basis, w: float) -> void:
	var pg := sk.get_bone_global_pose(sk.get_bone_parent(b)).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b).slerp((pg.inverse() * g.get_rotation_quaternion()).normalized(), w))
# сустав из двух костей: конец c приходит в точку to (в осях скелета), сгиб смотрит в сторону pole
static func limb(sk: Skeleton3D, a: int, b: int, c: int, to: Vector3, pole: Vector3, w: float) -> void:
	if w <= .001: return
	var A := sk.get_bone_global_pose(a).origin; var B := sk.get_bone_global_pose(b).origin; var C := sk.get_bone_global_pose(c).origin
	to = C.lerp(to, w)
	var l1 := A.distance_to(B); var l2 := B.distance_to(C); var d := to - A; var L := clampf(d.length(), absf(l1 - l2) + .02, l1 + l2 - .004); d = d.normalized()
	var x := (l1 * l1 - l2 * l2 + L * L) / (2 * L); var h := sqrt(maxf(0, l1 * l1 - x * x))
	var bend := (B - A) - d * (B - A).dot(d); var pp := pole - d * pole.dot(d)
	bend = bend.normalized().slerp(pp.normalized(), w) if bend.length() > .01 and bend.normalized().dot(pp.normalized()) > -.98 else pp
	var E := A + d * x + bend.normalized() * h
	turn(sk, a, Quaternion((B - A).normalized(), (E - A).normalized()))
	var B2 := sk.get_bone_global_pose(b).origin; var C2 := sk.get_bone_global_pose(c).origin
	turn(sk, b, Quaternion((C2 - B2).normalized(), (A + d * L - B2).normalized()))
# рука целиком: at точка касания в мире, fingers куда смотрят пальцы, palm куда смотрит ладонь
static func hand(sk: Skeleton3D, side: String, at: Vector3, fingers: Vector3, palm: Vector3, w: float, out := .4) -> void:
	if w <= .001: return
	var inv := sk.global_transform.affine_inverse(); var k := sk.global_basis.get_scale().x; var g := -1.0 if side == "R" else 1.0
	var F := (inv.basis * fingers).normalized(); var N := (inv.basis * palm); N = (N - F * N.dot(F)).normalized()
	var a := sk.find_bone("UpperArm_" + side); var b := sk.find_bone("LowerArm_" + side); var c := sk.find_bone("Hand_" + side)
	limb(sk, a, b, c, inv * at - (F * .085 + N * .024) / k, Vector3(g * out, -1, -.25), w)
	var X := F * g; var Y := -N
	set_basis(sk, c, Basis(X, Y, X.cross(Y)) * sk.get_bone_global_rest(c).basis, w)
static func spread(sk: Skeleton3D, h: HorseActor) -> void: # на круглой лошади колени чуть шире
	var w := clampf(float(h.data.look.get("shape", {}).get("weight", 0)), -1, 1); w *= .15 if w > 0 else .06
	if w != 0 and not h.foal: turn(sk, sk.find_bone("UpperLeg_L"), Quaternion(Vector3.BACK, w)); turn(sk, sk.find_bone("UpperLeg_R"), Quaternion(Vector3.BACK, -w))
static func foot(sk: Skeleton3D, side: String, at: Vector3, knee: Vector3, w: float) -> void:
	if w <= .001: return
	var inv := sk.global_transform.affine_inverse()
	limb(sk, sk.find_bone("UpperLeg_" + side), sk.find_bone("LowerLeg_" + side), sk.find_bone("Foot_" + side), inv * at, inv.basis * knee, w)
# --- точки на шкуре лошади ---
# точки заданы по взрослой лошади; у жеребёнка голова и шея ближе к груди
const FOAL := {"Head": [Vector2(1.747, 1.099), Vector2(1.685, .590), Vector2(1.15, .80)], "Neck3": [Vector2(1.532, .929), Vector2(1.502, .515), Vector2(.72, .60)], "Neck1": [Vector2(1.188, .647), Vector2(1.208, .388), Vector2(.72, .60)]}
# луч сбоку в позу покоя: [кость, точка, нормаль]
static func skin(h: HorseActor, side: float, y: float, z: float, bone: String) -> Array:
	var m := h.model.find_child("Horse", true, false) as MeshInstance3D
	if h.foal:
		if FOAL.has(bone): var f: Array = FOAL[bone]; var q: Vector2 = f[1] + (Vector2(y, z) - f[0]) * f[2]; y = q.x; z = q.y
		else: z *= .6; y = 1.24 + (y - 1.24) * .7
	if not m.mesh.has_meta("tri"): m.mesh.set_meta("tri", m.mesh.generate_triangle_mesh())
	var r: Dictionary = m.mesh.get_meta("tri").intersect_ray(Vector3(side * 1.2, y, z), Vector3(-side, 0, 0))
	return [bone, r.position, r.normal if r.normal.x * side > 0 else -r.normal] if r else [bone, Vector3(side * .15, y, z), Vector3(side, 0, 0)]
static func lips(h: HorseActor) -> Array:
	var ms: Mesh = (h.model.find_child("Horse", true, false) as MeshInstance3D).mesh
	if not ms.has_meta("lips"):
		var n := 0; var s := Vector3.ZERO; var edge := .93 if h.foal else 1.40
		for v in ms.get_faces():
			if v.z > edge: s += v; n += 1
		ms.set_meta("lips", s / maxi(n, 1))
	return ["Head", ms.get_meta("lips"), Vector3(0, -.8, .6)]
static func at(h: HorseActor, p: Array) -> Vector3:
	var b := h.sk.find_bone(p[0]); return h.sk.global_transform * (h.sk.get_bone_global_pose(b) * (h.sk.get_bone_global_rest(b).affine_inverse() * p[1]))
static func normal(h: HorseActor, p: Array) -> Vector3:
	var b := h.sk.find_bone(p[0]); return (h.sk.global_basis * (h.sk.get_bone_global_pose(b).basis * (h.sk.get_bone_global_rest(b).basis.inverse() * p[2]))).normalized()
static func look(sk: Skeleton3D, to: Vector3, w: float) -> void: # голова смотрит на дело, но не сворачивается
	var b := sk.find_bone("Head_2"); if b < 0: b = sk.find_bone("Head")
	var g := sk.get_bone_global_pose(b); var d := (sk.global_transform.affine_inverse() * to - g.origin).normalized(); var f := Vector3(0, 0, 1)
	var q := Quaternion(f, d); var a := q.get_angle(); if a > .62: q = Quaternion(q.get_axis(), .62)
	turn(sk, b, Quaternion.IDENTITY.slerp(q, w))
