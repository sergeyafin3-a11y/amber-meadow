class_name Valley extends Node
# Западная долина и истории соседей: завал, хутор, рыбалка, лодка, главы (тексты и шаги в chapters.gd).
# Состояние в Game.s.flags: ch_<id> сколько глав рассказано, cs_<id> текущий шаг (0 не начата), cp_<id> сделанное в шаге, cd_<id> день последней главы.
var main
var npcs := {}
var things := {}      # модели точек и веток: ключ -> Node3D
var piles := []       # [узел, место]
var strays := {}      # номер -> Npc, козы Аси
var dymka: HorseActor
var boat: Node3D
var on_isle := false
var busy := false     # идёт сцена: рыбалка, лодка, вечер
const FAR := Vector2(9999, 9999)
const FOLK := ["tihon", "asya", "marta", "gordey", "vera", "arkhip", "leva", "maya"]
const NEW := ["tihon", "asya", "marta", "gordey"]
const PILES := Rubble.AT
const MINT := [Vector2(-257.6, -11.4), Vector2(-254.6, -11.6), Vector2(-251.8, -11.2), Vector2(-256.2, -8.2), Vector2(-252.6, -8.0)]
const BERRY := [Vector2(-376, 40), Vector2(-374.5, 46), Vector2(-377, 52), Vector2(-374, 66), Vector2(-378, 12)]
const ISLE := Vector2(-306.2, 47.6) # куда выходим из лодки
const HI := {
	"tihon": ["Здравствуй! Это ты дорогу [расчистила|расчистил]? Двадцать лет к нам никто не ездил, только письма по реке. Я Тихон, рыбак.", "Нас тут четверо: Ася с козами, Марта ткёт, Гордей следит за лесом. Заходи к любому, все гостям рады."],
	"asya": ["Привет! Я Ася. А правда, что у вас в деревне есть лавка с булочками? Я про неё только слышала!", "Это мои козы: Пенка, Клякса и Барон. Барон боднул забор, значит, ты ему [понравилась|понравился]. К тем, кого не любит, он встаёт спиной."],
	"marta": ["Здравствуй. Подойди к свету, дай рассмотреть. Похож[а|] на бабушку, особенно когда улыбаешься.", "Я Марта. Тку, крашу нитки, травы сушу. Она у меня каждое лето чай пила, вон её чашка, на полке."],
	"gordey": ["Здравствуй. Гордей, лесник.", "Говорю мало, зато лес покажу. Тут и ёж живёт, и дикие лошади ходят."]}
const IDLE := {
	"tihon": ["Рыба сегодня философская. Подходит, смотрит и уходит думать.", "Поплавок тоже отдыхает. Не мешай ему раньше времени.", "Если лодка скрипит, это она рассказывает. Я уже все её истории знаю.", "Утка с тремя утятами опять села мне в сапог. Хожу в одном.", "Ветер с запада к ухе. С востока тоже к ухе."],
	"asya": ["Клякса сегодня съела расписание дня. Теперь у нас выходной!", "А ты [знала|знал], что козы умеют улыбаться? Глазами. Рот у них занят.", "Овечки перед дождём ложатся в кружок. Я тоже иногда ложусь, для компании.", "Я учу Барона здороваться. Пока он учит меня."],
	"marta": ["Нитку торопить нельзя, она обижается и рвётся.", "Мята разрослась. Бери, бери, она для того и растёт.", "Чайник без носика видишь? Пусть стоит. Ему и так хорошо.", "Лошадь у тебя спокойная. У хорошего человека и чай не остывает."],
	"gordey": ["Дятел. Слышишь? Чинит.", "Туман к теплу.", "Не шуми, ёж спит.", "Хорошо стоим."]}
const LURES := ["Поплавок покачивается. Торопиться некуда.", "Где-то плеснуло. Не здесь, но всё равно приятно.", "Утка проплыла мимо и сделала вид, что не смотрит.", "Вода пахнет мятой и немного тиной.", "Облако доплыло до островка и передумало.", "Стрекоза села на удочку. Клёв сразу стал важнее."]

func ev(k: String) -> int: return int(Game.s.flags.get(k, 0))
func put_ev(k: String, v) -> void: Game.s.flags[k] = v
func opened() -> bool: return Game.flag("valley_open")
var _rx: RegEx
func tx(s: String) -> String: # [она|он]
	if _rx == null: _rx = RegEx.create_from_string("\\[([^|\\]]*)\\|([^\\]]*)\\]")
	return _rx.sub(s, "$1" if Game.s.me.sex == "girl" else "$2", true)
func say(w: String, t: String, c := []) -> int: return await main.say(w, tx(t), c)

func setup(m) -> void:
	main = m
	var at := {"tihon": Layout.PIER + Vector2(-3.4, -.6), "asya": Layout.ASYA + Vector2(-7.6, 5.0), "marta": Layout.MARTA + Vector2(6.0, 6.4), "gordey": Layout.GORDEY + Vector2(3.0, 6.4)}
	Obstacles.west = true # расставить по местам, пока край мира не закрыт
	for id in at:
		var n := Npc.new(); main.add_child(n); n.setup(main, id, Obstacles.solve(at[id], .4), load("res://art/models/%s.glb" % id).instantiate()); main.npcs[id] = n; npcs[id] = n
	npcs.marta.roam = 1.6; npcs.marta.walk_ref = .9; npcs.asya.roam = 4
	var w = main.world; var p := Layout.PIER; var pr := Env.make("pier"); w.add_child(pr); pr.position = Vector3(p.x, .34 - .0, p.y); pr.name = "pier"
	boat = Env.make("boat"); w.add_child(boat); _moor()
	var net := Env.make("net"); w.add_child(net); net.position = _v(p + Vector2(7.0, -1.9)); net.rotation.y = .4
	Job.net(npcs.tihon, net)
	var lm := Env.make("loom"); w.add_child(lm); lm.position = _v(Layout.MARTA + Vector2(7.2, 4.6)); lm.rotation.y = -.35; Obstacles.add_segment(Layout.MARTA + Vector2(7.2, 4.6) + Vector2(-.8, 0).rotated(.35), Layout.MARTA + Vector2(7.2, 4.6) + Vector2(.8, 0).rotated(.35), .14, false, "loom"); Job.loom(npcs.marta, lm)
	Job.carve(npcs.gordey, _v(Vector2(-364.4, 36.6)), .4); Job.toy(w, _v(Vector2(-364.4, 36.6)), .4)
	var hp := Layout.ASYA + Vector2(-8.6, 6.4); var hy := Env.make("hay_loose"); w.add_child(hy); hy.position = _v(hp); hy.scale = Vector3.ONE * .9; var fk := Env.make("pitchfork"); w.add_child(fk); Job.fork(npcs.asya, _v(hp), .5).tool = fk
	Game.day_started.connect(func(_n): today())
	var fa = w.fauna
	for g in [["duck", Layout.LAKE + Vector2(8, 10), 5, 6.0, .35], ["duck", Layout.LAKE + Vector2(-20, -4), 3, 4.0, .35], ["sheep", Layout.FOLD.get_center() + Vector2(3, 1), 6, 5.5, .5], ["goat", Layout.FOLD.get_center() + Vector2(-5, 0), 3, 3.0, .6], ["chicken", Layout.ASYA + Vector2(-3, 7), 4, 2.5, .5], ["cow", Vector2(-345, -5), 2, 5.0, .5]]: fa.flock(g)
func _v(p: Vector2, up := 0.0) -> Vector3: return Vector3(p.x, main.world.height(p.x, p.y) + up, p.y)
func _moor() -> void: boat.position = Vector3(Layout.PIER.x + 2.3, -.62, Layout.PIER.y + 7.2); boat.rotation = Vector3(0, .12, 0)

func reset() -> void:
	busy = false; on_isle = false; Obstacles.west = opened(); _moor()
	for k in things: things[k].queue_free()
	things.clear()
	for k in strays: strays[k].queue_free()
	strays.clear()
	if dymka: dymka.queue_free(); dymka = null
	for a in piles: a[0].queue_free()
	piles.clear()
	if not opened():
		for k in PILES.size(): piles.append([_pile(k), PILES[k]]); piles[k][0].visible = k >= ev("west_pull")
	for k in 3: Obstacles.enable("west_block%d" % k, not opened() and k >= ev("west_pull"))
	main.world.fauna.disband("cloud")
	if Game.flag("cloud"): main.world.fauna.flock(["sheep", Vector2(-24, 2), 1, 5.0, .6], "cloud")
	sync()
func today() -> void: sync()
var _made := false
func _pile(k: int) -> Node3D: # груда камней и брёвен поперёк дороги
	var n := Rubble.new(); n.setup(main, k)
	if not _made: Obstacles.add_segment(PILES[k] + Vector2(0, -1.5), PILES[k] + Vector2(0, 1.5), 1.1, false, "west_block%d" % k)
	if k == 2 and not _made: _made = true; Rubble.sides(main)
	return n

# ---------- главы ----------
func list(id: String) -> Array:
	var a: Array = Chapters.ALL[id].duplicate(); if id == "tihon": a.append(Chapters.FEAST)
	return a
func total() -> int: return Chapters.ALL.keys().reduce(func(n, k): return n + list(k).size(), 0)
func cur(id: String) -> Dictionary: var a := list(id); var n := ev("ch_" + id); return a[n] if n < a.size() else {}
func step(id: String) -> Dictionary: # активный шаг; {} если главы нет или все шаги позади
	var c := cur(id); var s := ev("cs_" + id); return c.steps[s - 1] if not c.is_empty() and s > 0 and s <= c.steps.size() else {}
func ripe(id: String) -> bool: return ev("cs_" + id) > cur(id).get("steps", []).size() and not cur(id).is_empty() # осталось вернуться к соседу
func marks(id: String) -> Array: return Array(Game.s.flags.get("cp_" + id, [])).map(func(x): return int(x))
func _west(c: Dictionary) -> bool:
	if c.get("west", false): return true
	for s in c.steps:
		if s.k == "talk" and s.to in NEW or s.k == "bring" and s.it.keys().any(func(i): return i in ["mint", "berry", "wool"]): return true
	return false
func can(id: String) -> bool: # есть ли сегодня новая глава
	var c := cur(id)
	if c.is_empty() or ev("cs_" + id) > 0 or rests(id) or ev("ca_" + id) >= int(Game.s.day): return false
	if (id in NEW or _west(c)) and not opened(): return false
	if c.get("kite", false) and main.saga.n() < 4: return false # змей ещё нужен для почты
	if c == Chapters.FEAST: return NEW.all(func(x): return ev("ch_" + x) >= 4) and ev("ch_tihon") == 4
	return true
func rests(id: String) -> bool: return ev("cd_" + id) > 0 and ev("cd_" + id) + 1 >= int(Game.s.day) # между главами одного соседа проходит день
func next(id: String) -> void: # шаг сделан
	put_ev("cs_" + id, ev("cs_" + id) + 1); put_ev("cp_" + id, []); Sound.play("page_turn", -4); Game.touch(); Game.changed.emit(); sync()
	if ripe(id): Game.toast.emit("Готово. %s будет рад%s" % [main.story.NAMES[id], "" if id in ["tihon", "gordey", "arkhip"] else "а"] if id != "leva" else "Готово. Лёва будет рад", "star")
func deliver(id: String) -> bool: # разговор двигает чей-то шаг: посланник пришёл, вещи принесли, пора развязка
	for k in FOLK:
		var s := step(k)
		if s.get("k", "") == "talk" and s.to == id:
			for l in s.say: await say(l[0], l[1])
			next(k); if k == id and ripe(id): await _finish(id)
			return true
	var st := step(id)
	if st.get("k", "") == "bring" and has(st.it):
		for a in st.it: _take(a, st.it[a])
		Sound.play("coin", -8); next(id)
		if not ripe(id): await say(id, {"tihon": "Всё как надо. Теперь самое интересное.", "asya": "Ура, всё собралось! Теперь второе!", "marta": "Хорошо. Теперь слушай дальше.", "gordey": "Угу. Теперь дальше.", "vera": "Вот и славно. Но это ещё не всё!", "arkhip": "Годится. Теперь дальше.", "leva": "Всё есть! А теперь самое главное!", "maya": "Отлично! Остался ещё шаг."}[id]); return true
	if ripe(id): await _finish(id); return true
	return false
func _finish(id: String) -> void:
	var c := cur(id); var e: Array = c.end.duplicate(); if Game.s.me.sex != "girl" and c.has("end_m"): for k in c.end_m.size(): e[k] = c.end_m[k]
	for l in e: await say(id, l)
	put_ev("ch_" + id, ev("ch_" + id) + 1); put_ev("cs_" + id, 0); put_ev("cp_" + id, []); put_ev("cd_" + id, int(Game.s.day)); Game.s["done_errands"] = int(Game.s.get("done_errands", 0)) + 1
	if c.has("flag"): Game.set_flag(c.flag)
	if c.has("tack") and not c.tack in Game.s.tack: Game.s.tack.append(c.tack); Game.toast.emit("%s теперь у тебя" % Game.TACK[c.tack].name, c.tack)
	Sound.play("quest_done"); main.hearts(npcs_of(id).position + Vector3(0, 2.2, 0), 8); Game.earn(ceili(c.pay * .6)); Game.add_xp(main.mine(), 40); Game.add_trust(main.mine(), 4); Game.deed(.06)
	for g in c.gift: Game.give(g, c.gift[g])
	if c.get("flag", "") == "cloud": main.world.fauna.flock(["sheep", Vector2(-24, 2), 1, 5.0, .6], "cloud"); Game.toast.emit("Тучка уже топает на твоё ранчо", "wool")
	Game.save(); sync()
func npcs_of(id: String) -> Npc: return main.npcs[id]
func offer(id: String) -> bool:
	if not ready_for(id): return false
	if not can(id): return false
	var c := cur(id)
	for k in c.say.size() - 1: await say(id, c.say[k])
	if await say(id, c.say[-1], [c.yes, "Чуть позже"]) == 0:
		put_ev("cs_" + id, 1); put_ev("cp_" + id, []); Sound.play("page_turn"); Game.touch(); sync(); Game.toast.emit("Глава: %s" % c.name, "quest")
		if step(id).k == "bring" and has(step(id).it): await deliver(id)
	else: put_ev("ca_" + id, int(Game.s.day))
	return true
func hello(id: String) -> void: # первая встреча
	Game.set_flag("met_" + id)
	for l in HI[id]: await say(id, l)
	Game.add_xp(main.mine(), 10); Game.changed.emit()
func chat(id: String) -> void: # жители хутора
	if await main.story._errand(id): return
	if await offer(id): return
	var s := step(id)
	if not s.is_empty(): await say(id, s.h + "."); return
	await say(id, IDLE[id].pick_random())
# вещи шага: "carp|perch" значит любая из них
func _n(a: String) -> int:
	var n := 0; for i in a.split("|"): n += Game.count(i)
	return n
func has(it: Dictionary) -> bool: return it.keys().all(func(a): return _n(a) >= int(it[a]))
func _take(a: String, n: int) -> void:
	for i in a.split("|"): var q := mini(n, Game.count(i)); if q > 0: Game.take(i, q); n -= q
static func iname(a: String) -> String: return "рыба" if "|" in a else {"apple": "яблоки", "pumpkin": "тыквы", "sunflower": "подсолнухи"}.get(a, Game.ITEMS[a].name.to_lower())
func lack(it: Dictionary) -> String: # чего ещё не хватает: «доски (2), яблоки (3)»
	return ", ".join(it.keys().filter(func(a): return _n(a) < int(it[a])).map(func(a): return "%s (%d)" % [iname(a), int(it[a]) - _n(a)]))
func where(id: String) -> Variant: # куда вести стрелку
	var s := step(id)
	if s.is_empty(): return main.npcs[id].home
	match s.k:
		"bring": return main.npcs[id].home if has(s.it) else (_source(s.it) if _source(s.it) != null else main.npcs[id].home)
		"talk": return main.npcs[s.to].home
		"fish": return Layout.PIER + Vector2(0, 9)
		"ride": return s.pts[0]
		"eve": return s.p
		"tame": return Layout.GLADE
		"herd":
			for k in s.at.size():
				if not k in marks(id): return strays[k].pos2() if strays.has(k) and strays[k].mode == "flee" else Layout.FOLD.get_center() + Vector2(12, 0)
		"go":
			if s.get("boat", false) and not on_isle: return Layout.PIER + Vector2(1, 7)
			var best: Variant = null; var bd := 99999.0; var pl: Vector2 = main.player.pos2()
			for k in s.at.size(): if not k in marks(id) and pl.distance_to(s.at[k].p) < bd: bd = pl.distance_to(s.at[k].p); best = s.at[k].p
			return best
	return null
func _source(it: Dictionary) -> Variant:
	for a in it:
		if _n(a) >= int(it[a]): continue
		if a == "mint": return Layout.HERBS.get_center()
		if a == "berry": return BERRY[1]
		if a == "wool": return Layout.FOLD.get_center() + Vector2(12, 0)
		if a == "carp|perch": return Layout.PIER + Vector2(0, 9)
		if a == "apple": return Layout.ORCHARD.get_center()
		if a in ["boards", "flour"]: return Layout.BAKERY + Vector2(2, 6)
	return null
func line(id: String) -> Dictionary: # строка для списка дел
	var s := step(id); var nm: String = main.story.NAMES[id]
	if ripe(id): return {"t": "%s: вернись с хорошей вестью" % nm, "h": "Глава «%s» почти закончена" % cur(id).name, "p": main.npcs[id].home}
	if s.is_empty(): return {}
	var t: String = s.get("t", ""); var n := marks(id).size()
	match s.k:
		"bring": t = "%s: %s" % [nm, ", ".join(s.it.keys().map(func(a): return "%s %d из %d" % [iname(a), mini(int(s.it[a]), _n(a)), int(s.it[a])]))]
		"go", "herd": if s.at.size() > 1: t += ": %d из %d" % [n, s.at.size()]
		"fish", "tame": if int(s.n) > 1: t += ": %d из %d" % [n, int(s.n)]
	return {"t": t, "h": s.h, "p": where(id)}
func tracker() -> Array:
	var r := []
	if not opened():
		if ev("west_q") > 0 and main.saga.step().get("k", "") != "west": r.append(west_line())
		return r
	if not (main.saga.step().get("k", "") == "talks" and main.saga.step().to.has("marta")) and NEW.any(func(i): return not Game.flag("met_" + i)): var i: String = NEW.filter(func(x): return not Game.flag("met_" + x))[0]; r.append({"t": "Познакомься с хутором у озера", "h": "За оврагом живут четверо. Кто-то уже вышел посмотреть, кто едет", "p": main.npcs[i].home})
	for id in FOLK: var l := line(id); if not l.is_empty(): r.append(l)
	if r.is_empty():
		for id in FOLK: if can(id) and (id in NEW or main.npcs[id].home != null) and ready_for(id): r.append({"t": "Загляни сюда: %s" % main.story.NAMES[id], "h": "Кажется, есть новая история", "p": main.npcs[id].home}); break
	return r
func west_line() -> Dictionary:
	return {"t": "Разбери завал в овраге: %d из 3" % ev("west_pull"), "h": "Дорога на запад, за садом. Нужна лошадь: верёвку привяжешь, она потянет", "p": Layout.SCREE + Vector2(6, 0)}
func ready_for(id: String) -> bool: # у старых соседей истории начинаются после их первых просьб
	match id:
		"vera": return Game.quest("sun") == 2
		"arkhip": return Game.quest("fence") == 2
		"leva": return Game.quest("goat") == 2
		"maya": return Game.flag("met_maya")
	return true

# ---------- что стоит в мире сейчас ----------
func _daily(k: String) -> Array: var a: Array = Game.s.flags.get(k, [0]); return a.slice(1).map(func(x): return int(x)) if int(a[0]) == int(Game.s.day) else []
func _pick(k: String, i: int) -> void: var a := _daily(k); a.append(i); a.push_front(int(Game.s.day)); put_ev(k, a); Game.touch(); sync()
func sync() -> void: # поставить и убрать модели точек, трав и ягод
	var want := {}
	if Game.s.is_empty(): return
	for id in FOLK:
		var s := step(id)
		if s.get("k", "") == "go": for k in s.at.size(): if not k in marks(id): want["%s%d" % [id, k]] = [s.at[k].m, s.at[k].p]
	if opened():
		for k in MINT.size(): if not k in _daily("g_mint"): want["mint%d" % k] = ["mint", MINT[k]]
		for k in BERRY.size(): if not k in _daily("g_berry"): want["berry%d" % k] = ["berry", BERRY[k]]
	for k in things.keys(): if not want.has(k) or things[k].get_meta("m") != want[k][0]: things[k].queue_free(); things.erase(k)
	for k in want:
		if things.has(k): continue
		var n := _model(want[k][0]); n.set_meta("m", want[k][0]); main.world.add_child(n); n.position = _v(want[k][1]); things[k] = n
		if not k.begins_with("mint") and not k.begins_with("berry"): var h: MeshInstance3D = main.world._halo(); h.position.y = .8; h.scale = Vector3.ONE * .55; n.add_child(h)
	# козы
	var hs := step("asya")
	if hs.get("k", "") == "herd":
		for k in hs.at.size():
			if k in marks("asya") or strays.has(k): continue
			var g := Npc.new(); main.add_child(g); g.setup(main, "goat", Obstacles.solve(hs.at[k][1], .4), Env.make("goat"), false); g.mode = "flee"; g.fear = 1.0; g.walk_ref = 1.4; g.run_ref = 3.5; strays[k] = g
	else:
		for k in strays: strays[k].queue_free()
		strays.clear()
	# Дымка: с третьей главы Гордея и пока не ушла домой
	var see := opened() and ev("ch_gordey") >= 2 and not Game.flag("dymka")
	if see and dymka == null:
		if not Game.s.has("dymka"): var d: Dictionary = Game.make_horse("Дымка", "grey", 0, {}); d["talent"] = "wind"; d["id"] = -7; Game.s["dymka"] = d
		dymka = HorseActor.new(); main.add_child(dymka); dymka.home = Rect2(Layout.GLADE - Vector2(5, 5), Vector2(10, 10)); dymka.setup(main, Game.s.dymka, Obstacles.solve(Layout.GLADE, .7))
	elif not see and dymka: dymka.queue_free(); dymka = null
	Obstacles.west = opened()
func _model(m: String) -> Node3D:
	var n := Node3D.new()
	match m:
		"net": var e := Env.make("net"); n.add_child(e); e.scale = Vector3.ONE * .8
		"bench": pass
		"bell":
			Treat._lathe(n, [[.0, .22], [.05, .21], [.075, .14], [.10, .05], [.13, .02], [.12, .0]], Color("e2b04a")); Treat._lathe(n, [[.0, .05], [.03, .03], [.0, .0]], Color("7a5228")); n.scale = Vector3.ONE * 1.6
		"shoe":
			for k in 9: var a := -2.2 + k * .55; Yard.part(n, Yard.box(.07, .03, .05), Vector3(sin(a) * .13, .03, cos(a) * -.15), Yard.mat("Metal", "8b8f98"), Vector3(0, -a, 0))
			n.scale = Vector3.ONE * 1.5
		"anchor":
			var i := Yard.mat("Metal", "7b6a62"); Yard.part(n, Yard.tube(.05, .06, 1.1, 10), Vector3(0, .5, 0), i, Vector3(.5, 0, .25)); Yard.part(n, Yard.box(.7, .07, .07), Vector3(-.10, .82, .22), i, Vector3(.5, 0, .25))
			for k in 7: var a := -1.3 + k * .433; Yard.part(n, Yard.box(.20, .09, .09), Vector3(sin(a) * .46 + .14, .38 - cos(a) * .36, -.28), i, Vector3(.5, 0, a + .25))
		"kite":
			var c := Yard.mat("Cloth", "c8443a"); Yard.part(n, Yard.box(.62, .62, .03), Vector3(0, 1.15, 0), c, Vector3(-.35, .3, PI / 4)); Yard.part(n, Yard.box(.05, 1.0, .05), Vector3(0, 1.15, .03), Yard.mat("Wood", "c79a5e"), Vector3(-.35, .3, 0))
			for k in 4: Yard.part(n, Yard.box(.16, .07, .02), Vector3(.12 * sin(k * 1.4), .62 - k * .13, .12 + .05 * k), Yard.mat("Cloth", ["f0c14a", "f3e6c8"][k % 2]), Vector3(0, k, .3))
			var b := Env.make("bush"); n.add_child(b); b.scale = Vector3.ONE * .7
		"track":
			for k in 4: Yard.part(n, Yard.tube(.10, .10, .015, 14), Vector3(.22 * (k % 2), .015, k * .42 - .7), Yard.mat("Soil", "5b4030"), Vector3.ZERO, Vector3(1, 1, 1.25))
		"mint":
			for k in 7:
				var a := k * 2.4; var r := .05 + .035 * k; var h := Node3D.new(); n.add_child(h); h.position = Vector3(cos(a) * r, 0, sin(a) * r)
				for j in 4: for q in 2: var b := a + j * 1.57 + q * PI; Treat._leaf(h, Vector3(0, .07 + j * .085, 0), Vector3(cos(b) * .12, .09 + j * .09, sin(b) * .12), .035, Color("6fa85a") if j < 3 else Color("9acb78"))
			n.scale = Vector3.ONE * 1.25
		"berry":
			var b := Env.make("bush"); n.add_child(b); b.scale = Vector3.ONE * .6
			for k in 14: var a := k * 2.4; var y := .16 + .035 * k; Yard.part(n, Yard.ball(.05), Vector3(cos(a) * (.62 - .022 * k), y, sin(a) * (.62 - .022 * k)), Treat._mat(Color("c93a3f")))
	return n

# ---------- точки ----------
func add_spots() -> void:
	for id in ["tihon", "asya", "marta", "gordey"]: pass # разговоры ставит main по списку npcs
	for k in 3: main.spot(func(): return PILES[k] + Vector2(2.6, 0) if not opened() and ev("m_seen") >= 0 and k == ev("west_pull") else FAR, 3.4, 1.9, func(): return "Завал на дороге", _pile_acts)
	for id in FOLK:
		for k in 4:
			main.spot(func(): return _pt(id, k), 2.4, 1.5, func(): return step(id).at[k].t if step(id).get("k", "") == "go" and k < step(id).at.size() else "", func(): return [["act1", step(id).at[k].a, func(): _go(id, k)]] if not busy else [])
		main.spot(func(): return step(id).p if step(id).get("k", "") == "eve" else FAR, 4.5, 1.8, func(): return step(id).get("t", ""), func():
			if busy or main.player.horse: return []
			return [["act1", step(id).act, func(): _eve(id)]] if Game.is_evening() else [["act1", "Осмотреться", func(): Game.toast.emit("Здесь соберутся, когда стемнеет. Можно посидеть на лавочке и дождаться", "moon")]])
		main.spot(func(): return step(id).pts[0] if step(id).get("k", "") == "ride" and main.tales.ride.is_empty() else FAR, 6.0, 1.8, func(): return step(id).get("t", ""), func(): return [["act1", "Начать", func(): _ride(id)]] if main.player.horse else [["act1", "Осмотреться", func(): Game.toast.emit("Здесь начинается дорога под флажками. Приезжай верхом", "horseshoe")]])
	for k in 3:
		main.spot(func(): return strays[k].pos2() if strays.has(k) and is_instance_valid(strays[k]) else FAR, 2.8, 1.6, func(): return Chapters.ALL.asya[0].steps[0].at[k][0], func():
			return [["act1", "Поманить", func(): _lure(k)]] if strays[k].mode == "flee" else [], func(): return true)
	for k in MINT.size(): main.spot(func(): return MINT[k] if things.has("mint%d" % k) else FAR, 1.5, .9, func(): return "Мята", func(): return [["act1", "Сорвать", func(): _gather("mint", k)]])
	for k in BERRY.size(): main.spot(func(): return BERRY[k] if things.has("berry%d" % k) else FAR, 2.0, 1.2, func(): return "Брусника", func(): return [["act1", "Собрать", func(): _gather("berry", k)]])
	main.spot(func(): return Layout.FOLD.get_center() + Vector2(11.4, 0) if Game.flag("sheep") and opened() and _daily("g_wool").is_empty() else FAR, 3.2, 1.5, func(): return "Асины овечки", func(): return [["act1", "Почесать", _wool]] if not main.player.horse else [])
	main.spot(func(): return Layout.PIER + Vector2(0, 9.8) if opened() and not busy else FAR, 2.6, 1.4, func(): return "Край причала", func():
		if main.player.horse: return []
		return [["act1", "Порыбачить", fish]] if Game.flag("rod") else [["act1", "Посмотреть на воду", func(): Game.toast.emit("Рыба посмотрела в ответ. Удочка есть у Тихона", "carp")]])
	main.spot(func(): return Layout.PIER + Vector2(1.2, 5.6) if opened() and not on_isle and not busy and (Game.flag("boat") or step("tihon").get("boat", false)) else FAR, 1.9, 1.2, func(): return "Лодка", func(): return [["act1", "На островок", func(): sail(true)]] if not main.player.horse else [])
	main.spot(func(): return ISLE if on_isle and not busy else FAR, 2.4, 1.2, func(): return "Лодка", func(): return [["act1", "Плыть обратно", func(): sail(false)]])
	main.spot(func(): return Vector2(-311, 52) if on_isle and not busy and step("tihon").get("k", "") != "go" else FAR, 2.0, 1.2, func(): return "Скамейка на островке", func(): return [["act1", "Посидеть", _isle_sit]])
	main.spot(func(): return dymka.pos2() if dymka else FAR, 3.0, 2.0, func(): return "Дымка", _dymka_acts)
func _pt(id: String, k: int) -> Vector2:
	var s := step(id); if s.get("k", "") != "go" or k >= s.at.size() or k in marks(id): return FAR
	if s.get("boat", false) and not on_isle: return FAR
	return s.at[k].p

# ---------- завал ----------
func _pile_acts() -> Array:
	if busy: return []
	var k := ev("west_pull"); if k == 1: return [["act1", "Поддеть валун жердью", _pull]]
	var a: HorseActor = main.player.horse if main.player.horse else main.active()
	if main.player.horse or (a and a.pos2().distance_to(main.player.pos2()) < 14): return [["act1", "Привязать верёвку" if k == 0 else "Снять камни с бревна", _pull]]
	return [["act1", "Осмотреть", func(): _find(); Game.toast.emit("Бревно тяжёлое. Тут нужна лошадь и верёвка", "horseshoe")]]
func _find() -> void: if ev("west_q") == 0: put_ev("west_q", 1); Game.touch(); Game.changed.emit()
func _pull() -> void:
	_find(); busy = true; main.talking = true; var k := ev("west_pull"); var pl: Player = main.player; var id: int = main.mine() if main.active() == null else int(main.active().data.id)
	if not await piles[k][0].clear():
		busy = false; main.talking = false; var h0 = main.active(); if h0 and h0.mode == "still": h0.mode = "follow"
		return
	var h1 = main.active(); if h1 and h1.mode == "still": h1.mode = "follow"
	put_ev("west_pull", k + 1); Obstacles.enable("west_block%d" % k, false); Game.add_xp(id, 14); Game.deed(.05); busy = false
	if k == 2:
		Game.set_flag("valley_open"); Obstacles.west = true; sync(); Sound.play("quest_done"); main.confetti(pl.wpos())
		await say("", "Последнее бревно ушло в траву. За ним дорога, самая обычная, только очень тихая. Пахнет водой.")
		await say("", "На обочине столбик, на столбике вырезано: «Озеро». И стрелка. А под стрелкой чьей-то рукой маленькая птица.")
	else: Game.toast.emit("Дорога шире. Осталось: %d" % (2 - k), "horseshoe")
	main.talking = false; Game.save()

# ---------- точки, травы, козы ----------
func _reach(p: Vector2, ev_: Callable) -> void: # дотянуться: пешком наклониться, верхом свеситься с седла
	busy = true; var pl: Player = main.player; var c := Chores.new(main)
	if pl.horse: await c.saddle(_v(p, .5), 1.8, [[.8, ev_]])
	else: await c.approach(p, .8); await c.move("pickup", 1.0, 1.5, [[.7, ev_]])
	busy = false
func _go(id: String, k: int) -> void:
	var s := step(id); var q: Dictionary = s.at[k]
	await _reach(q.p, func(): Sound.play("harvest_pop", -4); main.sparkle(_v(q.p, .8)); if things.has("%s%d" % [id, k]): things["%s%d" % [id, k]].visible = false)
	main.talking = true; await say("", q.l); main.talking = false
	if step(id) != s: return
	var m := marks(id); if k in m: return
	m.append(k); put_ev("cp_" + id, m); Game.deed(.02); Game.touch(); sync(); if m.size() >= s.at.size(): next(id)
	Game.changed.emit()
func _gather(w: String, k: int) -> void:
	await _reach((MINT if w == "mint" else BERRY)[k], func(): Sound.play("harvest_pop"); Game.give(w, 2 if w == "berry" else 1); _pick("g_" + w, k))
	Game.deed(.01)
func _wool() -> void:
	busy = true; var c := Chores.new(main); await c.move("give", 1.0, 1.6, [[.5, func(): Sound.play("scratch"); Sound.notes(-8); main.hearts(main.player.wpos() + main.player.basis.z * 1.2 + Vector3(0, 1.2, 0), 6)]]); busy = false
	_pick("g_wool", 0); Game.give("wool", 2); Game.deed(.02)
func _lure(k: int) -> void:
	var g: Npc = strays[k]; g.fear = maxf(0, g.fear - (.34 if k < 2 else .26)); main.hearts(g.position + Vector3(0, 1.2, 0), 2); Sound.play("scratch"); Sound.notes(-8); var nm: String = Chapters.ALL.asya[0].steps[0].at[k][0]
	if g.fear <= .05: g.mode = "follow"; Game.toast.emit("%s идёт за тобой" % nm, "heart")
	else: g.place(Obstacles.solve(g.pos2() + (g.pos2() - main.player.pos2()).normalized() * 1.5, .3)); Game.toast.emit("Почти! Ещё немного уговоров" if k < 2 else "Барон думает. Барон не торопится", "heart")
func _process(_dt: float) -> void:
	if main == null or main.in_title or main.paused: return
	for k in strays.keys():
		var g: Npc = strays[k]
		if g.mode == "follow" and g.pos2().distance_to(Layout.FOLD.get_center()) < 17:
			g.mode = "still"; g.stand(); var nm: String = Chapters.ALL.asya[0].steps[0].at[k][0]; strays.erase(k); main.hearts(g.position + Vector3(0, 1.4, 0), 5); Sound.play("coin", -6); Game.toast.emit("%s дома" % nm, "heart")
			var tw := g.create_tween(); tw.tween_interval(1.0); tw.tween_property(g, "scale", Vector3.ONE * .05, .5); tw.tween_callback(g.queue_free)
			var m := marks("asya"); m.append(k); put_ev("cp_asya", m); Game.touch(); if m.size() >= 3: next("asya")
			Game.changed.emit()
	if not opened() and ev("west_q") == 0 and Game.flag("m_vera") and main.player.pos2().distance_to(Layout.SCREE) < 13 and not main.talking: _find(); Game.toast.emit("Старый завал. Кажется, дорога идёт дальше", "flag")
	if on_isle and not busy and main.player.pos2().distance_to(Layout.ISLET) > 14: on_isle = false; _moor()
	boat.position.y = -.62 + .035 * sin(Time.get_ticks_msec() * .0016); if not busy: boat.rotation.z = .03 * sin(Time.get_ticks_msec() * .0012)

# ---------- прогулка под флажками ----------
func _ride(id: String) -> void:
	var s := step(id); var n := 0.0; for k in range(1, s.pts.size()): n += s.pts[k].distance_to(s.pts[k - 1])
	main.tales.ride = {"pts": s.pts, "i": 0, "t": 0.0, "par": ceilf(n / 7.0), "k": -1, "arm": false, "who": id, "title": s.t}; main.tales._gate(); Sound.play("race_bell", -8); Game.toast.emit("Поехали под флажками, без спешки", "flag"); Game.changed.emit()
func rode(r: Dictionary, done: bool) -> void:
	if not done: Game.toast.emit("Флажки подождут до следующего раза", "flag"); return
	main.hearts(main.player.wpos() + Vector3(0, 2.2, 0), 8); Sound.play("quest_done"); Game.deed(.06); Game.add_xp(main.mine(), 24); if step(r.who).get("k", "") == "ride": next(r.who)

# ---------- Дымка ----------
func _dymka_acts() -> Array:
	if busy: return []
	var s := step("gordey")
	if main.player.horse: return [["act1", "Полюбоваться", func(): Game.toast.emit("Она смотрит издалека. Подойди пешком", "heart")]]
	if s.get("k", "") != "tame": return [["act1", "Полюбоваться", func(): Game.toast.emit("Она не уходит, но и ближе не подпускает. Спроси Гордея", "heart")]]
	if ev("dy_day") == int(Game.s.day): return [["act1", "Постоять рядом", func(): Game.toast.emit("Она дышит спокойно. До завтра", "heart")]]
	var a := []
	for x in [["apple", "яблоко"], ["carrot", "морковь"], ["berry", "бруснику"]]: if Game.count(x[0]) > 0: a.append(["act%d" % (a.size() + 1), "Протянуть " + x[1], func(): _dymka(x[0])])
	return a if a.size() > 0 else [["act1", "Протянуть ладонь", func(): Game.toast.emit("Она понюхала ладонь. Принеси яблоко, морковь или бруснику", "apple")]]
const DY := ["Она взяла угощение и отступила на шаг. Всего на один.", "Сегодня она не отступила. Только вздохнула, тепло и громко.", "Она сама сделала шаг. Положила голову на плечо и закрыла глаза."]
func _dymka(it: String) -> void:
	busy = true; Game.take(it); main.player.busy = 1; var c = await main._side(dymka, "front"); await c.feed(main.treat_mesh(it if it != "berry" else "apple")); main.hearts(dymka.position + Vector3(0, 2, 0), 6); dymka.mode = "free"; dymka.wait = 6; busy = false
	var m := marks("gordey"); m.append(m.size()); put_ev("cp_gordey", m); put_ev("dy_day", int(Game.s.day)); Game.deed(.04); main.talking = true; await say("", DY[mini(m.size() - 1, 2)]); main.talking = false
	if m.size() >= 3:
		var d: Dictionary = Game.s.dymka; Game.s.erase("dymka"); d.trust = 50; d["from"] = dymka.pos2(); d.with_me = false; Game.set_flag("dymka"); Game.add_horse(d); Sound.play("neigh_soft", -4); Game.toast.emit("Дымка теперь в твоём табуне и сама пойдёт домой", "heart"); next("gordey")
	else: Game.toast.emit("Приходи завтра", "moon"); Game.touch(); Game.changed.emit()

# ---------- вечера ----------
func _eve(id: String) -> void:
	var s := step(id); busy = true; main.talking = true; await main.ui.fade(1, .9); var back := {}; var at: Vector2 = s.p; var pl: Player = main.player; var lit := []
	for n in s.who: var q: Npc = main.npcs[n]; back[n] = q.pos2(); q.place(Obstacles.solve(at + s.who[n], .3)); q.stand(); q.face(at + Vector2(0, 1.2))
	pl.place(Obstacles.solve(at + Vector2(0, .4), .3)); pl.face(at + (Vector2(0, 6) if s.get("feast", false) else s.who.values()[0])); main._look = pl.wpos(); Game.sun_goal = .97; Game.sun = .97; main._sun(.97); main.update_music(); Sound.music("mus_evening")
	if s.get("feast", false):
		main.view = {"eye": _v(at + Vector2(2.6, 5.4), 2.9), "at": _v(at + Vector2(-.2, -2), 1.05), "fov": 50}
		for q in [["flags", 0, -5.4], ["picnic", 6.2, -3.4], ["pumpkin_3", 5.2, -4.2], ["baskets", -6.0, -3.0], ["pumpkin_2", -6.8, -2.0]]: var e := Env.make(q[0]); main.add_child(e); e.position = _v(at + Vector2(q[1], q[2])); lit.append(e)
		for x in [-3.0, 3.0]: # тёплый свет от фонарей, которые принесли с собой
			var o := OmniLight3D.new(); o.light_color = Color(1, .62, .28); o.omni_range = 9.0; o.omni_attenuation = .8; o.light_energy = 1.1; main.add_child(o); o.position = _v(at + Vector2(x, .8), 2.3); lit.append(o)
	await main.ui.fade(0, 1.2)
	for k in s.say.size():
		if s.get("feast", false) and k == 3: main.view = {"eye": _v(at + Vector2(-1.6, 1.8), 4.6), "at": Vector3(at.x - 13, -.4, at.y + 19), "fov": 50}; for j in 10: lit.append(_float(j, at))
		await say(s.say[k][0], s.say[k][1])
	for h in Game.s.horses: Game.add_trust(int(h.id), 4)
	await main.ui.fade(1, 1.0); main.view = {}
	for n in back: var q: Npc = main.npcs[n]; q.mode = "home"; q.place(back[n])
	for e in lit: e.queue_free()
	next(id); await main.ui.fade(0, .9); if ripe(id): await _finish(id)
	busy = false; main.talking = false
func _float(j: int, at: Vector2) -> Node3D: # фонарик на воде
	var n := Node3D.new(); main.add_child(n); Yard.part(n, Yard.tube(.26, .20, .07, 14), Vector3.ZERO, Yard.mat("Wood", "b98a54")); var g := StandardMaterial3D.new(); g.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; g.albedo_color = Color("ffc56a")
	Yard.part(n, Yard.tube(.15, .18, .32, 12), Vector3(0, .2, 0), g); var h: MeshInstance3D = main.world._halo(); h.scale = Vector3.ONE * .55; h.position.y = .25; n.add_child(h)
	var a := Vector3(at.x - 5.2 - .45 * j, -.55, at.y + 8.2); var b := Vector3(at.x - 20 + (j * 37 % 15), -.55, at.y + 13 + (j * 23 % 11)); if j == 9: b = Vector3(Layout.ISLET.x + 6, -.55, Layout.ISLET.y - 7.5)
	n.position = a; var tw := n.create_tween(); tw.tween_interval(.5 * j); tw.tween_property(n, "position", b, 16.0 + j).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT); return n

# ---------- рыбалка ----------
var _hit := false
var _out := false
var fishing := false
var test_dip := 0.0 # насколько нырнул поплавок (смотрят проверки)
func _input(e: InputEvent) -> void:
	if not fishing or not e.is_pressed() or e.is_echo() or not (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton): return
	if e.is_action("act1") or e.is_action("jump") or e is InputEventMouseButton: _hit = true
	else: _out = true
	get_viewport().set_input_as_handled()
func fish_left() -> int: var a := _daily("fish"); return (7 if Game.flag("lure") else 5) - a.size()
func fish() -> void:
	if busy: return
	busy = true; fishing = true; _hit = false; _out = false; main.talking = true; var pl: Player = main.player; await main.ui.fade(1, .45)
	var p := Layout.PIER + Vector2(0, 10.7); pl.busy = 999; pl.speed = 0; pl.air = 0; pl.yaw = 0; pl.rotation.y = 0; pl.position = Vector3(p.x, .34, p.y - .1); pl._clip = ""; pl.clip("sit"); main.view = {"eye": Vector3(p.x + 3.6, 2.5, p.y - 3.4), "at": Vector3(p.x - .5, .15, p.y + 3.2), "fov": 46}
	var rod := Node3D.new(); main.add_child(rod); rod.position = Vector3(p.x - .16, 1.02, p.y + .32); rod.rotation = Vector3(1.02, -.1, 0); Yard.part(rod, Yard.tube(.008, .026, 2.6, 8), Vector3(0, 1.1, 0), Yard.mat("Wood", "b07a3e")); Yard.part(rod, Yard.tube(.032, .034, .34, 10), Vector3(0, -.12, 0), Yard.mat("Cloth", "8a3f38"))
	var line_ := Yard.part(main, Yard.tube(.006, .006, 1.0, 4), Vector3.ZERO, Treat._mat(Color("f2ead8"))); var fl := Node3D.new(); main.add_child(fl); Treat._lathe(fl, [[.0, .20], [.02, .18], [.055, .09], [.05, .04]], Color("d8463c")); Treat._lathe(fl, [[.05, .04], [.04, -.01], [.0, -.04]], Color("f6efe0")); fl.scale = Vector3.ONE * 1.5
	var home := Vector3(p.x - .5, -.60, p.y + 4.4); var dip := 0.0; var up := 0.0
	pl.pose = func(): for s in ["L", "R"]: var k := 1.0 if s == "L" else -1.0; Touch.hand(pl.sk, s, rod.global_transform * Vector3(0, .1 if s == "L" else -.12, 0), rod.global_basis.y, Vector3(-k, 0, 0), 1.0, .5)
	var draw := func(): var a: Vector3 = rod.global_transform * Vector3(0, 2.4, 0); var d: Vector3 = fl.position + Vector3(0, .2, 0) - a; line_.position = a + d * .5; line_.basis = Basis(Quaternion(Vector3.UP, d.normalized())).scaled_local(Vector3(1, d.length(), 1))
	main.ui.hud.visible = false; var cap: Label = main.rest._caption(main.ui); cap.text = "Поплавок нырнёт, жми E. Любая другая клавиша: закончить"; cap.create_tween().tween_property(cap, "modulate:a", 1.0, .5); fl.position = home; draw.call(); await main.ui.fade(0, .5); _hit = false; _out = false
	var ask: Dictionary = step("tihon"); var old: bool = ask.get("old", false) and Game.is_evening()
	while not _out:
		if fish_left() <= 0: cap.text = "Рыба на сегодня наелась. Завтра снова проголодается."; await _wait(2.6); break
		var t := 0.0; var bite := randf_range(2.6, 6.0); var nib := randf() < .5; _hit = false; var got := false
		while not _out: # ждём, ныряет, тянем
			await get_tree().process_frame
			if main.paused: continue
			var dt := get_process_delta_time(); t += dt; var w := .025 * sin(t * 2.6); var want := 0.0
			if nib and t > bite - 1.5 and t < bite - 1.1: want = .10
			if t > bite and t < bite + 1.6: want = .30
			if want > .2 and dip < .1: Sound.play("splash", -16, .2); main._burst(home + Vector3(0, .1, 0), 6, Color("e6f2ee"), .16, .8, .6, main.shape_tex("dot"), -2.0)
			dip = lerpf(dip, want, 1 - exp(-14 * dt)); test_dip = dip; fl.position = home + Vector3(.05 * sin(t * .9), w - dip, .05 * sin(t * .7)); rod.rotation.x = 1.02 + .05 * dip / .3 + .01 * sin(t * 1.3); draw.call()
			if _hit:
				_hit = false
				if t > bite - .05 and t < bite + 1.75: got = true; break
				elif t < bite and dip < .06: rod.create_tween().tween_property(rod, "rotation:x", 1.02, .3).from(.93) # рано: ничего страшного
			if t > bite + 1.9: cap.text = ["Улыбнулась и уплыла. Ничего, вернётся.", "Сорвалась. Озеро большое.", "Червяк съеден, рыба довольна."].pick_random(); break
			if t > 3.0 and t < 3.1 and up <= 0: cap.text = LURES.pick_random()
		if not got: continue
		var r := randf(); var it := "perch"; var gold := false
		if old: it = "old"
		elif r < (.10 if Game.flag("lure") else .05): gold = true; it = "gold"
		elif r < .13 and Game.flag("lure") == false and fish_left() < 5: it = "boot"
		elif r < (.62 if Game.flag("lure") else .45): it = "carp"
		var f := _fish_model(it); main.add_child(f); Sound.play("splash", -6); main._burst(home + Vector3(0, .2, 0), 16, Color("e6f2ee"), .22, 2.2, .9, main.shape_tex("dot"), -4.0); var u := 0.0
		while u < 1.0: # выпрыгивает к герою дугой
			await get_tree().process_frame
			if main.paused: continue
			u = minf(1, u + get_process_delta_time() / 1.15); var q := smoothstep(0, 1, u); f.position = home.lerp(Vector3(p.x + .1, 1.35, p.y + 1.15), q) + Vector3(0, 1.5 * sin(u * PI), 0); f.rotation = Vector3(0, -PI / 2 + .5 * sin(u * 14), .5 * sin(u * 18) * (1 - u)); rod.rotation.x = 1.02 - .45 * sin(u * PI); fl.position = f.position + Vector3(0, .05, 0); draw.call()
		if it == "old": cap.text = "Старик. Огромный, спокойный, с усами. Он смотрит так, будто это он тебя поймал."; await _wait(4.0); cap.text = "Пусть плывёт домой."; await _wait(1.6)
		elif gold: cap.text = "Золотая! Загадай желание и отпусти."; Sound.play("heart"); main.sparkle(f.position); await _wait(3.4)
		elif it == "boot": cap.text = "Сапог! Внутри утёнок. Сапог Тихона, утёнок свой собственный."; await _wait(3.2)
		else: cap.text = "%s! В корзину." % Game.ITEMS[it].name; await _wait(1.5)
		var from := f.position; var tw := f.create_tween(); if it in ["old", "gold", "boot"]: tw.tween_method(func(q: float): f.position = from.lerp(home, q) + Vector3(0, .8 * sin(q * PI), 0), 0.0, 1.0, .8); tw.tween_callback(func(): Sound.play("splash", -8))
		else: tw.tween_property(f, "scale", Vector3.ONE * .05, .35); Game.give(it)
		tw.tween_callback(f.queue_free); fl.position = home; draw.call(); var d := _daily("fish"); d.append(1); d.push_front(int(Game.s.day)); put_ev("fish", d); Game.deed(.012)
		if gold: for h in Game.s.horses: Game.add_trust(int(h.id), 3)
		if ask.get("k", "") == "fish" and step("tihon") == ask and (it == "old" or not ask.get("old", false)):
			var m := marks("tihon"); m.append(m.size()); put_ev("cp_tihon", m); Game.touch(); if m.size() >= int(ask.n): next("tihon"); ask = {}; old = false; if it == "old": await _wait(1.2); break
		await _wait(.5)
	await main.ui.fade(1, .4); fishing = false; pl.pose = Callable(); pl.busy = 0; pl.position.y = .34; pl._clip = ""; pl.clip("idle"); pl.place(p + Vector2(0, -1.6)); rod.queue_free(); line_.queue_free(); fl.queue_free(); cap.get_parent().queue_free(); main.ui.hud.visible = true; main.view = {}; main._look = pl.wpos(); Game.save()
	await main.ui.fade(0, .4); busy = false; main.talking = false
func _wait(s: float) -> void: var t := 0.0; while t < s: await get_tree().process_frame; t += get_process_delta_time()
func _fish_model(it: String) -> Node3D: # тело вдоль X, нос на +X
	var n := Node3D.new()
	if it == "boot": Yard.part(n, Yard.tube(.10, .10, .34, 14), Vector3(0, .1, 0), Yard.mat("Cloth", "5f7a52")); Yard.part(n, Yard.ball(.13), Vector3(.10, -.09, 0), Yard.mat("Cloth", "5f7a52"), Vector3.ZERO, Vector3(1.5, .7, .85)); return n
	var c: Color = {"carp": Color("c08a3e"), "perch": Color("7f9a56"), "gold": Color("f6bd3a"), "old": Color("8a6a3c")}[it]; var k: float = {"carp": 1.15, "perch": .9, "gold": .9, "old": 2.4}[it]
	Yard.part(n, Yard.ball(.2), Vector3.ZERO, Treat._mat(c), Vector3.ZERO, Vector3(1.55, .78, .42)); Yard.part(n, Yard.ball(.17), Vector3(.05, -.05, 0), Treat._mat(c.lightened(.35)), Vector3.ZERO, Vector3(1.4, .62, .44)); var fin := Treat._mat(Color("d9583a") if it != "old" else c.darkened(.2))
	for s in [-1, 1]: Yard.part(n, Yard.ball(.09), Vector3(-.36, .07 * s, 0), fin, Vector3(0, 0, -.7 * s), Vector3(1.4, .5, .14)); Yard.part(n, Yard.ball(.028), Vector3(.21, .035, .062 * s), Treat._mat(Color("2b2422"))); Yard.part(n, Yard.ball(.05), Vector3(.08, -.05, .09 * s), fin, Vector3(.6 * s, 0, .5), Vector3(1.3, .5, .2))
	Yard.part(n, Yard.ball(.1), Vector3(-.02, .16, 0), fin, Vector3(0, 0, .12), Vector3(1.4, .5, .12))
	if it == "perch": for j in 3: Yard.part(n, Yard.ball(.2), Vector3(-.14 + j * .12, .02, 0), Treat._mat(c.darkened(.35)), Vector3.ZERO, Vector3(.10, .74 - .06 * absf(j - 1), .44))
	n.scale = Vector3.ONE * k; return n

# ---------- лодка ----------
const BOATLINES := [["Вода под лодкой тихая, как комната утром.", "Вёсла стараются не шуметь. Почти получается."], ["Островок машет камышами.", "Берег приближается, и на нём уже кто-то машет в ответ."]]
func sail(to_isle: bool) -> void:
	if busy: return
	busy = true; main.talking = true; var pl: Player = main.player; await main.ui.fade(1, .5); pl.busy = 999; pl.speed = 0; pl.air = 0
	var a := Vector2(Layout.PIER.x + 2.3, Layout.PIER.y + 8.5); var b := ISLE + Vector2(3.4, -2.2); if not to_isle: var x := a; a = b; b = x
	var mid := (a + b) * .5 + Vector2(3.5, -1.0); var oars := []; for s in [-1, 1]: var o := Node3D.new(); boat.add_child(o); o.position = Vector3(.62 * s, .52, .25); Yard.part(o, Yard.tube(.022, .022, 1.7, 8), Vector3(.62 * s, 0, 0), Yard.mat("Wood", "b98a54"), Vector3(0, 0, PI / 2)); Yard.part(o, Yard.box(.42, .03, .15), Vector3(1.45 * s, 0, 0), Yard.mat("Wood", "a8743e")); oars.append(o)
	pl._clip = ""; pl.clip("sit"); main.ui.hud.visible = false; var cap: Label = main.rest._caption(main.ui); var t := 0.0; var len := 11.0; var n := -1
	var sit := func(q: float):
		var p := a.lerp(mid, q).lerp(mid.lerp(b, q), q); var d := (a.lerp(mid, minf(q + .02, 1)).lerp(mid.lerp(b, minf(q + .02, 1)), minf(q + .02, 1)) - p); if d.length() < .001: d = b - mid
		var y := atan2(d.x, d.y); boat.position = Vector3(p.x, -.60 + .03 * sin(t * 1.7), p.y); boat.rotation = Vector3(.015 * sin(t * 3.1), y, .03 * sin(t * 1.3)); pl.position = boat.global_transform * Vector3(0, .42, -.35); pl.yaw = y; pl.rotation.y = y
		for s in 2: oars[s].rotation = Vector3(0, .45 * sin(t * 2.2) * (1 if s else -1), (.34 + .16 * cos(t * 2.2)) * (-1 if s else 1))
		var f := Vector2(sin(y), cos(y)); var sd := Vector2(f.y, -f.x); main.view = {"eye": Vector3(p.x - f.x * 5.2 + sd.x * 2.6, 2.5, p.y - f.y * 5.2 + sd.y * 2.6), "at": Vector3(p.x + f.x * 2.5, .7, p.y + f.y * 2.5), "fov": 48}
	sit.call(0.0); await main.ui.fade(0, .6)
	pl.pose = func(): for s in ["L", "R"]: var k := 1.0 if s == "L" else -1.0; var o: Node3D = oars[1 if s == "L" else 0]; Touch.hand(pl.sk, s, o.global_transform * Vector3(-.08 * k, 0, 0), o.global_basis.z, Vector3.DOWN, 1.0, .5)
	while t < len:
		await get_tree().process_frame
		if main.paused: continue
		var was := t; t += get_process_delta_time(); sit.call(smoothstep(0, 1, t / len)); if int(t / 2.85) != int(was / 2.85): Sound.play("splash", -20, .2)
		if int(t / 5.2) != n and n < 1: n = int(t / 5.2); var tw := create_tween(); tw.tween_property(cap, "modulate:a", 0.0, .4 if n else .01); tw.tween_callback(func(): cap.text = BOATLINES[n][0 if to_isle else 1]); tw.tween_property(cap, "modulate:a", 1.0, .8)
	await main.ui.fade(1, .5); pl.pose = Callable(); pl.rotation = Vector3.ZERO; pl.busy = 0; pl._clip = ""; pl.clip("idle"); for o in oars: o.queue_free()
	cap.get_parent().queue_free(); main.ui.hud.visible = true; main.view = {}; on_isle = to_isle; if to_isle: boat.position = Vector3(ISLE.x + 3.4, -.62, ISLE.y - 2.2)
	else: _moor()
	pl.place(ISLE + Vector2(-1.0, .8) if to_isle else Layout.PIER + Vector2(0, 5.0)); pl.yaw = -2.0 if to_isle else PI; pl.rotation.y = pl.yaw; main._look = pl.wpos(); await main.ui.fade(0, .6); busy = false; main.talking = false
func _isle_sit() -> void: main.rest.go(Vector2(-311, 52), 2.6, false, true)
