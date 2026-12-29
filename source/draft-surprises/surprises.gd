class_name Surprises extends Node
# Сюрпризы дня: иногда утром случается что-то маленькое и хорошее. Не успеешь, ничего страшного: оно само уладится к вечеру.
var main
var busy := false
var nodes := {}      # модели сегодняшнего сюрприза
var trail := []      # дорожка следов для утят
var _box: Node3D
const FAR := Vector2(9999, 9999)
const ALL := ["wash", "lamb", "hunt", "letter", "ducks", "buns", "wagon", "rain", "stars", "hedgehog", "wings"]
const MORNING := {
	"wash": "Ветер ночью играл с бельём и разнёс его по двору", "lamb": "Кто-то кудрявый стоит у ворот и очень удивлён", "hunt": "На крыльце записка печатными буквами: «ИЩИ КАМУШКИ. ЛЁВА»",
	"letter": "Флажок на почтовом ящике поднят", "ducks": "По двору идут утята. Кажется, они свернули не туда", "buns": "На крыльце корзинка под полотенцем, и она тёплая",
	"wagon": "У ворот стоит повозка. А хозяина не видно", "rain": "Ночью прошёл дождь и сам полил грядки. Над прудом что-то светится", "stars": "Лёва говорит, сегодня вечером будут падать звёзды",
	"hedgehog": "У грядок кто-то топает. Очень маленький и очень серьёзный", "wings": "За ранчо, на северной тропе, сегодня столько бабочек, что трава шевелится"}
const LINE := Vector2(-22.5, -14.5)
const WASH := [Vector2(-4, -1), Vector2(6.4, 13.2), Vector2(-18.6, 5.8), Vector2(4.6, -10.4), Vector2(-3.2, 19.4)]
const STONES := [Vector2(-9, -9.6), Vector2(-1.2, -7.2), Vector2(12.4, -7.8), Vector2(-20.6, -6.6), Vector2(1.8, 24.8), Vector2(-3.6, 15.4), Vector2(-16.8, 16.6), Vector2(12.6, 5.4), Vector2(18.6, -10.2), Vector2(-26, 3.4), Vector2(9.4, 20.6), Vector2(-18.4, -16.4)]
const POND_IN := Vector2(-28, 53)
const WAGON := Vector2(10.2, 25.0)
const RAINBOW := Vector2(-28, 51)
const HOG := Vector2(-3.4, 12.4)
const WINGS := Vector2(-9, -37)
const STAR := Vector2(2.4, 9.6)
const LAMB := Vector2(-3.6, 26.4)
const FOLD := Layout.LEVA + Vector2(4.5, -3)
const LETTERS := [
	["vera", "«Проверяла новый рецепт. Получилось странно, но очень вкусно. Муку прикладываю, рецепт нет: я его забыла. Вера»", {"flour": 2, "egg": 2}],
	["arkhip", "«Подкова старая, а удача в ней ещё есть, я проверял. Повесь рожками вверх. Архип»", {"carrot": 3}],
	["maya", "«Видела вас вчера на дороге. Красиво идёте! Это вам обоим, но больше лошади. Майя»", {"cookie": 3}],
	["leva", "«ЭТО СЕМИЧКА. ОНА САМАЯ БОЛЬШАЯ ИЗ ВСЕХ МОИХ. НЕ ЕШ. ПОСАДИ. ЛЁВА»", {"seed_sunflower": 4}],
	["", "На конверте нет имени. Внутри засушенный василёк и строчка: «Хорошо, что в этом доме снова горит свет».", {"honey": 1}]]
const BUNS := {"leva": "Булочка! Ещё тёплая! Я съем половину сейчас, а половину тоже сейчас.", "arkhip": "Хм. С корицей. Скажи Вере, что я не заметил, как она кончилась.", "maya": "Ой, спасибо! Делим на троих: мне, моей лошади и твоей. Своей скажи сама."}
const WISH := ["Пусть здесь всегда будет хорошо", "Пусть все найдут дорогу домой", "Не скажу, а то не сбудется"]
const PRICE := {"boards": 3, "honey": 24, "seed_pumpkin": 5, "flour": 4, "wool": 6}

func d() -> Dictionary: return Game.s.get("surp", {})
func today_id() -> String: return String(d().get("id", "")) if int(d().get("day", 0)) == int(Game.s.get("day", 1)) and not d().get("done", false) else ""
func got() -> Array: return Array(d().get("k", [])).map(func(x): return int(x) if x is float else x)
func add(k: Variant) -> void: var a := got(); a.append(k); d()["k"] = a; Game.touch(); sync()
func finish() -> void: d()["done"] = true; Game.deed(.03); Sound.play("quest_done", -8); Game.touch(); sync.call_deferred()
func say(w: String, t: String, c := []) -> int: return await main.valley.say(w, t, c)
func _v(p: Vector2, up := 0.0) -> Vector3: return Vector3(p.x, main.world.height(p.x, p.y) + up, p.y)

func setup(m) -> void:
	main = m; Game.day_started.connect(func(_n): roll(); sync())
func reset() -> void: busy = false; sync()
func fits(id: String) -> bool:
	match id:
		"buns": return Game.flag("met_maya") and Game.flag("m_vera") and int(Game.s.day) > 4
		"hunt", "lamb", "stars": return int(Game.s.day) > 3
		"hedgehog": return Game.count("apple") > 0
		"rain": return Game.s.plots.any(func(p): return p.st == "plant")
		"letter": return Game.flag("m_vera")
	return true
func roll(force := "") -> void: # что случится сегодня
	var o := d(); var was: Array = o.get("was", []); var day := int(Game.s.day)
	if o.get("hog", false) and force == "": Game.give("seed_sunflower", 2, true); Game.give("berry", 3, true); Game.find_line = "У порога горка семечек и ягод, сложено очень аккуратно. Ёжик заходил"; o["hog"] = false
	var id := force
	if id == "" and day > 2 and Game.flag("m_plant") and Game.quest("fire") != 1 and Game.find_line == "" and (randf() < .6 or day - int(o.get("last", 0)) > 2):
		var pool := ALL.filter(func(x): return not x in was.slice(-6) and fits(x)); if pool.size() > 0: id = pool.pick_random()
	if id == "": o["id"] = ""; Game.s["surp"] = o; return
	was.append(id); Game.s["surp"] = {"day": day, "last": day, "id": id, "k": [], "done": false, "was": was.slice(-8), "hog": o.get("hog", false), "post": int(o.get("post", 0))}
	if id == "rain": for i in Game.s.plots.size(): var p: Dictionary = Game.s.plots[i]; if p.st == "plant": p.wet = true; Game.plot_changed.emit(i)
func morning_line() -> String: return MORNING.get(today_id(), "")

# ---------- что видно ----------
func _stones() -> Array:
	var r := RandomNumberGenerator.new(); r.seed = int(Game.s.day) * 131 + 7; var a := STONES.duplicate(); var o := []
	while o.size() < 5: o.append(a.pop_at(r.randi() % a.size()))
	return o
func sync() -> void:
	for k in nodes: if is_instance_valid(nodes[k]): nodes[k].queue_free()
	nodes.clear(); trail.clear()
	if Game.s.is_empty(): return
	var id := today_id(); var g := got()
	match id:
		"wash": for k in WASH.size(): if not k in g: _put("w%d" % k, _cloth(k), Obstacles.solve(WASH[k], .5), .05, k * 1.3)
		"hunt": for k in 5: if not k in g: _put("s%d" % k, _stone(k), Obstacles.solve(_stones()[k], .35), .0, k)
		"lamb":
			var l := Npc.new(); main.add_child(l); var s := Env.make("sheep"); s.scale = Vector3.ONE * .62; l.setup(main, "lamb", Obstacles.solve(LAMB, .4), s, false); l.mode = "follow" if 1 in g else "still"; l.walk_ref = 1.0; l.run_ref = 3.0; nodes["lamb"] = l
		"ducks":
			for k in 6:
				var n := Node3D.new(); var m := Env.make("duck"); m.scale = Vector3.ONE * (1.0 if k == 0 else .55); n.add_child(m); main.world.add_child(n); var p := Vector2(1.6, 6.8) + Vector2(cos(k * 1.1), sin(k * 1.1)) * (.2 + .32 * k); n.position = _v(p); n.rotation.y = k * 1.7
				var ap = m.find_children("*", "AnimationPlayer", true, false); n.set_meta("ap", ap[0] if ap.size() > 0 else null); nodes["d%d" % k] = n
		"buns": if not "take" in g: _put("basket", _basket(), Layout.HOUSE + Vector2(1.9, 5.7), .0, .3)
		"wagon":
			_put("wagon", Env.make("wagon"), WAGON, 0, .5); _put("tent", Env.make("baskets"), WAGON + Vector2(1.9, 1.5)); _put("lamp", Env.make("crate"), WAGON + Vector2(-1.7, 1.7), 0, .4)
			var tin := Node3D.new(); Yard.part(tin, Yard.tube(.12, .11, .2, 16), Vector3(0, .1, 0), Yard.mat("Metal", "c9803f")); _put("tin", tin, WAGON + Vector2(-1.7, 1.7), .72)
		"rain": _put("bow", _rainbow(), RAINBOW, -.7)
		"hedgehog": _put("hog", _hedgehog(), HOG, 0, -.9)
		"wings":
			for k in 16: var b := Env.make("butterfly") if Env.has("butterfly") else Node3D.new(); b.scale = Vector3.ONE * 1.5; main.world.add_child(b); nodes["b%d" % k] = b
	Obstacles.enable("surp_wagon", id == "wagon")
func _put(k: String, n: Node3D, p: Vector2, up := 0.0, yaw := 0.0) -> void: main.world.add_child(n); n.position = _v(p, up); n.rotation.y = yaw; nodes[k] = n
func _cloth(k: int) -> Node3D: # простынка прилегла на траву складками
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 12
	var f := func(i: int, j: int) -> Vector3: var x := i / float(n) - .5; var z := j / float(n) - .5; return Vector3(x * 1.25 + .06 * sin(z * 7 + k), .06 + .07 * sin(x * 9 + k * 2.0) * cos(z * 6 + k) + .16 * exp(-(pow(x - .12, 2) + pow(z + .1, 2)) * 22), z * 1.0 + .07 * sin(x * 6))
	for i in n: for j in n: for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]: st.set_uv(Vector2(i + q[0], j + q[1]) / n); st.add_vertex(f.call(i + q[0], j + q[1]))
	st.generate_normals(); var o := Node3D.new(); Yard.part(o, st.commit(), Vector3.ZERO, Yard.mat("Cloth", ["f3ead6", "8fb4c9", "e6b4a6", "f0d79a", "b9c99a"][k])); return o
func _stone(k: int) -> Node3D:
	var o := Node3D.new(); var c: String = ["d9604f", "4f8fc0", "e9b73c", "7ba05b", "a57cc0"][k]
	Yard.part(o, Yard.ball(.17, .2), Vector3(0, .09, 0), Yard.mat("Paint", c), Vector3(0, .5, 0), Vector3(1.15, 1, .95))
	for q in [-1, 1]: Yard.part(o, Yard.ball(.018), Vector3(q * .055, .165, .085), Yard.mat("Paint", "2f2620"))
	Yard.part(o, Yard.box(.075, .012, .012), Vector3(0, .13, .135), Yard.mat("Paint", "2f2620")); return o
func _basket() -> Node3D:
	var o := Node3D.new(); Yard.part(o, Yard.tube(.30, .24, .26, 18), Vector3(0, .13, 0), Yard.mat("Hay", "b98348"))
	for k in 3: Yard.part(o, Yard.ball(.12, .16), Vector3(cos(k * 2.1) * .12, .29, sin(k * 2.1) * .12), Yard.mat("Paint", "d8964f"))
	Yard.part(o, Yard.box(.34, .02, .3), Vector3(.12, .33, -.06), Yard.mat("Cloth", "d4574a"), Vector3(.12, .5, -.2)); return o
func _hedgehog() -> Node3D:
	var o := Node3D.new(); var body := Yard.mat("Fur", "8a6a50"); var face := Yard.mat("Paint", "e3c49a"); var dark := Yard.mat("Paint", "2f2620")
	Yard.part(o, Yard.ball(.20, .34), Vector3(0, .17, -.02), body, Vector3.ZERO, Vector3(1, 1, 1.2)); Yard.part(o, Yard.ball(.115, .19), Vector3(0, .13, .22), face, Vector3.ZERO, Vector3(1, 1, 1.25)); Yard.part(o, Yard.ball(.028), Vector3(0, .145, .372), dark)
	for q in [-1, 1]: Yard.part(o, Yard.ball(.02), Vector3(q * .055, .185, .305), dark); Yard.part(o, Yard.ball(.04), Vector3(q * .085, .24, .19), face); Yard.part(o, Yard.ball(.035, .05), Vector3(q * .09, .02, .14), face); Yard.part(o, Yard.ball(.035, .05), Vector3(q * .1, .02, -.12), face)
	for k in 90: # иголки
		var y := 1.0 - k / 90.0 * 1.15; var a := k * 2.39996; var r := sqrt(maxf(0, 1 - y * y)); var dir := Vector3(cos(a) * r, y, sin(a) * r); if dir.z > .62: continue
		var s := Yard.part(o, Yard.tube(.002, .017, .12, 5), Vector3(0, .17, -.02) + dir * Vector3(.2, .17, .24), Yard.mat("Bark", "5d4636" if k % 3 else "c9a77c")); s.basis = Basis(Quaternion(Vector3.UP, (dir + Vector3(0, .1, -.55)).normalized()))
	o.scale = Vector3.ONE * 1.35; return o
func _rainbow() -> Node3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var cols := ["e2604f", "ee9a48", "f3cf57", "86b96a", "5b9fc4", "8a7fc0"]
	for b in cols.size():
		var r1 := 8.6 - b * .34; var r0 := r1 - .36
		for i in 48:
			for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var a: float = (i + q[0]) / 48.0 * PI; var r: float = r1 if q[1] else r0; var c := Color(cols[b]).srgb_to_linear(); c.a = .62 * smoothstep(0, .35, sin(a)); st.set_color(c); st.add_vertex(Vector3(cos(a) * r, sin(a) * r, 0))
	var o := Node3D.new(); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var i := MeshInstance3D.new(); i.mesh = st.commit(); i.material_override = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.add_child(i); return o

# ---------- список дел ----------
func tracker() -> Array:
	var g := got(); var n := g.size()
	match today_id():
		"wash": return [{"t": "Собери бельё: %d из 5" % n, "h": "Ветер разнёс его по двору", "p": null}] if n < 5 else [{"t": "Развесь бельё", "h": "Верёвка за домом", "p": LINE}]
		"hunt": return [{"t": "Камушки Лёвы: %d из 5" % n, "h": "Все спрятаны во дворе и у забора", "p": null}]
		"lamb": return [{"t": "Проводи ягнёнка к Лёве", "h": "Иди не спеша, он догонит", "p": FOLD} if 1 in g else {"t": "Удивлённый ягнёнок", "h": "Стоит у ворот", "p": LAMB}]
		"letter": return [{"t": "Загляни в почтовый ящик", "h": "У ворот, флажок поднят", "p": Vector2(3.6, 24.6)}]
		"ducks": return [{"t": "Проводи утят к пруду", "h": "Они идут за тобой гуськом. На юг, за дорогу", "p": POND_IN} if 1 in g else {"t": "Утята заблудились", "h": "Они топчутся у колодца", "p": Vector2(1.6, 6.8)}]
		"buns":
			if not "take" in g: return [{"t": "Корзинка на крыльце", "h": "И записка от Веры", "p": Layout.HOUSE + Vector2(1.9, 6.2)}]
			var left := BUNS.keys().filter(func(x): return not x in g); return [{"t": "Тёплые булочки: %d из 3" % (n - 1), "h": "Ещё не угостили: %s" % ", ".join(left.map(func(x): return {"leva": "Лёву", "arkhip": "Архипа", "maya": "Майю"}[x])), "p": main.npcs[left[0]].pos2() if main.npcs.has(left[0]) else null}] if left.size() > 0 else []
		"wagon": return [{"t": "Повозка без хозяина", "h": "Стоит у ворот до вечера", "p": WAGON}]
		"rain": return [{"t": "Радуга над прудом", "h": "Успей под неё встать", "p": RAINBOW + Vector2(7.2, 4)}]
		"stars": return [{"t": "Ночь падающих звёзд", "h": "Плед расстелен во дворе" if Game.is_evening() else "Когда стемнеет, выйди во двор", "p": STAR}]
		"hedgehog": return [{"t": "Кто-то топает у грядок", "h": "Кажется, он любит яблоки", "p": HOG}]
		"wings": return [{"t": "Утро бабочек", "h": "На северной тропе за ранчо", "p": WINGS}]
	return []

# ---------- что можно сделать ----------
func _at(id: String, p: Callable, r: float, y: float, t: String, acts: Callable, foot := true) -> void:
	main.spot(func(): return p.call() if today_id() == id else FAR, r, y, func(): return t, func(): return [] if busy or main.talking or (foot and main.player.horse) else acts.call())
func add_spots() -> void:
	for k in WASH.size(): _at("wash", func(): return Obstacles.solve(WASH[k], .5) if not k in got() else FAR, 1.8, .9, "Бельё", func(): return [["act1", "Поднять", func(): _pick(WASH[k], "w%d" % k, k, "pet_soft")]])
	_at("wash", func(): return LINE + Vector2(.6, 1.4) if got().size() >= 5 else FAR, 3.0, 1.9, "Верёвка", func(): return [["act1", "Развесить", _hang]])
	for k in 5: _at("hunt", func(): return Obstacles.solve(_stones()[k], .35) if not k in got() else FAR, 1.5, .7, "Что-то яркое", func(): return [["act1", "Поднять", func(): _found(k)]])
	_at("lamb", func(): return nodes.lamb.pos2() if nodes.has("lamb") and not 1 in got() else FAR, 2.4, 1.2, "Удивлённый ягнёнок", func(): return [["act1", "Погладить", _lamb]])
	_at("letter", func(): return Vector2(3.6, 24.6), 2.3, 1.6, "Почтовый ящик", func(): return [["act1", "Достать письмо", _letter]])
	_at("ducks", func(): return Vector2(1.6, 6.8) if not 1 in got() else FAR, 3.2, .9, "Утята", func(): return [["act1", "Позвать за собой", _ducks]], false)
	_at("buns", func(): return Layout.HOUSE + Vector2(1.9, 6.2) if not "take" in got() else FAR, 1.8, 1.1, "Корзинка от Веры", func(): return [["act1", "Заглянуть", _buns]])
	_at("wagon", func(): return WAGON + Vector2(-.4, 2.0), 3.0, 1.9, "Повозка без хозяина", _wagon_acts)
	_at("rain", func(): return RAINBOW + Vector2(7.2, 4), 5.0, 1.8, "Под радугой", func(): return [["act1", "Посмотреть вверх", _bow]], false)
	_at("stars", func(): return STAR if Game.is_evening() else FAR, 2.6, 1.0, "Плед на траве", func(): return [["act1", "Смотреть на звёзды", _stars]])
	_at("hedgehog", func(): return HOG, 2.2, .9, "Ёжик", func(): return [["act1", "Угостить яблоком", _hog]] if Game.count("apple") > 0 else [["act1", "Поздороваться", func(): Game.toast.emit("Он посмотрел на твои руки. Яблока в них нет", "apple")]])
	_at("wings", func(): return WINGS, 6.0, 1.6, "Бабочки", func(): return [["act1", "Замереть", _wings]], false)
func _pick(p: Vector2, node: String, k: Variant, snd: String) -> void:
	busy = true; var c := Chores.new(main); await c.approach(Obstacles.solve(p, .4), .6)
	await c.move("pickup", 1.0, 1.4, [[.7, func(): Sound.play("harvest_pop", -6); if nodes.has(node): nodes[node].visible = false]]); busy = false; add(k)
	if snd == "pet_soft" and got().size() >= 5: Game.toast.emit("Всё собрано. Верёвка за домом", "check")
func _hang() -> void:
	busy = true; var c := Chores.new(main); await c.move("give", 1.0, 1.5, [[.6, func(): Sound.play("harvest_pop", -4); main.sparkle(_v(LINE, 1.6))]]); busy = false
	main.talking = true; await say("", "Простыни надулись, как паруса. Дом чуть-чуть поплыл и вернулся на место."); main.talking = false; Game.give("wool", 1); Game.earn(15); finish()
func _found(k: int) -> void:
	await _pick(_stones()[k], "s%d" % k, k, "")
	var n := got().size()
	if n < 5: Game.toast.emit(["Камушек с улыбкой. Есть!", "Ещё один. Этот хмурый", "Три! Лёва старался", "Остался последний"][n - 1], "star"); return
	main.talking = true; await say("", "Пять камушков, пять разных лиц. На дне последнего нацарапано: «ЭТО ТЫ. ЭТО Я. ЭТО ВЕРА. ЭТО АРХИП. А ЭТО ЛОШАДЬ»."); main.talking = false; Game.give("apple", 4); Game.earn(18); finish()
func _lamb() -> void:
	busy = true; var l: Npc = nodes.lamb; main.player.busy = .2; var c := Chores.new(main); await c.approach(l.pos2(), .9); await c.move("give", 1.0, 1.6, [[.4, func(): Sound.play("scratch"); Sound.notes(-6); main.hearts(l.position + Vector3(0, .9, 0), 5)]]); busy = false
	main.talking = true; await say("", "Мягкий, как облако. На шее ленточка, а на ленточке печатными буквами: «ПОДУШКА. ЕСЛИ НАШЛИ, Я У ЛЁВЫ»."); main.talking = false; d()["k"] = [1]; Game.touch(); l.mode = "follow"
func _ducks() -> void: d()["k"] = [1]; Game.touch(); Sound.play("harvest_pop", -8); Game.toast.emit("Мама-утка посовещалась с детьми. Идут!", "heart"); trail = [main.player.pos2()]
func _letter() -> void:
	busy = true; var c := Chores.new(main); await c.move("give", 1.0, 1.4, [[.6, func(): Sound.play("page_turn")]]); busy = false
	var i := int(d().get("post", 0)) % LETTERS.size(); d()["post"] = i + 1; var l: Array = LETTERS[i]
	main.talking = true; await say("", l[1]); main.talking = false; for it in l[2]: Game.give(it, l[2][it])
	finish()
func _buns() -> void:
	main.talking = true; await say("", "«Напекла лишнего, рука сама. Одну тебе, а три отнеси Лёве, Архипу и Майе, пока тёплые. Вера»"); await say("", "Твоя с корицей. Была."); main.talking = false; add("take")
func talk(id: String) -> bool: # угостить соседа булочкой
	if today_id() != "buns" or not "take" in got() or id in got() or not BUNS.has(id): return false
	Sound.play("heart"); main.hearts(main.npcs[id].position + Vector3(0, 2.1, 0), 5); await say(id, BUNS[id].replace("скажи сама", "скажи [сама|сам]")); add(id)
	if got().size() >= 4: Game.toast.emit("Все булочки нашли своих", "heart"); Game.earn(24); Game.give("cookie", 2); finish()
	return true
func _offers() -> Array:
	var r := RandomNumberGenerator.new(); r.seed = int(Game.s.day) * 77 + 3; var k := PRICE.keys(); var a := []
	while a.size() < 3: a.append(k.pop_at(r.randi() % k.size()))
	return a.filter(func(x): return not x in got())
func _wagon_acts() -> Array:
	var a := [["act1", "Прочитать записку", _note]] if not "read" in got() else []
	if a.is_empty(): for it in _offers(): a.append(["act%d" % (a.size() + 1), "%s, %d за %d" % [Game.ITEMS[it].name, 3 if it != "honey" else 1, PRICE[it] * (3 if it != "honey" else 1)], func(): _buy(it)])
	return a
func _note() -> void:
	main.talking = true; await say("", "«Ушёл смотреть на твоих лошадей. Берите, что нравится, монетки в кружку. Если не вернусь, значит, лошади очень хорошие.»"); main.talking = false; add("read")
func _buy(it: String) -> void:
	var n := 3 if it != "honey" else 1
	if not Game.pay(PRICE[it] * n): Game.toast.emit("Монеток пока не хватает. Повозка постоит до вечера", "coin"); return
	Game.give(it, n); main.sparkle(_v(WAGON + Vector2(-1.7, 1.7), 1.0)); add(it)
	if _offers().is_empty(): Game.toast.emit("Кружка звенит. Хозяин помахал из-за забора", "heart"); d()["done"] = true; Game.touch()
func _bow() -> void:
	busy = true; main.talking = true; var pl: Player = main.player; pl.speed = 0; main.ui.hud.visible = false
	var e := RAINBOW + Vector2(4, 17); main.view = {"eye": _v(e, 2.6), "at": Vector3(RAINBOW.x + 1.5, 3.2, RAINBOW.y), "fov": 58}; Sound.notes(-4); await get_tree().create_timer(2.6).timeout; main.ui.hud.visible = true
	await say("", "Говорят, под радугой что-то закопано. Ты смотришь под ноги, а там она, в луже, вся целиком."); main.view = {}; main.talking = false; busy = false
	Game.earn(20); Game.give("seed_pumpkin", 2)
	if pl.horse: Game.add_trust(int(pl.horse.data.id), 5)
	d()["done"] = true; Game.deed(.03); Game.touch() # радуга остаётся до вечера
func _hog() -> void:
	busy = true; var c := Chores.new(main); await c.approach(HOG, .8); await c.move("give", 1.0, 1.7, [[.6, func(): Game.take("apple"); Sound.play("harvest_pop", -8); main.hearts(_v(HOG, .7), 4)]]); busy = false
	main.talking = true; await say("", "Он обошёл яблоко кругом, проверил, настоящее ли, и покатил его к кустам. На полпути вернулся и кивнул."); main.talking = false; d()["hog"] = true; finish()
func _wings() -> void:
	busy = true; main.talking = true; var pl: Player = main.player; pl.speed = 0; main.ui.hud.visible = false; _calm = true; var p := pl.pos2()
	main.view = {"eye": _v(p + Vector2(2.4, 5.6), 2.7), "at": _v(p, 1.35), "fov": 46}; Sound.notes(-6); await get_tree().create_timer(4.5).timeout; main.ui.hud.visible = true
	await say("", "Если не шевелиться, ты для них цветок. Одна села на плечо и сложила крылья, будто закрыла книжку."); main.view = {}; main.talking = false; busy = false; _calm = false
	for h in main.horses.values(): if h.pos2().distance_to(p) < 14: Game.add_trust(int(h.data.id), 6)
	Game.earn(12); d()["done"] = true; Game.deed(.03); Game.touch()
func _stars() -> void:
	busy = true; main.talking = true; await main.ui.fade(1, .6); var pl: Player = main.player; pl.place(STAR); pl.yaw = PI; pl.busy = 999; pl._clip = ""; pl.clip("sit"); main.ui.hud.visible = false
	main.view = {"eye": _v(STAR + Vector2(1.7, 5.4), 1.5), "at": _v(STAR + Vector2(0, -8), 5.4), "fov": 62}; await get_tree().process_frame; main.ui.fade(0, .9)
	for k in 7: _streak(k); await get_tree().create_timer(.55).timeout
	var i: int = await say("", "Одна звезда падает медленнее других. Как будто ждёт.", WISH); await say("", ["Звезда мигнула. Кажется, это было «уже».", "Где-то далеко стукнула калитка. Наверное, ветер.", "Звезда кивнула. Насколько звёзды умеют."][clampi(i, 0, 2)])
	await main.ui.fade(1, .6); main.view = {}; main.ui.hud.visible = true; pl.busy = 0; pl._clip = ""; pl.clip("idle"); main.talking = false; busy = false; main.ui.fade(0, .8)
	Game.toast.emit("Желание загадано", "star"); for h in Game.s.horses: Game.add_trust(int(h.id), 4)
	finish()
func _streak(k: int) -> void: # звезда чертит светлую дугу
	var o := Node3D.new(); main.world.add_child(o); var q := QuadMesh.new(); q.size = Vector2(5.5, .09); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var g := Gradient.new(); g.set_color(0, Color(1, .95, .75, 0)); g.set_color(1, Color(1, .97, .85, 1)); var tx := GradientTexture2D.new(); tx.gradient = g; m.albedo_texture = tx; q.material = m; var i := MeshInstance3D.new(); i.mesh = q; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.add_child(i)
	var h: MeshInstance3D = main.world._halo(); h.scale = Vector3.ONE * .35; h.position.x = 2.7; o.add_child(h)
	o.position = _v(STAR, 0) + Vector3(-24 + fmod(k * 13.7, 34), 24 + fmod(k * 5.3, 9), -46); o.rotation.z = -.42
	var t := o.create_tween(); t.set_parallel(); t.tween_property(o, "position", o.position + Vector3(17, -7.6, 0), 1.5); t.tween_property(m, "albedo_color:a", 0.0, .5).set_delay(1.0); t.tween_property(h, "transparency", 1.0, .4).set_delay(1.1); t.chain().tween_callback(o.queue_free)

# ---------- живое ----------
var _calm := false
func _process(dt: float) -> void:
	if main == null or Game.s.is_empty() or nodes.is_empty(): return
	var pl: Player = main.player; var t := Time.get_ticks_msec() * .001
	if nodes.has("b0"):
		for k in 16:
			var b: Node3D = nodes["b%d" % k]; var c := Vector2(WINGS.x, WINGS.y); var r := 1.4 + fmod(k * 1.7, 4.5)
			if _calm: c = pl.pos2(); r = .55 + .07 * k
			var a := t * (.5 + .05 * (k % 5)) * (1 if k % 2 else -1) + k * 2.1; var p := c + Vector2(cos(a), sin(a * 1.13)) * r; var to := _v(p, .7 + .5 * sin(t * 1.3 + k) + .09 * k); var was := b.position
			b.position = to if was == Vector3.ZERO else was.lerp(to, 1 - exp(-1.8 * dt)); var v := b.position - was; if v.length() > .002: b.rotation.y = atan2(v.x, v.z)
			var w := absf(sin(t * 9 + k * 1.3)); b.scale = Vector3(1.5 * (.35 + .65 * w), 1.5, 1.5)
	if nodes.has("hog"): var h: Node3D = nodes.hog; h.position.y = main.world.height(HOG.x, HOG.y) + .02 * absf(sin(t * 3)); h.rotation.z = .04 * sin(t * 3)
	if nodes.has("bow"): nodes.bow.visible = Game.sun < .8
	if main.paused or main.talking: return
	if nodes.has("lamb") and 1 in got() and nodes.lamb.pos2().distance_to(FOLD) < 7.5: _lamb_home()
	if nodes.has("d0"): _line(dt)
func _lamb_home() -> void:
	nodes.lamb.mode = "still"; main.talking = true; main.hearts(nodes.lamb.position + Vector3(0, 1, 0), 6); await say("leva", "Подушка! Он всегда уходит посмотреть, что за воротами. Потом расскажет мне шёпотом."); main.talking = false; Game.give("wool", 2); Game.earn(18)
	d()["done"] = true; Game.deed(.03); Sound.play("quest_done", -8); Game.touch()
func _line(dt: float) -> void: # утята идут по следам
	var on: bool = 1 in got(); var pp: Vector2 = main.player.pos2()
	if on and (trail.is_empty() or trail[-1].distance_to(pp) > .3): trail.append(pp); if trail.size() > 400: trail.pop_front()
	for k in 6:
		var n: Node3D = nodes["d%d" % k]; var p := Vector2(n.position.x, n.position.z); var clip := "idle"
		if on and trail.size() > 1:
			var i := maxi(0, trail.size() - 1 - int((1.9 + k * .62) / .3)); var to: Vector2 = trail[i]
			for j in range(trail.size() - 1, -1, -1): # далеко отстали: идти к ближайшему месту следа, а не напрямик
				if trail[j].distance_to(p) < 1.2 and j < i: to = trail[mini(i, j + 4)]; break
			var v := to - p
			if v.length() > .18: var sp := clampf(v.length() * 2.2, .6, 6.5); p += v.normalized() * minf(v.length(), sp * dt); n.rotation.y = lerp_angle(n.rotation.y, atan2(v.x, v.y), 1 - exp(-9 * dt)); clip = "walk"
			n.position = _v(p, .04 * absf(sin(t_() * 11 + k)) if clip == "walk" else 0.0)
		else: n.rotation.y += sin(t_() * .7 + k) * .01
		var ap = n.get_meta("ap"); if ap and ap.has_animation(clip) and ap.current_animation != clip: ap.get_animation(clip).loop_mode = Animation.LOOP_LINEAR; ap.play(clip, .2)
	if on and pp.distance_to(POND_IN) < 11.5 and Vector2(nodes.d0.position.x, nodes.d0.position.z).distance_to(pp) < 6: _splash()
func t_() -> float: return Time.get_ticks_msec() * .001
func _splash() -> void:
	main.talking = true; Game.s.surp["done"] = true
	for k in 6: var n: Node3D = nodes["d%d" % k]; var tw := n.create_tween(); tw.tween_interval(k * .28); var to := POND_IN + Vector2(cos(k * 1.05), sin(k * 1.05)) * (.8 if k == 0 else 2.0); n.rotation.y = atan2(to.x - n.position.x, to.y - n.position.z); tw.tween_property(n, "position", Vector3(to.x, -.6, to.y), 1.9)
	await get_tree().create_timer(2.2).timeout; Sound.notes(-6); await say("", "Плюх. Плюх. Плюх. Плюх. Плюх. Мама-утка пересчитала всех дважды и посмотрела на тебя как на свою."); main.talking = false
	Game.give("berry", 3); Game.earn(18); Game.deed(.04); Sound.play("quest_done", -8); Game.touch()
