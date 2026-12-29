class_name WorldBatch extends Node3D
# Огород: сорняки, грядки и всходы рисуются пачками (MultiMesh), сами узлы garden.gd остаются на месте и только прячутся.
var src: Node3D
var at: Vector2
var left := .1      # сколько секунд ещё обновлять (после посадки грядка «подпрыгивает»)
var mms := {}
func setup(s: Node3D, c: Vector2) -> void:
	src = s; at = c; Game.plot_changed.connect(func(_i): left = 1.2); Game.day_started.connect(func(_n): left = 1.2)
func _find(n: Node, out: Dictionary) -> void:
	for c in n.get_children():
		if c.is_queued_for_deletion(): continue
		if c is MeshInstance3D and c.get_parent() != src:
			c.visible = false
			var k = c.mesh
			if not out.has(k): out[k] = []
			out[k].append(c)
		_find(c, out)
func step(dt: float) -> void:
	if left <= 0 or src == null: return
	left -= dt
	var by := {}; _find(src, by)
	for k in mms: if not by.has(k): mms[k].visible = false
	for k in by:
		if not mms.has(k):
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; var me: Mesh = k.duplicate()
			for i in me.get_surface_count(): me.surface_set_material(i, by[k][0].get_surface_override_material(i))
			mm.mesh = me; mms[k] = MultiMeshInstance3D.new(); mms[k].multimesh = mm; mms[k].visibility_range_end = 55
			if me.get_aabb().size.y < .5: mms[k].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mms[k])
		var m: MultiMesh = mms[k].multimesh; var xs: Array = by[k]; mms[k].visible = true
		if m.instance_count < xs.size(): m.instance_count = xs.size() + 8
		m.visible_instance_count = xs.size()
		for i in xs.size(): m.set_instance_transform(i, xs[i].global_transform)
