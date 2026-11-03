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
func get_value(path: String, default: Variant = null) -> Variant:
	var node: Variant = data
	for key in path.split("."):
		if not node is Dictionary or not (node as Dictionary).has(key):
			return default
		node = (node as Dictionary)[key]
	return node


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
func override(path: String, value: Variant) -> void:
	var keys := path.split(".")
	var node: Dictionary = data
	for i in keys.size() - 1:
		var key := keys[i]
		if not node.has(key) or not node[key] is Dictionary:
			node[key] = {}
		node = node[key]
	node[keys[keys.size() - 1]] = value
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
