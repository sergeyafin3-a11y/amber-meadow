class_name Env
# Предметы мира: art/models/env/<имя>.glb с рисованными материалами (shaders/prop.gdshader, shaders/foliage.gdshader).
# make(имя) -> Node3D; has(имя); meshes(имя) -> [[Mesh с материалами, Transform3D], ...] для MultiMesh;
# set_glow(v) яркость окон и фонарей (день ~0.25, вечер ~1.6); shake(node, сила) тряска кроны дерева из make().
static var cache := {}
static var mat_cache := {}
static var mesh_cache := {}
static var glows: Array[ShaderMaterial] = []
static var glow_now := 0.35
const DIR := "res://art/models/env/%s.glb"
# начало имени материала: параметры prop.gdshader
const KIND := {
	"Wood": {"grain": 1.0}, "Plank": {"grain": 1.0, "wear": .8}, "Trim": {"grain": .7}, "Paint": {"grain": .8, "wear": 1.0},
	"Shingle": {"grain": .8, "wear": .7}, "Roof": {"grain": .35, "wear": .9, "wash": 1.2}, "Hay": {"straw": 1.0, "ink_a": .45, "rim_ink": .4, "wash": 1.2},
	"Stone": {"rim_ink": .55, "wear": 1.0, "wash": 1.4}, "Metal": {"wear": 1.0, "rim_ink": .3}, "Soil": {"wash": 1.5, "straw": .35, "ink_a": .4},
	"Plaster": {"wash": 1.2, "wear": .5}, "Brick": {"wear": .8}, "Bark": {"grain": .9, "rim_ink": .55}, "Round": {"rim_ink": .7}, "Fur": {"rim_ink": .75, "wash": .9}, "FurSkin": {"rest_uv": true}, "FurSkinCow": {"patches": 1.0}, "FurSkinGoat": {"patches": 1.0, "patch_tint": Vector3(.58, .38, .26)}, "FurMuzzle": {"rest_uv": true}, "FurHoof": {"rest_uv": true}, "FurEye": {"rest_uv": true, "rim_ink": 0.0}, "FurGlint": {"rest_uv": true, "rim_ink": 0.0}, "FurHorn": {"rest_uv": true},
	"Cloth": {"rim_ink": .3, "wash": .8}, "StoneMix": {"rim_ink": .4}, "WoodMix": {"wear": .75}, "RoundMix": {"rim_ink": .5}, "ClothCrowd": {"cheer": 1.0, "rim_ink": .45, "wash": .6}, "Glow": {"ink_a": .7, "wash": .5, "glass": 1.0}}
static func has(n: String) -> bool: return ResourceLoader.exists(DIR % n)
static func material(o: Material) -> ShaderMaterial:
	var nm: String = o.resource_name if o else "Wood"
	var key: String = nm + "|" + (o.albedo_color.to_html() if o is BaseMaterial3D else "")
	if mat_cache.has(key): return mat_cache[key]
	var m := ShaderMaterial.new(); m.resource_name = nm
	var fol := nm.begins_with("Foliage")
	m.shader = load("res://shaders/foliage.gdshader") if fol else load("res://shaders/prop.gdshader")
	m.set_shader_parameter("brush_tex", load("res://art/tex/brush.png"))
	m.set_shader_parameter("strokes", load("res://art/tex/leaf_strokes.png"))
	if o is BaseMaterial3D: m.set_shader_parameter("albedo", o.albedo_color)
	if nm.ends_with("Mix"): m.set_shader_parameter("sq", true)
	if fol: m.set_shader_parameter("leaf_tex", load("res://art/tex/leaf.png"))
	else:
		for k in KIND:
			if nm.begins_with(k):
				for p in KIND[k]: m.set_shader_parameter(p, KIND[k][p])
		if nm.begins_with("Glow"): m.set_shader_parameter("glow", glow_now); glows.append(m)
	mat_cache[key] = m
	return m
static func set_glow(v: float) -> void:
	glow_now = v
	for m in glows: m.set_shader_parameter("glow", v)
static func _scene(n: String) -> PackedScene:
	if not cache.has(n): cache[n] = load(DIR % n) if has(n) else null
	return cache[n]
static func make(n: String) -> Node3D:
	var ps := _scene(n)
	if ps == null:
		var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(.4, .5, .4); mi.mesh = b; mi.position.y = .25
		var r := Node3D.new(); r.add_child(mi); return r
	var node: Node3D = ps.instantiate()
	for m in node.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count(): m.set_surface_override_material(i, material(m.mesh.surface_get_material(i)))
	for ap in node.find_children("*", "AnimationPlayer", true, false): # звери сразу дышат, мельница крутится
		for c in ["idle", "spin"]: if ap.has_animation(c): ap.autoplay = c; break
	return node
static func meshes(n: String) -> Array:
	if mesh_cache.has(n): return mesh_cache[n]
	var out := []; var ps := _scene(n)
	if ps:
		var node: Node3D = ps.instantiate()
		for m in node.find_children("*", "MeshInstance3D", true, false):
			var t := Transform3D.IDENTITY; var k: Node = m
			while k and k != node:
				if k is Node3D: t = k.transform * t
				k = k.get_parent()
			var me: Mesh = m.mesh.duplicate()
			for i in me.get_surface_count(): me.surface_set_material(i, material(m.mesh.surface_get_material(i)))
			out.append([me, t])
		node.free()
	mesh_cache[n] = out
	return out
static func shake(node: Node3D, power: float) -> void: # крона из make(): свои материалы, чтобы качалось одно дерево
	for m in node.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var mm: ShaderMaterial = m.get_surface_override_material(i)
			if mm == null or not mm.resource_name.begins_with("Foliage"): continue
			if not mm.has_meta("own"): mm = mm.duplicate(); mm.set_meta("own", true); m.set_surface_override_material(i, mm)
			mm.set_shader_parameter("shake", power)
