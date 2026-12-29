class_name Story extends Node
# Сюжет, задания и разговоры. Главная линия выводится из состояния игры, поэтому не ломается от порядка дел.
var main
const NAMES := {"vera": "Вера", "arkhip": "Архип", "leva": "Лёва", "maya": "Майя", "tihon": "Тихон", "asya": "Ася", "marta": "Марта", "gordey": "Гордей", "dog": "Бублик"}
var goat: Npc
var fences := []       # сломанные пролёты у Архипа
const FENCE_AT := [Vector2(106, 17), Vector2(126, 14), Vector2(130, 2)]
func setup(m) -> void: main = m; Game.day_started.connect(func(_n): new_errands(); _porch())
var _gift := ""
const GIFTS := [["apple", 2, "Лёва оставил на крыльце два яблока. Одно надкушено"], ["seed_pumpkin", 1, "Под дверью пакетик от Веры: «Семечко тыквы, не потеряй»"], ["boards", 2, "Архип завёз пару досок. Говорит, лежали без дела"], ["carrot", 2, "На ступеньках две морковки и записка: «Твоей лошади. Майя»"], ["seed_sunflower", 2, "Ветер принёс к порогу семена подсолнуха"]]
func _porch() -> void: # по утрам иногда маленький подарок от соседей
	_gift = ""
	if Game.flag("m_vera") and randf() < .4: var x: Array = GIFTS.pick_random(); _gift = x[2]; Game.give(x[0], x[1])
func hname() -> String: var h := Game.horse(int(Game.s.active)); return h.get("name", "лошадь")
func best_level() -> int:
	var n := 0
	for h in Game.s.horses: n = maxi(n, int(h.level))
	return n
func g(f: String, m: String) -> String: return f if Game.s.me.sex == "girl" else m
# --- главная линия: первая невыполненная цель ---
func main_step() -> Dictionary:
	var hp := Vector2.ZERO
	var h: HorseActor = main.active()
	if h: hp = h.pos2()
	if not Game.flag("m_pet"): return {"t": "Погладь свою лошадь", "h": "%s ждёт рядом. Подойди и нажми E" % hname(), "p": hp}
	if not Game.flag("m_feed"): return {"t": "Угости лошадь", "h": "Встань рядом и нажми R. Сено и яблоки уже в сумке", "p": hp}
	if not Game.flag("m_ride"): return {"t": "Сядь верхом", "h": "Рядом с лошадью нажми F", "p": hp}
	if not Game.flag("m_vera"): return {"t": "Съезди в деревню к Вере", "h": "Она написала, что есть серьёзный разговор. Дорога за воротами ведёт направо", "p": Layout.BAKERY + Vector2(2, 6)}
	if not Game.flag("m_plant"): return {"t": "Посади первые семена", "h": "Грядки у дома: прополи, выбери семена и полей. Клавишу E можно держать", "p": Layout.GARDEN.get_center()}
	var any_saddle: bool = "saddle_simple" in Game.s.tack
	if not any_saddle:
		if best_level() < 2: return {"t": "Подружись с лошадью: уровень 2", "h": "Катайся, гладь, чисти и корми. За каждое новое место на карте лошадь растёт быстрее", "p": _next_place()}
		return {"t": "Забери седло у Архипа", "h": "Конный двор в деревне, правее лавки", "p": Layout.HORSE_YARD + Vector2(-3, 7)}
	var sl: Dictionary = main.saga.line()
	if not sl.is_empty(): sl["saga"] = true; return sl
	var ready: bool = Game.s.horses.any(func(x): return x.look.saddle != "" and x.look.shoes)
	if not ready:
		if not Game.s.horses.any(func(x): return x.look.saddle != ""): return {"t": "Надень седло", "h": "Это можно сделать у сарая", "p": Layout.BARN + Vector2(0, 7)}
		if best_level() < 3: return {"t": "Лошади нужен 3 уровень для подков", "h": "Новые места, дальние поездки и свой урожай растят быстрее всего", "p": _next_place()}
		return {"t": "Подкуй лошадь: %s" % main.coins(Game.SHOES.price), "h": "Кузница Архипа. Монеты дают урожай, яблоки и просьбы соседей", "p": Layout.HORSE_YARD + Vector2(-3, 7)}
	var goal := _goal()
	if not goal.is_empty(): return goal
	if Game.stories() < main.valley.total(): return {"t": "Ранчо твоё", "h": "А у соседей ещё есть истории: %d из %d. Скачки тоже никуда не делись" % [Game.stories(), main.valley.total()], "p": null}
	return {"t": "Ранчо твоё", "h": "Катайся, расти табун, украшай дом. Спешить некуда", "p": null}
const EARN := ["Урожай, просьбы соседей, рыба, пироги: выгоднее всего браться за разное", "Каждое утро у соседей новые просьбы, за них платят щедро", "Вера берёт за день десяток одного товара по полной цене. Сажай разное"]
func _pay_part(k: int) -> Dictionary: # внести k-ю часть долга (счёт с нуля)
	if Game.s.coins >= Game.DEBT[k]: return {"t": "Внеси %s часть долга: %s" % [Game.NTH[k], main.coins(Game.DEBT[k])], "h": "Отдать можно Вере. Откроется: %s" % Game.OPENS[k], "p": Layout.BAKERY + Vector2(2, 6)}
	return {"t": "Собери на %s часть долга: %d из %d" % [Game.NTH[k], int(Game.s.coins), Game.DEBT[k]], "h": "Откроется: %s. %s" % [Game.OPENS[k], EARN[int(Game.s.day) % 3]], "p": null}
func _win(i: int) -> Dictionary: # подготовиться к кубку и выиграть его
	var c: Dictionary = Game.CUPS[i]
	if not Game.saga_ok(i): return {}
	if not Game.folk_ok(i): return {"t": "Истории соседей: %d из %d" % [Game.stories(), c.folk], "h": ("За тебя на Кубке долины поручатся соседи. Помоги им, а они помогут тебе" if i == 2 else "Большая скачка идёт мимо каждого дома. Пусть у каждого окна будет друг") if main.valley.opened() else "Соседи живут и на западе, за старым завалом в овраге за садом. Там нужна лошадь", "p": null if main.valley.opened() else Layout.SCREE}
	if best_level() < c.level: return {"t": "Подготовь лошадь: уровень %d" % c.level, "h": "Впереди %s. Катайся, корми пшеном, бери поручения соседей" % c.name, "p": _next_place()}
	if not Game.fair_open(): return {"t": "Скачки %s: %s" % [Game.fair_when(), c.name], "h": "Путь через всю долину можно пройти заранее, на тренировке" if i == 3 else "А пока можно потренироваться на трассе или заняться ранчо", "p": null}
	return {"t": "Выиграй: %s" % c.name, "h": "Скачки сегодня! Ипподром за деревней, по дороге на север. Записывает Майя", "p": Layout.FAIR + Vector2(4, Layout.TRACK_R.y + 11)}
func _goal() -> Dictionary: # путь: Деревенский, две части долга, Речной, ещё две, Кубок долины, последние две, Большая скачка
	var paid := int(Game.s.debt_paid); var won := func(i): return int(Game.s.cups.get(Game.CUPS[i].id, 0)) > 0
	for i in 3:
		if won.call(i): continue
		if paid < Game.CUPS[i].debt: return _pay_part(paid)
		return _win(i)
	if not Game.debt_free(): return _pay_part(paid)
	if not Game.flag("ending"): return {"t": "Обрадуй Веру", "h": "Долга нет, кубок твой. Она захочет услышать это первой", "p": Layout.BAKERY + Vector2(2, 6)}
	if not Game.flag("grand_ask") or won.call(3) and not Game.flag("grand_done"): return {"t": "Загляни к Вере", "h": "Она разбирала старые бумаги и что-то нашла", "p": Layout.BAKERY + Vector2(2, 6)}
	return {} if Game.flag("grand_done") else _win(3)
func tracker() -> Array: # для ui: до трёх строк {t, h, p, main}
	var m := main_step(); m["main"] = true
	var r := [m]
	if m.has("saga"): var gl := _goal(); if not gl.is_empty() and not (gl.has("p") and gl.p == null and gl.t.begins_with("Скачки")): r.append(gl)
	if Game.quest("apples") == 1: r.append({"t": "Яблоки для Веры: %d из 5" % mini(5, Game.count("apple")), "h": "Сад к западу от ранчо", "p": Layout.ORCHARD.get_center()})
	if Game.quest("goat") == 1: r.append({"t": "Догони козочку Пуговку" if goat and goat.mode == "flee" else "Отведи Пуговку к Лёве", "h": "Она любит луг на севере" , "p": goat.pos2() if goat and goat.mode == "flee" else Layout.LEVA})
	if Game.quest("fence") == 1: r.append({"t": "Почини забор Архипа: %d из 3" % _fixed(), "h": "На каждый пролёт нужна 1 доска. Доски продаёт Вера, а ещё их выносит река", "p": _next_fence()})
	if Game.quest("sun") == 1: r.append({"t": "Подсолнухи для праздника: %d из 3" % mini(3, Game.count("sunflower")), "h": "Вырасти на грядках и отнеси Вере", "p": null})
	for id in Game.s.get("errands", {}):
		var e: Dictionary = Game.s.errands[id]
		if int(e.st) != 1: continue
		if e.to != "": r.append({"t": "%s: отвези %s" % [NAMES[id], e.what], "h": "Ждут здесь: %s. Верхом быстрее" % NAMES[e.to], "p": main.npcs[e.to].pos2()})
		else: r.append({"t": "%s: %s, %d из %d" % [NAMES[id], Game.ITEMS[e.item].name.to_lower(), mini(int(e.n), Game.count(e.item)), int(e.n)], "h": "Просьба на %s. Отнеси, когда соберёшь" % main.coins_v(int(e.pay)), "p": main.npcs[id].pos2()})
	if Game.flag("seen_crows") and not Game.built("scarecrow"): r.append({"t": "Поставь пугало", "h": "Вороны повадились на грядки. Чертёж у ворот: 2 доски и 10 монет. Доски продаёт Вера, а ещё их выносит на берега река", "p": Layout.BOARD + Vector2(0, 1)})
	elif Game.flag("m_plant") and not Game.built("fence") and Game.count("boards") >= 4: r.append({"t": "Почини загон", "h": "Досок хватает. Чертежи висят у ворот", "p": Layout.BOARD + Vector2(0, 1)})
	r.append_array(main.tales.tracker()); r.append_array(main.valley.tracker()); if main.nursery.on.is_empty(): r.append_array(main.nursery.tracker())
	if main.yard._run.is_empty(): r.append_array(main.yard.tracker())
	if r.size() < 3 and "saddle_simple" in Game.s.tack: var w := _wish(); if not w.is_empty(): r.append(w)
	if not main.tales.ride.is_empty(): r.push_front(main.tales.ride_line())
	if not main.nursery.on.is_empty(): r.push_front(main.nursery.tracker()[0])
	if not main.yard._run.is_empty(): r.push_front(main.yard.tracker()[0])
	if Game.is_evening(): r.insert(1, {"t": "Вечер. Можно спать", "h": "Дверь дома. Утром грядки подрастут, а соседи придумают новые просьбы", "p": Layout.HOUSE + Vector2(0, 5.2)})
	return r.slice(0, 4)
func _wish() -> Dictionary: # мечта на свободный час, если дел мало
	var board := Layout.BOARD + Vector2(0, 1)
	if Game.quest("goat") == 2 and Game.s.dog.is_empty(): return {"t": "Щенок у Лёвы", "h": "Ему нужен большой двор. 30 монет вместе с ошейником", "p": Layout.LEVA}
	if Game.s.horses.size() >= Game.capacity() and not Game.built("barn2"): return {"t": "Построй второй сарай", "h": "Для новых лошадей пока нет места", "p": board}
	if Game.wild_left() > 0: return {"t": "Подружись с диким табуном", "h": "Угощай тем, что ей по вкусу. Иди пешком: шаг, замри, шаг. Осталось диких: %d" % Game.wild_left(), "p": Layout.MEADOW}
	if Game.s.wild.size() > 0 and Game.s.horses.size() < Game.capacity(): return {"t": "Незнакомка на лугу", "h": "%s пришла на дикий луг. Говорят, у диких бывают таланты" % Game.s.wild[0].name, "p": Layout.MEADOW}
	for b in Game.BUILDS: if not Game.built(b) and Game.sheet_open(Game.BUILDS.keys().find(b) / 6): return {"t": Game.BUILDS[b].name, "h": Game.BUILDS[b].about, "p": board}
	return {}
# --- открытие мест: первая поездка в новое место радует лошадь ---
const PLACES := [["Сад", Vector2(-67, 19), 16.0], ["Дикий луг", Layout.MEADOW, 24.0], ["Красные скалы", Vector2(-6, -100), 12.0], ["Мост через реку", Layout.BRIDGE, 7.0], ["Подсолнуховый берег", Layout.LOOKOUT, 12.0], ["Ипподром", Layout.FAIR + Vector2(0, 33), 12.0], ["Деревня", Layout.SQUARE, 14.0],
	["Тихое озеро", Layout.PIER + Vector2(0, -6), 13.0], ["Озёрный хутор", Vector2(-300, -4), 13.0], ["Долгий мост", Layout.BRIDGE2, 9.0], ["Брусничный лес", Layout.GORDEY + Vector2(0, 8), 14.0], ["Туманная поляна", Layout.GLADE, 12.0]]
const WEST_FROM := 7 # с этого номера места за оврагом
const PLACE_GIFT := {"Сад": "", "Дикий луг": "apple", "Красные скалы": "boards", "Мост через реку": "", "Подсолнуховый берег": "seed_sunflower", "Ипподром": "", "Деревня": "", "Тихое озеро": "", "Озёрный хутор": "apple", "Долгий мост": "boards", "Брусничный лес": "berry", "Туманная поляна": "carrot"}
func explore() -> void:
	if not Game.flag("m_ride") or main.player.horse == null: return
	var p: Vector2 = main.player.pos2()
	for k in PLACES.size():
		if p.distance_to(PLACES[k][1]) > PLACES[k][2] or main._picked("places", k): continue
		main._mark("places", k); Sound.play("quest_done", -8); main.sparkle(main.player.wpos() + Vector3(0, 2, 0))
		Game.toast.emit("Новое место: %s" % PLACES[k][0], "flag"); Game.add_xp(int(main.player.horse.data.id), 12); Game.add_trust(int(main.player.horse.data.id), 3)
		if PLACE_GIFT[PLACES[k][0]] != "": Game.give(PLACE_GIFT[PLACES[k][0]], 2)
func _next_place() -> Variant: # ближайшее неоткрытое
	var best: Variant = null; var bd := 9999.0
	for k in PLACES.size():
		var d: float = main.player.pos2().distance_to(PLACES[k][1])
		if d < bd and not main._picked("places", k) and (k < WEST_FROM or main.valley.opened()): bd = d; best = PLACES[k][1]
	return best
# --- поручения: каждое утро у двух соседей новая просьба, поэтому заработок есть всегда ---
const WANTS := {"vera": ["carrot", "sunflower", "pumpkin", "apple"], "arkhip": ["boards", "millet", "carrot"], "leva": ["apple", "carrot", "sunflower"], "maya": ["millet", "apple", "pumpkin"],
	"tihon": ["boards", "apple", "mint"], "asya": ["carrot", "millet", "berry"], "marta": ["mint", "wool", "sunflower"], "gordey": ["berry", "boards", "carrot"]}
const CARRY := {"tihon": ["связку сушёной рыбы", "поплавок в подарок", "ракушку в коробочке"], "asya": ["горшочек козьего сыра", "письмо с козьим копытом", "венок"], "marta": ["тёплый шарф", "мешочек мятного чая", "моток синей нити"], "gordey": ["туесок брусники", "скворечник", "еловую шишку, особенную"],
	"vera": ["пирог", "корзинку булочек", "банку варенья"], "arkhip": ["новую уздечку", "мешок овса", "починенный фонарь"], "leva": ["письмо", "рисунок с лошадью", "воздушного змея"], "maya": ["афишу скачек", "ленты для гривы", "старый кубок"]}
func new_errands() -> void:
	var old: Dictionary = Game.s.get("errands", {}); var now := {}
	for id in old: if int(old[id].st) == 1: now[id] = old[id] # взятое не пропадает
	var who := WANTS.keys().filter(func(k): return not now.has(k) and (k != "maya" or Game.flag("met_maya")) and (not k in Valley.NEW or Game.flag("met_" + k))); who.shuffle()
	for id in who.slice(0, maxi(0, (4 if main.valley.opened() else 2) - now.size())):
		if randf() < .5:
			var it: String = WANTS[id].pick_random(); var n: int = 2 if it == "pumpkin" else randi_range(3, 5)
			now[id] = {"st": 0, "to": "", "item": it, "n": n, "pay": 18 + ceili(n * Game.ITEMS[it].sell * 1.8), "what": ""}
		else:
			var to: String = WANTS.keys().filter(func(k): return k != id and (not k in Valley.NEW or Game.flag("met_" + k))).pick_random()
			now[id] = {"st": 0, "to": to, "item": "", "n": 0, "pay": 20 + int(main.npcs[id].home.distance_to(main.npcs[to].home) * .2), "what": CARRY[id].pick_random()}
	Game.s["errands"] = now
func _reward(id: String, thanks: String) -> void:
	var e: Dictionary = Game.s.errands[id]; e.st = 2; Game.s["done_errands"] = int(Game.s.get("done_errands", 0)) + 1
	await say(id if e.to == "" else e.to, thanks); Game.earn(int(e.pay)); Game.add_xp(main.mine(), 10); Game.deed(.03); Sound.play("quest_done", -6)
const FORMS := {"carrot": ["морковки", "морковок"], "sunflower": ["подсолнуха", "подсолнухов"], "pumpkin": ["тыквы", "тыкв"], "apple": ["яблока", "яблок"], "boards": ["доски", "досок"], "millet": ["горсти пшена", "горстей пшена"], "mint": ["веточки мяты", "веточек мяты"], "wool": ["охапки шерсти", "охапок шерсти"], "berry": ["горсти брусники", "горстей брусники"]}
const FOR := {"tihon": {"boards": "Найдёшь для мостков %s", "apple": "Привезёшь к чаю %s", "mint": "Сорвёшь для ухи %s"}, "asya": {"carrot": "Принесёшь козам %s", "millet": "Отсыплешь курочкам %s", "berry": "Наберёшь на морс %s"},
	"marta": {"mint": "Сорвёшь к чаю %s", "wool": "Начешешь у Асиных овец %s", "sunflower": "Срежешь на жёлтую краску %s"}, "gordey": {"berry": "Наберёшь птицам %s", "boards": "Найдёшь на скворечник %s", "carrot": "Дашь зайцам %s"},
	"vera": {"carrot": "Привезёшь к супу %s", "sunflower": "Срежешь для окна %s", "pumpkin": "Добудешь на пирог %s", "apple": "Наберёшь на варенье %s"}, "arkhip": {"boards": "Найдёшь мне для ворот %s", "millet": "Отсыплешь лошадям %s", "carrot": "Дашь для старого мерина %s"},
	"leva": {"apple": "Принесёшь Пуговке %s", "carrot": "Дашь для снеговика, на потом, %s", "sunflower": "Подаришь для мамы %s"}, "maya": {"millet": "Дашь для Метели %s", "apple": "Захватишь на перекус %s", "pumpkin": "Привезёшь для украшения старта %s"}}
func _ask_line(id: String, e: Dictionary) -> String:
	var n := int(e.n); var w: String = ["", "", "две" if e.item != "sunflower" and e.item != "apple" else "два", "три", "четыре", "пять"][n]
	return FOR[id][e.item] % ("%s %s" % [w, FORMS[e.item][0 if n < 5 else 1]])
func _errand(id: String) -> bool: # true, если разговор был про поручение
	var all: Dictionary = Game.s.get("errands", {})
	for k in all: # привезли посылку этому соседу
		if int(all[k].st) == 1 and all[k].to == id:
			await _reward(k, {"tihon": "О, почта! Раньше мне писала только рыба.", "asya": "Мне? Правда мне? Козы, смотрите, мне!", "marta": "Донесли и не помяли. Спасибо.", "gordey": "О. Ладно. Хорошо.", "vera": "Это мне? Вот спасибо, выручаешь.", "arkhip": "Ага, дошло. Быстро вы обернулись.", "leva": "Ура, посылка! Обожаю посылки, даже коробку жалко выкидывать!", "maya": "Ух, вовремя! Передай, что я обнимаю."}[id]); return true
	if not all.has(id) or int(all[id].st) == 2: return false
	var e: Dictionary = all[id]
	if int(e.st) == 1:
		if e.to != "": return false
		if not Game.take(e.item, int(e.n)): return false
		await _reward(id, {"tihon": "Вот это улов! И сети не понадобились.", "asya": "Ура! Барон уже занял очередь!", "marta": "Ровно столько, сколько нужно. Глаз у тебя верный.", "gordey": "Дело. Благодарю.", "vera": "Всё до последней штучки. Держи, тут с горкой.", "arkhip": "То, что надо. Заработано честно.", "leva": "Ого, сколько! Я всем расскажу!", "maya": "Спасибо! Моя Метель уже облизывается."}[id]); return true
	if main.valley.can(id) and main.valley.ready_for(id): return false # сначала новая глава, поручение подождёт
	var q: String = "%s %s? Заплачу %s." % [{"tihon": "Не в службу, а в дружбу.", "asya": "Ой, а можешь помочь?", "marta": "Есть маленькая просьба.", "gordey": "Просьба.", "vera": "Выручишь сегодня?", "arkhip": "Есть дело.", "leva": "А можно попросить?", "maya": "Поможешь?"}[id], _ask_line(id, e), main.coins_v(int(e.pay))] if e.to == "" else "%s Нужно отвезти %s. Ждёт %s, плата %s." % [{"tihon": "Мне от поплавка не отойти.", "asya": "Меня козы не отпускают!", "marta": "Станок не бросишь на середине.", "gordey": "Лес не оставлю.", "vera": "Ноги уже не те.", "arkhip": "От горна не отойти.", "leva": "Меня одного не пускают.", "maya": "Мне бы трассу стеречь."}[id], e.what, NAMES[e.to], main.coins(int(e.pay))]
	if await say(id, q, ["Берусь", "Не сегодня"]) == 0:
		e.st = 1; Sound.play("page_turn"); Game.touch()
		if e.to == "" and Game.count(e.item) >= int(e.n): await _errand(id)
	return true
func _fixed() -> int: return Array(Game.s.flags.get("fence_fixed", [])).size()
func _next_fence() -> Variant:
	for k in 3:
		if not main._picked("fence_fixed", k): return FENCE_AT[k]
	return Layout.HORSE_YARD
func reset() -> void:
	if goat: goat.queue_free(); goat = null
func begin(new: bool) -> void:
	_sync_goat()
	if new:
		main.talking = true
		await get_tree().create_timer(.9).timeout
		if Game.flag("race_start"): # сразу к скачкам: письмо и обучение позади
			await main.say("", "Третий день на бабушкином ранчо. Твоя лошадь %s подросла, седло на месте, подковы блестят. Деревенский кубок ждёт: садись верхом и скачи на ипподром." % hname()); main.talking = false; return
		await main.say("", "Бабушкино ранчо. Старый сарай, заросшие грядки и лошадь по имени %s: шла за тобой от самой станции." % hname())
		await main.say("", "Седла нет, забор повален, в ящике письмо с печатью. Но утро тёплое, и пахнет сеном.")
		var r: int = await main.say("", "Пройти короткое обучение? Покажу по шагам, как ходить, дружить с лошадью и где смотреть задания и карту. Пропустить можно в любой миг.", ["Да, покажи", "Нет, разберусь"])
		main.talking = false
		if r == 0: main.ui.hud.lesson.begin()
	elif not Game.flag("lesson_asked"): # ранчо из прежней версии: обучения там ещё не было
		Game.set_flag("lesson_asked"); main.talking = true; await get_tree().create_timer(1.2).timeout
		var r: int = await main.say("", "С возвращением! Всё, чего ты добилась, на месте. В игре появилось короткое обучение, показать его?" if Game.s.me.sex == "girl" else "С возвращением! Всё, чего ты добился, на месте. В игре появилось короткое обучение, показать его?", ["Да, покажи", "Нет, разберусь"])
		main.talking = false
		if r == 0: main.ui.hud.lesson.begin(true)
func morning_line() -> String:
	if _gift != "": return _gift
	if Game.find_line != "": return Game.find_line
	if Game.flag("crows") and not Game.built("scarecrow"): return "Ночью вороны навестили грядки"
	return ["На траве роса, лошади уже проснулись", "Пахнет сеном и чем-то печёным из деревни", "Солнце лезет через забор, как соседский кот", "Тихо. Слышно, как лошади жуют"].pick_random()
var seen := {} # сколько раз что сделано за этот запуск, для обучения
func event(kind: String, arg: Variant) -> void:
	seen[kind] = int(seen.get(kind, 0)) + 1; if kind == "garden": seen[str(arg)] = int(seen.get(str(arg), 0)) + 1
	match kind:
		"pet": Game.set_flag("m_pet")
		"feed": Game.set_flag("m_feed")
		"ride": Game.set_flag("m_ride")
		"tame", "buy_horse": Game.add_xp(int(Game.s.active), 25)
		"garden": if arg == "plant" and Game.s.plots.any(func(p): return p.st == "plant" and p.wet): Game.set_flag("m_plant")
func changed(_id: String) -> void: _sync_goat()
func _sync_goat() -> void:
	if Game.quest("goat") == 1 and goat == null:
		goat = Npc.new(); main.add_child(goat); goat.setup(main, "goat", Vector2(-74, -44), Env.make("goat"), false); goat.mode = "flee"; goat.fear = 1.0; goat.walk_ref = 1.4; goat.run_ref = 3.5
	elif Game.quest("goat") == 2 and goat == null:
		goat = Npc.new(); main.add_child(goat); goat.setup(main, "goat", Layout.LEVA + Vector2(4, 3), Env.make("goat"), false)
func add_spots() -> void:
	for k in 3:
		var q: Vector2 = FENCE_AT[k]
		main.spot(main.fixed(q), 2.6, 1.4, func(): return "Сломанный пролёт", func():
			return [["act1", "Починить (1 доска)", func(): _fix(k)]] if Game.quest("fence") == 1 and not main._picked("fence_fixed", k) else [])
	main.spot(func(): return goat.pos2() if goat else Vector2(9999, 9999), 2.8, 1.6, func(): return "Пуговка", func():
		if goat == null: return []
		if goat.mode == "flee": return [["act1", "Поманить", _catch]]
		return [["act1", "Почесать за ушком", func(): _scratch(goat, 1.2)]] if main.player.horse == null else [], func(): return true)
	main.spot(func(): return main.npcs.dog.pos2() if main.npcs.has("dog") else Vector2(9999, 9999), 1.8, 1.2, func(): return Game.s.dog.get("name", "Щенок"), func():
		if Game.s.dog.is_empty(): return []
		var a := [["act1", "Погладить", func(): _dog_pet()]] if main.player.horse == null else [] # с седла до щенка не дотянуться
		if main.player.horse == null and Game.count("bone") > 0 and not Game.s.dog.fed: a.append(["act3", "Дать косточку", func(): Game.take("bone"); Game.s.dog.fed = true; _dog_pet()])
		a.append(["act2", "Домой" if main.npcs.dog.mode == "follow" else "Гулять со мной", func(): main.npcs.dog.mode = "home" if main.npcs.dog.mode == "follow" else "follow"; Sound.play("bark", -6)])
		return a, func(): return true)
func _dog_pet() -> void:
	var d: Dog = main.npcs.dog
	if d.busy_in(): d.to("greet", 4.4); d.place(d.door(1.5))
	d.act("happy", 2.8); Sound.play("bark", -8); await _scratch(d, .9)
	if not Game.s.dog.petted: Game.s.dog.petted = true; Game.deed(.02)
func _scratch(n: Npc, up: float) -> void:
	main._later(.7, func(): if is_instance_valid(n): Sound.play("scratch"); Sound.notes(-6); main.hearts(n.position + Vector3(0, up, 0), 4))
	await Care.small(main, main.player, n)
func _catch() -> void:
	goat.fear = maxf(0, goat.fear - .34); main.hearts(goat.position + Vector3(0, 1.2, 0), 2); Sound.play("scratch"); Sound.notes(-8)
	if goat.fear <= 0.05: goat.mode = "follow"; Game.toast.emit("Пуговка идёт за тобой", "heart")
	else: goat.place(Obstacles.solve(goat.pos2() + (goat.pos2() - main.player.pos2()).normalized() * 1.5, .3)); Game.toast.emit("Почти! Она играет в догонялки", "heart")
func _fix(k: int) -> void:
	if not Game.take("boards"): Game.toast.emit("Нужна доска. Они продаются у Веры, а каждое утро река выносит новые, всегда в другом месте", "boards"); return
	main._mark("fence_fixed", k); main.player.face(FENCE_AT[k])
	Sound.play("build_hammer"); main.world.set_built("yard_fence_%d" % k, true); main.sparkle(Vector3(FENCE_AT[k].x, 1, FENCE_AT[k].y)); Game.deed(.02); Game.changed.emit()
func after_race(cup: int, place: int, train := false) -> void:
	main.talking = true; var my = main.npcs.maya; my.place(Obstacles.solve(main.player.pos2() + Vector2(2.6, -.6), .4)); my.face(main.player.pos2())
	if train: await main.say("maya", ["Хорошая тренировка! В день скачек так же, и кубок твой.", "Ух, загоняли вы меня! Настоящие скачки %s." % Game.fair_when()].pick_random() if place == 1 else ["На тренировке можно и проиграть. Зато трассу теперь знаешь.", "Ещё кружок? Или побережём силы до скачек."].pick_random())
	elif place == 1 and cup == 2 and not Game.flag("valley_done"):
		Game.set_flag("valley_done"); await main.say("maya", "Кубок долины твой. Я шла за тобой всю последнюю прямую и любовалась, честно. Беги к Вере, она должна узнать первой!")
	elif cup == 3: await _after_grand(place); return
	elif place == 1: await main.say("maya", ["Вот это да! Кубок твой. В следующий раз я не отстану.", "Первая у реки, первая и на финише. Осталась только долина.", "Снова ты! Ну и лошадь."][mini(cup, 2)] if Game.s.me.sex == "girl" else ["Вот это да! Кубок твой. В следующий раз я не отстану.", "Первый у реки, первый и на финише. Осталась только долина.", "Снова ты! Ну и лошадь."][mini(cup, 2)])
	else: await main.say("maya", ["Почти! Береги силы на последнюю прямую и прыгай у самого барьера.", "Хорошо шли. Чистый прыжок возвращает силы, попробуй.", "До вечера ещё можно попробовать. Я подожду!"].pick_random())
	main.talking = false
# --- разговоры ---
func say(w: String, t: String, c := []) -> int: return await main.say(w, t, c)
func talk(id: String) -> void:
	if id in Valley.NEW:
		if not Game.flag("met_" + id): await main.valley.hello(id)
		if await main.saga.deliver(id) or await main.saga.offer(id) or await main.valley.deliver(id): return
		await main.valley.chat(id); return
	if id == "maya" and not Game.flag("met_maya"): await _maya(); await main.saga.offer("maya"); return
	if id != "vera" or Game.flag("m_vera"):
		if await main.saga.deliver(id):
			if id == "vera" and int(Game.s.cups.get("grand", 0)) > 0 and not Game.flag("grand_done"): await finale()
			return
		if not (id == "vera" and _vera_busy()) and await main.saga.offer(id): return
	if await main.valley.deliver(id): return
	await main.saga.remind(id)
	await call("_" + id)
func _vera_busy() -> bool: # у Веры сегодня разговор важнее новой главы
	if Game.debt_free() and int(Game.s.cups.get("valley", 0)) > 0 and not Game.flag("grand_ask") or int(Game.s.cups.get("grand", 0)) > 0 and not Game.flag("grand_done"): return true
	return Game.next_debt() > 0 and Game.s.coins >= Game.next_debt() and int(Game.s.flags.get("debt_ask", 0)) != int(Game.s.day)
const PAID := ["Первая часть, самая тяжёлая. Дальше рука привыкнет. Я тебе на щит у ворот новые чертежи повесила: курятник, ульи, ветряк. И к Архипу загляни, у него новости.", "Вот и вторая. Майя спрашивала, когда тебя ждать на Речном кубке. Я сказала: скоро.",
	"Половина пути, считай! Держи ещё чертежи: печь, пруд, качели. Долг долгом, а жить надо сейчас.", "Четыре из шести. Теперь тебя впишут и на Кубок долины, если соседи скажут доброе слово. А они скажут.", "Пятая! Банк уже письма пишет вежливые. Архип ждёт тебя, ему обещали привезти лошадей не простых, с характером."]
func _vera() -> void:
	var nm: String = Game.s.me.name
	if not Game.flag("m_vera"):
		await say("vera", "%s! Вылитая бабушка, те же глаза. Садись, пирог ещё тёплый." % nm)
		await say("vera", "Скажу прямо. За ранчо остался долг: %d монет, шестью частями. Не внести его, и землю заберёт банк из города." % Game.debt_left())
		await say("vera", "Бабушка твоя собиралась выиграть Кубок долины. Кто его привёз, с тем и банк разговаривает по-другому. Лошадь у тебя есть, остальное наживём.")
		await say("vera", "Никто не торопит: сколько дней понадобится, столько и будет. Вот тебе семена и немного монет на первое время.")
		Game.set_flag("m_vera"); Game.give("seed_sunflower", 3); Game.give("hay", 4, true); Game.earn(20); return
	if Game.debt_free() and int(Game.s.cups.get("valley", 0)) > 0 and not Game.flag("ending"): await _ending(); return
	if Game.flag("ending") and not Game.flag("grand_ask"): await _invite(); return
	if int(Game.s.cups.get("grand", 0)) > 0 and not Game.flag("grand_done"): await finale(); return
	if Game.next_debt() > 0 and Game.s.coins >= Game.next_debt() and int(Game.s.flags.get("debt_ask", 0)) != int(Game.s.day):
		var r: int = await say("vera", "У тебя набралось на часть долга: %d монет. Внесём?" % Game.next_debt(), ["Внести", "Пока придержу"])
		if r == 0:
			Game.pay_debt()
			if Game.next_debt() == 0:
				if int(Game.s.cups.get("valley", 0)) > 0: await _ending()
				else: await say("vera", "Всё, ни монеты долга! А Кубок долины бабушка так и не выиграла. Может, у вас получится?")
				return
			await say("vera", PAID[int(Game.s.debt_paid) - 1]); await say("vera", "Записала. Осталось %d. Спешить некуда." % Game.debt_left()); return
		Game.s.flags["debt_ask"] = int(Game.s.day) # сегодня больше не напоминаем
		await say("vera", "И правильно, без спешки.")
	if await main.tales.vera(): return
	if Game.quest("apples") == 0:
		var r: int = await say("vera", "Выручишь? Для пирогов нужно пять яблок. Сад к западу от твоего ранчо, деревья ничьи, тряси смело.", ["Привезу", "Не сейчас"])
		if r == 0: Game.set_quest("apples", 1)
		return
	if Game.quest("apples") == 1:
		if Game.take("apple", 5): await say("vera", "Какие румяные! Держи монеты и мешочек семян, это тыква. Растёт дольше, зато какая."); Game.earn(40); Game.give("seed_pumpkin", 3); Game.set_quest("apples", 2)
		elif not await _errand("vera"): await say("vera", "Пять яблок, и будет пирог. Сад к западу от ранчо.")
		return
	if Game.quest("sun") == 0:
		var r: int = await say("vera", "Скоро ярмарка, а ипподром серый, как тряпка. Вырастишь три подсолнуха? Украсим ворота.", ["Выращу", "Подумаю"])
		if r == 0: Game.set_quest("sun", 1); if Game.count("sunflower") < 3: Game.give("seed_sunflower", 1)
		return
	if Game.quest("sun") == 1:
		if Game.take("sunflower", 3): await say("vera", "Три маленьких солнца! Съезди потом к ипподрому, не узнаешь."); Game.earn(60); Game.set_quest("sun", 2); main.world.set_built("fair", true)
		elif not await _errand("vera"): await say("vera", _sun_line())
		return
	if await _errand("vera"): return
	if await main.valley.offer("vera"): return
	await say("vera", ["Морковь сладкая у тебя выходит. Приноси, куплю всё.", "Если лошадь грустит, дай ей пшена. Проверено.", "Видела, как вы неслись по мосту. Красота."].pick_random())
func _sun_line() -> String:
	var n := 0
	for p in Game.s.plots: if p.st == "plant" and p.crop == "sunflower": n += 1
	if Game.count("sunflower") > 0: return "Уже %d из трёх! Ворота ждут." % Game.count("sunflower")
	if n > 0: return ["Подрастают? Поливай, и через пару дней распустятся.", "Я уже придумала, куда их вешать. Над самыми воротами."].pick_random()
	return "Подсолнухам нужны два дня и вода. Семена есть в лавке."
func _ending() -> void: # долг закрыт: две карточки и приглашение на Большую скачку
	await say("vera", "Всё. Ни монеты долга. Ранчо твоё, %s, от крыльца до реки." % Game.s.me.name)
	await main.ui.fade(1, 1.2); Game.set_flag("ending")
	await main.ui.ending("debt"); await main.ui.fade(0, 1.2); await _invite()
func _invite() -> void:
	await say("vera", "Погоди, не убегай. Разбирала я старые бумаги и нашла вот это.")
	await say("vera", "Есть у нас ещё одна скачка, самая старая. Не по кругу, а через всю долину: деревня, мост, сад, дикий луг и холм. Большая скачка.")
	await say("", "Список участников. Бумага мягкая, как ткань. В одной строчке знакомый почерк, а время рядом так и не вписано. На полях карандашом нарисован жеребёнок.")
	await say("vera", "Я ниже твоё имя вписала. Карандашом. Обведёшь, когда будешь %s." % g("готова", "готов"))
	Game.set_flag("grand_ask"); Sound.play("quest_done"); Game.touch()
# --- Большая скачка и финал ---
const KINDS := {"herd": "Большой табун", "garden": "Цветущий сад", "cups": "Полка кубков", "folk": "Добрые соседи"}
func style() -> String: # какой вышла история: по тому, чем занимались больше
	var b := 0
	for x in ["compost", "hens", "hives", "mill", "scarecrow", "flowers"]: if Game.built(x): b += 1
	var r := {"folk": .15 + int(Game.s.get("done_errands", 0)) / 14.0, "herd": (Game.s.horses.size() - 1) / 5.0, "garden": int(Game.s.flags.get("n_harvest", 0)) / 90.0 + b / 9.0, "cups": int(Game.s.flags.get("n_wins", 4)) / 12.0}
	var best := "folk"
	for k in r: if r[k] > r[best]: best = k
	return best
func _after_grand(place: int) -> void:
	if place > 1:
		await say("maya", [g("Ты почти сделала это. А я ног не чую.", "Ты почти сделал это. А я ног не чую."), "Долина длинная. Не трать силы до моста, а морковки на трассе лежат не просто так.", "До вечера ещё есть время. Отдышимся и попробуем снова?", "На холме все устают. Вот там и нужен последний рывок."].pick_random()); main.talking = false; return
	if not Game.flag("grand_done"): await say("maya", "Я... подожди, отдышусь. Ты понимаешь, что сейчас было? Вся долина бежала следом! Едем к тебе, все уже там."); await finale(); return
	var k := style()
	if Game.flag("end_" + k): await say("maya", ["Опять через всю долину, и опять впереди ты. Мне начинает нравиться твоя спина.", "Каждый раз думаю, что знаю дорогу. А потом закат, и всё по-другому."].pick_random()); main.talking = false; return
	if await say("maya", "И снова первое место! Все опять собираются у твоего крыльца. Кажется, вечер будет другой, не как в тот раз.", ["Поехали к ним", "В другой раз"]) == 0: await finale()
	else: main.talking = false
func finale() -> void: # вечер у крыльца, потом карточки
	main.talking = true; var k := style(); await main.ui.fade(1, 1.0); main.paused = false; Game.sun_goal = .9; Game.sun = .9; main._sun(.9); main.update_music()
	var at := Layout.HOUSE + Vector2(0, 11.4); var pl: Player = main.player; var rode: HorseActor = pl.horse
	if rode: pl.dismount(); await main.get_tree().process_frame
	pl.busy = 0; pl.speed = 0; pl.place(Obstacles.solve(at, .4)); pl.yaw = PI - .5; pl.rotation.y = pl.yaw
	var n := 0; var fav: HorseActor = rode if rode else main.active(); var order := [fav]
	for id in main.horses: if main.horses[id] != fav: order.append(main.horses[id])
	for a in order: a.data["dirt"] = 0.0; a.soil = 0.0; a._coat = [] # к вечеру всех начистили
	for a in order:
		if n > 6: break
		a.speed = 0; a.air = 0; a.vy = 0; a.one_shot = 0; a.mode = "still"; a.place(Obstacles.solve(at + [Vector2(2.5, .1), Vector2(-5.4, -1.6), Vector2(6.3, -2.6), Vector2(-7.4, -4.4), Vector2(8.6, -.6), Vector2(-8.6, .6), Vector2(6.6, 1.8)][n], .7)); var v: Vector2 = at + Vector2(0, -1) - a.pos2(); a.yaw = atan2(v.x, v.y); a.clip("idle"); n += 1
	var who := {"vera": Vector2(-.6, -4.0), "arkhip": Vector2(-2.6, -3.4), "maya": Vector2(1.5, -3.6), "leva": Vector2(-2.7, -1.5)}; var home := {}
	for id in who: var p: Npc = main.npcs[id]; home[id] = p.pos2(); p.place(Obstacles.solve(at + who[id], .3)); p.face(pl.pos2()); p.stand()
	var dog = main.npcs.get("dog")
	if dog and not Game.s.dog.is_empty(): dog.place(Obstacles.solve(at + Vector2(-1.2, -.5), .3))
	main._look = pl.wpos() + Vector3(0, .9, 0); main._shot = 0; main._shot_t = 0
	await main.get_tree().create_timer(.5).timeout; await main.ui.fade(0, 1.4); main.confetti(pl.wpos()); Sound.play("crowd_cheer_soft", -6)
	await say("leva", "А я бежал рядом! Ну, до моста. Дальше у меня шнурок развязался.")
	await say("arkhip", "Время я сам записал. В ту самую строчку. Ровно вышло, рука не дрогнула. Почти.")
	await say("vera", "Чай на всех. И не спорь, сегодня никто никуда не торопится.")
	await say("", {"herd": "Из темноты отзывается табун: один голос, второй, и вот уже вся поляна.", "garden": "Пахнет яблоками и политой землёй. Кажется, даже грядки прислушались.", "cups": "Кубки на полке ловят последний свет, и по стене бегут зайчики.", "folk": "На перилах чашки стоят в ряд. Кто-то уже режет пирог, кто-то ищет, где ещё присесть."}[k])
	await say("", "Одна чашка так и осталась на ступеньке, у самых перил. Чай в ней почему-то дольше всех не остывал.")
	await main.ui.fade(1, 1.4); Game.set_flag("grand_done"); Game.set_flag("end_" + k); Game.touch()
	for id in home: var p: Npc = main.npcs[id]; p.mode = "home"; p.place(home[id])
	await main.ui.ending(k); await main.ui.fade(0, 1.4)
	main.talking = false
func _arkhip() -> void:
	if not "saddle_simple" in Game.s.tack:
		if best_level() < 2: await say("arkhip", "Без седла катаешься? Смело. Подружитесь сначала, а седло я приготовлю. Нужен второй уровень."); return
		await say("arkhip", "Вижу, поладили. Держи, это седло твоей бабушки. Лошади у неё не было, а седло было. На вырост, говорит. Двадцать лет его берегу.")
		Game.s.tack.append("saddle_simple"); if not "bridle_simple" in Game.s.tack: Game.s.tack.append("bridle_simple")
		var h := Game.horse(int(Game.s.active))
		if int(h.level) < 2:
			for x in Game.s.horses:
				if int(x.level) >= 2: h = x
		Game.set_look(int(h.id), {"saddle": Game.TACK.saddle_simple.v, "bridle": "simple"}); Sound.play("quest_done"); Game.touch()
		await say("arkhip", "Теперь галопом хоть до скал. На третьем уровне приходи за подковами, без них на скачки не пустят."); return
	if await main.tales.arkhip(): return
	if Game.quest("fence") == 0:
		var r: int = await say("arkhip", "Забор у двора завалился в трёх местах, а спина уже не та. Поможешь? По доске на пролёт.", ["Помогу", "Позже"])
		if r == 0: Game.set_quest("fence", 1); Game.give("boards", 1)
		return
	if Game.quest("fence") == 1:
		if _fixed() >= 3: await say("arkhip", "Стоит как новый! Вот монеты. И попона, она тебе нужнее."); Game.earn(55); if not "blanket_blue" in Game.s.tack: Game.s.tack.append("blanket_blue")
		else:
			if not await _errand("arkhip"): await say("arkhip", "Осталось пролётов: %d. Доски есть у Веры." % (3 - _fixed()))
			return
		Game.set_quest("fence", 2); return
	if Game.s.wild.size() > 0 and not Game.flag("tip_wild"):
		Game.set_flag("tip_wild"); await say("arkhip", "На северо-западном лугу ходит дикий табун. Подъедешь верхом, убегут. Иди пешком: шаг, замри, шаг. И угощение в руке, у каждой своё любимое."); await say("arkhip", "Мои лошади спокойные, обычные. А у диких бывает талант. Приручать дольше, зато такую не купишь."); return
	if await _errand("arkhip"): return
	if await main.valley.offer("arkhip"): return
	await say("arkhip", ["Лошадь растёт от дел: катай, прыгай, чисти.", "Дикие приходят на луг по одной. Утром выгляни, вдруг кто новый.", "Перед барьером не дёргай. Прыгай, когда он у самых копыт.", "Хорошая лошадь сама знает дорогу домой. Свистни, придёт."].pick_random())
func _leva() -> void:
	if Game.quest("goat") == 0:
		var r: int = await say("leva", "Пуговка сбежала! Это моя козочка. Она на северном лугу, думает, что мы играем. Поймаешь? Только ласково!", ["Поймаю", "Чуть позже"])
		if r == 0: Game.set_quest("goat", 1)
		return
	if Game.quest("goat") == 1:
		if goat and goat.mode == "follow" and goat.pos2().distance_to(Layout.LEVA) < 14:
			goat.mode = "home"; goat.home = Layout.LEVA + Vector2(4, 3); await say("leva", "Пуговка! Ух, ты %s! Вот, это я копил, бери половину." % g("лучшая", "лучший")); Game.earn(45); Game.set_quest("goat", 2)
		elif not await _errand("leva"): await say("leva", "Она на лугу, на севере. Подойди и помани её три раза, она сдастся.")
		return
	if Game.s.dog.is_empty() and Game.s.coins >= 30 and int(Game.s.flags.get("dog_ask", 0)) != int(Game.s.day):
		main.dog_actor()
		var r: int = await say("leva", "А у нас щенок подрос. Мама говорит, ему нужен большой двор. За 30 монет отдам с ошейником!", ["Забрать домой", "Подумаю"])
		if r == 0:
			if Game.pay(30):
				Game.s.dog = {"name": "Бублик", "petted": false, "fed": false}; Game.touch(); main.npcs.dog.mode = "follow"; Sound.play("bark"); main.hearts(main.npcs.dog.position + Vector3(0, 1, 0), 8); Game.deed(.06); Game.add_xp(int(Game.s.active), 15)
				await say("leva", "Его зовут Бублик. Он любит косточки и когда чешут за ухом."); if not Game.built("doghouse"): Game.toast.emit("Бублику пригодится будка. Чертёж уже на щите", "doghouse")
			return
		Game.s.flags["dog_ask"] = int(Game.s.day); await say("leva", "Он подождёт. Он вообще терпеливый, только тапки ест.")
		return
	if await _errand("leva"): return
	if await main.valley.offer("leva"): return
	await say("leva", ["Я вырасту и тоже буду на скачках!", "А Бублик меня помнит?" if not Game.s.dog.is_empty() else "У нас щенок скучает. Приходи за ним, 30 монет, и он твой!", "Если потрясти яблоню, падает три яблока. Я считал."].pick_random())
func _maya() -> void:
	if not Game.flag("met_maya"):
		Game.set_flag("met_maya"); await say("maya", "О, внучка с того самого ранчо!" if Game.s.me.sex == "girl" else "О, внук с того самого ранчо!")
		await say("maya", "Я Майя. Три кубка: деревенский, речной и долины. На трассе только мы, лошади и барьеры. Нужны седло и подковы.")
		await say("maya", "Shift прибавляет ходу: жми на прямых и отпускай, чтобы лошадь отдышалась. А чистый прыжок у самого барьера возвращает силы.")
		await say("maya", "Скачки у нас раз в три дня, а твои первые начнутся, когда скажешь. В остальные дни трасса свободна, тренируйся сколько хочешь."); return
	if await _errand("maya"): return
	if await main.valley.offer("maya"): return
	await say("maya", ["Моя Метель сегодня в духе. Берегись!", "Красиво идёт твоя лошадь. Что ты ей даёшь, пшено?", "Проиграть тебе не стыдно. Но я не собираюсь."].pick_random())
func _dog() -> void: await _dog_pet()
