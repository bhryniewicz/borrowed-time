# Parametry systemow z data/balance.json (sekcje per system). Instancja: DB.balance.
# Nadpisania (--override, --overrides, testy) zmieniaja tylko pamiec – plik nigdy nie jest zapisywany (wym. 7).
# Specyfikacja: docs/mechaniki/ARCHITEKTURA.md §DB i Balance.
class_name Balance
extends Resource

const PATH := "res://data/balance.json"
const TICK_PATH := "time.tick_seconds"
## Tolerancja zaokraglenia s -> ticki (stala techniczna, nie balans).
const ROUND_EPS := 0.000001

var data: Dictionary = {}
## Cache `time.tick_seconds` (czytany co tick).
var tick_seconds: float = 0.0
## Zastosowane nadpisania: sciezka -> wartosc (do summary i dziennika).
var overrides: Dictionary = {}
## Sciezka pliku zrodlowego (pusta = zbudowane w pamieci).
var source_path: String = ""


static func from_json(path: String = PATH) -> Balance:
	var b := Balance.new()
	b.source_path = path
	if not FileAccess.file_exists(path):
		push_error("Balance: brak pliku %s" % path)
		return b
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("Balance: %s nie jest obiektem JSON" % path)
		return b
	b.data = parsed
	b._refresh_cache()
	return b


static func from_dict(d: Dictionary) -> Balance:
	var b := Balance.new()
	b.data = d.duplicate(true)
	b._refresh_cache()
	return b


## Wartosc po sciezce z kropkami, np. "time.tick_seconds". Brak = `default`.
## Q-139 d: segment na liscie = indeks ("life.scar_sources.2.chance") albo `id` elementu
## ("life.scar_sources.trophy_special.chance").
func get_value(path: String, default: Variant = null) -> Variant:
	var node: Variant = data
	for key in path.split("."):
		var r := _child(node, key)
		if not r["found"]:
			return default
		node = r["value"]
	return node


## Dziecko wezla: klucz slownika, indeks listy albo element listy o polu `id` == key. {found, value, index}.
static func _child(node: Variant, key: String) -> Dictionary:
	if node is Dictionary:
		var d := node as Dictionary
		return {"found": d.has(key), "value": d.get(key), "index": -1}
	if node is Array:
		var a := node as Array
		var i := _list_index(a, key)
		if i >= 0:
			return {"found": true, "value": a[i], "index": i}
	return {"found": false, "value": null, "index": -1}


## Indeks elementu listy: liczba (0..n-1) albo pierwszy slownik z `id` == key; -1 = brak.
static func _list_index(a: Array, key: String) -> int:
	if key.is_valid_int():
		var i := key.to_int()
		return i if i >= 0 and i < a.size() else -1
	for i in a.size():
		if a[i] is Dictionary and str((a[i] as Dictionary).get("id", "")) == key:
			return i
	return -1


## M4: wartosc z danych zawartosci (counter_items.json, CrystalDef, RoomDef): tekst = sciezka w balance.json
## (np. "counter.discount_pct" – wtedy --override ja zmienia), liczba/lista = wartosc wprost.
func resolve(v: Variant, default: Variant = null) -> Variant:
	if v is String or v is StringName:
		return get_value(String(v), default)
	return default if v == null else v


func resolve_num(v: Variant, default: float = 0.0) -> float:
	var r: Variant = resolve(v, default)
	return float(r) if (r is float or r is int) else default


func has_value(path: String) -> bool:
	return get_value(path, null) != null


## Nadpisanie w pamieci (tworzy brakujace sekcje). Plik zostaje nietkniety.
## Q-139 d: przez listy przechodzi po indeksie albo `id` elementu i zmienia tylko to pole – reszta listy zostaje.
## Brakujacy element listy = blad (lista bez zmian); brakujace sekcje slownika sa tworzone.
func override(path: String, value: Variant) -> void:
	var keys := path.split(".")
	var node: Variant = data
	for i in keys.size() - 1:
		var key := keys[i]
		if node is Array:
			var idx := _list_index(node as Array, key)
			if idx < 0 or not ((node as Array)[idx] is Dictionary or (node as Array)[idx] is Array):
				push_error("Balance.override: '%s' – brak elementu '%s' na liscie" % [path, key])
				return
			node = (node as Array)[idx]
			continue
		var d := node as Dictionary
		if not d.has(key) or not (d[key] is Dictionary or d[key] is Array):
			d[key] = {}
		node = d[key]
	var last := keys[keys.size() - 1]
	if node is Array:
		var li := _list_index(node as Array, last)
		if li < 0:
			push_error("Balance.override: '%s' – brak elementu '%s' na liscie" % [path, last])
			return
		(node as Array)[li] = value
	else:
		(node as Dictionary)[last] = value
	overrides[path] = value
	_refresh_cache()


## Sekundy -> ticki, do najblizszego (polowki w gore).
func s_to_ticks(s: float) -> int:
	if tick_seconds <= 0.0:
		return 0
	return floori(s / tick_seconds + 0.5 + ROUND_EPS)


func ticks_to_s(t: int) -> float:
	return float(t) * tick_seconds


## Ticki na sekunde gry (min. 1).
func ticks_per_second() -> int:
	return maxi(1, s_to_ticks(1.0))


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if data.is_empty():
		out.append("balance.json pusty albo nie parsuje sie (%s)" % source_path)
		return out
	var t: Variant = get_value(TICK_PATH)
	if not (t is float or t is int):
		out.append("brak liczby %s w balance.json" % TICK_PATH)
	elif float(t) <= 0.0:
		out.append("%s musi byc > 0 (jest %s)" % [TICK_PATH, t])
	return out


## Tekst z linii polecen -> wartosc JSON (liczba, bool, slownik, tablica); inaczej tekst.
static func parse_cli_value(text: String) -> Variant:
	var json := JSON.new()
	if json.parse(text) == OK:
		return json.data
	return text


func _refresh_cache() -> void:
	tick_seconds = float(get_value(TICK_PATH, 0.0))
