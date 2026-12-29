class_name Care
# Забота с настоящими касаниями: погладить, обнять, почистить, угостить, залезть в седло и слезть.
var main; var pl: Player; var h: HorseActor
var s := 1.0               # с какого бока стоит герой
var t := 0.0               # время дела
var len := 1.0
var _food: Node3D
var _hip := Vector3.ZERO; var _yaw := 0.0
func _init(m, p: Player, horse: HorseActor) -> void: main = m; pl = p; h = horse
func k() -> float: return Tales.size_of(h.data)
func wside() -> Vector3: return Vector3(cos(h.yaw), 0, -sin(h.yaw)) * s
func wfwd() -> Vector3: return Vector3(h.fwd().x, 0, h.fwd().y)
func ramp(a: float, b: float) -> float: return smoothstep(a, b, t)
func near(p: Array) -> Vector3: return Touch.at(h, p)
# доска времени: играет pose каждый кадр, пока не выйдет время
func play(time: float, pose: Callable, base := "idle") -> void:
	t = 0; len = time; pl.busy = time + 1; pl.speed = 0; pl._clip = ""; pl.clip(base); pl.pose = pose
	while t < len:
		await main.get_tree().process_frame
		if not main.paused: t += main.get_process_delta_time()
	pl.pose = Callable(); pl.model.position = Vector3.ZERO; pl.model.rotation = Vector3.ZERO; pl.busy = 0
func _env() -> float: return minf(smoothstep(0, .32, t), 1 - smoothstep(len - .32, len, t)) # плавно взяться и отпустить
func _lean(a: float) -> void: # наклон корпуса вперёд, голова держит взгляд
	if absf(a) < .003: return
	var q := Quaternion(Vector3.RIGHT, a * .5)
	for b in ["Abdomen", "Torso"]: Touch.turn(pl.sk, pl.sk.find_bone(b), q)
	Touch.turn(pl.sk, pl.sk.find_bone("Head_2"), Quaternion(Vector3.RIGHT, -a * .45))
func _reach(y: float) -> float: return clampf((1.02 - y) * 1.25, 0, .85) # до низких точек (жеребёнок) наклониться
func _step(hand: String, p: Vector3, far: float, w: float) -> void: # не достаёт рука: подшагнуть
	var a: Vector3 = pl.sk.global_transform * pl.sk.get_bone_global_pose(pl.sk.find_bone("UpperArm_" + hand)).origin - (pl.model.global_position - pl.global_position); var d := p - a; var up := d.y; d.y = 0
	var r := sqrt(maxf(.01, far * far - up * up)); var need := clampf(d.length() - r, 0, .45); pl.model.global_position = pl.global_position + d.normalized() * need * w
func near_hand() -> String: return "R" if s > 0 else "L" # рука со стороны хвоста
func far_hand() -> String: return "L" if s > 0 else "R"
# --- погладить: ладонь скользит по шее, вторая у щеки; hug: обнять за шею
func pet(hug: bool) -> void:
	h.look_to = s * (.42 if hug else .16); h.nod = .12 if hug else .2
	var a := Touch.skin(h, s, 1.60, 1.10, "Head"); var b := Touch.skin(h, s, 1.42, .86, "Neck3"); var c := Touch.skin(h, s, 1.50, 1.30, "Head")
	var o := Touch.skin(h, -s, 1.45, .92, "Neck3")
	if hug: a = Touch.skin(h, s, 1.56, .93, "Neck3"); b = Touch.skin(h, s, 1.30, .70, "Neck1")
	var n := [0]
	await play(2.5 if not hug else 2.3, func():
		var e := _env(); var pa := near(a); var pb := near(b); _lean(_reach(pa.y) * e + (.10 * e if hug else .0))
		if hug:
			var top := near(o); _step(far_hand(), pa.lerp(pb, .3), .30, e)
			Touch.hand(pl.sk, far_hand(), top + Vector3(0, .02, 0), -wside() + Vector3(0, .1, 0) + wfwd() * .1, wside(), e, .9)
			Touch.hand(pl.sk, near_hand(), pb.lerp(pa, .25), -wside() * .4 - wfwd() * .5 + Vector3.UP * .35, -Touch.normal(h, b), e, .5)
			Touch.turn(pl.sk, pl.sk.find_bone("Head_2"), Quaternion(Vector3.UP, s * .35 * e) * Quaternion(Vector3.FORWARD, s * .22 * e))
			if n[0] == 0 and t > .2: n[0] = 1; Sound.play("stroke", -2)
		else:
			var w := .5 - .5 * cos(t * 5.2); var p := pa.lerp(pb, w); var nn := Touch.normal(h, a).lerp(Touch.normal(h, b), w); p += nn * .035 * maxf(0, -sin(t * 5.2)) # вниз по шерсти, обратно чуть приподняв
			_step(near_hand(), pb, .52, e)
			Touch.hand(pl.sk, near_hand(), p, (Vector3.UP * .35 - wfwd() * .8 - wside() * .1), -nn, e, .5)
			Touch.hand(pl.sk, far_hand(), near(c) + Vector3(0, sin(t * 2.6) * .03, 0), (Vector3.UP * .75 - wfwd() * .35 - wside() * .35), -Touch.normal(h, c), e * .98, .35)
			if t > .25 + n[0] * 1.208 and t < len - .5: n[0] += 1; Sound.play("stroke")) # каждый раз, когда ладонь идёт по шерсти
	h.look_to = 0; h.nod = 0
# --- маленький зверь (щенок, козочка): подойти, наклониться, почесать за ушком
static func small(m, p: Player, n: Npc) -> void:
	var c := Care.new(m, p, null); var d: Vector2 = n.pos2() - p.pos2(); d = d.normalized() if d.length() > .05 else Vector2(0, -1); n.face(p.pos2()); n.one_shot = maxf(n.one_shot, 2.6)
	var sk: Skeleton3D = n.model.find_children("*", "Skeleton3D", true, false)[0]; var hb := sk.find_bone("Head"); var head := func() -> Vector3: return sk.global_transform * (sk.get_bone_global_pose(hb).origin) + Vector3(0, .07, 0) * n.model.scale.y
	var hd: Vector3 = head.call(); var gap := maxf(.62, Vector2(hd.x, hd.z).distance_to(n.pos2()) + .46); var to := n.pos2() - d * gap; var from := p.pos2(); p.busy = 3; p.clip("walk")
	if not Obstacles.blocked(to, .2): var tw: Tween = m.create_tween(); tw.tween_method(func(q): p.place(from.lerp(to, q)), 0.0, 1.0, clampf(from.distance_to(to) * .35, .1, .6)); await tw.finished
	p.face(n.pos2())
	await c.play(2.0, func():
		var e := c._env(); var hp: Vector3 = head.call(); c._lean((c._reach(hp.y) + .12) * e); p.model.position.y = -.0; var f := Vector3(sin(p.yaw), 0, cos(p.yaw)); var sd := Vector3(f.z, 0, -f.x)
		Touch.hand(p.sk, "R", hp + sd * sin(c.t * 9) * .035, f * .9 + Vector3(0, -.45, 0), Vector3(0, -1, 0) + f * .2, e, .3))
# --- почистить: щётка ходит по спине и боку
func groom() -> void:
	h.look_to = s * .25
	var top := [Touch.skin(h, s, 1.34, .36, "Torso3"), Touch.skin(h, s, 1.36, -.12, "Torso2")]; var low := [Touch.skin(h, s, 1.12, .30, "Torso3"), Touch.skin(h, s, 1.12, -.18, "Torso2")]; var rest := Touch.skin(h, s, 1.38, .5, "Torso3")
	pl.tool = Env.make("brush"); pl.tool_bone.add_child(pl.tool); var n := [0]
	var bh := "R"; var other := "L"
	await play(3.2 if h.soil < .5 else 4.6, func():
		var e := _env(); var u := t * .72; var row: Array = top if fmod(u, 2.0) < 1.0 else low; var f := fmod(u, 1.0); var w := smoothstep(0, .72, f) * (1.0 - smoothstep(.78, 1.0, f))
		var next: Array = low if fmod(u, 2.0) < 1.0 else top; var p := near(row[0]).lerp(near(row[1]), w).lerp(near(next[0]), smoothstep(.8, 1.0, f)); var nn := Touch.normal(h, row[0])
		p += nn * (.05 + .05 * smoothstep(.74, .84, f) * (1 - smoothstep(.94, 1, f))); _lean((_reach(p.y - .12) + .06) * e)
		Touch.hand(pl.sk, bh, p, Vector3.UP * .75 - wside() * .2 + wfwd() * .3, -nn, e)
		Touch.hand(pl.sk, other, near(rest), Vector3.UP * .7 - wside() * .5, -Touch.normal(h, rest), e * (1.0 if s > 0 else 0.0))
		if int(u) >= n[0]:
			n[0] = int(u) + 1; Sound.play("brush_stroke", -2)
			if h.soil > .12: main._burst(p, 9, Color(.80, .66, .46, .7), .30, .7, .9, main.shape_tex("dot"), -.4); h.data["dirt"] = maxf(0, float(h.data.get("dirt", 0.0)) - .26))
	if pl.tool: pl.tool.queue_free(); pl.tool = null
	h.look_to = 0
# --- угостить: ладонь под губами, угощение убывает укусами, лошадь жуёт
func feed(mesh: String) -> void:
	h.look_to = s * .16; h.nod = .1 if h.foal else .72; var lp := Touch.lips(h); var ch := Touch.skin(h, s, 1.56, 1.24, "Head"); var bites := [0]
	_food = Treat.make(mesh); main.add_child(_food); _food.visible = false; var hd := "R"; var ot := "L"
	await play(4.1, func():
		var e := minf(smoothstep(0, .35, t), 1 - smoothstep(2.35, 2.75, t)); var L := near(lp); var off := 1 - smoothstep(.45, .85, t) # лошадь дотягивается
		var p := L + Vector3(0, -.055, 0) + (wfwd() * .20 + Vector3(0, -.10, 0)) * off; _lean(_reach(p.y + .06) * e); _step(hd, p, .50, minf(smoothstep(0, .35, t), 1 - smoothstep(len - .35, len, t)))
		Touch.hand(pl.sk, hd, p, -wfwd() * .9 + Vector3(0, -.05, 0), Vector3.UP, e, .7)
		var c := pl.sk.find_bone("Hand_" + hd); var palm := pl.sk.global_transform * (pl.sk.get_bone_global_pose(c) * (pl.sk.get_bone_global_rest(c).affine_inverse() * (pl.sk.get_bone_global_rest(c).origin + Vector3(-.085, -.03, 0))))
		_food.visible = t > .12 and bites[0] < 3; _food.global_position = palm + Vector3(0, .040 if mesh == "tr_apple" else .024, 0); _food.global_rotation = Vector3(PI / 2, h.yaw, 0) if mesh != "tr_apple" else Vector3.ZERO
		_food.scale = Vector3.ONE * [1.0, .72, .45, .01][bites[0]]
		if bites[0] < 3 and t > .95 + bites[0] * .5:
			bites[0] += 1; h.chew = [1.0, 1.0, 3.9][bites[0] - 1]; crumbs(L, mesh)
			if bites[0] == 1: Sound.eat({"tr_apple": "apple", "tr_carrot": "carrot"}.get(mesh, "hay")) # откусывает и жуёт, одна дорожка
		var e2 := minf(smoothstep(2.55, 3.0, t), 1 - smoothstep(len - .3, len, t)) # потом погладить по морде
		var cp := near(ch)
		if t > 2.5: _step(ot if s < 0 else hd, cp, .52, 1 - smoothstep(len - .35, len, t))
		Touch.hand(pl.sk, ot if s < 0 else hd, cp + Vector3(0, sin(t * 4.5) * .05, 0), Vector3.UP * .8 - wfwd() * .5, -Touch.normal(h, ch), e2, .5))
	_food.queue_free(); h.look_to = 0; h.nod = 0
func crumbs(p: Vector3, mesh: String) -> void: main._burst(p, 5, {"tr_apple": Color("f4e3b0"), "tr_carrot": Color("e98a3a")}.get(mesh, Color("dcb95a")), .026, .5, .6, main.shape_tex("crumb"), -4.0)
# --- залезть: руки на холку, нога в стремя, подтянуться и перекинуть ногу
func _climb(q: float) -> void: # q 0 стоит у бока, 1 в седле
	var sd := wside(); var fw := wfwd(); var base := h.global_position; var sp: Vector3 = h.saddle_point.global_position; var lh := near_hand(); var nearf := "L" if s > 0 else "R"; var farf := "R" if s > 0 else "L"
	var up := smoothstep(.22, .62, q); var over := smoothstep(.55, .95, q)
	# таз: у бока, над боком, в седле
	var g0 := base + sd * .56 + fw * .12 + Vector3(0, .84 - .07 * sin(clampf(q / .25, 0, 1) * PI), 0); var g1 := base + sd * .33 + fw * .06 + Vector3(0, sp.y - base.y - .02, 0); var g2 := sp + Vector3(0, .02, 0)
	var hip := g0.lerp(g1, up).lerp(g2 + Vector3(0, .10 * sin(over * PI), 0), over)
	pl.model.rotation = Vector3.ZERO
	var yaw := lerp_angle(atan2(-sd.x, -sd.z), h.yaw, over); pl.global_rotation = Vector3(0, yaw, 0)
	_lean(.55 * sin(clampf((q - .15) / .8, 0, 1) * PI))
	var hb := pl.sk.find_bone("Hips"); var now: Vector3 = pl.sk.global_transform * pl.sk.get_bone_global_pose(hb).origin; pl.model.global_position += hip - now
	var hold := 1 - smoothstep(.86, 1.0, q); var grab := smoothstep(0, .16, q) * hold
	var mane: Vector3 = sp + fw * .30 + Vector3(0, .02, 0)
	Touch.hand(pl.sk, far_hand(), mane + sd * .03, fw * .5 - sd * .8, Vector3.DOWN, grab, .8)
	Touch.hand(pl.sk, lh, (sp + sd * .06 - fw * .02 + Vector3(0, .03, 0)).lerp(mane, over), -sd * .9 + fw * .4, Vector3.DOWN, grab, .8)
	var stir := base + sd * .38 + fw * .16 + Vector3(0, .62, 0) * k(); var leg := smoothstep(.04, .2, q) * (1 - smoothstep(.8, .98, q))
	Touch.foot(pl.sk, nearf, stir, (fw * .5 - sd * .2 + Vector3.UP * .5) if over < .5 else (fw + sd * .4), leg)
	var gnd := base + sd * .58 - fw * .02 + Vector3(0, .08, 0); var hang := hip + sd * .10 - fw * .12 - Vector3(0, .70, 0); var top := base - fw * .42 + Vector3(0, sp.y - base.y + .22, 0); var end := sp - sd * .33 + fw * .08 - Vector3(0, .58, 0)
	var o1 := smoothstep(.55, .75, q); var o2 := smoothstep(.75, .97, q)
	var ft := gnd.lerp(hang, up).lerp(top, o1).lerp(end, o2); Touch.foot(pl.sk, farf, ft, (fw + Vector3.DOWN * .3 if o2 > 0 else -sd + fw * .4), smoothstep(0, .1, q) * (1 - smoothstep(.88, 1.0, q)))
func mount() -> void:
	h.mode = "still"; h.clip("idle"); h.look_to = s * .2
	var rode := [false]
	await play(1.25, func():
		var q := clampf(t / len, 0, 1)
		if q > .55 and not rode[0]: rode[0] = true; pl._clip = ""; pl.ap.play("ride_idle", .4); pl._clip = "ride_idle"; Sound.play("snort", -10); 
		_climb(q))
	h.look_to = 0
func dismount() -> void:
	h.mode = "still"; h.clip("idle"); var down := [false]; pl._clip = ""; pl.clip("ride_idle"); pl.ap.advance(.25); _climb(1.0) # без мигания на земле
	await play(.95, func():
		var q := 1 - clampf(t / len, 0, 1)
		if q < .6 and not down[0]: down[0] = true; pl.ap.play("idle", .35); pl._clip = "idle"
		_climb(q), "ride_idle")
