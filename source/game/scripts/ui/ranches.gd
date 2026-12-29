extends UIScreen
# Мои ранчо: все игры рядом, у каждой резервные копии. Можно сохранить в файл и открыть из файла.
# Закрывается со словарём {id, copy}, если выбрали, где играть.
const WHY := {"day": "утро", "update": "до обновления игры", "back": "до возврата к копии", "window": "из другого окна", "old": "первая версия игры"}
var f: Control
var list: VBoxContainer
var head: Control
var note: Label
var foot_box: Control
var at := ""              # чьи копии открыты
var _cb: JavaScriptObject
func build(_a: Variant) -> void:
	f = frame(940, 640); panel(f, "Paper", 0, 34, 940, 520); closer(f, 880, 46); _fill()
func _fill(msg := "") -> void:
	for n in [head, list.get_parent().get_parent() if list else null, note, foot_box]: if n: f.remove_child(n); n.queue_free()
	head = banner("Мои ранчо" if at == "" else "Резервные копии", 400); put(f, head, 270, 0)
	list = scroll(f, 34, 104, 872, 396); foot_box = Control.new(); put(f, foot_box, 0, 566, 940, 60); first = null
	note = UIKit.lab(msg if msg != "" else ("Новая игра не стирает прежние ранчо. Копия делается каждое утро." if at == "" else "Нынешнее состояние тоже останется в копиях."), 18, UIKit.INK2, "it", false, 1); put(f, note, 40, 506, 860, 26)
	if at == "":
		var all := Store.ranches()
		for d in all: _row(d, false)
		if all.is_empty(): list.add_child(UIKit.lab("Пока ни одного ранчо. Начни новую игру или открой сохранённый файл.", 22, UIKit.INK, "text", true, 1))
		put(foot_box, UIKit.btn("Открыть из файла", _pick, "Button", "book", 21), 330, 0, 280, 58)
	else:
		for d in Store.copies(at): _row(d, true)
		if list.get_child_count() == 0: list.add_child(UIKit.lab("Копий пока нет. Первая появится завтра утром.", 22, UIKit.INK, "text", true, 1))
		put(foot_box, UIKit.btn("К списку ранчо", back, "Button", "arrow", 21), 330, 0, 280, 58)
	refocus()
func _row(d: Dictionary, copy: bool) -> void:
	var s: Dictionary = d.s; var act := {}
	for h in s.horses: if act.is_empty() or int(h.id) == int(s.get("active", 0)): act = h
	var p := UIKit.box("Kraft"); p.custom_minimum_size = Vector2(830, 104); list.add_child(p); var c := Control.new(); p.add_child(c); c.mouse_filter = MOUSE_FILTER_PASS
	put(c, UIKit.icon("hero_" + ("boy" if s.me.get("sex", "girl") == "boy" else "girl"), 74), 0, 0, 74, 74); put(c, UIKit.icon("coat_" + str(act.look.get("coat", "bay")), 60), 76, 8, 60, 60)
	var nl := UIKit.lab("%s и %s" % [_nm(s.me.get("name", ""), "Герой"), _nm(act.name, "лошадь")], 24, UIKit.INK, "head"); nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; put(c, nl, 150, 0, 280 if not copy else 470, 30)
	put(c, UIKit.lab("День %d, лошадь %d уровня, %s" % [int(s.day), int(act.get("level", 1)), main.coins(int(s.coins))], 18, UIKit.INK, "text"), 150, 30)
	put(c, UIKit.lab((WHY.get(d.why, "копия") + ", " if copy else ("открыто по копии, " if d.get("broken", false) else "")) + when(int(d.at)), 17, UIKit.INK2, "it"), 150, 54)
	var go := UIKit.btn("Вернуться" if copy else "Играть", func(): close({"id": at if copy else d.id, "copy": d.key if copy else ""}), "RedButton", "", 20); put(c, go, 640 if copy else 426, 12, 160 if copy else 110, 54); if first == null: first = go
	if copy: return
	put(c, UIKit.btn("Копии", func(): at = d.id; _fill(), "Button", "", 18), 556, 12, 108, 54); put(c, UIKit.btn("В файл", func(): _export(d), "Button", "", 18), 672, 12, 112, 54)
	var x := closer(c, 790, 16); x.tooltip_text = "Удалить ранчо"; x.pressed.disconnect(x.pressed.get_connections()[0].callable); x.pressed.connect(_kill.bind(d))
func _nm(v: Variant, def: String) -> String: var t := str(v).strip_edges(); return t if t != "" else def
static func when(t: int) -> String: # сегодня, 14:26
	if t <= 0: return "давно"
	var z := int(Time.get_time_zone_from_system().bias) * 60; var d := Time.get_datetime_dict_from_unix_time(t + z); var ago := (int(Time.get_unix_time_from_system()) + z) / 86400 - (t + z) / 86400
	var day := "сегодня" if ago == 0 else ("вчера" if ago == 1 else "%d %s" % [d.day, ["января", "февраля", "марта", "апреля", "мая", "июня", "июля", "августа", "сентября", "октября", "ноября", "декабря"][d.month - 1]])
	return "%s, %d:%02d" % [day, d.hour, d.minute]
func back() -> void:
	if at != "": at = ""; _fill()
	else: close()
func _kill(d: Dictionary) -> void:
	var r: int = await ui.ask("Удалить это ранчо?", "%s, день %d. Ранчо исчезнет вместе с копиями. Вернуть его можно будет только из файла." % [_nm(d.s.me.get("name", ""), "Герой"), int(d.s.day)], ["Удалить", "Оставить"], "barn")
	if r == 0: Store.remove(d.id); _fill("Ранчо удалено")
# --- файл ---
func _export(d: Dictionary) -> void:
	var fn := "Янтарный луг, %s, день %d.json" % [_nm(d.s.me.get("name", ""), "ранчо").validate_filename(), int(d.s.day)]; var text := JSON.stringify({"game": "Янтарный луг", "n": d.n, "at": d.at, "ver": d.ver, "s": d.s})
	if OS.has_feature("web"): JavaScriptBridge.download_buffer(text.to_utf8_buffer(), fn, "application/json"); note.text = "Файл «%s» скачан" % fn
	else: _dialog(FileDialog.FILE_MODE_SAVE_FILE, fn, func(p): var w := FileAccess.open(p, FileAccess.WRITE); if w: w.store_string(text); note.text = "Сохранено в файл")
func _pick() -> void:
	if Store.js(): _cb = JavaScriptBridge.create_callback(func(a): _import(str(a[0]))); Store.js().pick(_cb)
	else: _dialog(FileDialog.FILE_MODE_OPEN_FILE, "", func(p): _import(FileAccess.get_file_as_string(p)))
func _import(text: String) -> void:
	if _gone: return
	var d := Store.parse(text)
	if d.is_empty(): note.text = "В этом файле нет сохранения игры"; note.add_theme_color_override("font_color", UIKit.RED); return
	d.at = Store.now(); Store.put(Store.fresh(), JSON.stringify({"n": 1, "at": d.at, "ver": d.ver, "s": d.s})); at = ""; _fill("Ранчо из файла добавлено, прежние на месте")
func _dialog(mode: int, fn: String, cb: Callable) -> void:
	var w := FileDialog.new(); w.use_native_dialog = true; w.access = FileDialog.ACCESS_FILESYSTEM; w.file_mode = mode; w.current_file = fn; w.filters = PackedStringArray(["*.json"]); add_child(w)
	w.file_selected.connect(func(p): cb.call(p); w.queue_free()); w.canceled.connect(w.queue_free); w.popup_centered(Vector2i(800, 520))
func auto(_i: int) -> void:
	if first: first.pressed.emit()
	else: close()
