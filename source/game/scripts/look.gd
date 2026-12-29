class_name Look
# Материалы персонажей: подмена по имени на рисованные шейдеры.
static var brush: Texture2D
const BRUSH := {"Skin": .22, "Shirt": .5, "Pants": .6, "Dress": .6, "Apron": .4, "Beard": .5, "Vest": .6, "Fur": .7, "Hair": .8, "EyeWhite": 0.0, "Petal": .3,
	"Denim": .75, "DenimLight": .6, "Trim": .4, "Boots": .7, "Brass": .5, "Brow": .3, "Mouth": 0.0, "Lips": .1, "NoseLine": 0.0, "Freckle": 0.0, "Fluff": .6, "Knit": .5, "Antler": .9, "Ribbon": .5, "Ribbon2": .5, "Bell": .3, "Shoe": .3}
# без контура: глаза и мелочь, где линия превратилась бы в грязь
const NO_LINE := ["EyePaint", "EyeWhite", "EyeBlack", "Eye", "EyeB", "Brow", "Mouth", "Lips", "NoseLine", "Freckle", "Petal", "Leaf", "LeafGreen", "Metal", "ShoeNail", "Buckle", "Brass", "Glow", "BellDark", "Cap"]
static var _lines := {}
# контур для next_pass любого рисованного материала; width в точках экрана (кадр 720)
static func outline(width := 1.3, max_width := 0.011) -> ShaderMaterial:
	var k := "%.2f/%.4f" % [width, max_width]
	if not _lines.has(k):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/outline.gdshader")
		m.set_shader_parameter("width_px", width); m.set_shader_parameter("max_width", max_width); _lines[k] = m
	return _lines[k]
static func dress(n: Node) -> void:
	if brush == null: brush = load("res://art/tex/brush.png")
	var paint: Shader = load("res://shaders/paint.gdshader")
	for m in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var o: Material = m.mesh.surface_get_material(i)
			var mm := ShaderMaterial.new(); mm.resource_name = o.resource_name
			mm.set_shader_parameter("brush_tex", brush)
			if not o.resource_name in NO_LINE: mm.next_pass = outline()
			if o.resource_name == "Coat": mm.shader = load("res://shaders/coat.gdshader")
			elif o.resource_name == "Cap": mm.shader = load("res://shaders/cap.gdshader")
			elif o.resource_name == "EyePaint":
				mm.shader = load("res://shaders/eye.gdshader"); mm.set_shader_parameter("blink_seed", float(n.get_instance_id() % 97) / 9.7)
			else:
				mm.shader = paint
				mm.set_shader_parameter("albedo", o.albedo_color)
				mm.set_shader_parameter("brush_amount", BRUSH.get(o.resource_name, .8))
				mm.set_shader_parameter("ao_amount", 1.0)
				match o.resource_name:
					"Hair": mm.set_shader_parameter("strand_amount", 1.0); mm.set_shader_parameter("shine_amount", .55)
					"Plaid": mm.set_shader_parameter("check_amount", .85); mm.set_shader_parameter("albedo2", Color("5c2430")); mm.set_shader_parameter("check_size", .062)
					"Blanket": mm.set_shader_parameter("mask_amount", 1.0)
					"Fur": mm.set_shader_parameter("mask_amount", 1.0); mm.set_shader_parameter("albedo2", Color("f6e8cc"))
					"Skin": mm.set_shader_parameter("mask_amount", .55); mm.set_shader_parameter("albedo2", Color("e8896a"))
					"Bell": mm.set_shader_parameter("glint", .35); mm.set_shader_parameter("glow", .12)
					"Shoe": mm.set_shader_parameter("glint", .8); mm.set_shader_parameter("glow", .10)
					"EyeWhite": mm.set_shader_parameter("glow", 0.6)
			m.set_surface_override_material(i, mm)
static func mats_of(m: MeshInstance3D) -> Array: # все материалы одной сетки
	return range(m.mesh.get_surface_count()).map(func(i): return m.get_surface_override_material(i))
static func mats(n: Node, name: String) -> Array:
	var r := []
	for m in n.find_children("*", "MeshInstance3D", true, false):
		if m.has_meta("rider") or not m.mesh: continue # всадник сидит внутри модели лошади, его не красим
		for i in m.mesh.get_surface_count():
			var mm = m.get_surface_override_material(i)
			if mm and mm.resource_name == name: r.append(mm)
	return r
# look из Game.make_horse -> модель лошади. mane: long|short|braids|waves|balls, bridle: ""|rope|simple|field|dress|cap, head: ""|flowers, shoes: bool, blanket: ""|цвет, saddle: ""|цвет
const MANES := ["long", "short", "braids", "waves", "balls"]
static func horse(model: Node, look: Dictionary) -> void:
	if not (look.has("coat_color") and look.has("points_color")):      # старое сохранение: масть берём по имени
		look = look.duplicate()
		for c in Game.COATS:
			if c.id == look.get("coat", "bay"): look.merge(c.v)
	for mm in mats(model, "Coat"):
		for k in ["points_amount", "sock_amount", "blaze_amount", "dapple_amount", "patch_amount", "patch_seed"]: mm.set_shader_parameter(k, float(look.get(k, 0.0)))
		mm.set_shader_parameter("spot_amount", 1.0 if look.get("coat", "") == "dalmatian" else 0.0)
		mm.set_shader_parameter("coat_color", Color(look.coat_color)); mm.set_shader_parameter("points_color", Color(look.points_color))
	var hair := Color(look.get("hair", "2a262b"))
	for mm in mats(model, "Hair"): mm.set_shader_parameter("albedo", hair)
	var mane: String = look.get("mane", "long"); if not mane in MANES: mane = "long"
	for m in MANES: _show(model, "Mane_" + m, m == mane)
	var sd: String = look.get("saddle", ""); var bl: String = look.get("blanket", ""); var head: String = look.get("head", "")
	_show(model, "Saddle", sd != "")
	var br: String = look.get("bridle", ""); if not br in BRIDLES: br = ""
	for b in BRIDLES: _show(model, "Bridle_" + b, b == br)
	if br != "": _bridle(model.find_child("Bridle_" + br), br, str(look.get("bridle_color", BRIDLES[br])))
	_show(model, "Blanket", bl != ""); _show(model, "BlanketWinter", false)
	_show(model, "FlowersMane", head == "flowers" or bool(look.get("flowers", false)))
	_show(model, "Antlers", false); _show(model, "Shoes", bool(look.get("shoes", false)))
	if sd != "":
		for mm in mats_of(model.find_child("Saddle")):
			if mm.resource_name == "SaddleLeather" or mm.resource_name == "Leather": mm.set_shader_parameter("albedo", Color(sd))
			elif mm.resource_name == "SaddleTrim": mm.set_shader_parameter("albedo", Color(sd).darkened(.35))
	if bl != "":
		for mm in mats(model, "Blanket"): mm.set_shader_parameter("albedo", Color(bl))
	for mm in mats(model, "EyeBlack"): var e: String = look.get("eye", ""); mm.set_shader_parameter("iris_amount", 0.0 if e == "" else 1.0); mm.set_shader_parameter("iris", Color(e if e != "" else "2a1d1a"))
	if model.find_child("Mane_foal", true, false):      # жеребёнок: светлая мордочка и живот, мягкий тёплый глаз
		for mm in mats(model, "Coat"): mm.set_shader_parameter("cream_amount", 1.0)
		for mm in mats(model, "EyeBlack"):
			mm.set_shader_parameter("iris_soft", 1.0); mm.set_shader_parameter("iris_amount", 1.0)
			if look.get("eye", "") == "": mm.set_shader_parameter("iris", Color("7a4522"))
	Shape.apply(model, look.get("shape", {}))
# уздечки: у каждой свой рисунок и свой цвет по умолчанию; цвет всегда красит главное, остальное подбирается к нему
const BRIDLES := {"rope": "c9a66b", "simple": "7a4526", "field": "8a5a34", "dress": "4e3024", "cap": "7a5a9a"}
static func _bridle(m: Node, kind: String, hex: String) -> void:
	if m == null: return
	var c := Color(hex); var warm := c.h < .12 or c.h > .93 or c.s < .18
	for mm in mats_of(m):
		match mm.resource_name:
			"Leather", "Cap": mm.set_shader_parameter("albedo", c)
			"Trim": mm.set_shader_parameter("albedo", Color("e0ad48") if kind != "field" else c.lightened(.45))
			"Accent": mm.set_shader_parameter("albedo", {"rope": Color("b5483a") if not c.h < .04 else Color("e7d3a4"), "field": Color("c8553a"), "dress": Color("3f8a86") if warm else Color("e2b765")}.get(kind, Color("c8402f")))
		if mm.resource_name == "Cap": mm.set_shader_parameter("trim_color", Color("f7e8c6") if c.v < .85 or c.s > .25 else Color("c98a5a")); mm.set_shader_parameter("bloom_color", Color("e8b24a") if not (c.h > .08 and c.h < .17) else Color("d9774a"))
static func _show(model: Node, name: String, on: bool) -> void:
	var m := model.find_child(name) as Node3D
	if m: m.visible = on
static func anim(n: Node) -> AnimationPlayer: return n.find_children("*", "AnimationPlayer", true, false)[0]

# тень человека: тонкую шею размытие съедает, и голова будто висит отдельно. Невидимые шея и плечи видны только в тени
static var sun_dir := Vector3.DOWN
static var _shade_m: ShaderMaterial
static func shade(sk: Skeleton3D) -> void:
	if _shade_m == null: _shade_m = ShaderMaterial.new(); _shade_m.shader = load("res://shaders/shade.gdshader")
	for v in [["Neck", Vector3(0, .02, 0), .17, .22, .44], ["Chest", Vector3(0, -.02, 0), .23, .19, .40], ["Head_2", Vector3(0, .11, .01), .18, .18, .38]]:
		if sk.find_bone(v[0]) < 0: continue
		var b := BoneAttachment3D.new(); b.bone_name = v[0]; sk.add_child(b); var c := CylinderMesh.new(); c.top_radius = v[2]; c.bottom_radius = v[3]; c.height = v[4]; c.radial_segments = 10; c.rings = 1
		var o := Shade.new(); o.base = v[1]
		if v[0] == "Head_2": var sp := SphereMesh.new(); sp.radius = v[2]; sp.height = v[4]; sp.radial_segments = 12; sp.rings = 6; o.mesh = sp
		else: o.mesh = c
		o.material_override = _shade_m; b.add_child(o)
