class_name Store
# Где лежат ранчо. Каждое ранчо: своя запись и свои резервные копии, одно другое не затирает.
# В браузере запись идёт сразу в два места: в хранилище страницы (мгновенно, переживает закрытие вкладки) и в файлы игры.
const DIR := "user://ranch/"
const KEY := "amber-meadow/"
const OLD := "user://save.json"   # сохранение первой версии: читаем, но никогда не меняем и не удаляем
const DAYS := 5                   # сколько утренних копий хранить
const EXTRA := 4                  # и сколько прочих
const NEED := {"day": TYPE_FLOAT, "coins": TYPE_FLOAT, "me": TYPE_DICTIONARY, "horses": TYPE_ARRAY, "plots": TYPE_ARRAY, "items": TYPE_DICTIONARY, "quests": TYPE_DICTIONARY, "flags": TYPE_DICTIONARY}
static var _js: JavaScriptObject
static var _web := -1
static func js() -> JavaScriptObject:
	if _web < 0:
		_web = 1 if OS.has_feature("web") else 0
		if _web == 1: _js = JavaScriptBridge.get_interface("amberStore")
	return _js
static func now() -> int: return int(Time.get_unix_time_from_system())
# --- простые записи: имя -> текст ---
static func put(n: String, text: String) -> void:
	if js(): _js.set(KEY + n, text)
	DirAccess.make_dir_recursive_absolute(DIR); var p := DIR + n + ".json"
	var to := p if js() else p + ".new" # на диске пишем рядом и потом ставим на место: обрыв не испортит старую запись
	var f := FileAccess.open(to, FileAccess.WRITE)
	if f == null: return
	f.store_string(text); f.close()
	if to != p and FileAccess.get_file_as_string(to) == text: DirAccess.rename_absolute(to, p)
static func drop(n: String) -> void:
	if js(): _js.del(KEY + n)
	if FileAccess.file_exists(DIR + n + ".json"): DirAccess.remove_absolute(DIR + n + ".json")
static func names() -> Array:
	var out := {}
	if js(): for k in str(_js.list(KEY)).split("\n", false): out[k.trim_prefix(KEY)] = 1
	if DirAccess.dir_exists_absolute(DIR): for f in DirAccess.get_files_at(DIR): if f.ends_with(".json"): out[f.trim_suffix(".json")] = 1
	return out.keys()
static func read(n: String) -> Dictionary: # из двух мест берём целую и более новую запись
	var best := {}
	var texts := [FileAccess.get_file_as_string(DIR + n + ".json") if FileAccess.file_exists(DIR + n + ".json") else ""]
	if js(): var x = _js.get(KEY + n); texts.append(str(x) if x != null else "")
	for t in texts:
		var d := parse(t)
		if not d.is_empty() and (best.is_empty() or int(d.n) > int(best.n)): best = d
	return best
# --- разбор и проверка: годится и наша запись, и голое состояние из первой версии ---
static func parse(text: String) -> Dictionary:
	if text.length() < 20 or text.length() > 3000000: return {}
	var j := JSON.new()
	if j.parse(text) != OK or typeof(j.data) != TYPE_DICTIONARY: return {}
	var d: Dictionary = j.data
	if not d.has("s"): d = {"s": d}
	if not good(d.s): return {}
	d.merge({"n": 0, "at": 0, "ver": ""}); return d
static func good(s: Variant) -> bool:
	if typeof(s) != TYPE_DICTIONARY: return false
	for k in NEED: if not s.has(k) or typeof(s[k]) != NEED[k]: return false
	return s.horses.size() > 0 and s.horses.all(func(h): return typeof(h) == TYPE_DICTIONARY and h.has("id") and h.has("name") and typeof(h.get("look")) == TYPE_DICTIONARY)
# --- ранчо: r<номер>, копии: r<номер>~<время>~<повод> ---
static func fresh() -> String:
	var all := names(); var i := now()
	while ("r%d" % i) in all: i += 1
	return "r%d" % i
static func ranches() -> Array: # [{id, n, at, s}], свежие сверху
	var out := []; var all := names(); var ids := {}
	for n in all: if n.begins_with("r"): ids[n.get_slice("~", 0)] = 1
	for id in ids:
		var d := read(id)
		if d.is_empty(): # запись испорчена или пропала: показать ранчо по последней копии
			var b := copies(id); if b.is_empty(): continue
			d = b[0]; d["broken"] = true
		d["id"] = id; out.append(d)
	out.sort_custom(func(a, b): return int(a.at) > int(b.at)); return out
static func copies(id: String) -> Array: # копии ранчо, свежие сверху
	var out := []
	for n in names():
		if n.begins_with(id + "~"):
			var d := read(n); if not d.is_empty(): d["key"] = n; d["why"] = n.get_slice("~", 2); out.append(d)
	out.sort_custom(func(a, b): return int(a.key.get_slice("~", 1)) > int(b.key.get_slice("~", 1))); return out
static func backup(id: String, d: Dictionary, why: String) -> void:
	if d.is_empty() or not d.has("s"): return
	var t := now(); var all := names()
	for n in all: if n.begins_with(id + "~"): t = maxi(t, int(n.get_slice("~", 1)) + 1) # новая копия всегда последняя, даже если часы ушли назад
	put("%s~%d~%s" % [id, t, why], JSON.stringify({"n": d.get("n", 0), "at": d.get("at", 0), "ver": d.get("ver", ""), "s": d.s}))
	for kind in [true, false]:
		var c := copies(id).filter(func(x): return (x.why == "day") == kind)
		for x in c.slice(DAYS if kind else EXTRA): drop(x.key)
static func remove(id: String) -> void:
	for n in names(): if n == id or n.begins_with(id + "~"): drop(n)
# --- сохранение первой версии игры становится одним из ранчо ---
static func adopt() -> void:
	if not FileAccess.file_exists(OLD): return
	var t := FileAccess.get_file_as_string(OLD); var sum := t.md5_text(); var seen := FileAccess.get_file_as_string(DIR + "seen.txt") if FileAccess.file_exists(DIR + "seen.txt") else ""
	if js(): var x = _js.get(KEY + "seen"); if x != null: seen += str(x)
	if sum in seen: return
	var d := parse(t)
	if not d.is_empty():
		d.at = int(FileAccess.get_modified_time(OLD)); if d.at <= 0: d.at = now()
		var id := fresh(); put(id, JSON.stringify(d)); backup(id, d, "old")
	seen = (seen + " " + sum).right(700); DirAccess.make_dir_recursive_absolute(DIR); var f := FileAccess.open(DIR + "seen.txt", FileAccess.WRITE); if f: f.store_string(seen)
	if js(): _js.set(KEY + "seen", seen)
