extends RefCounted
# десять дней подряд с полным табуном: что копится
func run(t):
	var m = t.main; await t.wait(1); await t.talk([1]); await t.calm(); for k in ["m_pet","m_feed","m_ride","m_vera","m_plant","met_maya"]: Game.set_flag(k)
	Game.s.tack.append("saddle_simple"); Game.s.built["barn2"] = true; Game.s.built["fence"] = true; Game.s.errands = {}
	for g in Game.s.wild.duplicate(): Game.s.wild.erase(g); Game.add_horse(g)
	for i in 3: if Game.s.horses.size() < 7: Game.add_horse(Game.make_horse(["Клён", "Мята", "Ива"][i], "bay", 60))
	Game.s.wild = []
	for d in 10:
		await t.wait(1)
		m.player.place(Vector2(-11, -3)); await t.wait(2.0)
		var P = Performance; t.say("день %d узлов %d сирот %d объектов %d ресурсов %d твинов %d | вызовов %d прим %dк видео %.0f Мб память %.0f Мб | процесс %.1f мс физ %.1f" % [Game.s.day, P.get_monitor(P.OBJECT_NODE_COUNT), P.get_monitor(P.OBJECT_ORPHAN_NODE_COUNT), P.get_monitor(P.OBJECT_COUNT), P.get_monitor(P.OBJECT_RESOURCE_COUNT), t.get_tree().get_processed_tweens().size(), P.get_monitor(P.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), P.get_monitor(P.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000, P.get_monitor(P.RENDER_VIDEO_MEM_USED) / 1e6, P.get_monitor(P.MEMORY_STATIC) / 1e6, P.get_monitor(P.TIME_PROCESS) * 1000, P.get_monitor(P.TIME_PHYSICS_PROCESS) * 1000])
		if d == 0 or d == 9:
			var c = {}
			for n in m.find_children("*", "", true, false): var k = n.get_class() + ":" + str(n.get_parent().get_script().resource_path.get_file() if n.get_parent().get_script() else n.get_parent().get_class()); c[k] = c.get(k, 0) + 1
			t.set_meta("c%d" % d, c)
		m.active().mode = "still"; m.active().place(Vector2(-9, -2)); await t.wait(.3); 
		await t.press("Tab"); await t.wait(.6); await t.press("Esc"); await t.wait(.4)
		await t.walk(Vector2(-15, -7.2), false, .6); await t.act("Отдохнуть"); await t.talk([0]); await t.wait(5); await t.calm(20)
	var a = t.get_meta("c0"); var b = t.get_meta("c9")
	for k in b: if b[k] != a.get(k, 0): t.say([k, a.get(k, 0), b[k]])
