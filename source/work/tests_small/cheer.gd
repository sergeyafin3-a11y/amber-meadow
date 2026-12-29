extends RefCounted
func run(t):
	var m = t.main; var G = m.get_node("/root/Game"); await t.wait(1); await t.talk([1]); await t.wait(1); await t.talk([1]); await t.calm(); var sg = m.saga
	for f in ["m_pet","m_feed","m_ride","m_vera","m_plant","met_maya","valley_open","grand_ask"]: G.set_flag(f)
	for id in Valley.NEW: G.set_flag("met_" + id)
	G.s.tack.append("saddle_simple"); G.s.flags["sg"] = 6; G.s.flags["ss"] = 4; sg.reset(); await t.wait(.4)
	m.player.mount(m.horses.values()[0]); await t.wait(2.0); m.race.start(3); await t.wait(5.0); await t.shot("/tmp/n/ch0.png")
	var i := 0
	for id in ["vera","arkhip","leva","maya","tihon","asya","marta","gordey"]: print(id, " ", m.npcs[id].pos2(), " ", m.npcs[id].visible)
	var c: Vector2 = m.npcs.leva.pos2()
	for id in ["vera","tihon","asya","gordey"]:
		var p: Vector2 = m.npcs[id].pos2(); m.view = {"eye": Vector3(p.x + 1.5, m.world.height(p.x, p.y) + 2.2, p.y + 5.5), "at": Vector3(p.x, m.world.height(p.x, p.y) + 1.0, p.y), "fov": 45}
		await t.wait(.6); await t.shot("/tmp/n/ch_%s.png" % id)
	var hp: Vector2 = m.player.horse.pos2(); m.view = {"eye": Vector3(hp.x + 3.2, m.world.height(hp.x, hp.y) + 1.7, hp.y + 3.2), "at": Vector3(hp.x, m.world.height(hp.x, hp.y) + 1.2, hp.y), "fov": 45}; await t.wait(.6); await t.shot("/tmp/n/ch_me.png")
	m.view = {}; m.race.stop(); await t.wait(1); print("дома ", m.npcs.tihon.pos2()); print("готово")
