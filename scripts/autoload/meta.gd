# Stan trwaly (miedzy zyciami). to_dict()/load_from_dict() symetryczne (wym. 8): --meta=plik.json w symulacji.
# Zapis: Save (user://save.json). Specyfikacja: docs/mechaniki/API.md §Meta.
extends Node

const SCHEMA_VERSION := 1
const DEFAULT_CHARACTER: StringName = &"condemned"
const TOTALS_KEYS: Array[String] = ["kills", "spared", "survivors", "lives", "time_s"]

var scars: int = 0
var lives_played: int = 0
var perks_owned: Array[StringName] = []
## id perka -> Blizny zaplacone (cena w chwili zakupu).
var perks_paid: Dictionary = {}
var characters_unlocked: Array[StringName] = [DEFAULT_CHARACTER]
var character_goals: Dictionary = {}
var machines_known: Array[StringName] = []
var tutorial_flags: Dictionary = {}
var circle_unlocked: int = 1
var totals: Dictionary = {}


func _init() -> void:
	reset()


func reset() -> void:
	scars = 0
	lives_played = 0
	perks_owned = []
	perks_paid = {}
	characters_unlocked = [DEFAULT_CHARACTER]
	character_goals = {}
	machines_known = []
	tutorial_flags = {}
	circle_unlocked = 1
	totals = {}
	for key in TOTALS_KEYS:
		totals[key] = 0


## Tylko typy JSON (StringName -> String), klucze w stalej kolejnosci.
func to_dict() -> Dictionary:
	return {
		"schema": SCHEMA_VERSION,
		"scars": scars,
		"lives_played": lives_played,
		"perks_owned": _names_to_strings(perks_owned),
		"perks_paid": perks_paid.duplicate(true),
		"characters_unlocked": _names_to_strings(characters_unlocked),
		"character_goals": character_goals.duplicate(true),
		"machines_known": _names_to_strings(machines_known),
		"tutorial_flags": tutorial_flags.duplicate(true),
		"circle_unlocked": circle_unlocked,
		"totals": totals.duplicate(true),
	}


## Wczytuje stan z slownika (np. z JSON – liczby jako float sa rzutowane). Brakujace pola = wartosci swiezego konta.
func load_from_dict(d: Dictionary) -> void:
	reset()
	scars = int(d.get("scars", scars))
	lives_played = int(d.get("lives_played", lives_played))
	perks_owned = _strings_to_names(d.get("perks_owned", []))
	perks_paid = {}
	var paid: Variant = d.get("perks_paid", {})
	if paid is Dictionary:
		for key: Variant in paid:
			perks_paid[str(key)] = int(paid[key])
	var chars := _strings_to_names(d.get("characters_unlocked", [String(DEFAULT_CHARACTER)]))
	characters_unlocked = chars if not chars.is_empty() else [DEFAULT_CHARACTER]
	var goals: Variant = d.get("character_goals", {})
	character_goals = (goals as Dictionary).duplicate(true) if goals is Dictionary else {}
	machines_known = _strings_to_names(d.get("machines_known", []))
	tutorial_flags = {}
	var flags: Variant = d.get("tutorial_flags", {})
	if flags is Dictionary:
		for key: Variant in flags:
			tutorial_flags[str(key)] = bool(flags[key])
	circle_unlocked = maxi(1, int(d.get("circle_unlocked", circle_unlocked)))
	var t: Variant = d.get("totals", {})
	if t is Dictionary:
		for key: Variant in t:
			totals[str(key)] = int(t[key])


## Wczytuje Meta z pliku JSON (--meta=plik.json). Akceptuje sam slownik Meta albo zapis {"meta": {...}}.
func load_from_file(file_path: String) -> bool:
	if not FileAccess.file_exists(file_path):
		push_error("Meta: brak pliku %s" % file_path)
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(file_path))
	if not parsed is Dictionary:
		push_error("Meta: %s nie jest obiektem JSON" % file_path)
		return false
	var d: Dictionary = parsed
	if d.has("meta") and d["meta"] is Dictionary:
		d = d["meta"]
	load_from_dict(d)
	return true


static func _names_to_strings(arr: Array[StringName]) -> Array:
	var out: Array = []
	for n in arr:
		out.append(String(n))
	return out


static func _strings_to_names(v: Variant) -> Array[StringName]:
	var out: Array[StringName] = []
	if v is Array:
		for s: Variant in v:
			out.append(StringName(str(s)))
	return out
