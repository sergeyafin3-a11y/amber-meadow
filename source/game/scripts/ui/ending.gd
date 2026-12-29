extends UIScreen
# Тёплый финал: карточки одна за другой. "debt" = долг закрыт (две), остальные = концовка Большой скачки (четыре).
var card: Control
var k := -1
var kind := "folk"
var cards := []
var sky: ColorRect
var tm := 0.0
var busy := false
func build(a: Variant) -> void:
	kind = a if a else "debt"; can_close = false; var bg := ColorRect.new(); bg.color = Color(.09, .05, .07); UIKit.full(bg); add_child(bg); bg.mouse_filter = MOUSE_FILTER_IGNORE; ui.shade.color.a = 0
	var me: Dictionary = Game.s.me; var h := Game.horse(int(Game.s.active)); var nm: String = me.name if me.name != "" else "Ты"
	if kind == "debt": cards = [["farm", "Ранчо спасено", "Вера прихлопнула печать: долга больше нет. Вечером во всех окнах горит свет, а на ступеньках ждут яблоки."], ["pair", "%s и %s" % [nm, h.name], "Кубок встал на бабушкину полку. Рядом осталось ещё одно место, и пыль с него кто-то всегда стирал."]]
	else:
		var er := int(Game.s.get("done_errands", 0))
		var mid: Array = {"herd": ["herd", "Большой табун", "Лошадей дома: %d. По утрам они сами приходят к крыльцу, и никто уже не помнит, кто был здесь первым." % Game.s.horses.size()],
			"garden": ["garden", "Цветущий сад", "Всё, что когда-то сажали здесь с надеждой, снова растёт. Хватает и на пироги, и на соседей, и на каждую лошадь."],
			"cups": ["cups", "Полка кубков", "На полке стало тесно. Но место у самого окна всегда оставляют свободным. Так заведено."],
			"folk": ["folk", "Добрые соседи", ("Добрых дел: %d. " % er if er > 2 else "") + "Теперь, если в долине допоздна горит окно, там наверняка ждут тебя."]}[kind]
		cards = [["win", "Большая скачка", "Через всю долину, от деревни до холма и обратно. В старом списке больше нет пустых строчек."], ["pair", "%s и %s" % [nm, h.name], "Говорят, на холме вы обогнали даже вечер. Он пришёл следом, тихий и золотой."], mid, ["stay", "Ранчо никуда не денется", "Дальше можно просто жить: кататься, скакать и встречать вечера. А у этой истории, говорят, не один конец."]]
	_next()
func _next() -> void:
	if busy: return
	busy = true; k += 1
	if card: var o := card; var t := create_tween(); t.tween_property(o, "modulate:a", 0.0, .5); await t.finished; o.queue_free()
	if k >= cards.size(): ui.shade.color.a = 1; close(); return
	card = Control.new(); add_child(card); UIKit.full(card); card.mouse_filter = MOUSE_FILTER_IGNORE; var cx := size.x / 2; var y0 := size.y / 2 - 290; tm = 0; sky = null
	var me: Dictionary = Game.s.me; var h := Game.horse(int(Game.s.active)); var c: Array = cards[k]; var what: String = c[0]
	if what in ["farm", "herd", "garden", "folk", "stay"]: _sky(cx, y0)
	match what:
		"farm": var s := UIKit.icon("seal", 130); put(card, s, cx + 320, y0 + 210, 130, 130); s.rotation = -.2
		"pair": var st := scene(card, cx - 380, y0 - 16, 460, 340); st.horse(h.look, .7); var st2 := scene(card, cx + 100, y0 - 16, 280, 340); st2.hero(me); st2.view(Vector3(0, 1.0, 0), 3.7, 3, true); st2.play("wave", 1.6)
		"win": var i := UIKit.icon("cup_grand", 250); put(card, i, cx - 125, y0 + 82, 250, 250); i.pivot_offset = Vector2(125, 230); i.scale = Vector2(.3, .3); create_tween().tween_property(i, "scale", Vector2.ONE, 1.0).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT); var gl := UIKit.pic("garland", Vector2(1000, 220)); put(card, gl, cx - 500, y0 - 40)
		"herd":
			var hs: Array = Game.s.horses.slice(0, 5); var n := hs.size()
			for i in n: var st := UIStage.new(); st.mouse_filter = MOUSE_FILTER_IGNORE; put(card, st, cx - 160 + (i - (n - 1) / 2.0) * 136, y0 + 34 + (22 if i % 2 == 0 else -8), 320, 240); st.horse(hs[i].look, .55 - i * .22); st.view(Vector3(0, 1.05, 0), 7.0, 5, true)
		"garden":
			for q in [["sunflower", -330, 90, 190, -.06], ["apple", -170, 176, 110, .1], ["pumpkin", -80, 116, 180, 0], ["carrot", 92, 150, 140, -.12], ["sunflower", 170, 74, 210, .07]]: var i := UIKit.icon(q[0], q[3]); put(card, i, cx + q[1], y0 + q[2], q[3], q[3]); i.pivot_offset = Vector2.ONE * q[3] / 2; i.rotation = q[4]; var t := i.create_tween().set_loops(); t.tween_property(i, "rotation", q[4] + .035, 1.7).set_trans(Tween.TRANS_SINE); t.tween_property(i, "rotation", q[4] - .035, 1.7).set_trans(Tween.TRANS_SINE)
		"cups":
			var gl := UIKit.pic("garland", Vector2(1000, 220)); put(card, gl, cx - 500, y0 - 40); var bd := UIKit.pic("board", Vector2(820, 60)); put(card, bd, cx - 410, y0 + 262)
			for i in 4: put(card, UIKit.icon("cup_" + Game.CUPS[i].id, 150 if i < 3 else 190), cx - 390 + i * 150, y0 + (124 if i < 3 else 84), 150 if i < 3 else 190, 150 if i < 3 else 190)
		"folk":
			for i in 4: var st := UIStage.new(); st.mouse_filter = MOUSE_FILTER_IGNORE; put(card, st, cx - 384 + i * 184, y0 + 36, 216, 240); st.portrait(["vera", "leva", "maya", "arkhip"][i])
	put(card, UIKit.lab(c[1], 50, Color("ffdf9a"), "title", false, 1), cx - 500, y0 + 356, 1000, 60); put(card, UIKit.lab(c[2], 26, UIKit.CREAM, "it", true, 1), cx - 400, y0 + 424, 800, 80)
	var b := UIKit.btn("Остаться на ранчо" if what == "stay" else "Дальше", _next, "RedButton", "", 23); put(card, b, cx - 130, y0 + 514, 260, 60); card.modulate.a = 0; var t2 := create_tween(); t2.tween_property(card, "modulate:a", 1.0, .9); Sound.play("page_turn", -6); await t2.finished; busy = false; b.grab_focus()
func _sky(cx: float, y0: float) -> void:
	sky = ColorRect.new(); sky.material = load("res://scripts/ui/hud.gd").sky_mat(); put(card, sky, cx - 400, y0 + 14, 800, 262); var fr := Panel.new(); var pb := PatchBox.make("frame", 110, 70, Vector4.ZERO, 0); pb.k = .9; fr.add_theme_stylebox_override("panel", pb); fr.mouse_filter = MOUSE_FILTER_IGNORE; put(card, fr, cx - 430, y0 - 16, 860, 322)
func _process(dt: float) -> void: tm += dt; if sky: sky.material.set_shader_parameter("t", lerpf(.45, .78, clampf(tm / 9, 0, 1)) if cards[mini(k, cards.size() - 1)][0] in ["farm", "folk"] else lerpf(.0, .3, clampf(tm / 9, 0, 1)))
func auto(_i: int) -> void: _next()
