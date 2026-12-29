extends UIScreen
# Заставка: надпись над живой сценой и дощечки на верёвках.
var hang := Control.new()
var t := 0.0
func build(_a: Variant) -> void:
	can_close = false
	var vg := UIKit.pic("vignette", Vector2.ONE); vg.stretch_mode = TextureRect.STRETCH_SCALE; UIKit.full(vg); vg.modulate.a = .55; add_child(vg)
	add_child(hang); hang.position = Vector2(330, -20); hang.mouse_filter = MOUSE_FILTER_IGNORE
	var opts := []
	var old := Game.has_save()
	if old: opts.append(["Продолжить", func(): _go()])
	opts.append(["Новая игра", func(): _new()]); if old: opts.append(["Мои ранчо", _list])
	else: opts.append(["Открыть из файла", _list])
	opts.append(["Настройки", func(): ui.show_screen("settings")])
	var y := 318.0
	for i in opts.size():
		for x in [-104, 104]:
			var r := UIKit.icon("rope", 8); r.stretch_mode = TextureRect.STRETCH_TILE; r.texture = UIKit.scaled_wh("rope", 128, 12); r.size = Vector2(96 if i == 0 else 40, 12); r.rotation = PI / 2; r.position = Vector2(x + 6, y - (70 if i == 0 else 26)); hang.add_child(r)
		var b := UIKit.btn(opts[i][0], opts[i][1], "RedButton" if i == 0 else "Button", "", 27); b.size = Vector2(292, 64); b.position = Vector2(-146, y); hang.add_child(b)
		if i == 0: first = b
		y += 74
	var logo := UIKit.pic("title", Vector2(600, 300)); logo.position = Vector2(-300, 34); hang.add_child(logo)
	hang.modulate.a = 0; hang.position.y = -160; var tw := create_tween().set_parallel(); tw.tween_property(hang, "modulate:a", 1.0, .5); tw.tween_property(hang, "position:y", -20.0, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var f := foot([["W", ""], ["S", "выбрать"], ["E", "нажать"]]); add_child(f); UIKit.at(f, PRESET_BOTTOM_LEFT, Vector2(28, -18))
func _process(dt: float) -> void:
	t += dt; hang.rotation = sin(t * .8) * .006; dim.visible = false
func _go(id := "", copy := "") -> void:
	can_close = false; await ui.fade(1, .5); close(); main.start(false, id, copy); ui.fade(0, .9)
func _list() -> void:
	var r: Variant = await ui.show_screen("ranches")
	if r is Dictionary: _go(r.id, r.copy)
	elif not _gone: ui.open("title") # список мог измениться
func _new(r := -1) -> void:
	if r < 0: r = await ui.ask("С чего начнём?", ("Прежние ранчо останутся на месте. " if Game.has_save() else "") + "Можно начать с первого дня или сразу перед первыми скачками: седло и подковы уже есть.", ["С первого дня", "Перед скачками", "Назад"], "barn")
	if r > 1: return
	var tw := create_tween(); tw.tween_property(hang, "position:y", -640.0, .6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); tw.parallel().tween_property(self, "modulate:a", 0.0, .6)
	await tw.finished
	ui.show_screen("create", r == 1, 0.0); close()
func auto(i: int) -> void:
	if i == 0: ui.auto_onboarding()
	else: _new(0)
