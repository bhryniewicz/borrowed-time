extends GutTest
# M12 §12 (lokalizacja, F13): locale/strings.csv kompletne – kazdy wiersz ma EN i PL, klucze unikalne, kazdy klucz
# uzyty w kodzie (tr("KLUCZ"), label_key akcji GameAPI, klucze danych) jest w CSV. Ostrzezenia (bez bledu):
# literaly tekstu w scenach .tscn (powinny byc kluczami) i klucze nieuzywane. Kontrola harnessu (check_strings.py)
# czeka na zgode autora (tools/harness/) – do tego czasu ten test.

const CSV := "res://locale/strings.csv"
const CODE_DIRS: Array[String] = ["res://scripts", "res://scenes"]
const KEY_RE := "^[A-Z][A-Z0-9_]+$"

var _rows: Dictionary = {}


func before_all() -> void:
	_rows = _read_csv()


static func _read_csv() -> Dictionary:
	var out := {}
	var f := FileAccess.open(CSV, FileAccess.READ)
	var header := f.get_csv_line()
	out["__header"] = header
	var line := 1
	while not f.eof_reached():
		var row := f.get_csv_line()
		line += 1
		if row.size() == 1 and row[0] == "":
			continue
		if out.has(row[0]):
			out["__dup_" + row[0]] = line
		out[row[0]] = row
	return out


static func _files(dir: String, ext: String, acc: Array[String]) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if f.get_extension() == ext:
			acc.append(dir.path_join(f))
	for sub in d.get_directories():
		if not sub.begins_with("."):
			_files(dir.path_join(sub), ext, acc)


func test_header_and_rows_complete() -> void:
	assert_eq(_rows["__header"], PackedStringArray(["key", "en", "pl"]))
	var bad: Array[String] = []
	for k: String in _rows:
		if k.begins_with("__"):
			if k.begins_with("__dup_"):
				bad.append("zdublowany klucz %s (linia %d)" % [k.substr(6), _rows[k]])
			continue
		var row: PackedStringArray = _rows[k]
		if row.size() < 3:
			bad.append("%s: %d kolumn" % [k, row.size()])
		elif row[1].strip_edges() == "" or row[2].strip_edges() == "":
			bad.append("%s: pusty EN albo PL" % k)
	assert_eq(bad, [], "wiersze strings.csv")


func test_tr_keys_in_code_exist() -> void:
	var files: Array[String] = []
	for d in CODE_DIRS:
		_files(d, "gd", files)
	var re := RegEx.create_from_string("\\btr\\(\\s*\"([A-Z][A-Z0-9_]+)\"\\s*\\)")
	var label_re := RegEx.create_from_string("\"((?:ACTION|WHY|DEMON|TUT)_[A-Z0-9_]+)\"")
	var missing: Array[String] = []
	for path in files:
		var text := FileAccess.get_file_as_string(path)
		for m in re.search_all(text):
			if not _rows.has(m.get_string(1)):
				missing.append("%s: tr(\"%s\")" % [path, m.get_string(1)])
		if path.ends_with("game_api.gd"):
			for m2 in label_re.search_all(text):
				if not _rows.has(m2.get_string(1)):
					missing.append("%s: %s" % [path, m2.get_string(1)])
	assert_eq(missing, [], "klucze z kodu w strings.csv")


func test_new_m12_keys() -> void:
	for k in ["ACTION_OPEN_MENU", "ACTION_RESUME", "ACTION_MAIN_MENU", "ACTION_QUIT", "ACTION_CONTINUE_RUN",
			"ACTION_SELECT_CIRCLE", "ACTION_SKIP_TUTORIAL", "ACTION_RESET_TUTORIAL", "DEMON_RESUME",
			"WHY_NO_RUN", "WHY_RUN_IN_PROGRESS", "WHY_DECISION_OPEN", "WHY_TUTORIAL_OFF"]:
		assert_true(_rows.has(k), k)
	assert_true(_rows.has(str(DB.balance.get_value("save.resume_line_key", ""))), "kwestia CONTINUE")


func test_data_text_keys_exist() -> void:
	var errs := DB.validate().filter(func(m: String) -> bool:
		return m.contains("strings.csv") and not m.begins_with("UWAGA"))
	assert_eq(errs, [], "klucze danych (.tres, tutorial.json) w strings.csv")


## Ostrzezenie: literaly tekstu w scenach (text = "…" z literami, nie klucz CSV) – lista dla Grafika (kamien §2).
func test_scene_literals_report() -> void:
	var files: Array[String] = []
	_files("res://scenes", "tscn", files)
	var re := RegEx.create_from_string("^text = \"([^\"]*)\"")
	var key_re := RegEx.create_from_string(KEY_RE)
	var letters := RegEx.create_from_string("[A-Za-zĄĆĘŁŃÓŚŹŻąćęłńóśźż]{2,}")
	var lits: Array[String] = []
	for path in files:
		var n := 0
		for line in FileAccess.get_file_as_string(path).split("\n"):
			n += 1
			var m := re.search(line)
			if m == null:
				continue
			var t := m.get_string(1)
			if key_re.search(t) != null and _rows.has(t):
				continue
			if letters.search(t) != null:
				lits.append("%s:%d \"%s\"" % [path, n, t])
	if not lits.is_empty():
		gut.p("UWAGA: %d literalow tekstu w .tscn (do zamiany na klucze – Grafik):\n  %s"
			% [lits.size(), "\n  ".join(lits.slice(0, 20))])
	pass_test("raport literalow: %d" % lits.size())
