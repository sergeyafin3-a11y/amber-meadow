class_name Hero
# Герой по описанию из Game.s.me: hero_girl.glb / hero_boy.glb, внутри голова с формами лица, причёски, наряды и шляпы отдельными сетками.
const NOHAT := ["", "hat_none"]
const GLOVES := {"rider": Color("efe2c8"), "winter": Color("f3e6cc")}
static func build(me: Dictionary) -> Node3D:
	var sex: String = me.get("sex", "girl")
	var n: Node3D = load("res://art/models/hero_%s.glb" % sex).instantiate()
	var hairs: Array = Game.HERO_HAIRS[sex].map(func(h): return h[0])
	var hair: String = me.get("hair", ""); if not hair in hairs: hair = hairs[0]
	var body: String = me.get("body", "overalls"); if n.find_child("Wear_" + body) == null: body = "overalls"
	var hat: String = me.get("hat", "hat_none")
	var keep := ["Head", "Hands", "Hair_" + hair, "Wear_" + body]
	if me.get("freckles", false): keep.append("Freckles")
	if not hat in NOHAT: keep.append("Hat_" + hat.trim_prefix("hat_"))
	for m in n.find_children("*", "MeshInstance3D", true, false):
		if not String(m.name) in keep: m.get_parent().remove_child(m); m.free()
	Look.dress(n)
	recolor(n, me)
	# под шляпой причёска прижимается
	var h := n.find_child("Hair_" + hair) as MeshInstance3D
	if h and not hat in NOHAT and hat != "hat_star": _shape(h, "hat", 1.0)
	dye(n, "Wear_" + body, body, me)
	if not hat in NOHAT: dye(n, "Hat_" + hat.trim_prefix("hat_"), hat, me)
	apply_face(n, me)
	return n
# расцветка вещи: таблица Game.WEAR_COLS
static func dye(n: Node, part: String, id: String, me: Dictionary) -> void:
	var a: Array = Game.WEAR_COLS.get(id, []); var m := n.find_child(part, true, false) as MeshInstance3D
	if a.is_empty() or m == null: return
	var d: Dictionary = a[clampi(int(me.get("cols", {}).get(id, 0)), 0, a.size() - 1)][1]
	for mm in Look.mats_of(m):
		if not d.has(mm.resource_name): continue
		var v = d[mm.resource_name]
		if v is String: mm.set_shader_parameter("albedo", Color(v)); continue
		mm.set_shader_parameter("albedo", Color(v[0])); mm.set_shader_parameter("albedo2", Color(v[2]))
		if v[1] == 4: mm.set_shader_parameter("check_amount", .85); mm.set_shader_parameter("check_size", .062)
		else: mm.set_shader_parameter("print_kind", v[1])
# цвета кожи, волос и глаз без пересборки
static func recolor(n: Node, me: Dictionary) -> void:
	var skin := Color(Game.SKINS[clampi(int(me.get("skin", 1)), 0, Game.SKINS.size() - 1)])
	var hair := Color(Game.HERO_HAIR_COLORS[clampi(int(me.get("hair_color", 0)), 0, Game.HERO_HAIR_COLORS.size() - 1)])
	var eye := Color(Game.EYES[clampi(int(me.get("eyes", 0)), 0, Game.EYES.size() - 1)][1])
	var deep := 1.0 - skin.get_luminance()      # тёмной коже румянец глубже
	var blush := skin.lerp(Color(.86, .33, .24), .40).lerp(Color(skin.r * .95, skin.g * .62, skin.b * .55), clampf(deep, 0, 1) * .6)
	var c := {"Skin": skin, "Hair": hair, "Brow": hair.darkened(.38).lerp(Color(.25, .14, .1), .25), "Lips": skin.lerp(Color(.78, .26, .24), .42), "Mouth": skin.lerp(Color(.36, .08, .09), .74),
		"NoseLine": skin.lerp(Color(.55, .2, .12), .40), "Freckle": skin.lerp(Color(.52, .24, .10), .48)}
	for k in c:
		for mm in Look.mats(n, k): mm.set_shader_parameter("albedo", c[k])
	for mm in Look.mats(n, "Skin"): mm.set_shader_parameter("albedo2", blush)
	var gl: String = me.get("body", "overalls")
	if gl in GLOVES and n.find_child("Hands", true, false):
		for mm in Look.mats_of(n.find_child("Hands", true, false)): mm.set_shader_parameter("albedo", GLOVES[gl]); mm.set_shader_parameter("mask_amount", 0.0)
	for mm in Look.mats(n, "EyePaint"):
		mm.set_shader_parameter("iris_color", eye); mm.set_shader_parameter("skin_color", skin); mm.set_shader_parameter("lash_amount", 1.0 if me.get("sex", "girl") == "girl" else .35)
# ползунки лица: дёшево, можно звать каждый кадр
static func apply_face(n: Node, me: Dictionary) -> void:
	var f: Dictionary = me.get("face", {})
	for k in ["Head", "Freckles"]:
		var m := n.find_child(k, true, false) as MeshInstance3D
		if m == null: continue
		for s in Game.FACE:
			var v := clampf(float(f.get(s[0], 0.0)), -1, 1)
			_shape(m, s[0] + "_p", maxf(v, 0)); _shape(m, s[0] + "_n", maxf(-v, 0))
static func _shape(m: MeshInstance3D, k: String, v: float) -> void:
	var i := m.find_blend_shape_by_name(k)
	if i >= 0: m.set_blend_shape_value(i, v)
