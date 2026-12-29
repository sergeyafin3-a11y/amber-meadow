class_name Nursery extends Node
# Жеребёнок растёт: каждый день один урок вдвоём, чему учили чаще, тот талант и проснётся. Пропущенные дни ничего не отнимают.
var main
var on := {}            # идёт урок: {k, a, i, t, pts, node, wait, far}
var mist: HorseActor    # малыш, который вышел из тумана к сараю
var _later := []        # сцены, которые ждут спокойной минуты
var _calm := 0.0
const KINDS := {
	"walk": {"name": "Прогулка", "ask": "На прогулку, смотреть мир", "talent": "deep", "done": ["Росинка", "прошла с тобой новую дорогу", "уже не прячется за спину", "сама выбирает, куда свернуть"]},
	"jump": {"name": "Прыжки", "ask": "Прыгать через брёвнышки", "talent": "jump", "done": ["", "прыгнула, хоть и зажмурилась", "перелетает брёвнышки без разбега", "прыгает выше, чем нужно, просто от радости"]},
	"run": {"name": "Догонялки", "ask": "Играть в догонялки", "talent": "wind", "done": ["", "поняла, что убегать весело", "бегает так, что пыль столбом", "теперь поддаётся тебе нарочно"]}}
const WALKS := [
	[Vector2(-6.5, 17), "Грядки", "%s нюхает ботву, чихает и делает вид, что так и было задумано."],
	[Vector2(4, 30), "Развилка", "На дороге сидит бабочка. %s смотрит на неё, бабочка на %s. Никто не хочет уходить первым."],
	[Vector2(-38, 30), "Дорога к саду", "Вдалеке бежит чей-то табун. %s ставит уши торчком и отвечает им, тоненько и очень серьёзно."],
	[Vector2(28, 58), "Берег реки", "%s видит в воде другого жеребёнка. Трогает копытцем. Тот прячется в круги."],
	[Vector2(-3, -44), "Тропа к скалам", "%s зовёт, и скалы отвечают тем же голосом. Теперь у неё там есть знакомые."],
	[Vector2(-62, 28), "Старый сад", "С ветки падает яблоко. %s сперва отскакивает, потом ест. Страшное оказалось вкусным."]]
const NAMES := ["Пушинка", "Ягодка", "Тучка", "Веточка", "Крошка", "Ромашка", "Снежинка", "Вишенка"]
const YOUNG := 11
func setup(m) -> void: main = m; Game.day_started.connect(func(_n): stop(); _mist())
func reset() -> void:
	stop(); _later = []
	if is_instance_valid(mist): mist.queue_free()
	mist = null; sync()
static func can_learn(d: Dictionary) -> bool: return Tales.is_foal(d) and int(d.get("lesson_day", 0)) != int(Game.s.day)
static func learned(d: Dictionary) -> int:
	var n := 0
	for k in d.get("lessons", {}): n += int(d.lessons[k])
	return n
static func best(d: Dictionary) -> String:
	var b := ""; var n := 0
	for k in ["walk", "jump", "run"]: if int(d.get("lessons", {}).get(k, 0)) > n: b = k; n = int(d.lessons[k])
	return b
# --- выбор урока ---
func ask(h: HorseActor) -> void:
	main.talking = true
	var r: int = await main.say("", "%s бодает тебя лбом и ждёт. Чем займёмся сегодня?" % h.data.name, [KINDS.walk.ask, KINDS.jump.ask, KINDS.run.ask, "Потом"])
	main.talking = false
	if r < 3 and is_instance_valid(h): start(h, ["walk", "jump", "run"][r])
func start(h: HorseActor, k: String) -> void:
	stop(); var d: Dictionary = h.data; var pl: Vector2 = main.player.pos2()
	on = {"k": k, "a": h, "i": 0, "t": 0.0, "pts": [], "node": Node3D.new(), "wait": 0.0, "was": h.mode, "with": d.with_me}; main.add_child(on.node)
	match k:
		"walk":
			var w: Array = WALKS[int(d.get("lessons", {}).get("walk", 0) + int(d.id)) % WALKS.size()]
			if w[0].distance_to(pl) < 14: w = WALKS[(WALKS.find(w) + 1) % WALKS.size()]
			on.walk = w; on.pts = [Obstacles.solve(w[0], .8)]; h.mode = "follow"; _halo(on.pts[0]); Game.toast.emit("%s идёт рядом. Стрелка покажет дорогу" % d.name, "horseshoe")
		"jump":
			var line := _line(h.pos2(), 15.0)
			if line.is_empty(): Game.toast.emit("Здесь тесно. Найдите местечко попросторнее", "horseshoe"); stop(); return
			for j in 3:
				var p: Vector2 = line[0] + line[1] * (3.5 + j * 4.6); on.pts.append(p); var l := Env.make("log"); on.node.add_child(l)
				l.scale = Vector3.ONE * .55; l.position = Vector3(p.x, main.world.height(p.x, p.y), p.y); l.rotation.y = atan2(line[1].x, line[1].y) + PI / 2; main._burst(l.position + Vector3(0, .2, 0), 6, Color(.86, .72, .47, .5), .5, .8, .6, main.shape_tex("dot"), .2)
			on.dir = line[1]; on.from = line[0]; on.fi = 0; on.air = [false, false, false]; h.mode = "race"; Game.toast.emit("Прыгни через брёвнышко, а %s повторит. Прыжок: пробел" % d.name, "horseshoe")
		"run":
			h.mode = "race"; _bolt(h); Game.toast.emit("Догони! Поймать надо три раза", "horseshoe")
	Sound.play("neigh_soft", -8, .3); Game.changed.emit()
func stop() -> void:
	if on.is_empty(): return
	var o := on; on = {}; o.node.queue_free()
	if is_instance_valid(o.a): o.a.mode = "follow" if o.a.data.with_me else "free"; o.a.wait = 1.0
	Game.changed.emit()
func _halo(p: Vector2) -> void: var h: MeshInstance3D = main.world._halo(); on.node.add_child(h); h.position = Vector3(p.x, main.world.height(p.x, p.y) + 1.0, p.y); h.scale = Vector3.ONE * 1.4
func _line(p: Vector2, len: float) -> Array: # свободная прямая неподалёку, лучше поперёк взгляда
	for r in [0.0, 3.0, 6.0, 9.0, 13.0]:
		for k in 12:
			var q: Vector2 = p + Vector2(cos(k * .52), sin(k * .52)) * r; if Obstacles.blocked(q, .8) or not Way.clear(p, q): continue
			for a in [0.0, PI, .3, -.3, PI + .3, PI - .3, .8, -.8, PI + .8, PI - .8, PI / 2, -PI / 2]:
				var d := Vector2(cos(a), sin(a)); if Way.clear(q, q + d * len, .8) and absf(main.world.height(q.x, q.y) - main.world.height((q + d * len).x, (q + d * len).y)) < 1.2 and not main.world.kind((q + d * len * .5).x, (q + d * len * .5).y) in ["water", "wood"]: return [q, d]
			if r == 0: break
	return []
func _bolt(h: HorseActor) -> void: # отбежать на новое место, подальше от героя
	var pl: Vector2 = main.player.pos2(); var b := Vector2.INF; var bs := -99.0
	for k in 24:
		var q: Vector2 = h.pos2() + Vector2(cos(k * .262), sin(k * .262)) * (8.0 + k % 3 * 2.5); if Obstacles.blocked(q, .8) or not Way.clear(h.pos2(), q, .7) or main.world.kind(q.x, q.y) == "water": continue
		var s := q.distance_to(pl) + randf() * 5; if s > bs: bs = s; b = q
	on.pts = [b if b != Vector2.INF else h.pos2()]; on.wait = 0.0; on.t = 0.0
func _process(dt: float) -> void:
	if main == null or main.paused or main.in_title: return
	if not main.talking and not main.ui.is_open() and not main.race.on and main.player.busy <= 0: _calm += dt
	else: _calm = 0
	if _calm > 1.2 and on.is_empty() and not _later.is_empty(): _calm = 0; await (_later.pop_front() as Callable).call(); return
	if on.is_empty() or main.talking or main.ui.is_open(): return
	var h: HorseActor = on.a if is_instance_valid(on.a) else null; var pl = main.player; var p: Vector2 = pl.pos2()
	if h == null or main.race.on: stop(); return
	if pl.horse or p.distance_to(h.pos2()) > 70: Game.toast.emit("%s подождёт. Доучитесь, когда захочешь" % h.data.name, "horseshoe"); stop(); return
	on.t += dt
	match on.k:
		"walk":
			if p.distance_to(on.pts[0]) < 3.2 and h.pos2().distance_to(p) < 9.0: _arrived()
		"jump":
			if on.i < 3:
				var to: Vector2 = p - on.pts[on.i]; var al: float = to.dot(on.dir)
				if to.length() < 2.6:
					if pl.air > .05 and absf(al) < 1.5: on.air[on.i] = true
					if pl.air <= 0:
						if on.air[on.i] and al < -.45: on.air[on.i] = false
						elif on.air[on.i]: on.i += 1; Sound.play("coin", -8, .1 * on.i); main.sparkle(pl.wpos() + Vector3(0, 1.2, 0)); Game.changed.emit()
				elif al > 3.0 and on.t > 2 and absf(to.dot(on.dir.orthogonal())) < 5 and not on.get("hint", false): on.hint = true; Game.toast.emit("Мимо брёвнышка. Вернись и перепрыгни, пробел", "horseshoe")
			_foal_jump(h, dt)
		"run":
			var to2: Vector2 = on.pts[0] - h.pos2(); var d := h.pos2().distance_to(p)
			if to2.length() > 1.0 and on.t < 5.0: h.steer(h._around(to2), 6.6, dt, 1.6)
			else:
				h.steer(Vector2.ZERO, 0, dt); on.wait += dt
				if h.speed < .2: h.yaw = lerp_angle(h.yaw, atan2((p - h.pos2()).x, (p - h.pos2()).y), 1 - exp(-4 * dt)); if h._clip not in ["idle", "idle2"]: h.clip("idle2")
				if d > 2.0 and d < 4.2 and on.wait > .9 and on.get("tease", 0) < 1 + on.i: on.tease = on.get("tease", 0) + 1; _bolt(h); Sound.play("snort", -10)
			h.gait(dt)
			if d < 1.75 and on.t > .6:
				on.i += 1; main.hearts(h.position + Vector3(0, 1.5, 0), 4); Sound.play("snort", -6); Game.changed.emit()
				if on.i >= 3: _done("")
				else: on.tease = 0; _bolt(h)
func _foal_jump(h: HorseActor, dt: float) -> void: # бежит за героем и повторяет прыжок
	var goal: Vector2 = on.from + on.dir * (.9 + (4.6 * on.i)) if on.i < 3 else on.from + on.dir * 15.0
	if on.fi >= 3 and (h.pos2() - on.from).dot(on.dir) > 13.6: _done(""); return
	var along: float = (h.pos2() - on.from).dot(on.dir); var lat: float = (h.pos2() - on.from).dot(on.dir.orthogonal()); var left: float = (goal - on.from).dot(on.dir) - along
	if left < .3 and absf(lat) < 1.2: h.steer(Vector2.ZERO, 0, dt)
	else:
		var tgt: Vector2 = on.from + on.dir * minf(along + 2.2, (goal - on.from).dot(on.dir)); if absf(lat) > 1.0 and along > 2.0 and on.fi == 0: tgt = on.from
		h.steer((tgt - h.pos2()).normalized(), 5.4 if absf(lat) < 1.0 else 3.0, dt, 1.6)
	if on.fi < on.i:
		var dd: float = (on.pts[on.fi] - on.from).dot(on.dir) - along
		if dd < 1.35 and dd > 0 and h.air <= 0: h.speed = maxf(h.speed, 4.0); h.vy = 3.4; h.air = .02; h._clip = ""; h.clip("jump", 2.0); h.one_shot = .6; Sound.play("jump_whoosh", -10, .3)
		if dd < -.4: on.fi += 1; main.hearts(h.position + Vector3(0, 1.3, 0), 2)
	h.gait(dt)
	if h.speed < .15 and h.one_shot <= 0 and h._clip not in ["idle", "idle2"]: h.clip("idle")
func _arrived() -> void:
	var h: HorseActor = on.a; var w: Array = on.walk; var n: String = h.data.name; main.talking = true; h.mode = "still"; h.speed = 0
	main.player.face(h.pos2()); h.act("nuzzle", 1.6); main.hearts(h.position + Vector3(0, 1.5, 0), 3); await get_tree().create_timer(.7).timeout
	await main.say("", w[2].replace("на %s", "на неё") % n); main.talking = false
	if not on.is_empty(): _done("")
func _done(_x: String) -> void:
	var h: HorseActor = on.a; var d: Dictionary = h.data; var k: String = on.k; stop()
	var l: Dictionary = d.get("lessons", {}); l[k] = int(l.get(k, 0)) + 1; d.lessons = l; d.lesson_day = int(Game.s.day)
	main.hearts(h.position + Vector3(0, 1.6, 0), 7); Sound.play("quest_done", -4); h.act("nuzzle", 1.4)
	Game.add_trust(int(d.id), 7); Game.add_xp(main.mine(), 12); Game.deed(.06)
	Game.toast.emit("%s %s" % [d.name, KINDS[k].done[mini(3, l[k])]], "heart")
# --- каждое утро ---
func grown(d: Dictionary) -> void: # выросла: талант от того, чему учили
	var b := best(d); d.level = maxi(int(d.level), 3 + mini(3, learned(d) / 2)); d.young = true
	if d.get("talent", "") == "": d.talent = KINDS[b].talent if b != "" else "sun"
	Game.s.flags["mist_next"] = int(Game.s.day) + 4
	_later.append(_scene.bind(int(d.id)))
func _scene(id: int) -> void:
	var h: HorseActor = main.horses.get(id); if h == null or main.player.horse == h: return
	main.talking = true; var pl: Vector2 = main.player.pos2(); var spot := pl
	for a in [0.0, .5, -.5, 1.0, -1.0, PI]:
		var q: Vector2 = pl + Vector2(sin(a + PI / 2), cos(a + PI / 2)) * 2.3
		if not Obstacles.blocked(q, .7): spot = q; break
	await main.ui.fade(1, .35); h.mode = "still"; h.speed = 0; var f := pl - spot; h.yaw = atan2(f.x, f.y); h.place(spot); main.player.face(spot); h.clip("idle"); await get_tree().create_timer(.3).timeout; await main.ui.fade(0, .5)
	var n: String = h.data.name; Sound.play("neigh_soft", -4)
	await main.say("", "Рядом стоит лошадь. Длинные ноги, сильная шея. И знакомая привычка тыкаться носом в карман.")
	main.hearts(h.position + Vector3(0, 2.1, 0), 7); main.confetti(h.position); h.act("nuzzle", 1.6); Sound.play("quest_done", -4)
	var b := best(h.data)
	await main.say("", "%s выросла. %s" % [n, {"walk": "После всех ваших прогулок дыхания у неё хватит до самых скал и обратно.", "jump": "Она до сих пор ищет, через что бы перепрыгнуть.", "run": "Догнать её теперь можно, только если она сама захочет.", "": "Рядом с ней даже хмурое утро кажется добрым."}[b]])
	await main.say("", "Талант: %s. Теперь её можно седлать и брать на скачки." % Game.knack(h.data)); main.talking = false; h.mode = "follow" if h.data.with_me else "still"
# --- малыш из тумана ---
func _parents() -> Array: return Game.s.horses.filter(func(h): return not Tales.is_foal(h) and int(h.trust) >= 60)
func _mist() -> void: # когда лошадям на ранчо хорошо, однажды утром у сарая стоит новый жеребёнок
	if Game.s.has("mist") or Game.quest("foal") != 2 or int(Game.s.day) < int(Game.s.flags.get("mist_next", 0)) or Game.s.horses.any(func(h): return Tales.is_foal(h)): sync(); return
	var par := _parents(); if par.size() < 2 or Game.s.horses.size() >= Game.capacity(): sync(); return
	par.shuffle(); var a: Dictionary = par[0]; var b: Dictionary = par[1]; var used: Array = Game.s.horses.map(func(h): return h.name) + Game.s.get("mist_names", [])
	var nm: Array = NAMES.filter(func(x): return not x in used); var n: String = nm.pick_random() if nm.size() > 0 else NAMES.pick_random()
	var d := Game.make_horse(n, a.look.coat, 40, {"hair": b.look.hair, "blaze_amount": [a.look.blaze_amount, b.look.blaze_amount].pick_random(), "sock_amount": [a.look.sock_amount, b.look.sock_amount].pick_random()})
	d["foal"] = 0; d["kin"] = [a.name, b.name]; Game.s["mist"] = d; Game.s["mist_names"] = Game.s.get("mist_names", []) + [n]; sync()
func mist_at() -> Vector2: return Layout.BARN + Vector2(-1.5, 8.2)
func sync() -> void:
	var has: bool = Game.s.has("mist")
	if not has and is_instance_valid(mist): mist.queue_free(); mist = null
	if has and not is_instance_valid(mist): mist = HorseActor.new(); main.add_child(mist); mist.home = Rect2(mist_at() - Vector2(.8, .8), Vector2(1.6, 1.6)); mist.setup(main, Game.s.mist, Obstacles.solve(mist_at(), .5))
func add_spots() -> void:
	main.spot(func(): return mist.pos2() if is_instance_valid(mist) else Vector2(9999, 9999), 2.6, 1.6, func(): return "Кто-то маленький", func(): return [["act1", "Подойти", _meet]] if not main.player.horse else [])
func _meet() -> void:
	var d: Dictionary = Game.s.mist; main.talking = true; main.player.face(mist.pos2()); mist.mode = "still"
	await main.say("", "Из утреннего тумана вышел жеребёнок. Масть как у %s, грива точь-в-точь как у %s." % [_of(d.kin[0]), _of(d.kin[1])])
	var r: int = await main.say("", "Старики говорят, туман сам приводит малышей туда, где лошадям хорошо. Останется у тебя?", ["Конечно", "Пусть живёт у Архипа", "Подумаю"])
	if r == 0 and Game.s.horses.size() >= Game.capacity(): await main.say("", "Места пока нет. Малыш согласен подождать у сарая, он никуда не торопится.")
	elif r == 0:
		d["from"] = mist.pos2(); d.with_me = false; Game.s.erase("mist"); mist.queue_free(); mist = null; Game.add_horse(d); Sound.play("neigh_soft", -2, .3); main.hearts(main.player.wpos() + Vector3(0, 1.6, 0), 6); Game.toast.emit("%s теперь живёт у тебя. Имя можно сменить в блокноте" % d.name, "heart")
	elif r == 1:
		Game.s.erase("mist"); Game.s.flags["mist_next"] = int(Game.s.day) + 6; await main.say("", "Архип уже стелет солому. Там малышу будет весело, да и в гости недалеко."); sync()
	else: mist.mode = "free"
	main.talking = false; Game.touch()
static func _of(n: String) -> String: # Искра: Искры; Туман: Тумана; Огонёк: Огонька
	if n.ends_with("ёк"): return n.trim_suffix("ёк") + ("ька" if n.ends_with("нёк") else "ька")
	if n.ends_with("ия"): return n.trim_suffix("я") + "и"
	if n.right(1) == "я" or n.right(1) == "ь" and n in ["Полынь", "Осень", "Капель"]: return n.left(-1) + "и"
	if n.right(1) == "а": return n.left(-1) + ("и" if n.substr(n.length() - 2, 1) in ["к", "г", "х", "ж", "ш", "ч", "щ"] else "ы")
	if n.ends_with("ик") or n.right(1) in ["н", "т", "р", "с", "к", "в", "л", "д", "м", "б", "п", "з"]: return n + "а"
	return "лошади по имени " + n
func tracker() -> Array:
	var r := []
	if not on.is_empty():
		var n: String = on.a.data.name
		match on.k:
			"walk": r.append({"t": "Прогулка: %s и ты" % n, "h": "Веди её туда, где светится. %s" % on.walk[1], "p": on.pts[0], "main": true})
			"jump": r.append({"t": "Прыжки: %d из 3" % on.i, "h": "Перепрыгни брёвнышко, а %s повторит" % n, "p": null, "main": true})
			"run": r.append({"t": "Догонялки: %d из 3" % on.i, "h": "Подбеги к ней поближе", "p": null, "main": true})
		return r
	if Game.s.has("mist"): r.append({"t": "Кто-то топчется у сарая", "h": "Следы маленькие, а туман ещё не разошёлся", "p": mist_at()})
	for d in Game.s.horses: if can_learn(d): r.append({"t": "%s растёт: день %d из %d" % [d.name, int(d.foal) + 1, Tales.GROW_DAYS], "h": "Сегодня можно поиграть и чему-то научиться", "p": null}); break
	return r
