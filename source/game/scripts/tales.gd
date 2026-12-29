class_name Tales extends Node
# Истории середины игры: письма бабушки, жеребёнок, ленточки Майи, вечер у костра.
var main
var foal: HorseActor
var box: Node3D
var gate: Node3D
var camp: Node3D
var _old_gate: Node3D # только что пройденные ворота: гаснут, когда уедешь
var ride := {}          # {pts, i, t, par} пока идёт прогулка по ленточкам
# --- письма бабушки: место описано словами, на карте метка не ставится, пока день не сменится ---
const LETTERS := [
	{"p": Vector2(24, 63), "hint": "Где река разговаривает с досками", "text": "«Здесь твой дед уронил в реку шляпу и сказал, что так и надо. С тех пор мост зовём Шляпным.»", "gift": ["boards", 4]},
	{"p": Vector2(-78.5, 16.5), "hint": "Под яблонями, где гудят ульи", "text": "«В этом саду появляются на свет все наши жеребята. Первое, что они видят, это яблоки. Потому и не верят, что бывает грустно.»", "gift": ["apple", 6]},
	{"p": Vector2(-6.5, -91), "hint": "Где камни краснеют раньше вечера", "text": "«Сюда я приезжала сердиться. Покричишь скалам, они покричат в ответ, и уже смешно.»", "gift": ["seed_pumpkin", 3]},
	{"p": Vector2(-70, -56), "hint": "Где трава выше стремян и ходят ничьи лошади", "text": "«Диких не ловят. К ним приходят в гости, пока они не придут к тебе сами.»", "gift": ["millet", 5]},
	{"p": Vector2(41, 99), "hint": "За рекой, где солнца растут из земли", "text": "«Если ты это читаешь, значит, ранчо в хороших руках. Кубок я так и не взяла. Зато у меня были такие вечера, что никакого кубка не надо.»", "gift": ["seed_sunflower", 6]}]
const CAMP := Vector2(22, 53)
const GROW_DAYS := 7
func setup(m) -> void:
	main = m; Game.day_started.connect(func(_n): _morning()); Game.quest_changed.connect(func(_id): sync())
func ev(k: String, d := 0) -> int: return int(Game.s.flags.get(k, d))
func won(i: int) -> bool: return int(Game.s.cups.get(Game.CUPS[i].id, 0)) > 0
func reset() -> void:
	for n in [foal, box, gate, camp]: if is_instance_valid(n): n.queue_free()
	foal = null; box = null; gate = null; camp = null; ride = {}
func sync() -> void:
	# шкатулка
	var i := ev("letter"); var on := Game.quest("letters") == 1 and i < LETTERS.size()
	if is_instance_valid(box): box.queue_free()
	box = null
	if on:
		box = Node3D.new(); main.add_child(box); var p := letter_at(i); box.position = Vector3(p.x, main.world.height(p.x, p.y), p.y)
		var c := Env.make("crate"); c.scale = Vector3.ONE * .55; box.add_child(c); var f := Env.make("flowers_a"); f.position = Vector3(.7, 0, .2); box.add_child(f)
		var h: MeshInstance3D = main.world._halo(); h.position.y = .5; h.scale = Vector3.ONE * .7; box.add_child(h)
	# жеребёнок у Архипа
	if Game.quest("foal") == 1 and foal == null:
		if not Game.s.has("foal"):
			var d := Game.make_horse("Росинка", "palomino", 20, {"hair": "efe0bf", "blaze_amount": .8, "sock_amount": .5}); d["foal"] = 0; Game.s["foal"] = d
		foal = HorseActor.new(); main.add_child(foal); foal.home = Rect2(Layout.HORSE_YARD + Vector2(-7, 9), Vector2(5, 4)); foal.setup(main, Game.s.foal, Obstacles.solve(foal.home.get_center(), .5))
	elif Game.quest("foal") != 1 and foal != null: foal.queue_free(); foal = null
	if Game.quest("fire") == 2 and int(Game.s.flags.get("fire_day", -1)) == int(Game.s.day): _camp()
	elif is_instance_valid(camp) and Game.quest("fire") == 2: camp.queue_free(); camp = null
func letter_at(i: int) -> Vector2: return Obstacles.solve(LETTERS[i].p, .7)
static func is_foal(d: Dictionary) -> bool: return d.has("foal") and int(d.foal) < GROW_DAYS
static func size_of(d: Dictionary) -> float: return lerpf(.70, .86, float(d.foal) / GROW_DAYS) if is_foal(d) else (lerpf(.92, 1.0, float(int(d.foal) - GROW_DAYS) / (Nursery.YOUNG - GROW_DAYS)) if d.get("young", false) and int(d.foal) < Nursery.YOUNG else 1.0) # у жеребёнка своя модель, подрастает понемногу
func _morning() -> void:
	for d in Game.s.horses:
		if not is_foal(d) and not (d.get("young", false) and int(d.foal) < Nursery.YOUNG): continue
		var small := is_foal(d); d.foal = int(d.foal) + 1
		if small and not is_foal(d): main.nursery.grown(d)
		if main.horses.has(int(d.id)): main.horses[int(d.id)].grow()
	if is_instance_valid(camp): camp.queue_free(); camp = null
	sync()
# --- строки для списка дел ---
func ride_line() -> Dictionary:
	if ride.k < 0: return {"t": "%s: %d из %d" % [ride.title, ride.i, ride.pts.size()], "h": "Без спешки. Надоест, просто слезай с лошади", "p": ride.pts[ride.i], "main": true}
	return {"t": "Ленточки: %d из %d" % [ride.i, ride.pts.size()], "h": "Ты в пути %d с, Майя укладывается в %d. Надоест, просто слезай с лошади" % [int(ride.t), int(ride.par)], "p": ride.pts[ride.i], "main": true}
func tracker() -> Array:
	var r := []
	if Game.quest("letters") == 1 and ev("letter") < LETTERS.size():
		var i := ev("letter"); r.append({"t": "Письма бабушки: %d из %d" % [i, LETTERS.size()], "h": LETTERS[i].hint, "p": letter_at(i) if int(Game.s.day) > ev("letter_day") + 1 else null})
	if Game.quest("foal") == 1:
		var fed := ev("foal_day") == int(Game.s.day)
		r.append({"t": "Росинка ждёт тебя", "h": "Сегодня накормлена, загляни завтра" if fed else ("Возьми угощение и покорми из рук. Привыкает: %d из 3" % ev("foal_fed")), "p": null if fed else Layout.HORSE_YARD + Vector2(-5, 11)})
	if Game.quest("fire") == 1:
		if not Game.flag("fire_ready"): r.append({"t": "Собери всё для костра", "h": "Вере нужны: тыква, 3 яблока и 3 доски", "p": Layout.BAKERY + Vector2(2, 6)})
		else: r.append({"t": "Костёр у реки", "h": "Все уже собираются" if Game.is_evening() else "Приходи, когда наступит вечер", "p": CAMP})
	return r
# --- разговоры: true, если реплика была про эти истории ---
func vera() -> bool:
	if won(0) and Game.quest("letters") == 0:
		await main.say("vera", "Разбирала я полку и нашла бабушкину записку. Пять писем она спрятала по долине, в шкатулках. Для тебя.")
		await main.say("vera", "Первая строчка такая: «%s». Дальше разберёшься, она загадки любила." % LETTERS[0].hint)
		Game.s.flags["letter"] = 0; Game.s.flags["letter_day"] = int(Game.s.day); Game.set_quest("letters", 1); return true
	if won(1) and Game.quest("fire") == 0:
		var r: int = await main.say("vera", "Два кубка за осень! Надо посидеть у огня всем вместе. Принесёшь тыкву, три яблока и три доски на костёр?", ["Принесу", "Потом"])
		if r == 0: Game.set_quest("fire", 1)
		return true
	if Game.quest("fire") == 1 and not Game.flag("fire_ready") and Game.count("pumpkin") >= 1 and Game.count("apple") >= 3 and Game.count("boards") >= 3:
		Game.take("pumpkin"); Game.take("apple", 3); Game.take("boards", 3); Game.set_flag("fire_ready")
		await main.say("vera", "Вот и ужин. Как стемнеет, приезжай к реке, место у воды, недалеко от моста. Мы начнём без тебя, но пирог дождётся."); return true
	return false
func arkhip() -> bool:
	if int(Game.s.debt_paid) >= 1 and Game.quest("foal") == 0:
		await main.say("arkhip", "Тише говори. Ночью жеребёнок родился. Кобылка, Росинкой зову. Людей пока боится.")
		var r: int = await main.say("arkhip", "Мне бы кого с лёгкой рукой. Покормишь её три дня? Поладите, будет твоя.", ["Конечно", "Сейчас не могу"])
		if r == 0: Game.set_quest("foal", 1); Game.give("carrot", 1)
		return true
	if Game.quest("foal") == 1 and ev("foal_fed") >= 3:
		if Game.s.horses.size() >= Game.capacity(): await main.say("arkhip", "Росинка уже твоя, да места у тебя нет. Построй второй сарай, и забирай."); return true
		var d: Dictionary = Game.s.foal; d["from"] = foal.pos2(); d.with_me = false; d.trust = 60; Game.s.erase("foal"); Game.set_quest("foal", 2); Game.add_horse(d)
		Sound.play("neigh_soft", -2); Game.add_xp(main.mine(), 40)
		await main.say("arkhip", "Дорогу к тебе она сама найдёт, уже знает. Седлать рано: пусть неделю растёт, гуляет и ест вдоволь."); return true
	return false
func maya_ride() -> void:
	main.talking = true
	if main.player.horse == null: await main.say("maya", "По ленточкам только верхом. Приезжай с лошадью!")
	else:
		var k := _route(); var best := ev("rib%d" % k)
		var r: int = await main.say("maya", "%s\nПроехать надо под всеми флажками. %s" % [["Сегодня большой круг: деревня, поля и твоё ранчо.", "Сегодня к реке, до самых подсолнухов.", "Сегодня дальняя прогулка: сад, луг и обратно ветром."][k], "Твоё лучшее время: %d с." % best if best > 0 else "Я проезжаю за %d с." % int(_par(k))], ["Поехали", "В другой раз"])
		if r == 0: start_ride(k)
	main.talking = false
# --- ленточки ---
const ROUTES := [[Vector2(103, -14), Vector2(97, 11), Vector2(78, 16), Vector2(55, 27), Vector2(28, 33), Vector2(6, 28), Vector2(0, 12)],
	[Vector2(103, -14), Vector2(97, 11), Vector2(70, 20), Vector2(40, 31), Vector2(29, 50), Vector2(30, 66), Vector2(31, 88), Vector2(33, 97)],
	[Vector2(103, -14), Vector2(82, 14), Vector2(55, 27), Vector2(12, 31), Vector2(-14, 31), Vector2(-44, 26), Vector2(-68, 38), Vector2(-92, 34), Vector2(-98, 0), Vector2(-88, -40)]]
func _route() -> int: return int(Game.s.day) % 3
func _par(k: int) -> float:
	var n := 0.0; var a: Vector2 = Layout.FAIR + Vector2(4, 35)
	for p in ROUTES[k]: n += a.distance_to(p); a = p
	return ceilf(n / 7.4)
func start_ride(k: int) -> void:
	ride = {"pts": ROUTES[k], "i": 0, "t": 0.0, "par": _par(k), "k": k, "arm": false}; _gate(); Sound.play("race_bell", -6); Game.toast.emit("Скачи под флажками! Стрелка ведёт к следующим", "flag"); Game.changed.emit()
func _gate() -> void:
	if is_instance_valid(gate): var g := gate; get_tree().create_timer(5.0).timeout.connect(func(): if is_instance_valid(g): g.queue_free())
	gate = null
	if ride.is_empty(): return
	var p: Vector2 = ride.pts[ride.i]; var from: Vector2 = main.player.pos2() if ride.i == 0 else ride.pts[ride.i - 1]; var d := (p - from).normalized()
	gate = Node3D.new(); main.add_child(gate); gate.position = Vector3(p.x, main.world.height(p.x, p.y), p.y); gate.rotation.y = atan2(d.x, d.y)
	var side := Vector2(d.y, -d.x) * 2.7
	for s in [-1, 1]:
		var l := Env.make("lantern_post"); l.position = Vector3(2.7 * s, 0, 0); gate.add_child(l); l.rotation.y = 0.0 if s < 0 else PI
		var q := Env.make("flowers_b"); q.position = Vector3(2.7 * s, main.world.height(p.x + side.x * s, p.y + side.y * s) - gate.position.y, .3); gate.add_child(q); l.position.y = q.position.y
	var f := Env.make("flags"); f.scale = Vector3.ONE * 1.35; gate.add_child(f)
	var h: MeshInstance3D = main.world._halo(); h.position.y = 1.6; h.scale = Vector3.ONE * 1.3; gate.add_child(h)
func _process(dt: float) -> void:
	if ride.is_empty() or main.paused or main.talking or main.ui.is_open(): return
	var pl = main.player
	if pl.horse == null or main.race.on: _end_ride(false); return
	ride.t += dt
	var to: Vector2 = pl.pos2() - ride.pts[ride.i]; var a: float = gate.rotation.y; var along := to.dot(Vector2(sin(a), cos(a))); var side := absf(to.dot(Vector2(cos(a), -sin(a))))
	if side < 3.3 and absf(along) < maxf(1.2, pl.speed_now() * dt * .6):
		main.sparkle(pl.wpos() + Vector3(0, 2, 0)); Sound.play("coin", -6, .1 * ride.i); ride.i += 1
		if ride.i >= ride.pts.size(): _end_ride(true)
		else: _gate(); Game.changed.emit()
	elif int(ride.t) != int(ride.t - dt): Game.changed.emit()
func _end_ride(done: bool) -> void:
	var r := ride; ride = {}; _gate(); Game.changed.emit()
	if r.get("who", "") == "saga": main.saga.rode(done); return
	if r.k < 0: main.valley.rode(r, done); return
	if not done: Game.toast.emit("Прогулка окончена. Флажки подождут до следующего раза", "flag"); return
	var key := "rib%d" % r.k; var tm := ceili(r.t); var best := ev(key); var id := int(main.player.horse.data.id)
	main.hearts(main.player.wpos() + Vector3(0, 2.2, 0), 6); Sound.play("quest_done"); Game.deed(.05)
	if best == 0 or tm < best: Game.s.flags[key] = tm
	if ev("rib_day") != int(Game.s.day): Game.s.flags["rib_day"] = int(Game.s.day); Game.add_xp(id, 34); Game.add_trust(id, 4); Game.earn(18)
	Game.toast.emit("Все ленточки: %d с%s" % [tm, ". Быстрее Майи!" if tm < r.par else (". Твой новый рекорд" if best > 0 and tm < best else "")], "star")
# --- точки ---
func add_spots() -> void:
	main.spot(func(): return letter_at(ev("letter")) if is_instance_valid(box) else Vector2(9999, 9999), 2.6, 1.3, func(): return "Шкатулка в траве", func(): return [["act1", "Открыть", _open]])
	main.spot(func(): return foal.pos2() if foal else Vector2(9999, 9999), 2.4, 1.7, func(): return "Росинка", func():
		if main.player.horse: return []
		if ev("foal_day") == int(Game.s.day): return [["act1", "Погладить", _foal_pet]]
		return [["act1", "Покормить из рук", _foal_feed]])
	main.spot(func(): return CAMP if Game.quest("fire") == 1 and Game.flag("fire_ready") else Vector2(9999, 9999), 4.5, 1.6, func(): return "Место для костра", func():
		return [["act1", "Подойти к огню", _fire]] if Game.is_evening() and not main.player.horse else ([] if main.player.horse else [["act1", "Осмотреться", func(): Game.toast.emit("Хорошее место. Все соберутся вечером", "moon")]]))
func _open() -> void:
	var i := ev("letter"); var l: Dictionary = LETTERS[i]; main.talking = true; main.player.face(letter_at(i)); Sound.play("page_turn"); main.sparkle(box.position + Vector3(0, .8, 0))
	await main.say("", l.text)
	Game.s.flags["letter"] = i + 1; Game.s.flags["letter_day"] = int(Game.s.day)
	if i + 1 < LETTERS.size(): await main.say("", "На обороте: «Дальше ищи там, %s.»" % (LETTERS[i + 1].hint.left(1).to_lower() + LETTERS[i + 1].hint.substr(1)))
	main.talking = false; Game.give(l.gift[0], l.gift[1]); Game.add_xp(main.mine(), 42); Game.deed(.05)
	if i + 1 >= LETTERS.size():
		Game.set_quest("letters", 2)
		if "saddle_white" in Game.s.tack: Game.earn(150); Game.toast.emit("В шкатулке бабушкины сбережения, перевязанные лентой", "star")
		else: Game.s.tack.append("saddle_white"); Game.toast.emit("В шкатулке парадное седло бабушки. Оно ждёт в сарае", "saddle_white")
	sync()
func _foal_pet() -> void:
	main.player.busy = 1; var c: Care = await main._side(foal); main.hearts(foal.position + Vector3(0, 1.3, 0), 4); await c.pet(false)
func _foal_feed() -> void:
	var have := ["millet", "carrot", "apple"].filter(func(x): return Game.count(x) > 0)
	if have.is_empty(): Game.toast.emit("Нужны яблоко, морковь или пшено", "carrot"); return
	Game.take(have[0]); main.player.busy = 1; var c: Care = await main._side(foal, "front")
	await c.feed(main.treat_mesh(have[0])); main.hearts(foal.position + Vector3(0, 1.4, 0), 5)
	Game.s.flags["foal_day"] = int(Game.s.day); Game.s.flags["foal_fed"] = ev("foal_fed") + 1; Game.deed(.05); foal.mode = "free"
	Game.toast.emit(["Росинка взяла угощение и смотрит во все глаза", "Росинка больше не прячется", "Росинка тычется носом в ладонь. Поговори с Архипом"][mini(ev("foal_fed"), 3) - 1], "heart")
func _camp() -> void: # кострище: остаётся у реки после праздника, у огня можно отдохнуть
	if is_instance_valid(camp): return
	var w = main.world; camp = Node3D.new(); main.add_child(camp); camp.position = Vector3(CAMP.x, w.height(CAMP.x, CAMP.y), CAMP.y)
	for k in 5: var l := Env.make("log"); l.scale = Vector3.ONE * .42; l.rotation.y = k * TAU / 5; l.position = Vector3(sin(k * TAU / 5), 0, cos(k * TAU / 5)) * .35; camp.add_child(l)
	for k in 9: var q := Env.make("rock_a"); q.scale = Vector3.ONE * .16; q.position = Vector3(sin(k * TAU / 9), 0, cos(k * TAU / 9)) * 1.25; camp.add_child(q)
	for d in [["picnic", 2.9, 1.6, .3], ["pumpkin_3", -2.6, 1.9, 0], ["baskets", 3.6, -.6, 1.2]]: var n := Env.make(d[0]); n.position = Vector3(d[1], 0, d[2]); n.rotation.y = d[3]; camp.add_child(n)
	var halo: MeshInstance3D = w._halo(); halo.position.y = 1.0; halo.scale = Vector3.ONE * 1.7; camp.add_child(halo)
	var lt := OmniLight3D.new(); lt.light_color = Color(1, .6, .26); lt.omni_range = 9.5; lt.omni_attenuation = .8; lt.light_energy = .6; lt.position = Vector3(0, 1.7, 0); camp.add_child(lt)
	flames(camp)
static func flames(to: Node3D) -> void: # живой огонь
	var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, .95)); gr.set_color(1, Color(1, 1, 1, 0)); gr.add_point(.45, Color(1, 1, 1, .85)); gr.add_point(.72, Color(1, 1, 1, .25))
	var gt := GradientTexture2D.new(); gt.gradient = gr; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(.5, .5); gt.fill_to = Vector2(1, .5); gt.width = 48; gt.height = 48
	for z in [[Color(.96, .38, .08), .78, .42, 1.0, 0.0], [Color(1, .66, .14), .56, .3, .8, .04], [Color(1, .92, .55), .34, .2, .6, .1]]: # язычки: рыжий, жёлтый, светлая сердцевина
		var fl := CPUParticles3D.new(); fl.amount = 16; fl.lifetime = z[3]; fl.position = Vector3(0, .3 + z[4], z[4]); fl.direction = Vector3.UP; fl.spread = 10; fl.gravity = Vector3(0, 1.2, 0); fl.initial_velocity_min = .7; fl.initial_velocity_max = 1.5; fl.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; fl.emission_sphere_radius = z[2]; fl.preprocess = 1.0
		var qm := QuadMesh.new(); qm.size = Vector2(z[1] * .8, z[1] * 1.2); var fm := StandardMaterial3D.new(); fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; fm.billboard_keep_scale = true; fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; fm.render_priority = 21 + int(z[4] * 50); fm.albedo_color = z[0]
		fm.albedo_texture = gt; qm.material = fm; fl.mesh = qm; var cv := Curve.new(); cv.add_point(Vector2(0, .75)); cv.add_point(Vector2(.25, 1)); cv.add_point(Vector2(1, 0)); fl.scale_amount_curve = cv; to.add_child(fl)
func _fire() -> void: # все у огня
	main.talking = true; await main.ui.fade(1, .9); _camp()
	var who := {"vera": Vector2(-2.3, -.6), "arkhip": Vector2(-1.2, -2.2), "maya": Vector2(1.3, -2.1), "leva": Vector2(2.4, -.3)}; var home := {}
	for id in who: var n = main.npcs[id]; home[id] = n.pos2(); n.place(CAMP + who[id]); n.face(CAMP); n.stand()
	var pl = main.player; pl.place(CAMP + Vector2(-.5, 2.4)); pl.face(CAMP); main._look = pl.wpos()
	Game.sun_goal = .97; Game.sun = .97; main._sun(.97); main.update_music(); await main.ui.fade(0, 1.2)
	await main.say("vera", "Ближе, ближе, к теплу. Бабушка твоя всегда вставала с этой стороны, говорила, дым тут вежливый.")
	await main.say("arkhip", "Помню, на Речном кубке она пришла второй. На полголовы отстала. И хохотала так, что лошади оборачивались.")
	await main.say("leva", "А я загадал, чтобы у меня была своя лошадь! Ой. Вслух нельзя, да?")
	await main.say("maya", "На Кубке долины я скачу всерьёз. Но если первой придёшь ты, я обрадуюсь. Честно." if Game.s.me.sex == "girl" else "На Кубке долины я скачу всерьёз. Но если первым придёшь ты, я обрадуюсь. Честно.")
	await main.say("", "Огонь трещит, лошади дышат в темноте. Никто никуда не торопится.")
	for h in Game.s.horses: Game.add_trust(int(h.id), 6)
	Game.add_xp(main.mine(), 60); Game.s.flags["fire_day"] = int(Game.s.day); Game.set_quest("fire", 2)
	await main.ui.fade(1, .9)
	for id in home: var n = main.npcs[id]; n.mode = "home"; n.place(home[id])
	await main.ui.fade(0, .9)
	main.talking = false
