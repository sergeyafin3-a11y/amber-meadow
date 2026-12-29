class_name WorldActors extends Node
# Дальность для персонажей: вблизи контур и все тени, дальше контур и тени мелочей гаснут, за 60 м не рисуются.
var main
var t := 0.0
func step(dt: float) -> void:
	t -= dt
	if t > 0 or main.player == null: return
	t = .25; var me: Vector3 = main.player.wpos()
	for r in _roots():
		if not is_instance_valid(r): continue
		var d: float = r.global_position.distance_to(me); var lv := 0 if d < 7.5 else (1 if d < 20 else 2)
		if r == main.player or r == main.player.horse: lv = 0
		elif main.race.on: lv = maxi(lv, 1) # соперники идут плотно: контур им рисует общий проход
		var ms: Array = r.find_children("*", "MeshInstance3D", true, false); var key := lv * 1000 + ms.size()
		if r.get_meta("lod", -1) == key: continue
		r.set_meta("lod", key)
		for m in ms: _apply(m, lv)
func _roots() -> Array:
	var a: Array = [main.player]; a.append_array(main.horses.values()); a.append_array(main.npcs.values()); a.append_array(main.wild); a.append_array(main.market)
	for q in main.race.riders: a.append(q.actor)
	return a
func _apply(m: MeshInstance3D, lv: int) -> void:
	if m.mesh == null: return
	var big := m.mesh.get_aabb().get_longest_axis_size() > .34
	m.visibility_range_end = 60.0 if big else 24.0
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (big and lv == 0) or (lv == 1 and m.mesh.get_aabb().get_longest_axis_size() > .8) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in m.mesh.get_surface_count():
		var o := m.get_surface_override_material(i)
		if o == null: continue
		if not o.has_meta("line"): o.set_meta("line", o.next_pass)
		var want = o.get_meta("line") if lv == 0 else null
		if o.next_pass != want: o.next_pass = want
