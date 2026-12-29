class_name GameUI extends CanvasLayer
# Весь интерфейс. Части живут в scripts/ui/*, рисунки в art/ui, шрифты в art/fonts.
signal picked(i)                  # ответ на текущий вопрос (для проверок: main.ui.picked.emit(n) или auto_pick(n))
signal _resolved(i)
const SCREENS := {"title": "title", "ranches": "ranches", "create": "creator", "shop": "shop", "wear_shop": "wear", "wear": "wear", "tack_shop": "tack", "tack": "tack", "build": "build", "cups": "cups", "book": "book", "pause": "pause", "settings": "settings", "keys": "keys", "ask": "ask", "items": "items", "bake": "bake", "result": "result", "ending": "ending"}
var main
var base := Control.new()
var hud
var dlg
var rhud
var shade := ColorRect.new()
var stack: Array = []             # открытые экраны, верхний последний
var effects := true               # бумага и чернила поверх картинки; можно выключить на слабом компьютере
var _lock := 0                    # кадры после закрытия, чтобы то же нажатие не ушло в игру
var _wait := false
var _queue := []
func setup(m) -> void:
	main = m; layer = 10; process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(base); UIKit.full(base); base.theme = UIKit.theme(); base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud = load("res://scripts/ui/hud.gd").new(); base.add_child(hud); hud.setup(self)
	rhud = load("res://scripts/ui/race_hud.gd").new(); base.add_child(rhud); rhud.setup(self)
	dlg = load("res://scripts/ui/dialogue.gd").new(); base.add_child(dlg); dlg.setup(self)
	shade.color = Color(.09, .05, .07, 0); UIKit.full(shade); shade.mouse_filter = Control.MOUSE_FILTER_IGNORE; base.add_child(shade)
	picked.connect(auto_pick)
	var c := ConfigFile.new(); if c.load("user://ui.cfg") == OK and not c.get_value("ui", "effects", true): set_effects.call_deferred(false)
func _process(_dt: float) -> void:
	if _lock > 0 and stack.is_empty(): _lock -= 1
	for q in _queue: q[1] -= 1
	_queue = _queue.filter(func(q): return q[1] > 0)
func set_effects(on: bool) -> void:
	effects = on; var c := ConfigFile.new(); c.set_value("ui", "effects", on); c.save("user://ui.cfg")
	if main.world and main.world.has_method("set_post"): main.world.set_post(on, on)
# --- ответы ---
func auto_pick(i: int) -> void:
	if _wait: _resolved.emit(i)
	elif not stack.is_empty() and stack[-1].has_method("auto"): stack[-1].auto(i)
	elif not stack.is_empty(): stack[-1].close(null)
	else: _queue.append([i, 8])
func answer() -> int:
	if not _queue.is_empty(): return _queue.pop_front()[0]
	_wait = true; var r: int = await _resolved; _wait = false; return r
# --- экраны ---
func is_open() -> bool: return not stack.is_empty() or _lock > 0
func top_screen(): return null if stack.is_empty() else stack[-1]
func show_screen(what: String, arg: Variant = null, dimming := .5) -> Variant: # открыть и дождаться закрытия
	var s: UIScreen = load("res://scripts/ui/%s.gd" % SCREENS[what]).new(); s.name = what
	var old := base.get_viewport().gui_get_focus_owner()
	base.add_child(s); base.move_child(s, shade.get_index()); stack.append(s); _lock = 3; hide_prompts()
	s.start(self, arg, dimming)
	var r: Variant = await s.closed
	stack.erase(s); s.set_process_input(false); s.mouse_filter = Control.MOUSE_FILTER_IGNORE; _lock = 3
	var t := create_tween(); t.tween_property(s, "modulate:a", 0.0, .14); t.tween_callback(s.queue_free)
	if is_instance_valid(old) and old and old.is_inside_tree() and not stack.is_empty() and stack[-1].is_ancestor_of(old): old.grab_focus()
	return r
func open(what: String, arg: Variant = null) -> void:
	if what == "title":
		for s in stack.duplicate(): s.close(null)
		dlg.hide_now(); show_screen("title", arg, 0.0); return
	if not SCREENS.has(what): push_warning("ui.open: " + what); return
	Sound.play("ui_open", -4)
	var a: Variant = {"shop": what.ends_with("_shop"), "arg": arg} if what in ["wear", "wear_shop", "tack", "tack_shop"] else arg
	var r: Variant = await show_screen(what, a)
	if what == "cups" and r is int and r >= 0: main.race.start(r % 10, r >= 10) # с десяти: тренировка
func close() -> void:
	for s in stack.duplicate(): s.close(null)
func ask(title: String, text: String, opts: Array, icon := "") -> int:
	var r: Variant = await show_screen("ask", {"t": title, "h": text, "o": opts, "i": icon}); return opts.size() - 1 if r == null else int(r)
func pick_item(items: Array, title: String) -> String:
	Sound.play("ui_open", -4); var r: Variant = await show_screen("items", {"t": title, "o": items}, .3); return "" if r == null else str(r)
# --- в игре ---
func show_prompts(info: Dictionary, acts: Array) -> void: hud.prompts(info, acts)
func hide_prompts() -> void: hud.no_prompts()
func mood(p: Vector3, v: float) -> void: hud.mood(p, v)
func toast(t: String, icon := "") -> void: hud.toast(t, icon)
func say(who: String, text: String, choices := []) -> int: return await dlg.say(who, text, choices)
func race(d: Dictionary) -> void: rhud.feed(d)
func race_result(pl: int, c: Dictionary, t: float) -> void: await show_screen("result", {"pl": pl, "c": c, "t": t}, .55)
func fade(to: float, time: float) -> void: var t := create_tween(); t.tween_property(shade, "color:a", to, time).set_trans(Tween.TRANS_SINE); await t.finished
func day_card(n: int, line: String) -> void: await rhud.day_card(n, line)
func ending(kind := "debt") -> void: await show_screen("ending", kind, 0.0); shade.color.a = 1.0
# --- общее ---
func keycap(t: String, px := 34.0) -> Control:
	var w := px if t.length() < 2 else px * .72 + t.length() * px * .30
	var c := PanelContainer.new(); c.custom_minimum_size = Vector2(w, px); c.size_flags_vertical = Control.SIZE_SHRINK_CENTER; c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b := PatchBox.make("key", 40, 44, Vector4(4, 0, 4, px * .13), 2); b.k = px / 112.0 * 1.12; b.tile = false; c.add_theme_stylebox_override("panel", b)
	var l := UIKit.lab(t, int(px * (.56 if t.length() < 2 else .46)), UIKit.INK, "head", false, 1); l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; c.add_child(l); return c
func auto_onboarding() -> void: # для проверок: пройти создание с готовыми ответами
	var me := {"name": "Алиса" if Game.s.me.sex == "girl" else "Саша"}
	Game.new_game(); Game.s.me.merge(me, true); Game.hero_changed.emit(); main.start(true)
