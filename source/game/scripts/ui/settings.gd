extends UIScreen
const QHINT := "Сама: игра подбирает качество под компьютер. Лёгкая: если идёт рывками"
func build(_a: Variant) -> void:
	var f := frame(600, 610); panel(f, "Paper", 0, 30, 600, 580); put(f, banner("Настройки", 340), 130, 0); closer(f, 542, 40); var y := 116
	for o in [["note", "Музыка", "music_volume"], ["speaker", "Звуки", "sfx_volume"]]:
		put(f, UIKit.icon(o[0], 46), 56, y - 8, 46, 46); put(f, UIKit.lab(o[1], 24, UIKit.INK, "head"), 116, y); var s := HSlider.new(); s.min_value = 0; s.max_value = 1; s.step = .02; s.value = Sound.get(o[2]); put(f, s, 250, y, 290, 32)
		s.value_changed.connect(func(v): Sound.set(o[2], v); if o[2] == "sfx_volume" and Engine.get_process_frames() % 6 == 0: Sound.play("ui_tap")); if y == 116: first = s
		y += 72
	_check(f, y, "Во весь экран", DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN], func(on): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)); y += 62
	_check(f, y, "Бежать без удержания Shift", Sound.run_lock, func(on): Sound.run_lock = on); y += 62
	if main.world and main.world.has_method("set_post"): _check(f, y, "Живописные эффекты", ui.effects, func(on): ui.set_effects(on))
	y += 66; put(f, UIKit.lab("Картинка", 24, UIKit.INK, "head"), 62, y); var bs := []
	for i in 3:
		var b := UIKit.btn(["Сама", "Красивая", "Лёгкая"][i], Callable(), "Tab", "", 19); b.toggle_mode = true; b.set_pressed_no_signal(Quality.mode == i); bs.append(b); put(f, b, 216 + i * 112, y - 8, 106, 44)
		b.pressed.connect(func():
			Quality.set_mode(i)
			for j in 3: bs[j].set_pressed_no_signal(j == i))
	put(f, UIKit.lab(QHINT, 16, UIKit.INK2, "text", true, 1), 40, y + 40, 520, 24)
	put(f, UIKit.btn("Готово", func(): close(), "RedButton"), 220, 534, 160, 54)
func _check(f: Control, y: int, t: String, v: bool, cb: Callable) -> void:
	var b := Button.new(); b.toggle_mode = true; b.button_pressed = v; b.text = "  " + t; b.icon = UIKit.tex("box_on" if v else "box"); b.add_theme_constant_override("icon_max_width", 40); b.alignment = 0; b.theme_type_variation = "Choice"; b.add_theme_stylebox_override("normal", StyleBoxEmpty.new()); b.add_theme_stylebox_override("pressed", StyleBoxEmpty.new()); b.add_theme_stylebox_override("hover", StyleBoxEmpty.new()); b.add_theme_stylebox_override("hover_pressed", StyleBoxEmpty.new()); b.add_theme_font_override("font", UIKit.font("head")); b.add_theme_font_size_override("font_size", 23); b.add_theme_constant_override("outline_size", 0); UIKit.wire(b, 1.02)
	put(f, b, 52, y, 440, 52); b.toggled.connect(func(on): b.icon = UIKit.tex("box_on" if on else "box"); Sound.play("ui_tap"); cb.call(on))
func close(v: Variant = null) -> void: Sound.save_settings(); super(v)
