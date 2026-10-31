# Stan trwaly miedzy zyciami: Blizny, Lata, perki, schematy, klucze, Kronika, pomocnicy przechodzacy dalej.
# Zapis do pliku: Save (to_dict / from_dict, user://save.json). Rozliczenie zycia: LifeSystem.settle_life().
extends Node

var scars: int = 0:
	set(value):
		scars = value
		Events.scars_changed.emit(scars)
var years: int = 0:
	set(value):
		years = maxi(value, 0)
		Events.years_changed.emit(years)
var lives: int = 0
## Kupione perki (PerkDef.id), w kolejnosci zakupu. Dopisuje LifeSystem.buy_perk.
var perks: Array[StringName] = []
## Pomocnicy przechodzacy do nastepnego zycia (stat helpers_kept): {"helper", "sin", "look"}. Ustawia LifeSystem.settle_life.
var kept_helpers: Array[Dictionary] = []
## Odkryte schematy (oprocz starter) – czyta TrapSystem.available_schematics(). Dopisuje unlock_schematic.
var schematics: Array[StringName] = []
## Klucze (Karta Klucza, M4); dzialanie – M8.
var keys: Array[StringName] = []
## Kronika: kazda karta, ktora kiedykolwiek wylosowano (bez powtorzen, w kolejnosci odkrycia).
var chronicle: Array[StringName] = []
## M6 Konstruktor: cel auto-budowy gniazda (nest_id -> SchematicDef.id). Zmienia AutomationSystem.set_auto_build.
var auto_build: Dictionary[int, StringName] = {}
## M6 Warsztat: przelacznik gracza wl./wyl. (wylaczony nie wyrabia czesci, Krew zostaje na Koperty).
## Zmienia AutomationSystem.set_workshop_enabled. Domyslnie wlaczony (stare zapisy bez klucza tez).
var workshop_enabled: bool = true
var stats: Dictionary = {}
## M9: obejrzane samouczki (TutorialDef.id) – kazdy pokazuje sie raz. Dopisuje TutorialSystem.dismiss.
var tutorials_seen: Array[StringName] = []
## M9: „pomin samouczki" – zaden dymek sie nie pokazuje. Zmienia TutorialSystem.skip_all / set_skipped.
var tutorials_skipped: bool = false


## Numer biezacego zycia (1 = pierwsze); lives = zycia zakonczone.
func current_life() -> int:
	return lives + 1


## Misja wypelniona (Lata >= years_goal). Lata licza sie dalej ponad cel (ROBOCZE).
func is_mission_complete() -> bool:
	return years >= int(Run.stat(&"years_goal"))


# --- Perki (M5) ---

func owns_perk(perk_id: StringName) -> bool:
	return perks.has(perk_id)


## Zapisuje perk na stale; false, gdy juz byl. Bez kosztu – Blizny odejmuje LifeSystem.buy_perk.
func add_perk(perk_id: StringName) -> bool:
	if perk_id == &"" or perks.has(perk_id):
		return false
	perks.append(perk_id)
	return true


# --- Schematy, klucze, Kronika (M4) ---

## Odblokowuje schemat na stale; false, gdy juz byl. Emituje schematic_unlocked.
func unlock_schematic(schematic_id: StringName) -> bool:
	if schematic_id == &"" or schematics.has(schematic_id):
		return false
	schematics.append(schematic_id)
	Events.schematic_unlocked.emit(schematic_id)
	return true


func has_schematic(schematic_id: StringName) -> bool:
	return schematics.has(schematic_id)


## Zapisuje klucz na stale; false, gdy juz byl. Emituje key_unlocked.
func add_key(key_id: StringName) -> bool:
	if key_id == &"" or keys.has(key_id):
		return false
	keys.append(key_id)
	Events.key_unlocked.emit(key_id)
	return true


func has_key(key_id: StringName) -> bool:
	return keys.has(key_id)


## Wpis do Kroniki; false, gdy karta juz w niej jest. Emituje chronicle_changed tylko dla nowej.
func record_card(card_id: StringName) -> bool:
	if card_id == &"" or chronicle.has(card_id):
		return false
	chronicle.append(card_id)
	Events.chronicle_changed.emit(card_id)
	return true


func in_chronicle(card_id: StringName) -> bool:
	return chronicle.has(card_id)


## M9: samouczek juz obejrzany.
func has_seen_tutorial(tutorial_id: StringName) -> bool:
	return tutorials_seen.has(tutorial_id)


## M9: oznacza samouczek jako obejrzany; false, gdy juz byl.
func mark_tutorial_seen(tutorial_id: StringName) -> bool:
	if tutorial_id == &"" or tutorials_seen.has(tutorial_id):
		return false
	tutorials_seen.append(tutorial_id)
	return true


# --- Serializacja (Save) ---

func to_dict() -> Dictionary:
	return {
		"scars": scars,
		"years": years,
		"lives": lives,
		"perks": _to_strings(perks),
		"schematics": _to_strings(schematics),
		"keys": _to_strings(keys),
		"chronicle": _to_strings(chronicle),
		"kept_helpers": _helpers_to_json(kept_helpers),
		"auto_build": _auto_build_to_json(auto_build),
		"workshop_enabled": workshop_enabled,
		"stats": stats.duplicate(true),
		"tutorials_seen": _to_strings(tutorials_seen),
		"tutorials_skipped": tutorials_skipped,
	}


func from_dict(d: Dictionary) -> void:
	scars = int(d.get("scars", 0))
	years = int(d.get("years", 0))
	lives = int(d.get("lives", 0))
	perks = _to_names(d.get("perks", []))
	schematics = _to_names(d.get("schematics", []))
	keys = _to_names(d.get("keys", []))
	chronicle = _to_names(d.get("chronicle", []))
	kept_helpers = _helpers_from_json(d.get("kept_helpers", []))
	auto_build = _auto_build_from_json(d.get("auto_build", {}))
	workshop_enabled = bool(d.get("workshop_enabled", true))
	var s: Variant = d.get("stats", {})
	stats = (s as Dictionary).duplicate(true) if s is Dictionary else {}
	tutorials_seen = _to_names(d.get("tutorials_seen", []))
	tutorials_skipped = bool(d.get("tutorials_skipped", false))


## Czysty stan trwaly (nowa gra / testy).
func reset() -> void:
	from_dict({})


static func _to_strings(arr: Array[StringName]) -> Array:
	var out: Array = []
	for v in arr:
		out.append(String(v))
	return out


static func _to_names(arr: Variant) -> Array[StringName]:
	var out: Array[StringName] = []
	if arr is Array:
		for v: Variant in arr:
			var n := StringName(str(v))
			if n != &"" and not out.has(n):
				out.append(n)
	return out


static func _helpers_to_json(arr: Array[Dictionary]) -> Array:
	var out: Array = []
	for h in arr:
		out.append({"helper": String(h.get("helper", &"")), "sin": String(h.get("sin", &"")), "look": int(h.get("look", 0))})
	return out


static func _helpers_from_json(arr: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if arr is Array:
		for v: Variant in arr:
			if v is Dictionary and str((v as Dictionary).get("helper", "")) != "":
				var d := v as Dictionary
				out.append({"helper": StringName(str(d.get("helper"))), "sin": StringName(str(d.get("sin", ""))), "look": int(d.get("look", 0))})
	return out


static func _auto_build_to_json(d: Dictionary[int, StringName]) -> Dictionary:
	var out := {}
	for nest_id: int in d:
		out[str(nest_id)] = String(d[nest_id])
	return out


static func _auto_build_from_json(v: Variant) -> Dictionary[int, StringName]:
	var out: Dictionary[int, StringName] = {}
	if v is Dictionary:
		for k: Variant in (v as Dictionary):
			var sid := StringName(str((v as Dictionary)[k]))
			if str(k).is_valid_int() and sid != &"":
				out[int(str(k))] = sid
	return out
