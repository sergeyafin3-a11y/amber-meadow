extends Node
# Проверка клавишами: ведёт всадника по всем дорогам, нажимая настоящие действия up/down/left/right/run. eval main.world.autopilot()
var main
var ms := 0.0      # игровое время, чтобы проверка шла и быстрее реального
func _process(dt: float) -> void: ms += dt * 1000.0
func press(a: String, on: bool) -> void:
	if Input.is_action_pressed(a) == on: return
	var e := InputEventAction.new(); e.action = a; e.pressed = on; e.strength = 1.0 if on else 0.0; Input.parse_input_event(e)
func run(m) -> void:
	main = m; if main.player.horse == null: main.player.mount(main.horses.values()[0])
	var bad := 0
	for r in Layout.ROADS.size():
		for back in 2:
			var w: Array = Layout.ROADS[r].duplicate(); if r == 1: w[0] = Vector2(0, 26)
			if back: w.reverse()
			main.player.horse.place(w[0]); await get_tree().process_frame
			var t0 := ms; var stuck := false
			for i in range(1, w.size()):
				var best := INF; var tb := ms
				while true:
					var p: Vector2 = main.player.horse.pos2(); var d: Vector2 = w[i] - p; var l := d.length()
					if l < 2.2: break
					if l < best - .3: best = l; tb = ms
					if ms - tb > 8000: stuck = true; print("## ЗАСТРЯЛ дорога ", r, " к ", w[i], " в ", p); break
					var n := d / l; var lag := ms - tb # упёрся: как человек, объехать сбоку
					if lag > 2000: n = n.rotated(PI * .5 * (1 if (int(lag / 1300)) % 2 == 0 else -1))
					press("left", n.x < -.38); press("right", n.x > .38); press("up", n.y < -.38); press("down", n.y > .38); press("run", true)
					await get_tree().process_frame
				if stuck: bad += 1; break
			print("## дорога ", r, " обратно" if back else " туда", " ", "застрял" if stuck else "доехал", " за ", (ms - t0) / 1000.0, " с")
	for a in ["left", "right", "up", "down", "run"]: press(a, false)
	print("## клавишами: застреваний ", bad); queue_free()
