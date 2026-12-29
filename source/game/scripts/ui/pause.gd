extends UIScreen
func build(_a: Variant) -> void:
	var f := frame(420, 500); panel(f, "Board", 0, 36, 420, 470); put(f, banner("Передышка", 340), 40, 0); var y := 118
	for o in [["Продолжить", func(): close()], ["Настройки", func(): ui.show_screen("settings")], ["Управление", func(): ui.show_screen("keys")], ["В главное меню", _exit]]:
		var b := UIKit.btn(o[0], o[1], "RedButton" if y == 118 else "Button", "", 24); put(f, b, 62, y, 296, 62); if y == 118: first = b
		y += 78
	put(f, UIKit.halo(UIKit.lab("Игра сохраняется сама, копия каждое утро", 17, UIKit.CREAM, "it", false, 1)), 0, 446, 420, 26)
func _exit() -> void:
	can_close = false; Game.save(); await ui.fade(1, .5)
	if main.player.horse: main.player.dismount()
	close(); await get_tree().process_frame; main.title(); ui.fade(0, .8)
