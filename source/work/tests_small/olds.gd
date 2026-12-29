extends RefCounted
func run(t):
	var m = t.main; await t.wait(1); await t.talk([1]); await t.wait(1); await t.talk([1]); await t.calm(); var G = m.get_node("/root/Game"); var St = load("res://scripts/store.gd")
	for f in ["old_save", "wear_save", "farm_save"]:
		for v in 4:
			var j = JSON.parse_string(FileAccess.get_file_as_string("/tmp/s/%s.json" % f)); var o = j.get("s", j)
			if v > 0: o.flags["valley_open"] = 1; o.flags["met_tihon"] = 1; o.debt_paid = 3; o.cups[G.CUPS[0].id] = 1
			if v > 1: o.cups[G.CUPS[1].id] = 1; o.cups[G.CUPS[2].id] = 2; o.debt_paid = 6; o.flags["ending"] = 1
			if v > 2: o.cups[G.CUPS[3].id] = 1; o.flags["grand_done"] = 1; o.flags["grand_ask"] = 1
			St.put(G.ranch, JSON.stringify(j)); m.start(false, G.ranch); await t.wait(1.2)
			for i in 20: if m.talking: await t.talk([0])
			var r = []; for x in m.story.tracker(): r.append(str(x.t))
			print("== %s v%d глава %d шаг %d | %s | дн %s кубки %s" % [f, v, m.saga.n() + 1, m.saga.ev("ss"), " / ".join(r), G.s.day, str(G.s.cups)])
	print("## done")
