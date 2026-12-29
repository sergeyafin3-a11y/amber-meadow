class_name Garden extends Node3D
var main
var plots: Array[Node3D] = []
var mark: MeshInstance3D
var soil_mat := {}
func setup(m) -> void:
	main = m
	for i in Game.MAX_PLOTS:
		var n := Node3D.new(); add_child(n); plots.append(n); redraw(i)
	mark = MeshInstance3D.new(); var t := BoxMesh.new(); t.size = Vector3(1.66, .03, 1.56); mark.mesh = t
	var mm := StandardMaterial3D.new(); mm.albedo_color = Color(1, .93, .65, .32); mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mark.material_override = mm
	add_child(mark); mark.visible = false
	Game.plot_changed.connect(redraw)
func center(i: int) -> Vector2: return Layout.GARDEN.position + Vector2((i % 6 + .5) * 1.8, (i / 6 + .5) * 1.7)
func at(p: Vector2) -> int:
	var q := (p - Layout.GARDEN.position) / Vector2(1.8, 1.7)
	if q.x < -.35 or q.y < -.35 or q.x > 6.35 or q.y > 4.35: return -1
	return clampi(int(q.y), 0, 3) * 6 + clampi(int(q.x), 0, 5)
func stage(p: Dictionary) -> int: # 1 росток, 2 подрос, 3 урожай
	var need: int = Game.CROPS[p.crop]
	return 3 if int(p.grow) >= need else (2 if int(p.grow) >= maxi(1, need - 1) else 1)
func redraw(i: int) -> void:
	var n := plots[i]; var c := center(i)
	n.position = Vector3(c.x, main.world.height(c.x, c.y), c.y)
	for k in n.get_children(): k.queue_free()
	var p: Dictionary = Game.s.plots[i]
	if p.st in ["till", "plant"]:
		var s := Env.make("soil_wet" if p.wet else "soil"); n.add_child(s)
	if p.st == "weed":
		for k in 3:
			var w := Env.make("weed"); n.add_child(w); w.position = Vector3(sin(i * 3.1 + k * 2.1) * .5, 0, cos(i * 1.7 + k * 2.6) * .45); w.rotation.y = i + k * 2; w.scale = Vector3.ONE * (.8 + .15 * k)
	elif p.st == "plant":
		var off := [Vector3(-.42, .1, -.36), Vector3(.42, .1, -.36), Vector3(-.42, .1, .38), Vector3(.42, .1, .38)] if p.crop != "pumpkin" else [Vector3(0, .1, 0)]
		for k in off.size():
			var w := Env.make("%s_%d" % [p.crop, stage(p)]); n.add_child(w); w.position = off[k]; w.rotation.y = i * 1.3 + k * 1.9
# итог дела проявляется плавно: грядка поднимается, росток тянется вверх, земля темнеет от воды
func appear(i: int, what: String) -> void:
	var n := plots[i]; if n.get_child_count() == 0: return
	if what == "soil":
		var s: Node3D = n.get_child(0); s.scale.y = .06; s.create_tween().tween_property(s, "scale:y", 1.0, .75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	elif what == "sprout":
		for k in range(1, n.get_child_count()):
			var w: Node3D = n.get_child(k); w.scale = Vector3.ONE * .02; var tw := w.create_tween(); tw.tween_interval(.12 * k); tw.tween_property(w, "scale", Vector3.ONE, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	elif what == "wet":
		var m: MeshInstance3D = n.get_child(0).find_children("*", "MeshInstance3D", true, false)[0]; var to: ShaderMaterial = m.get_surface_override_material(0); var d := Env.make("soil"); var dry: Color = (d.find_children("*", "MeshInstance3D", true, false)[0].get_surface_override_material(0) as ShaderMaterial).get_shader_parameter("albedo"); d.free()
		var own: ShaderMaterial = to.duplicate(); var wet: Color = to.get_shader_parameter("albedo"); own.set_shader_parameter("albedo", dry); m.set_surface_override_material(0, own)
		var tw := m.create_tween(); tw.tween_method(func(v: float): own.set_shader_parameter("albedo", dry.lerp(wet, v)), 0.0, 1.0, 1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT); tw.tween_callback(func(): m.set_surface_override_material(0, to))
func verb(i: int) -> String:
	var p: Dictionary = Game.s.plots[i]
	match p.st:
		"weed": return "Прополоть"
		"grass": return "Вскопать"
		"till": return "Посадить"
		"plant":
			if stage(p) == 3: return "Собрать урожай"
			if not p.wet: return "Полить"
	return ""
func work(i: int) -> void:
	var p: Dictionary = Game.s.plots[i]; var pl: Player = main.player; var v := verb(i); var c := center(i); var ch := Chores.new(main)
	if v == "": return
	if v == "Посадить":
		if main.seed_choice == "" or Game.count("seed_" + main.seed_choice) == 0:
			await main.choose_seed() # выбрали и сразу сажаем
			if main.seed_choice == "" or Game.count("seed_" + main.seed_choice) == 0: return
	await ch.approach(c)
	var done := func(what: String) -> void: Game.plot_changed.emit(i); appear(i, what); Game.touch(); main.story.event("garden", p.st)
	match v:
		"Прополоть":
			await ch.move("pickup", 1.0, 1.35, [[.55, func(): Sound.play("dig", -8)], [.72, func():
				for w in plots[i].get_children(): ch.lift(w, .75)
				main.dust(plots[i].position + Vector3(0, .1, 0), 5); p.st = "till"; Game.deed(.014); done.call("soil")]])
		"Вскопать":
			await ch.move("hoe", 1.0, 1.4, [[.78, func(): Sound.play("dig", -6); main.dust(plots[i].position + Vector3(0, .1, 0), 7); p.st = "till"; Game.deed(.010); done.call("soil")]], "hoe")
		"Посадить":
			var crop: String = main.seed_choice; Game.take("seed_" + crop)
			await ch.move("plant", 1.15, 1.7, [[.95, func(): _seeds(ch.palm(), i)], [1.05, func(): Sound.play("plant", -7)], [1.3, func():
				p.st = "plant"; p.crop = crop; p.grow = 0; p.wet = false; Game.deed(.012); done.call("sprout")]])
		"Полить":
			await ch.pour(func(): p.wet = true; Game.deed(.008); done.call("wet"))
		"Собрать урожай":
			var crop: String = p.crop; var n: int = {"carrot": 3, "millet": 3, "pumpkin": 1, "sunflower": 2}[crop] + (1 if Game.built("compost") else 0)
			await ch.move("pickup", 1.0, 1.35, [[.68, func():
				for w in plots[i].get_children().slice(1): ch.lift(w, .8)
				Sound.play("plant", -10); p.st = "till"; p.crop = ""; p.grow = 0; Game.deed(.014); done.call("")], [1.2, func(): Sound.play("harvest_pop", -5); Game.give(crop, n); Game.s.flags["n_harvest"] = int(Game.s.flags.get("n_harvest", 0)) + n; main.story.event("harvest", crop)]])
func _seeds(from: Vector3, i: int) -> void: # горсть семян сыплется из ладони
	var to := plots[i].global_position; var sm := SphereMesh.new(); sm.radius = .02; sm.height = .035; sm.radial_segments = 6; sm.rings = 3; var mm := StandardMaterial3D.new(); mm.albedo_color = Color("e9c27a"); mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.material = mm
	for k in 7:
		var b := MeshInstance3D.new(); b.mesh = sm; add_child(b); b.global_position = from; var q := from.lerp(to, .55) + Vector3(sin(k * 2.4) * .16, 0, cos(k * 1.7) * .14); q.y = to.y + .1; b.visible = false
		var tw := b.create_tween(); tw.tween_interval(.05 * k); tw.tween_callback(b.show); tw.tween_property(b, "global_position:y", q.y, .32).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); tw.parallel().tween_property(b, "global_position:x", q.x, .32); tw.parallel().tween_property(b, "global_position:z", q.z, .32); tw.tween_interval(.2); tw.tween_property(b, "scale", Vector3.ONE * .05, .3); tw.tween_callback(b.queue_free)
