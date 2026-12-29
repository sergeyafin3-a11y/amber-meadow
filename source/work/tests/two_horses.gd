extends RefCounted
# приручить дикую, покататься, слезть, свистнуть: приходит прежняя любимица; то же после сна и загрузки
func run(t):
	var m = t.main; var S = Game.s; await t.wait(1); await t.talk([1]); await t.calm()
	S = Game.s; Game.set_look(1, {"saddle": "9a5a2c", "shoes": true}); for k in ["m_pet","m_feed","m_ride","m_vera","m_plant","met_maya"]: Game.set_flag(k)
	S.errands = {}; Game.horse(1).level = 5; Game.give("apple", 5); m.active().mode = "still"; var g = m.wild.filter(func(h): return h.data.name == "Гроза")[0]; g.data.trust = int(g.data.need)
	m.player.place(Obstacles.solve(g.pos2() + Vector2(1.6, 0), .3)); await t.wait(.5); t.say(m.cur_acts.map(func(a): return a[1])); await t.act("Позвать в табун"); await t.wait(4); await t.calm()
	var id = 0
	for k in m.horses: if m.horses[k].data.name == "Гроза": id = k
	t.say(["приручена", id, "любимица", Game.s.active, m.horses.keys()])
	var A = m.horses[id]; m.player.place(Obstacles.solve(A.pos2() + Vector2(cos(A.yaw), -sin(A.yaw)) * .95, .3)); await t.wait(.3); await t.act("Сесть верхом"); await t.wait(3.0); t.say(["верхом на", m.player.horse.data.name if m.player.horse else "-", "любимица", Game.s.active])
	await t.shot("/tmp/s/h1.png"); await t.hold("right", 3); await t.press("M"); await t.wait(1); await t.shot("/tmp/s/h2.png"); await t.press("Esc"); await t.wait(.5)
	t.goto(Vector2(106, -33)); await t.wait(.6); await t.act("Скачки"); await t.wait(1); await t.shot("/tmp/s/h3.png"); await t.press("Esc"); await t.wait(.5)
	await t.act("Спешиться"); await t.wait(2); await t.tap("whistle"); await t.until(func(): return m.active().mode == "still" and m.active().pos2().distance_to(m.player.pos2()) < 4, 20)
	t.say(["свист: пришла", m.active().data.name, "седло", m.active().data.look.saddle, "подковы", m.active().data.look.shoes, "далеко", snappedf(m.active().pos2().distance_to(m.player.pos2()), .1), "Гроза", m.horses[id].mode])
	await t.press("Esc"); await t.wait(.5); await t.click("Вернуться домой"); await t.wait(3); t.say(["дома", m.active().pos2().distance_to(m.player.pos2())])
	await t.walk(Vector2(-15, -7.2), false, .6); await t.act("Отдохнуть"); await t.talk([0]); await t.wait(6); await t.calm(20); t.say(["утро", Game.s.day, "любимица", Game.horse(int(Game.s.active)).name, Game.horse(int(Game.s.active)).look.shoes])
	Game.save(); var sv = JSON.parse_string(JSON.stringify(Game.record())); Game.load_game(); m.sync_horses(); await t.wait(1); t.say(["загрузка", Game.horse(int(Game.s.active)).name, m.active().data.look.shoes])
	# старое сохранение, где любимицей стала Гроза
	Game.s.active = id; Game.s.flags.erase("fav2"); Game.save(); Game.load_game(); await t.wait(1); t.say(["старая запись: любимица", Game.horse(int(Game.s.active)).name]); await t.shot("/tmp/s/h4.png")
