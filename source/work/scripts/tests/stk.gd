extends RefCounted
func run(t):
	var m = t.main; await t.wait(1.0); await t.talk(); await t.calm(); m.player.mount(m.horses.values()[0]); await t.wait(1.0)
	t.say([m.can_move(), m.player.horse != null, m.ui.stack.size(), Obstacles.items.filter(func(o): return o.tag == "race_in").size(), Obstacles.items.filter(func(o): return o.tag == "race_in").slice(0, 2)])
	for i in 3:
		for h in m.horses.values(): h.data.level = 9
		m.race.start(i); await t.wait(4.0); t._press("right" if i < 2 else "left", true); await t.wait(1.5); t.say(["еду", m.race.riders[0].prog, m.player.horse.speed]); t._press("right", false); t._press("left", false)
		await t.wait(75.0)
		for r in m.race.riders: var p = r.actor.pos2(); t.say([i, r.name, int(r.prog), p.round(), r.actor.speed, "рядом", Obstacles.near(p, 1.4)])
		m.race.stop(); await t.wait(.5)
