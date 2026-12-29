extends RefCounted
func run(t):
	var m = t.main; var G = m.get_node("/root/Game"); await t.wait(1); await t.talk([1]); await t.wait(1); await t.talk([1]); await t.calm(); var sg = m.saga
	for f in ["m_pet","m_feed","m_ride","m_vera","m_plant","met_maya","valley_open"]: G.set_flag(f)
	G.s.tack.append("saddle_simple"); for q in ["apples","sun","fence","goat"]: G.s.quests[q] = 2
	for c in G.CUPS: G.s.cups[c.id] = 1
	G.s.flags["places"] = ["a","b"]; G.s.flags["done_errands"] = 3; G.s["done_errands"] = 3
	G.s.flags["sg"] = 3; G.s.flags["ss"] = 3; G.s.flags["sp"] = []; sg.reset(); await t.wait(.5)
	print("линия ", sg.line())
	m._talk("leva"); await t.wait(1.2); await t.shot("/tmp/n/bk2a.png"); await t.talk([1]); await t.wait(.5)
	m.ui.open("book", "quests"); await t.wait(1); await t.shot("/tmp/n/bk2b.png")
	for b in m.ui.find_children("*", "Button", true, false): if b.text == "Уже сделано": b.pressed.emit(); break
	await t.wait(.6); await t.shot("/tmp/n/bk2c.png"); print("готово")
