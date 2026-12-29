extends RefCounted
# логика долины: завал, четыре жителя, все главы, праздник
var t; var m; var v; var bad := []
func ck(ok: bool, s: String): if not ok: bad.append(s); print("!! ", s)
func acts_at(p: Vector2, horse := false): 
	m.player.place(p); await t.wait(.35); return m.cur_acts.map(func(a): return a[1])
func press(l: String) -> bool:
	for a in m.cur_acts: if a[1] == l: a[2].call(); return true
	return false
func talks(n := 60): # дождаться конца разговоров, выбирая первый ответ
	for i in n:
		await t.wait(.15)
		if m.talking: await t.talk([0])
		elif not v.busy: return
func pull(k): # держим клавишу, пока куча не разобрана
	for i in 400:
		t._press("act1", m.holding); await t.wait(.25)
		if v.ev("west_pull") > k: break
	t._press("act1", false); print("## куча ", k, " ", v.ev("west_pull")); await t.wait(.5); await talks(200)
func meet(id): m._talk(id); await t.wait(.1); await talks()
func run(tt):
	t = tt; m = t.main; await t.wait(1); await t.talk([1]); await t.wait(1); await t.talk([1]); await t.calm(); v = m.valley
	var G = m.get_node("/root/Game"); var St = load("res://scripts/store.gd")
	for f in ["old_save", "wear_save", "farm_save"]:
		var j = JSON.parse_string(FileAccess.get_file_as_string("/tmp/s/%s.json" % f)); var o = j.get("s", j)
		St.put("ranch_7.json" if false else G.ranch, JSON.stringify(j)); m.start(false, G.ranch); await t.wait(1.5); await talks(); 
		print("## ", f, " day ", G.s.day, " coins ", G.s.coins, " = ", o.day, " ", o.coins, " horses ", G.s.horses.size(), "=", o.horses.size(), " items ", G.s["items"] == o["items"], " wear ", G.s.wear == o.wear)
		v._find(); G.set_flag("west_told"); await t.wait(.5); var h = m.active()
		for k in 3:
			h.place(v.PILES[k] + Vector2(6, 1)); await acts_at(v.PILES[k] + Vector2(2.8, 0)); ck(press(["Привязать верёвку", "Поддеть валун жердью", "Снять камни с бревна"][k]), f + " нет верёвки %d" % k); await pull(k)
		ck(v.opened(), f + " долина не открылась")
		for id in v.NEW: await meet(id); ck(G.flag("met_" + id), f + " не знаком " + id); await talks()
		G.next_day(); await t.wait(.5)
		for id in v.NEW: await meet(id); print("   ", id, " ", v.cur(id).get("name", "?"))
		print("   ", m.story.tracker().map(func(x): return x.t))
	print("## bad ", bad)
