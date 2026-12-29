extends RefCounted
var t; var m
func st(x): t.say("%s | день %d солнце %.2f монет %d ур %d xp %.0f доверие %d | %s" % [x, Game.s.day, Game.sun_goal, Game.s.coins, Game.horse(int(Game.s.active)).level, Game.horse(int(Game.s.active)).xp, Game.horse(int(Game.s.active)).trust, m.story.main_step().t])
func run(tt):
	t = tt; m = t.main
	await t.wait(1.5); t.say("экран " + str(m.ui.top_screen().name))
	await t.click("Новая игра"); await t.wait(1.0)
	if m.ui.top_screen().name == "ask": await t.click("С первого дня")
	await t.wait(1.5); t.say("экран " + str(m.ui.top_screen().name))
	await t.click("Мальчик"); t.say(m.ui.top_screen().me)
	for k in ["Лицо", "Кожа", "Глаза", "Волосы"]: await t.click(k); await t.wait(.2)
	await t.click("Вихры"); await t.click("Кто"); await t.click("Девочка"); await t.click("Случайно"); t.say(m.ui.top_screen().me)
	await t.click("Дальше"); await t.wait(.5)
	await t.click("Пегая"); await t.click("Отметины"); await t.click("Другой узор"); await t.click("Грива"); await t.click("Косички")
	await t.click("На ранчо"); await t.wait(3.5)
	t.say([Game.s.me, Game.s.horses[0].name, Game.s.horses[0].look])
	await t.talk(); st("вступление")
	var h = m.active()
	await t.walk(h.pos2() + Vector2(-1.2, .8), false)
	await t.act("Погладить"); await t.calm(); st("погладил")
	await t.act("Угостить"); await t.wait(.5)
	if m.ui.is_open(): await t.press("E"); 
	await t.wait(.5); await t.calm(); st("угостил")
	await t.act("Почистить"); await t.calm(); st("почистил")
	await t.act("Сесть"); await t.calm(); st("верхом"); 
	await t.walk(Vector2(92, 7)); st("у Веры")
	await t.act("Поговорить"); await t.talk(); await t.calm(); st("после Веры")
	await t.act("Поговорить"); await t.talk(); await t.calm(); st("просьба")
	t.say("трекер " + str(m.story.tracker().map(func(x): return x.t))); t.say("ошибок %d" % t.fails)
