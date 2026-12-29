extends RefCounted
# глазами новичка: девять шагов обучения подряд, снимок каждого
func run(t):
	var m = t.main; var L = m.ui.hud.lesson; await t.wait(1); await t.talk([0]); await t.wait(1.2)
	var shot := func(): t.say(["шаг", L._step, "готово", L._done]); await t.shot("/tmp/s/L%02d.png" % L._step)
	var nx := func(s): var ok = await t.until(func(): return L._step != s, 8); if not ok: t.bad("шаг %d не засчитан" % s)
	await t.wait(.8); await shot.call(); await t.hold("right", 1.4); await nx.call(1)
	await t.wait(.8); await shot.call(); t._press("run", true); t._press("left", true); await t.wait(1); await t.tap("jump"); await t.wait(1); t._press("run", false); t._press("left", false); await nx.call(2)
	var h = m.active(); await t.wait(.8); await shot.call(); await t.walk(h.pos2() + h.fwd() * .6 + Vector2(cos(h.yaw), -sin(h.yaw)) * .95, false, .5); await t.wait(.4); await t.shot("/tmp/s/L03b.png"); await t.act("Погладить"); await t.calm(); await nx.call(3)
	await t.wait(.8); await shot.call(); await t.act("Угостить"); await t.wait(.3); if m.ui.is_open(): await t.press("1")
	await t.calm(); await nx.call(4)
	await t.wait(.8); await shot.call(); await t.act("Сесть"); await t.calm(); await nx.call(5)
	await t.wait(.8); await shot.call(); t._press("run", true); t._press("down", true); await t.wait(2); await t.tap("jump"); await t.wait(1); t._press("run", false); t._press("down", false); await nx.call(6)
	await t.wait(.8); await shot.call(); await t.act("Спешиться"); await t.hold("right", 3); await t.tap("whistle"); await nx.call(7)
	await t.wait(.8); await shot.call(); await t.press("Tab"); await t.wait(1); await t.shot("/tmp/s/L08b.png"); await t.press("Esc"); await t.wait(.5); await t.shot("/tmp/s/L10.png"); await t.wait(1); t.say(["итог", L._step])
	# показать ещё раз из паузы
	await t.press("Esc"); await t.wait(.6); await t.shot("/tmp/s/L11.png"); await t.click("Управление"); await t.wait(.6); await t.shot("/tmp/s/L12.png"); await t.click("Показать обучение"); await t.wait(1.5); await t.shot("/tmp/s/L13.png"); t.say(["повтор", L._step, m.ui.stack.size()])
	await t.click("Дальше"); await t.wait(3); t.say(["повтор", L._step])
