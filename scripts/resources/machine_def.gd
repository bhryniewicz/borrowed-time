# Definicja Maszyny (data/machines/*.tres) = pulapka: atakuje, broni albo wzmacnia, nie bierze ofiar; dzialanie i
# znaczenie pol (EFFECTS): TrapSystem. Dawne Maszyny na ofiary leza w data/_archiwum/machines_25_12 (nieladowane).
# Liczby ROBOCZE. Grafika po id z data/assets.json (art_id, icon_id) – bez tekstur w definicji.
class_name MachineDef
extends Resource

## Odlozone definicje: DB ich nie laduje, a harness sprawdza caly data/ – ich zasad juz nie ma, wiec sie nie waliduja.
const ARCHIVE_DIR := "res://data/_archiwum/"
const FAMILIES: Array[StringName] = [&"mech", &"tesla", &"ecto", &"seal"]
const ROLES: Array[StringName] = [&"attack", &"defend", &"buff"]
## Efekty pulapek -> znaczenie pola power.
const EFFECTS: Dictionary = {
	&"single": "", &"splash": "", &"chain": "czesc obrazen, ktora przechodzi na nastepny cel", &"beam": "",
	&"burn_all": "", &"weaken_all": "o ile wiecej obrazen dostaja stwory", &"buff_neighbors": "premia do obrazen",
	&"shield_neighbors": "czesc ciosu, ktora znika", &"slow": "o ile wolniej stwory ida i bija", &"hold": "",
	&"taunt": "", &"execute": "prog zycia", &"repair_neighbors": "zycie na uderzenie zegara",
	&"immune_neighbors": "", &"share_damage": "", &"stacking_buff": "premia do obrazen za zabojstwo",
}
## Dzialaja stale (work_time_s 0); reszta co work_time_s.
const AURAS: Array[StringName] = [&"buff_neighbors", &"shield_neighbors", &"slow", &"taunt", &"share_damage",
	&"stacking_buff"]
const DAMAGE_EFFECTS: Array[StringName] = [&"single", &"splash", &"chain", &"beam", &"burn_all"]
## Efekty z czasem trwania (effect_s > 0).
const TIMED_EFFECTS: Array[StringName] = [&"weaken_all", &"hold", &"immune_neighbors"]
## Efekty z polem power w granicach 0–1.
const FRACTION_EFFECTS: Array[StringName] = [&"chain", &"shield_neighbors", &"slow", &"execute"]
const SLOT_SIZES: Array[int] = [1, 2, 4]

@export var id: StringName = &""
@export var name_key: String = ""
@export var desc_key: String = ""
## Q-095 (M5): liczby w opisie z danych – {nazwa: [zrodlo, format]}; zrodlo = sciezka balance.json, liczba albo
## "@pole" definicji (np. "@work_time_s"); format: int | num | pct | mult | mmss (TextFmt).
## Tekst: {nazwa} w strings.csv.
@export var desc_args: Dictionary = {}
## Rodzina pulapki (FAMILIES).
@export var family: StringName = &"mech"
@export_range(1, 3) var tier: int = 1
## Gniazda: 1 / 2 / 4 (M4).
@export var slot_size: int = 1
## Koszt budowy kazdej sztuki (D15). Tier I: tylko piasek (D14). ROBOCZE.
@export var cost_sand_s: float = 0.0
@export var cost_blood: int = 0
@export var cost_souls: int = 0
## 22.12.2026: tymczasowo 0 wszedzie – Zlomowisko usuniete, zdobywanie Zlomu na Maszynie dojdzie pozniej.
@export var cost_scrap: int = 0
@export var cost_crystal_any: int = 0
## Co ile sekund dziala (0 = stale, AURAS). ROBOCZE.
@export var work_time_s: float = 5.0
## Rola (ROLES) i efekt (EFFECTS).
@export var role: StringName = &""
@export var effect: StringName = &""
## Obrazenia jednego dzialania (DAMAGE_EFFECTS). ROBOCZE.
@export var damage: float = 0.0
## Sila efektu – znaczenie w EFFECTS. ROBOCZE.
@export var power: float = 0.0
## Czas trwania efektu w sekundach (TIMED_EFFECTS). ROBOCZE.
@export var effect_s: float = 0.0
## Ile stworow naraz (single, chain, beam, hold, execute). ROBOCZE.
@export var targets: int = 1
## Zasieg wspierajacej w miejscach dawnej siatki (suma kolumn i rzedow; 1 = cztery strony); na gniazdach px:
## phase.paths.range_px.
@export var reach: int = 1
## Mnoznik zycia pulapki (MachineHealth.setup). ROBOCZE.
@export var hp_mult: float = 1.0
## Dusze za stwora dobitego efektem execute. ROBOCZE.
@export var souls: int = 0
## Gniazda krysztalu (autor 24.12.2026: tier I i II – 1, tier III – 2; plus stat crystal_slots_add). ROBOCZE.
@export_range(1, 3) var crystal_slots: int = 0
## id grafiki/animacji w data/assets.json (Grafik/Animator).
@export var art_id: StringName = &""
@export var icon_id: StringName = &""
@export var note: String = ""

## Namiastka dla scripts/ui (galezie dawnych Maszyn w MachineSheet i MachinesScreen) – stale, nie z danych; do
## usuniecia, gdy UI przestanie je czytac.
var rule_key: String = ""
var series_size: int = 1
var loot_bonus_pct: float = 0.0
var trial_base_survive: int = 0
var loot_mult: float = 1.0
var special_rule: StringName = &""


func is_trap() -> bool:
	return effect != &""


## Wpisy z prefiksem "UWAGA:" to ostrzezenia (DB.validate).
func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if resource_path.begins_with(ARCHIVE_DIR):
		return out
	if id == &"":
		out.append("brak id")
	if not FAMILIES.has(family):
		out.append("nieznana rodzina '%s'" % family)
	if not SLOT_SIZES.has(slot_size):
		out.append("slot_size %d spoza {1, 2, 4} (M4)" % slot_size)
	if crystal_slots < 1:
		out.append("brak gniazda krysztalu – kazda Maszyna ma co najmniej jedno (autor 23.12.2026)")
	if tier == 1 and cost_scrap > 0:
		out.append("tier I nie kosztuje Zlomu (D14)")
	if tier >= 2 and cost_blood + cost_souls <= 0:
		out.append("tier II+ kosztuje walute (M5 §6)")
	out.append_array(_validate_trap())
	if name_key == "":
		out.append("brak name_key")
	return out


func _validate_trap() -> PackedStringArray:
	var out := PackedStringArray()
	if not ROLES.has(role):
		out.append("nieznana rola '%s' (%s)" % [role, ROLES])
	if not EFFECTS.has(effect):
		out.append("nieznany efekt '%s'" % effect)
		return out
	if AURAS.has(effect) != (work_time_s <= 0.0):
		out.append("work_time_s: 0 tylko dla efektow stalych (%s)" % [AURAS])
	if DAMAGE_EFFECTS.has(effect) != (damage > 0.0):
		out.append("damage > 0 tylko i zawsze dla efektow %s" % [DAMAGE_EFFECTS])
	if (str(EFFECTS[effect]) != "") != (power > 0.0):
		out.append("power > 0 tylko i zawsze, gdy efekt '%s' go uzywa" % effect)
	if FRACTION_EFFECTS.has(effect) and power >= 1.0:
		out.append("power efektu '%s' musi byc < 1" % effect)
	if TIMED_EFFECTS.has(effect) != (effect_s > 0.0):
		out.append("effect_s > 0 tylko i zawsze dla efektow %s" % [TIMED_EFFECTS])
	if targets < 1 or reach < 1 or hp_mult <= 0.0 or souls < 0:
		out.append("targets >= 1, reach >= 1, hp_mult > 0, souls >= 0")
	return out
