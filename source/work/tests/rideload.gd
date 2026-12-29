extends RefCounted
# верхом открыть меню и перейти на другое ранчо / начать новое: игра не должна падать
func run(t):
	var m = t.main; await t.wait(1); await t.talk([1]); await t.calm(); Game.save()
	for k in 3:
		var a = m.active(); m.player.mount(a); await t.wait(1); t.say(["верхом", m.player.horse != null, m.player.get_parent().name])
		m.start(k == 1); await t.wait(3); await t.talk([1]); await t.calm(); t.say(["после", m.player.is_inside_tree(), m.player.horse, m.player.pos2(), m.horses.keys()])
	Game.give("apple", 2); m.player.mount(m.active()); await t.wait(.5); Game.load_game(); m.sync_horses(); await t.wait(1); t.say(["загрузка верхом", m.player.is_inside_tree()])
	m.title(); await t.wait(2); t.say("заставка верхом"); m.start(false); await t.wait(3); t.say(["готово", m.player.is_inside_tree(), m.player.visible])
