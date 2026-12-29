extends Node3D
# Сборка игры: мир, герой, лошади, соседи, камера, точки взаимодействия, ход дня.
var world
var ui
var player: Player
var garden: Garden
var story: Story
var tales: Tales
var valley: Valley
var saga: Saga
var nursery: Nursery
var rest: Rest
var race: Race
var cam := Camera3D.new()
var horses := {}          # id -> HorseActor
var wild: Array[HorseActor] = []
var market: Array[HorseActor] = []
var npcs := {}
var spots := []
var cur := {}
var cur_acts := []
var _best := 99.0          # не локальная: лямбды копируют локальные переменные
var paused := true
var talking := false
var seed_choice := ""
var in_title := true
var zoom := 1.0
var walk_dist := 12.2     # подобрано на снимках: лица читаются, дома влезают в кадр
var cam_pitch := 38.0
var _look := Vector3.ZERO
var _dist := 20.0
var _zoom_v := 0.0
var _shot := 0            # 0 обычный план, 1 разговор, 2 забота о лошади
var _shot_t := 0.0
var _shot_at := Vector3.ZERO
var _pitch := 38.0
var care: HorseActor       # кого сейчас гладим
var _stay := 0.0
var finds: Finds
var yard: Yard
var view := {}             # сцена со своей камерой: {eye, at, fov}
var holding := false       # идёт дело с удержанием (Hold), подсказки ведёт оно
var hold_out := false      # «Отойти» нажали мышкой или пальцем
var _glide: Tween; var _back := 0.0; var _back_t := 1.0; var _back_x := Transform3D(); var _back_f := 34.0
var crows := []
const KEYS := {"up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "run": [KEY_SHIFT], "jump": [KEY_SPACE], "act1": [KEY_E, KEY_ENTER], "act2": [KEY_F], "act3": [KEY_R], "act4": [KEY_C], "whistle": [KEY_Q], "book": [KEY_TAB, KEY_I], "map": [KEY_M], "menu": [KEY_ESCAPE]}
func _enter_tree() -> void:
	for a in KEYS:
		if InputMap.has_action(a): continue
		InputMap.add_action(a, .3)
		for k in KEYS[a]:
			var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
static func coins(n: int) -> String: return "%d %s" % [n, UIKit.plural(n, "монета", "монеты", "монет")]
static func coins_v(n: int) -> String: return "%d %s" % [n, UIKit.plural(n, "монету", "монеты", "монет")]
func _ready() -> void:
	Obstacles.clear()
	world = load("res://scripts/world.gd").new(); add_child(world); world.setup(self)
	garden = Garden.new(); add_child(garden); garden.setup(self)
	race = Race.new(); add_child(race); race.setup(self)
	story = Story.new(); add_child(story); story.setup(self)
	tales = Tales.new(); add_child(tales); tales.setup(self); nursery = Nursery.new(); add_child(nursery); nursery.setup(self); yard = Yard.new(); add_child(yard); yard.setup(self); rest = Rest.new(); add_child(rest); rest.main = self
	add_child(cam); cam.far = 420; cam.current = true
	player = Player.new(); add_child(player); player.setup(self, Layout.START)
	_people(); valley = Valley.new(); add_child(valley); valley.setup(self); saga = Saga.new(); add_child(saga); saga.setup(self); _spots()
	ui = load("res://scripts/ui.gd").new(); add_child(ui); ui.setup(self)
	if not "--test" in OS.get_cmdline_user_args(): var q := Quality.new(); add_child(q); q.setup(self)
	Game.horses_changed.connect(sync_horses)
	Game.horse_changed.connect(func(id): if horses.has(int(id)): horses[int(id)].refresh())
	Game.hero_changed.connect(func(): player.rebuild())
	Game.sun_moved.connect(_sun)
	Game.built_changed.connect(func(id): world.set_built(id, true); _rehome())
	Game.toast.connect(func(t, i): ui.toast(t, i))
	Game.quest_changed.connect(func(id): story.changed(id))
	Game.day_started.connect(func(_n): zoom = 1.0; sync_horses(); _daily())
	sync_horses(); _sun(0.0)
	_look = player.wpos()
	var args := OS.get_cmdline_user_args()
	if "--play" in args: start(true)
	else: title()
	if "--test" in args: add_child(load("res://scripts/test_driver.gd").new())
# --- начало ---
func title() -> void:
	in_title = true; paused = false; talking = true; player.visible = false
	Sound.music("mus_title", 1.0); Sound.ambient("amb_day"); ui.open("title")
func start(new: bool, id := "", copy := "") -> void: # ui зовёт из меню и после создания героя и лошади
	if not new and not Game.load_game(id, copy): title(); return
	_fresh()
	Game.s.started = true
	ui.close(); in_title = false; talking = false; player.visible = true; paused = false
	player.rebuild(); sync_horses(); _daily()
	player.yaw = .6; player.place(Layout.START)
	var h := active()
	if h: h.yaw = 1.9; h.place(Layout.START + Vector2(2.6, 1.0)); h.mode = "still"
	update_music(); story.begin(new); Game.save()
func _fresh() -> void: # мир под текущее сохранение: после прошлой партии могли остаться постройки, щенок, козочка
	player.busy = 0; player.pose = Callable(); view = {}; holding = false
	if player.horse: player.dismount() # герой сидит внутри лошади: сначала слезть, потом менять табун
	for b in Game.BUILDS: world.set_built(b, Game.built(b))
	for k in 3: world.set_built("yard_fence_%d" % k, _picked("fence_fixed", k))
	world.set_built("fair", Game.quest("sun") == 2)
	finds.today()
	if npcs.has("dog"): npcs.dog.queue_free(); npcs.erase("dog")
	for id in horses: horses[id].queue_free()
	horses.clear(); seed_choice = ""; story.reset(); tales.reset(); tales.sync.call_deferred(); nursery.reset.call_deferred(); yard.reset.call_deferred(); valley.reset.call_deferred(); saga.reset.call_deferred()
	for i in Game.MAX_PLOTS: garden.redraw(i)
func can_move() -> bool: return not paused and not talking and not ui.is_open() and player.busy <= 0.0
func mine() -> int: return int(player.horse.data.id) if player and player.horse else int(Game.s.active) # кто сейчас с тобой: под седлом или любимица
func active() -> HorseActor: return horses.get(int(Game.s.active))
# --- лошади ---
func _rehome() -> void:
	var r := Rect2(Layout.PADDOCK.position + Vector2(1.5, 1.5), Layout.PADDOCK.size - Vector2(3, 3)) if Game.built("fence") else Rect2(4, -9, 9, 14)
	for id in horses: horses[id].home = r
func sync_horses() -> void:
	var seen := {}
	var i := 0
	for d in Game.s.horses:
		var id := int(d.id); seen[id] = true
		if not horses.has(id):
			var h := HorseActor.new(); add_child(h)
			var p := Vector2(6 + (id % 4) * 2.2, -8 + (id % 3) * 1.6)
			if d.has("from"): p = d["from"]; d.erase("from")
			h.setup(self, d, Obstacles.solve(p, .6)); horses[id] = h
		var a: HorseActor = horses[id]; a.data = d; a.slot = i
		if a.mode in ["free", "follow", "still"] and a != player.horse:
			a.mode = "follow" if d.with_me else ("still" if a.mode == "still" else "free")
		i += 1
	for id in horses.keys():
		if not seen.has(id):
			if player.horse == horses[id]: player.dismount()
			horses[id].queue_free(); horses.erase(id)
	_rehome()
	_list(wild, Game.s.wild, func(k): return Rect2(Layout.MEADOW + Vector2(-16 + k * 9, -14 + k * 7), Vector2(14, 12)))
	_list(market, Game.s.market, func(k): return Rect2(Layout.HORSE_YARD + Vector2(7 + k * 4.5, -5), Vector2(3, 3)))
func _list(arr: Array[HorseActor], src: Array, home: Callable) -> void:
	var old := arr.duplicate(); arr.clear() # кто уже стоит на месте, там и остаётся
	for a in old: if not src.any(func(d): return is_same(d, a.data)): a.queue_free()
	for k in src.size():
		var was := old.filter(func(a): return is_same(a.data, src[k]))
		if was.size() > 0: arr.append(was[0]); continue
		var h := HorseActor.new(); add_child(h); h.home = home.call(k)
		h.setup(self, src[k], Obstacles.solve(h.home.get_center(), .6)); arr.append(h)
func whistle() -> void:
	if player.horse == active(): Game.toast.emit("%s и так с тобой. Весь табун можно позвать в блокноте, раздел «Табун»" % player.horse.data.name, "horseshoe"); return
	story.event("whistle", 0); if player.horse == null: player.act("wave", .9, 1.1)
	Sound.play("neigh_soft", -8)
	for id in horses: if horses[id].mode == "still" and horses[id] != active(): horses[id].mode = "follow" if horses[id].data.with_me else "free" # остальные сами вернутся к дому
	var h := active()
	if h and h.mode != "come": h.mode = "come"; h.one_shot = 0
func herd_with() -> int: return horses.values().filter(func(h): return h.data.with_me and h != player.horse).size()
func call_all() -> void: # только по кнопке в блокноте
	var n := 0
	for id in horses:
		if horses[id] != player.horse and Game.hearts(horses[id].data) >= 1: horses[id].data.with_me = true; horses[id].mode = "follow"; n += 1
	Sound.play("neigh_soft", -6); Game.toast.emit("Табун идёт за тобой. Отпустить можно там же, в блокноте" if n > 0 else "Они ещё не привыкли к тебе. Погладь и угости каждую", "horseshoe")
func release_all() -> void:
	for id in horses:
		if horses[id] != player.horse: horses[id].data.with_me = false; horses[id].mode = "free"
	Game.toast.emit("Табун пасётся у дома", "hay")
# --- жители ---
func _people() -> void:
	for d in [["vera", Layout.BAKERY + Vector2(2.6, 6.2)], ["arkhip", Layout.HORSE_YARD + Vector2(-3, 7)], ["leva", Layout.LEVA], ["maya", Layout.FAIR + Vector2(4, Layout.TRACK_R.y + 11)]]:
		var n := Npc.new(); add_child(n); n.setup(self, d[0], d[1], load("res://art/models/%s.glb" % d[0]).instantiate()); npcs[d[0]] = n
	npcs.leva.roam = 5; npcs.leva.walk_ref = .78
func dog_actor() -> Npc:
	if not npcs.has("dog"):
		var n := Dog.new(); add_child(n); n.setup(self, "dog", Layout.LEVA + Vector2(2, 2), load("res://art/models/dog.glb").instantiate()); npcs.dog = n
	return npcs.dog
func _daily() -> void:
	for c in crows: c.queue_free()
	crows = []
	if not Game.s.dog.is_empty(): var d := dog_actor(); d.home = Layout.DOGHOUSE + Vector2(2, 2.5); d.roam = 7; d.place(d.home)
	var grown := range(Game.MAX_PLOTS).filter(func(i): return Game.s.plots[i].st == "plant")
	if grown.size() >= 3 and not Game.built("scarecrow") and Env.has("crow"):
		Game.set_flag("seen_crows")
		for k in 3:
			var c := Env.make("crow"); add_child(c); var p := garden.center(grown.pick_random()) + Vector2(randf_range(-.6, .6), randf_range(-.5, .5))
			c.position = Vector3(p.x, world.height(p.x, p.y) + .1, p.y); c.rotation.y = randf() * TAU; crows.append(c)
	update_music()
# --- точки взаимодействия: pos() и acts() -> [[кнопка, текст, действие], ...] ---
func spot(pos: Callable, r: float, y: float, title: Callable, acts: Callable, weak := func(): return false) -> void: spots.append({"pos": pos, "r": r, "y": y, "title": title, "acts": acts, "weak": weak})
func fixed(p: Vector2) -> Callable: return func(): return p
func _spots() -> void:
	# дом
	spot(fixed(Layout.HOUSE + Vector2(0, 5.2)), 2.4, 2.2, func(): return "Дом", func():
		return [["act1", "Лечь спать" if Game.is_evening() else "Отдохнуть до утра", sleep], ["act2", "Гардероб", func(): ui.open("wear")]] if not player.horse else [])
	spot(fixed(Layout.HOUSE + Vector2(3.6, 4.4)), 1.5, 1.7, func(): return "Дверной косяк", func():
		return [["act1", "Рассмотреть", _names], ["act2", "Посидеть на лавочке", func(): rest.go(Vector2(-11, -9.2), 0.0, false, true)]] if not player.horse else [])
	spot(fixed(Layout.BARN + Vector2(0, 7)), 2.6, 2.2, func(): return "Сарай", func():
		return [["act1", "Нарядить лошадь", func(): ui.open("tack", int(player.horse.data.id if player.horse else Game.s.active))], ["act2", "Мой табун", func(): ui.open("book", "horses")]])
	spot(fixed(Layout.BOARD + Vector2(0, 1)), 2.0, 2.0, func(): return "Чертежи ранчо", func(): return [["act1", "Что построить", func(): ui.open("build")]])
	# соседи
	for id in npcs:
		var n: Npc = npcs[id]
		spot(n.pos2, 2.7 if id != "dog" else 1.6, 2.3, func(): return story.NAMES[id], func():
			var a := [["act1", "Поговорить", func(): _talk(id)]]
			if id == "vera": a.append(["act2", "Лавка", func(): ui.open("shop")]); a.append(["act3", "Наряды", func(): ui.open("wear_shop")])
			if id == "arkhip": a.append(["act2", "Снаряжение", func(): ui.open("tack_shop")]); a.append(["act3", "Кузница", _smith])
			if id == "arkhip" and Game.s.horses.any(Game.can_sell): a.append(["act4", "Продать лошадь", _sell_horse])
			if id == "maya" and not race.on: a.append(["act2", "Скачки", func(): ui.open("cups")]); if Game.flag("met_maya") and tales.ride.is_empty(): a.append(["act3", "Ленточки", tales.maya_ride])
			return a)
	# яблони
	for k in 6:
		var p := Vector2(Layout.ORCHARD.position.x + 5 + (k % 3) * 11.0, Layout.ORCHARD.position.y + 7 + (k / 3) * 15.0)
		spot(fixed(p + Vector2(0, 1.2)), 2.4, 2.0, func(): return "Яблоня", func():
			return [] if _picked("apples_picked", k) else [["act1", "Потрясти", func(): _shake(k, p)]])
	# доски, выброшенные рекой и ветром
	finds = Finds.new(); add_child(finds); finds.setup(self)
	story.add_spots(); tales.add_spots(); nursery.add_spots(); yard.add_spots(); rest.add_spots(); valley.add_spots(); saga.add_spots()
func _names() -> void: # бабушка мерила рост своих подопечных
	talking = true; player.face(Layout.HOUSE + Vector2(3.6, 2))
	await say("", "На косяке карандашом имена и чёрточки, кто насколько подрос: Хромка, Тишка, Булка, Ничей.")
	await say("", "«Ничей» зачёркнуто. Сверху приписано: «Наш». А ниже ещё много места, и карандаш на верёвочке заточен.")
	talking = false
func _boards(k: int, node: Node3D, q: Vector2) -> void:
	_mark("boards_found", k); var ch := Chores.new(self); await ch.approach(q, .75)
	var up := func(): var b := node.duplicate(); add_child(b); b.global_transform = node.global_transform; node.visible = false; ch.lift(b, .75, .35, .3)
	var got := func(): Sound.play("harvest_pop", -4); Game.give("boards", 2)
	if player.horse: await ch.saddle(node.global_position, 1.7, [[.45, up], [1.05, got]])
	else: await ch.move("pickup", 1.0, 1.35, [[.72, up], [1.2, got]])
func _picked(key: String, k: int) -> bool: return k in Array(Game.s.flags.get(key, [])).map(func(x): return int(x))
func _mark(key: String, k: int) -> void: var a: Array = Game.s.flags.get(key, []); a.append(k); Game.s.flags[key] = a; Game.touch()
func _shake(k: int, p: Vector2) -> void:
	_mark("apples_picked", k); await Chores.new(self).tree(p, func(): Sound.play("harvest_pop", -4); Game.give("apple", 3); Game.deed(.01); story.event("apple", ""))
func _talk(id: String) -> void:
	if talking: return
	talking = true; npcs[id].face(player.pos2()); player.face(npcs[id].pos2())
	if player.horse: var ph := player.horse; var q: Vector2 = npcs[id].pos2() - ph.pos2(); var y := ph.yaw + wrapf(atan2(q.x, q.y) - ph.yaw, -PI, PI) * .75; ph.speed = 0; create_tween().tween_method(func(v): ph.yaw = v; ph.rotation.y = v, ph.yaw, y, .5)
	_aside(npcs[id])
	await story.talk(id); await yard.treat(id)
	talking = false
func _aside(n) -> void: # верхом герой заслоняет собеседника: тот отходит на шаг в сторону
	var p := player.pos2(); var d: Vector2 = n.pos2() - p
	if player.horse == null or d.y > -.2 or absf(d.x) > 1.3: n.act("wave", 1.4); return
	var s0 := 1.0 if d.x >= 0 else -1.0
	for s in [s0, -s0]:
		var to := Vector2(p.x + 1.7 * s, n.position.z)
		if Obstacles.blocked(to, .35): continue
		var from: Vector2 = n.pos2(); n.yaw = PI / 2 * s; n._clip = ""; n.clip("walk"); n.one_shot = 1.0
		var tw := create_tween(); tw.tween_method(func(k): n.place(from.lerp(to, k)), 0.0, 1.0, clampf(from.distance_to(to) * .4, .25, .8)); await tw.finished
		n.face(p + Vector2(0, -.4)); n.act("wave", 1.4); return
	n.act("wave", 1.4)
func say(who: String, text: String, choices := []) -> int: return await ui.say(who, text, choices)
func _sell_horse() -> void: # Архип покупает лишних взрослых лошадей, любимицу никогда
	talking = true; var page := 0; var girl: bool = Game.s.me.sex == "girl"
	while true:
		var l: Array = Game.s.horses.filter(func(h): return Game.can_sell(h) and not (player.horse and int(player.horse.data.id) == int(h.id)))
		if l.is_empty(): await say("arkhip", "Эту, что под седлом, не куплю, пока верхом сидишь. Слезай, тогда поговорим."); break
		var part := l.slice(page * 3, page * 3 + 3); var o := part.map(func(h): return "%s, уровень %d: %s" % [h.name, int(h.level), coins(Game.sell_price(h))])
		if l.size() > 3: o.append("Показать других")
		o.append("Никого")
		var r: int = await say("arkhip", "Хороших лошадей я всегда возьму, у меня покупатели по всей долине. Чем лучше выращена, тем дороже. Кого отдаёшь?" if page == 0 else "Ещё вот эти. Кого отдаёшь?", o)
		if r < 0 or r == o.size() - 1: break
		if r >= part.size(): page = (page + 1) % ceili(l.size() / 3.0); continue
		var h: Dictionary = part[r]; var c := Game.sell_price(h)
		r = await say("arkhip", "%s, %s. Поедет на ферму у реки, там большой луг и добрые руки. Обратно уже не выкупишь. Точно продаём?" % [h.name, coins(c)], ["Продать за %d" % c, "Передумала" if girl else "Передумал"])
		if r != 0: break
		var was: bool = h.look.saddle != "" or h.look.blanket != "" or h.look.head != "" or h.look.get("bridle", "") != ""
		await ui.fade(1, .4); Game.sell_horse(int(h.id)); await get_tree().create_timer(.5).timeout; await ui.fade(0, .5)
		Game.toast.emit("%s едет жить на ферму у реки. Архип заплатил %s" % [h.name, coins(c)], "coin")
		await say("arkhip", "По рукам. Не грусти, там каждому рады." + (" Седло и украшения остались у тебя в сарае." if was else "")); break
	talking = false
func _smith() -> void:
	var h := player.horse if player.horse else active()
	if h == null: return
	talking = true
	var why := "Подковы уже есть" if h.data.look.shoes else ""
	if why != "": await say("arkhip", "%s уже с подковами, сидят как влитые. Скачи и не думай." % h.data.name)
	elif int(h.data.level) < Game.SHOES.level: await say("arkhip", "Рано, копыта ещё не окрепли. Подкую на третьем уровне, а у вас пока %d. Катайся, чисти, корми." % int(h.data.level))
	else:
		var r: int = await say("arkhip", "%s стоит смирно, хороший знак. Подкуём? Работа и железо: %s." % [h.data.name, coins(Game.SHOES.price)], ["Подковать", "Потом"])
		if r == 0:
			why = Game.buy_shoes(int(h.data.id))
			if why == "": Sound.play("build_hammer"); await ui.fade(1, .4); await get_tree().create_timer(.8).timeout; Sound.play("build_hammer"); await ui.fade(0, .5); hearts(h.position + Vector3(0, 2, 0), 4); await say("arkhip", "Готово. Слышишь, как звенит? Теперь и на скачки пустят.")
			else: await say("arkhip", "Монет маловато. Приходи, как соберёшь, цена та же.")
	talking = false
# --- лошадь рядом ---
func _horse_acts(h: HorseActor) -> Array:
	var d := h.data
	var a := []
	var mud: bool = Game.dirt(d) >= Game.DIRTY
	if not d.petted and not (mud and Game.flag("m_pet")): a.append(["act1", "Погладить", func(): _pet(h)])
	elif not d.groomed or mud: a.append(["act1", "Почистить", func(): _groom(h)])
	else: a.append(["act1", "Обнять", func(): _pet(h)])
	if not nursery.on.is_empty() and nursery.on.a == h: return []
	if not Tales.is_foal(d): a.append(["act2", "Сесть верхом", func(): _mount(h)])
	elif Nursery.can_learn(d): a.append(["act2", "Поиграть и поучиться", func(): nursery.ask(h)])
	if int(d.treats) < 3: a.append(["act3", "Угостить", func(): _feed_menu(h)])
	a.append(["act4", "Пастись" if d.with_me or h.mode == "still" else "Позвать с собой", func(): _toggle_follow(h)])
	return a
func _toggle_follow(h: HorseActor) -> void:
	h.data.with_me = not (h.data.with_me or h.mode == "still"); h.mode = "follow" if h.data.with_me else "free"; Sound.play("snort", -8)
	Game.toast.emit("%s %s" % [h.data.name, "идёт с тобой" if h.data.with_me else "отдыхает"], "horseshoe")
func treat_mesh(it: String) -> String: return {"carrot": "tr_carrot", "apple": "tr_apple", "cookie": "tr_cookie"}.get(it, "tr_hay")
func _side(h: HorseActor, kind := "neck") -> Care: # подойти: neck к шее, flank к боку, front к морде, mount к седлу
	care = h; var c := Care.new(self, player, h)
	h.mode = "still"; h.speed = 0; player.busy = 9
	if kind != "mount" and absf(h.fwd().y) > .55: # лошадь разворачивается боком к камере: видно и её, и героя
		var y1: float = h.yaw + wrapf((1.3 if h.fwd().x >= 0 else -1.3) - h.yaw, -PI, PI); var y0: float = h.yaw; h.clip("walk"); player.face(h.pos2())
		var tw := create_tween(); tw.tween_method(func(v): h.yaw = v; h.rotation.y = v, y0, y1, clampf(absf(y1 - y0) * .32, .2, .8)); await tw.finished
	h.clip("idle")
	var side := Vector2(cos(h.yaw), -sin(h.yaw)); var k := Tales.size_of(h.data); var reach := .23 if h.foal else 0.0; var fz := .58 if h.foal else 1.0 # к маленькому встать не вплотную, а нагнуться
	var s := signf((player.pos2() - h.pos2()).dot(side)) if kind == "mount" else signf(side.y) if absf(side.y) > .25 else signf((player.pos2() - h.pos2()).dot(side)); if s == 0: s = 1 # чуть ближе к камере: видно обоих
	var spot := func(q: float) -> Vector2:
		match kind:
			"flank": return h.pos2() + h.fwd() * .12 * k * fz + side * q * (.68 * k + reach)
			"front": return h.pos2() + h.fwd() * (1.90 * k * fz + reach) + side * q * .20
			"mount": return h.pos2() + h.fwd() * .12 + side * q * .56
			"head": return h.pos2() + h.fwd() * 1.36 * k * fz + side * q * (.50 * k + reach) # у щеки, вполоборота: видно руки и лицо
		return h.pos2() + h.fwd() * .98 * k * fz + side * q * (.55 * k + reach)
	var p: Vector2 = spot.call(s)
	if Obstacles.blocked(p, .2): s = -s; p = spot.call(s)
	c.s = s
	var from := player.pos2(); var way := [from]; var rel := from - h.pos2(); var fs := rel.dot(side); var ff := rel.dot(h.fwd())
	if signf(fs) != s and kind != "front": way.append(h.pos2() + (h.fwd() * (1.75 if ff > -.2 else -1.25) + side * signf(fs) * .5) * k); way.append(h.pos2() + (h.fwd() * (1.6 if ff > -.2 else -1.1) + side * s * .75) * k) # обойти голову или круп
	elif kind == "front" and ff < 1.2 * k * fz: way.append(h.pos2() + (h.fwd() * 1.1 + side * (1.05 if fs > 0 else -1.05)) * k)
	way.append(p); player.clip("walk", 1.7)
	for n in way.size() - 1:
		var a: Vector2 = way[n]; var b: Vector2 = way[n + 1]; if a.distance_to(b) < .03: continue
		player.face(b); var t := create_tween(); t.tween_method(func(q): player.place(a.lerp(b, q)), 0.0, 1.0, clampf(a.distance_to(b) * .26, .1, .55)); await t.finished
	var to := h.pos2() + (h.fwd() * (1.2 if kind == "front" else .98) * k * fz if kind in ["front", "head"] else p - h.pos2() - side * s * 1.0) 
	var y0: float = player.yaw; player.face(to); var y1: float = player.yaw; player.clip("idle"); var tt := create_tween(); tt.tween_method(func(q): player.yaw = lerp_angle(y0, y1, q); player.rotation.y = player.yaw, 0.0, 1.0, .14); await tt.finished
	return c
func _later(sec: float, f: Callable) -> void: get_tree().create_timer(sec, false).timeout.connect(f)
func _pet(h: HorseActor) -> void:
	var was := bool(h.data.petted); player.busy = 1
	var hug := was and bool(h.data.groomed); var c := await _side(h, "neck" if hug else "head"); _later(.7, func(): Sound.notes(); hearts(h.position + Vector3(0, 2.0, 0) * h.scale.x + Vector3(h.fwd().x, 0, h.fwd().y), 5))
	await c.pet(hug)
	if randf() < .4: Sound.play("snort", -6)
	if not was: h.data.petted = true; Game.add_trust(int(h.data.id), 6); Game.add_xp(int(h.data.id), 5); Game.deed(.02)
	story.event("pet", h.data.id)
func _groom(h: HorseActor) -> void:
	player.busy = 1; var c := await _side(h, "flank"); var was := Game.dirt(h.data); var again := bool(h.data.groomed); await c.groom()
	Sound.notes(-6); sparkle(h.position + Vector3(0, 1.4, 0)); h.data.groomed = true; h.data["dirt"] = 0.0; Game.add_trust(int(h.data.id), 3 if again else 8); Game.add_xp(int(h.data.id), 3 if again else 9); Game.deed(.01 if again else .035); if was > .45: Game.toast.emit("%s снова блестит" % h.data.name, "brush")
	story.event("groom", h.data.id)
func _feed_menu(h: HorseActor) -> void:
	var have := Game.TREATS.keys().filter(func(k): return Game.count(k) > 0)
	if have.is_empty(): Game.toast.emit("Угощения кончились. Сено есть у Веры, яблоки в саду", "apple"); return
	var it: String = have[0]
	if have.size() > 1:
		it = await ui.pick_item(have, "Чем угостить? %s ждёт" % h.data.name)
		if it == "": return
	feed(h, it)
func feed(h: HorseActor, it: String) -> void:
	Game.take(it); player.busy = 1; var c := await _side(h, "front"); _later(2.2, func(): Sound.notes(-7); hearts(h.position + Vector3(h.fwd().x, 2.0, h.fwd().y), 3))
	await c.feed(treat_mesh(it))
	h.data.fed = true; h.data.treats = int(h.data.treats) + 1
	Game.add_trust(int(h.data.id), Game.TREATS[it]); Game.add_xp(int(h.data.id), Game.TREAT_XP[it]); Game.deed(.02); story.event("feed", h.data.id)
func _mount(h: HorseActor) -> void:
	player.busy = 1; var c := await _side(h, "mount"); care = null; await c.mount()
	player.mount(h); h.data.with_me = false
	if h != active() and active() and not Game.flag("tip_guest"): Game.set_flag("tip_guest"); Game.toast.emit("Ты верхом, это %s. Твоя любимица по-прежнему %s, на свист придёт она" % [h.data.name, active().data.name], "star")
	story.event("ride", h.data.id)
	if h.data.look.saddle == "" and not Game.flag("tip_bare"): Game.set_flag("tip_bare"); Game.toast.emit("Без седла галоп даётся ненадолго. Shift: быстрее, пробел: прыжок", "horseshoe")
func dismount() -> void: # слезть: перекинуть ногу и соскользнуть вдоль бока
	var h := player.horse
	if h == null: return
	if h.air > 0 or h.speed > 1.2: h.speed = minf(h.speed, 1.0)
	player.dismount(); var side := Vector2(cos(h.yaw), -sin(h.yaw)); var s := signf((player.pos2() - h.pos2()).dot(side)); if s == 0: s = 1
	var beside := absf((player.pos2() - h.pos2()).dot(side)) > .5
	if not beside: return # тесно: слез там, где пусто
	var c := Care.new(self, player, h); c.s = s; player.place(h.pos2() + h.fwd() * .12 + side * s * .56); player.yaw = atan2(-side.x * s, -side.y * s)
	h.speed = 0; await c.dismount(); h.mode = "still"; player.place(Obstacles.solve(player.pos2() + side * s * .12, .3)); player.rotation.y = player.yaw
# --- дикие ---
func _wild_acts(h: HorseActor, k: int) -> Array:
	var d := h.data; var need := int(d.get("need", 40))
	if int(d.trust) >= need: return [["act1", "Позвать в табун", func(): _tame(h)]]
	var a := []
	if not d.petted and int(d.trust) * 2 >= need: a.append(["act1", "Погладить", func(): _wild_pet(h)])
	if int(d.treats) >= 3: return a if a.size() > 0 else [["act1", "Полюбоваться", func(): Game.toast.emit("На сегодня угощений хватит. Завтра подпустит ближе", "heart")]]
	for x in [["apple", "яблоко"], ["carrot", "морковь"], ["millet", "пшено"]]:
		if Game.count(x[0]) > 0 and a.size() < 3: a.append(["act%d" % (a.size() + 1), "Протянуть " + x[1] + (", любимое" if d.get("knows", false) and d.get("likes", "") == x[0] else ""), func(): _wild_feed(h, x[0])])
	return a if a.size() > 0 else [["act1", "Протянуть ладонь", func(): Game.toast.emit("Нужно яблоко, морковь или пшено", "apple")]]
func _wild_feed(h: HorseActor, it: String) -> void:
	var d := h.data; Game.take(it); player.busy = 1; var c := await _side(h, "front"); await c.feed(treat_mesh(it)); var fav: bool = d.get("likes", "") == it
	d.trust = int(d.trust) + (22 if fav else 14); d.treats = int(d.treats) + 1; h.nervous = 0; hearts(h.position + Vector3(0, 2, 0), 6 if fav else 3); Game.deed(.03); h.mode = "free"; h.wait = 4
	if fav and not d.get("knows", false): d.knows = true; Game.toast.emit("%s жмурится от удовольствия. Это любимое угощение" % d.name, it)
	elif not fav and int(d.treats) == 1 and not d.get("knows", false): Game.toast.emit("Кажется, %s больше любит что-то другое" % d.name, it)
	Game.touch()
func _wild_pet(h: HorseActor) -> void: # первое прикосновение: гладить можно, когда уже наполовину доверяет
	var d := h.data; player.busy = 1; var c := await _side(h); await c.pet(false); d.petted = true; d.trust = int(d.trust) + 12; h.nervous = 0; h.mode = "free"; h.wait = 4
	hearts(h.position + Vector3(0, 2, 0), 5); Game.deed(.03); Game.touch()
func _tame(h: HorseActor) -> void:
	if Game.s.horses.size() >= Game.capacity(): Game.toast.emit("Сначала построй второй сарай: дома нет места", "boards"); return
	var d := h.data; Game.s.wild.erase(d); d["from"] = h.pos2(); d.with_me = false; d.treats = 0; d.petted = false; d.trust = mini(int(d.trust), 60)
	player.busy = 1; var c := await _side(h)
	hearts(h.position + Vector3(0, 2, 0), 10); Sound.play("neigh_soft", -4); Sound.play("quest_done", -4); await c.pet(true)
	Game.add_horse(d); Game.deed(.1); Game.toast.emit("%s теперь в твоём табуне и сама пойдёт домой. Любимица прежняя: %s" % [d.name, active().data.name], "heart"); story.event("tame", d.id)
	if Game.knack(d) != "": get_tree().create_timer(4.5).timeout.connect(func(): Game.toast.emit("Талант: %s. %s %s" % [Game.knack(d), d.name, Game.TALENTS[d.talent].about], "star"))
func _wild_mood(dt: float) -> void: # подходи тихо: шаг, замри, шаг
	var shown := false
	for h in wild:
		var d := h.pos2().distance_to(player.pos2()); h.scare = maxf(0, h.scare - dt)
		if d < 13:
			var rate := -.55
			var v := player.speed_now()
			if player.horse and d < 7: rate = .5
			elif v > 4.5: rate = 1.3
			elif v > .5: rate = .42 * clampf(1.5 - d / 13, .4, 1.2)
			h.nervous = clampf(h.nervous + rate * dt, 0, 1)
			if d < 9 and int(h.data.trust) < 40 and not shown: shown = true; ui.mood(h.position + Vector3(0, 2.6, 0), h.nervous)
			if h.nervous >= 1.0 and h.mode == "free" and h.scare <= 0: # испугалась: отбежала один раз, фыркнула негромко
				h.scare = 6.0
				h.target = (Layout.MEADOW + (h.pos2() - player.pos2()).normalized() * 24 + Vector2(randf_range(-5, 5), randf_range(-5, 5))); h.wait = 0; h.one_shot = 0; Sound.play("snort", -12.0 - d * .6)
				h.home = Rect2(h.target - Vector2(5, 5), Vector2(10, 10)); h.data["skit"] = true
			elif h.speed < .2 and d < 8: h.wait = maxf(h.wait, 1.0)
		else: h.nervous = maxf(0, h.nervous - dt * .3)
	if not shown: ui.mood(Vector3.ZERO, -1)
# --- сон ---
func sleep() -> void:
	if not Game.is_evening():
		talking = true; var r: int = await say("", "До вечера ещё можно многое успеть. Отдохнуть до утра?" if int(Game.s.fair.wait) == 0 or Game.lived() or Game.flag("raced") else "День едва начался. Если его проспать, скачки не приблизятся. Всё равно отдохнуть?", ["Отдохнуть", "Ещё погуляю"]); talking = false
		if r != 0: return
	paused = true; Sound.play("page_turn"); await ui.fade(1, 1.0)
	Game.next_day(); release_quiet(); player.place(Layout.HOUSE + Vector2(0, 5.6)); player.yaw = 0
	var h := active(); if h: h.yaw = -1.2; h.place(Layout.HOUSE + Vector2(4, 7)); h.mode = "still"
	_look = player.wpos(); await ui.day_card(int(Game.s.day), story.morning_line())
	paused = false; await ui.fade(0, 1.2); story.event("morning", "")
func home_why() -> String: # почему сейчас домой нельзя, пусто = можно
	if race.on: return "Сначала финиш, потом домой. Сойти можно через паузу"
	if not tales.ride.is_empty(): return "Ты на прогулке с ленточками. Слезь с лошади, и прогулка закончится"
	if talking: return "Сначала договорим"
	return ""
func go_home() -> void: # домой, к крыльцу: быстро добраться или выбраться, если застрял
	var why := home_why()
	if why != "": Game.toast.emit(why, "horseshoe"); return
	if paused: return
	paused = true; Sound.play("page_turn"); await ui.fade(1, .6)
	var was := player.pos2(); var with := []; var rode := player.horse
	if rode: player.dismount(); await get_tree().process_frame
	for id in horses:
		var a: HorseActor = horses[id]
		if a == rode or a.mode in ["follow", "come"] or (a == active() and a.pos2().distance_to(was) < 26): with.append(a)
	player.busy = 0; player.speed = 0; player.place(Obstacles.solve(Layout.HOUSE + Vector2(0, 5.8), .4)); player.yaw = 0
	var k := 0
	for a in with: # рядом с крыльцом, полукругом
		var follows: bool = a.mode == "follow"; a.speed = 0; a.air = 0; a.vy = 0; a.one_shot = 0; a.yaw = -1.2 + k * .35; a.place(Obstacles.solve(Layout.HOUSE + [Vector2(4.6, 7.4), Vector2(6.6, 10), Vector2(-4.4, 8.4), Vector2(3.4, 11), Vector2(-6.4, 10.6), Vector2(.4, 12.6)][k % 6] + Vector2(0, 2.4) * (k / 6), .7)); a.mode = "follow" if follows else "still"; a.clip("idle"); k += 1
	for n in [npcs.get("dog"), story.goat]:
		if is_instance_valid(n) and n.mode == "follow": n.place(Obstacles.solve(player.pos2() + Vector2(-1.4 if n == story.goat else 1.5, 1.2), .4))
	_shot = 0; _shot_t = 0; _zoom_v = 0; _dist = walk_dist; _look = player.wpos() + Vector3(0, .9, -.7)
	Game.touch(); await get_tree().create_timer(.3).timeout; paused = false; await ui.fade(0, .8)
func release_quiet() -> void:
	for id in horses: horses[id].mode = "free"; horses[id].data.with_me = false
# --- кадр ---
func _process(dt: float) -> void:
	_camera(dt)
	if paused or in_title: return
	Way.tick(); world.update(dt, player.wpos())
	Sound.river(world.near_river(player.pos2()))
	if race.on:
		ui.hide_prompts()
		if Input.is_action_just_pressed("menu") and not ui.is_open() and not race.locked: _give_up()
		return
	_wild_mood(dt); _crows(); story.explore()
	if holding: return
	if ui.is_open() or talking: ui.hide_prompts(); return
	if Input.is_action_just_pressed("menu"): ui.open("pause"); return
	if Input.is_action_just_pressed("book"): ui.open("book"); return
	if Input.is_action_just_pressed("map"): ui.open("book", "map"); return
	if player.busy > 0: ui.hide_prompts(); return
	if Input.is_action_just_pressed("whistle"): whistle()
	_find()
	for i in cur_acts.size():
		var a = cur_acts[i]
		var hold: bool = cur.get("hold", false) and a[0] == "act1" and Input.is_action_pressed("act1")
		if Input.is_action_just_pressed(a[0]) or hold: do_act(i); return
func _give_up() -> void:
	paused = true; var r: int = await ui.ask("Сойти с дистанции?", "Ничего страшного, лошадь не обидится. Стартовать можно снова.", ["Сойти", "Скачем дальше"], "flag"); paused = false
	if r == 0: race.stop()
func do_act(i: int) -> void: # ui зовёт по щелчку мышью
	if holding: hold_out = i == 1; return
	if i < cur_acts.size() and player.busy <= 0 and not talking and not ui.is_open():
		var f: Callable = cur_acts[i][2]; ui.hide_prompts(); f.call()
func _find() -> void:
	cur = {}; cur_acts = []
	var p := player.pos2(); garden.mark.visible = false; _best = 99.0
	var far := 1.35 if player.horse else 1.0 # с седла до соседа дальше
	var pick := func(d: float, r: float, info: Dictionary, acts: Callable):
		r *= far
		var rate := d / r + (1.0 if info.get("weak", false) else 0.0) + float(info.get("bias", 0.0)) # кто идёт следом, не перебивает соседей и грядки
		if d < r and rate < _best:
			var a: Array = acts.call()
			if a.size() > 0: _best = rate; cur = info; cur_acts = a
	for s in spots:
		var q: Vector2 = s.pos.call()
		pick.call(q.distance_to(p), s.r, {"pos": Vector3(q.x, world.height(q.x, q.y) + s.y, q.y), "title": s.title.call(), "weak": s.weak.call()}, s.acts)
	if player.horse == null:
		for id in horses:
			var h: HorseActor = horses[id]
			if h.mode == "come": continue
			var c := Geometry2D.get_closest_point_to_segment(p, h.pos2() - h.fwd() * 1.0, h.pos2() + h.fwd() * 1.3)
			pick.call(c.distance_to(p), 1.7, {"pos": h.position + Vector3(0, 2.35, 0), "title": "%s, уровень %d" % [h.data.name, int(h.data.level)], "hearts": Game.hearts(h.data), "weak": h.mode == "follow", "id": id, "bias": .5}, _horse_acts.bind(h))
		for k in wild.size(): pick.call(wild[k].pos2().distance_to(p), 2.6, {"pos": wild[k].position + Vector3(0, 2.35, 0), "title": wild[k].data.name + ", дикая", "hearts": clampi(int(wild[k].data.trust) * 5 / int(wild[k].data.get("need", 60)), 0, 5)}, _wild_acts.bind(wild[k], k))
		var g := garden.at(p + player.fwd() * .55)
		if g < 0: g = garden.at(p)
		if g >= 0 and (cur.is_empty() or _best >= 1.0):
			var v := garden.verb(g); var gc := garden.center(g)
			garden.mark.visible = v != ""; garden.mark.position = Vector3(gc.x, world.height(gc.x, gc.y) + .13, gc.y)
			if v != "": cur = {"pos": garden.mark.position + Vector3(0, 1.0, 0), "title": "", "hold": true}; cur_acts = [["act1", v, func(): garden.work(g)]]
			if v == "Посадить": cur_acts.append(["act2", "Другие семена", choose_seed])
	if player.horse == null and not cur.is_empty() and not cur.has("id") and not cur.get("hold", false) and cur_acts.size() < 4 and active():
		var h := active()
		for id in horses: if horses[id].mode == "still" and not Tales.is_foal(horses[id].data) and horses[id].pos2().distance_to(p) < h.pos2().distance_to(p): h = horses[id]
		if h.mode != "come" and Geometry2D.get_closest_point_to_segment(p, h.pos2() - h.fwd(), h.pos2() + h.fwd() * 1.3).distance_to(p) < 1.7:
			cur_acts.append(["act2" if cur_acts.all(func(a): return a[0] != "act2") else "act4", "Сесть верхом", func(): _mount(h)])
	for k in market.size():
		pick.call(market[k].pos2().distance_to(p), 3.0, {"pos": market[k].position + Vector3(0, 2.4, 0), "title": "%s, %s" % [market[k].data.name, coins(int(market[k].data.price))]}, func(): return [["act1", "Познакомиться", func(): _buy(k)]])
	if player.horse and cur_acts.size() < 4: # спешиться всегда можно
		var free := "act2" if cur_acts.all(func(a): return a[0] != "act2") else "act4"
		cur_acts.append([free, "Спешиться", dismount])
		if cur.is_empty(): cur = {"pos": Vector3.INF, "title": ""}
	if cur.is_empty(): ui.hide_prompts()
	else: ui.show_prompts(cur, cur_acts)
func _buy(k: int) -> void:
	talking = true; var d: Dictionary = market[k].data; var at := market[k].pos2()
	var r: int = await say("arkhip", "%s: %s. Отдам за %s, в хорошие руки." % [d.name, ["ноги крепкие, глаз добрый", "идёт мягко, как по перине", "ласковая, всё в карманы заглядывает", "с характером, зато честная", "грозы не боится, а бабочек побаивается"][hash(d.name) % 5], coins_v(int(d.price))], ["Купить", "Подумаю"])
	if r == 0:
		d["from"] = at; var why := Game.buy_horse(k)
		if why != "": d.erase("from"); await say("arkhip", why + ". Подожду, не пропадёт.")
		else: Sound.play("neigh_soft", -4); story.event("buy_horse", d.id); await say("arkhip", "Береги. Дорогу к ранчо найдёт сама, а позовёшь, пойдёт следом.")
	talking = false
func choose_seed() -> void:
	var have := Game.CROPS.keys().filter(func(c): return Game.count("seed_" + c) > 0)
	if have.is_empty(): Game.toast.emit("Семена кончились, они есть у Веры", "seed_carrot"); return
	if have.size() == 1: seed_choice = have[0]; Game.toast.emit(Game.ITEMS["seed_" + seed_choice].name, "seed_" + seed_choice); return
	var r: String = await ui.pick_item(have.map(func(c): return "seed_" + c), "Что посадим?")
	if r != "": seed_choice = r.trim_prefix("seed_")
func _crows() -> void:
	for c in crows:
		if c.has_meta("gone"): continue
		if Vector2(c.position.x, c.position.z).distance_to(player.pos2()) < 2.6:
			c.set_meta("gone", true); Sound.play("jump_whoosh", -8)
			var t := create_tween(); t.tween_property(c, "position", c.position + Vector3(randf_range(-14, 14), 13, -16), 2.0).set_ease(Tween.EASE_IN); t.tween_callback(func(): c.visible = false)
			if crows.all(func(x): return x.has_meta("gone")): Game.toast.emit("Кыш! Грядки спасены. Пугало справилось бы само", "scarecrow"); Game.deed(.02); story.event("crows", "")
# --- камера ---
func _camera(dt: float) -> void:
	if in_title:
		var t := Time.get_ticks_msec() * .00004
		var c := Vector3(3, 1.6, -7); cam.fov = 38
		cam.look_at_from_position(Vector3(-9 + sin(t) * 5, 3.4, 17), c); return
	if not view.is_empty(): cam.fov = view.fov; cam.look_at_from_position(view.eye, view.at); return
	if rest.on: cam.fov = 40; cam.look_at_from_position(rest.eye, rest.at); return
	var sp := player.speed_now(); var f := player.fwd(); var p := player.wpos()
	var want := walk_dist if player.horse == null else walk_dist + 2.6 + clampf(sp - 5, 0, 6) * .8
	if race.on: want = 22.0
	# крупный план держится, пока сцена не кончилась: между репликами и делами камера не уезжает
	var near := player.busy > 0.0 and player.horse == null and is_instance_valid(care) and care.pos2().distance_to(player.pos2()) < 3.2; var moving := sp > .6 and can_move()
	if near: _shot = 2; _shot_t = 1.0; _stay = 5.0; _shot_at = p.lerp(care.position + Vector3(care.fwd().x, 0, care.fwd().y) * .9, .5) + Vector3(0, 1.15, 0)
	elif talking and not race.on: _shot = 1; _shot_t = 1.3
	elif _shot == 2 and (not is_instance_valid(care) or care.pos2().distance_to(player.pos2()) > 3.2): _shot = 0; _shot_t = 0 # отошли от лошади: камера снова с героем
	elif player.busy > 0.0 or ui.is_open(): _shot_t = maxf(_shot_t, .5) # дело или экран: план не меняется
	elif _shot == 2 and is_instance_valid(care) and player.horse == null and sp < 3.0 and care.pos2().distance_to(player.pos2()) < 2.8 and _stay > 0: _stay -= dt # всё ещё рядом с лошадью: следующее дело начнётся без отъезда
	else: _shot_t -= dt * (1.4 if moving else .4)
	if _shot_t <= 0 or race.on: _shot = 0
	if _shot == 2: want = 8.2
	elif _shot == 1: want = 10.0
	var rate := 3.0 if want * zoom < _dist else 1.0 # подъехать быстрее, отъехать мягко; скорость тоже сглажена
	_zoom_v = lerpf(_zoom_v, (want * zoom - _dist) * rate, 1 - exp(-6 * dt)); _dist += _zoom_v * dt; _pitch = lerpf(_pitch, 27.0 if _shot == 2 else cam_pitch, 1 - exp(-2.4 * dt))
	var lift := player.horse.air if player.horse else player.air # прыжок не раскачивает кадр
	var goal := p - Vector3(0, lift * .75, 0) + Vector3(f.x, 0, f.y) * clampf(sp * .32, 0, 3.6) + Vector3(0, .9, 0 if race.on else -.7) # герой чуть ниже середины: сверху интереснее
	if _shot == 2: goal = _shot_at
	_look = _look.lerp(goal, 1 - exp((-4.5 if _shot < 2 else -3.6) * dt))
	cam.fov = 34; var pitch := deg_to_rad(_pitch)
	cam.look_at_from_position(_look + Vector3(0, sin(pitch), cos(pitch)) * _dist, _look)
	if _back > 0: _back = maxf(0, _back - dt); var w := smoothstep(0, 1, _back / _back_t); cam.global_transform = cam.global_transform.interpolate_with(_back_x, w); cam.fov = lerpf(cam.fov, _back_f, w)
# камера подъезжает к сцене и возвращается к герою без скачков
func glide(eye: Vector3, at: Vector3, fov := 38.0, time := 1.1) -> void:
	var e0 := cam.global_position; var a0 := e0 - cam.global_basis.z * e0.distance_to(at); var f0 := cam.fov; if not view.is_empty(): e0 = view.eye; a0 = view.at; f0 = view.fov
	if _glide and _glide.is_running(): _glide.kill()
	RenderingServer.global_shader_parameter_set("cut_low", 2.3)
	view = {"eye": e0, "at": a0, "fov": f0}; _glide = create_tween(); _glide.tween_method(func(w: float): if not view.is_empty(): view = {"eye": e0.lerp(eye, w), "at": a0.lerp(at, w), "fov": lerpf(f0, fov, w)}, 0.0, 1.0, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
func unglide(time := 1.0) -> void:
	if _glide and _glide.is_running(): _glide.kill()
	get_tree().create_timer(time * .8).timeout.connect(func(): if view.is_empty(): RenderingServer.global_shader_parameter_set("cut_low", -9.0))
	view = {}; _back = time; _back_t = time; _back_x = cam.global_transform; _back_f = cam.fov
func _wheel(e: InputEventMouseButton) -> float: return clampf(e.factor, .1, 1.0) if e.factor > 0 else 1.0 # тачпад шлёт много мелких шагов
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and not ui.is_open():
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = maxf(.75, zoom - .05 * _wheel(e))
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(1.12, zoom + .05 * _wheel(e))
func cam_near(p: Vector3, d: float) -> bool: return p.distance_to(_look) < d
func reparent_keep(n: Node3D, to: Node3D) -> void: n.get_parent().remove_child(n); to.add_child(n); n.transform = Transform3D.IDENTITY
# --- небо и музыка ---
func _sun(t: float) -> void: world.set_sun(t); update_music()
func update_music() -> void:
	if in_title or race.on: return
	Sound.music("mus_morning" if Game.sun < .22 else ("mus_evening" if Game.sun > .7 else "mus_day"))
	Sound.ambient("amb_evening" if Game.sun > .72 else "amb_day")
# --- мелкая красота ---
func _burst(pos: Vector3, n: int, col: Color, size: float, up: float, life: float, tex: Texture2D = null, grav := -1.0) -> void:
	var p := CPUParticles3D.new(); add_child(p); p.position = pos; p.one_shot = true; p.amount = n; p.lifetime = life; p.explosiveness = .75
	p.direction = Vector3.UP; p.spread = 55; p.initial_velocity_min = up * .5; p.initial_velocity_max = up; p.gravity = Vector3(0, grav, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = .35
	var q := QuadMesh.new(); q.size = Vector2(size, size); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col # цвет в материале: у цветов частиц первый кадр чёрный
	if tex: m.albedo_texture = tex
	q.material = m; p.mesh = q; var c := Curve.new(); c.add_point(Vector2(0, .35)); c.add_point(Vector2(.2, 1)); c.add_point(Vector2(.6, 1)); c.add_point(Vector2(1, 0)); p.scale_amount_curve = c
	p.emitting = true; get_tree().create_timer(life + .5).timeout.connect(p.queue_free)
static var _tex := {}
func shape_tex(kind: String) -> Texture2D:
	if _tex.has(kind): return _tex[kind]
	var im := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	for y in 48:
		for x in 48:
			var u := (x - 23.5) / 21.0; var v := (23.5 - y) / 21.0; var a := 0.0
			if kind == "puff": a = pow(clampf(1.0 - sqrt(u * u + v * v) + .10 * sin(atan2(v, u) * 5.0 + 1.0), 0, 1), .75) * .9
			elif kind == "heart": var k := u * u * 1.35 + pow(v * 1.15 + .1 - absf(u) * .75, 2); a = clampf((.72 - k) * 9, 0, 1)
			elif kind == "petal": var w := .62 * sqrt(maxf(0, 1 - v * v)) * (1 - .35 * v); a = clampf((w - absf(u)) * 9, 0, 1) * (1.0 - .9 * clampf((.22 - absf(u) * 1.6 - (1 - v) * .9) * 12, 0, 1))
			elif kind == "crumb": a = clampf((.8 - Vector2(u, v).length()) * 9, 0, 1)
			else: a = clampf(1.0 - Vector2(u, v).length(), 0, 1); a = a * a
			im.set_pixel(x, y, Color(1, 1, 1, a))
	_tex[kind] = ImageTexture.create_from_image(im); return _tex[kind]
func hearts(p: Vector3, n: int) -> void: _burst(p, n, Color("e2604f"), .34, 1.3, 1.5, shape_tex("heart"), .2)
func sparkle(p: Vector3) -> void: _burst(p, 14, Color("fff0b0"), .22, 1.2, 1.1, shape_tex("dot"), .1)
func dust(p: Vector3, n: int, kind := "road") -> void: _burst(p + Vector3(0, .22, 0), n, Color(1.0, .93, .80, .62) if kind == "road" else Color(.98, .93, .70, .42), 1.45, .8, 1.0, shape_tex("puff"), .25)
func confetti(p: Vector3) -> void: # лепестки кружат и оседают, между ними тёплые искры и светлячки
	_glow_up(p + Vector3(0, 1.1, 0))
	for c in ["f3b7b0", "fbe3c4", "e88f86", "f6cf7a"]: _petals(p + Vector3(0, 2.1, 0), 9, Color(c))
	_burst(p + Vector3(0, 1.4, 0), 14, Color("ffe6a0"), .20, 2.2, 2.0, shape_tex("dot"), -.5)
	_flies(p + Vector3(0, 1.0, 0), 12)
func _soft_mat(col: Color, tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = col; m.albedo_texture = tex; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.vertex_color_use_as_albedo = false; return m
func _petals(pos: Vector3, n: int, col: Color) -> void:
	var mesh := QuadMesh.new(); mesh.size = Vector2(.17, .22); mesh.material = _soft_mat(col, shape_tex("petal"))
	for i in n:
		var o := MeshInstance3D.new(); o.mesh = mesh; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); o.position = pos; o.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU); o.scale = Vector3.ONE * .01
		var a := randf() * TAU; var r := randf_range(.7, 2.9); var up := randf_range(.6, 1.9); var gy: float = world.height(pos.x + cos(a) * r, pos.z + sin(a) * r) + .05; var life := randf_range(3.2, 5.0); var ph := randf() * TAU; var sz := randf_range(.75, 1.25); var spin := Vector3(randf_range(-2, 2), randf_range(-2, 2), randf_range(-2, 2)); var from := pos
		var t := o.create_tween(); t.tween_interval(randf() * .35)
		t.tween_method(func(k: float):
			var e := 1.0 - pow(1.0 - minf(k * 3.2, 1.0), 3.0); var f := clampf((k - .18) / .82, 0, 1); var sw := .28 * sin(ph + k * 9.0) * f
			o.position = Vector3(from.x + cos(a) * r * (e * .7 + k * .3) - sin(a) * sw, lerpf(from.y + up * e, gy, f * f * (3 - 2 * f)), from.z + sin(a) * r * (e * .7 + k * .3) + cos(a) * sw)
			o.rotation += spin * .035 * (1.0 - f * .8); o.scale = Vector3.ONE * maxf(.01, sz * smoothstep(0, .08, k) * (1.0 - smoothstep(.86, 1.0, k))), 0.0, 1.0, life)
		t.tween_callback(o.queue_free)
func _flies(pos: Vector3, n: int) -> void:
	var mesh := QuadMesh.new(); mesh.size = Vector2(.26, .26); var m := _soft_mat(Color("ffe9a8"), shape_tex("dot")); m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.billboard_keep_scale = true; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; mesh.material = m
	for i in n:
		var o := MeshInstance3D.new(); o.mesh = mesh; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); var a := TAU * i / n; var r := randf_range(.6, 1.9); var y := randf_range(-.4, .9); var up := randf_range(.6, 1.5); var ph := randf() * TAU; o.position = pos; o.scale = Vector3.ONE * .01
		var t := o.create_tween(); t.tween_interval(randf() * .5)
		t.tween_method(func(k: float):
			var b := a + k * 1.7; o.position = pos + Vector3(cos(b) * r * smoothstep(0, .3, k), y + up * k + .1 * sin(ph + k * 14), sin(b) * r * smoothstep(0, .3, k))
			o.scale = Vector3.ONE * maxf(.01, smoothstep(0, .12, k) * (1.0 - smoothstep(.7, 1.0, k)) * (.75 + .25 * sin(ph + k * 26))), 0.0, 1.0, randf_range(3.6, 4.8))
		t.tween_callback(o.queue_free)
func _glow_up(pos: Vector3) -> void: # мягкое тёплое сияние, которое раскрывается и тает
	var o := MeshInstance3D.new(); var mesh := QuadMesh.new(); mesh.size = Vector2(4.2, 4.2); var m := _soft_mat(Color(1, .86, .55, 0), shape_tex("dot")); m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.billboard_keep_scale = true; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; mesh.material = m; o.mesh = mesh; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); o.position = pos
	var t := o.create_tween(); t.tween_property(m, "albedo_color:a", .34, .5).set_trans(Tween.TRANS_SINE); t.parallel().tween_property(o, "scale", Vector3.ONE * 1.25, 2.4).from(Vector3.ONE * .4).set_trans(Tween.TRANS_SINE); t.tween_property(m, "albedo_color:a", 0.0, 1.6).set_trans(Tween.TRANS_SINE); t.tween_callback(o.queue_free)
