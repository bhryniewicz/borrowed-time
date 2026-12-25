# Krysztal (data/crystals/*.tres): efekt zalezy od rodziny Maszyny, do ktorej trafi (M7). Efekty to wpisy
# {effect: <id z effects_catalog.json, kind "crystal">, value: liczba albo sciezka balance.json}. Czyta je
# TrapSystem (trap_*), a w dawnych rodzinach MachineSystem (cycle_mult, repeat_cycle_chance) i ResolveSystem (reszta).
# Krysztal to referencja do definicji.
# Specyfikacja: docs/mechaniki/04_czesci_i_krysztaly.md §2.3–2.5; kamien M4 §5–7.
class_name CrystalDef
extends Resource

const FAMILIES: Array[StringName] = MachineDef.FAMILIES + MachineDef.LEGACY_FAMILIES
## Kilka krysztalow w jednej Maszynie (gniazda > 1): te efekty sie mnoza / licza najwyzsza wartosc, reszta sie sumuje.
## ROBOCZE – sklada sie w Maszynach tier III (2 gniazda, autor 24.12.2026).
const STACK_MULT: Array[StringName] = [&"cycle_mult", &"trap_rate_mult"]
const STACK_MAX: Array[StringName] = [&"loot_x3_mult", &"backfire_s", &"survive_rolls"]

@export var id: StringName = &""
@export var name_key: String = ""
## Opis per rodzina: {"verdict": "CRYSTAL_QUARTZ_VERDICT_DESC", …} (tooltip zakladki CRYSTALS).
@export var desc_key_by_family: Dictionary = {}
## Q-111 (M8): liczby w opisach rodzin (TextFmt) – {nazwa: [zrodlo, format]}, wspolne dla wszystkich rodzin, np.
## {"cycle": ["@effects.verdict.0.value", "mult"]} (wartosc efektu moze byc sciezka balance.json).
## UI: desc_text(rodzina).
@export var desc_args: Dictionary = {}
## 2 Kwarc / 3 Granat, Ametyst (ROBOCZE) / 4 Onyks / 5 Opal. Autor: krysztaly nie sa drabina rzadkosci – pole sluzy
## tylko kolejnosci w UI, sile rozblysku wygranej i wyborowi "najtanszego" w kredycie.
@export_range(2, 5) var rarity: int = 2
## {"verdict": [{"effect": "cycle_mult", "value": "crystals.quartz_verdict_cycle"}], "penance": […], "trial": […]}
@export var effects: Dictionary = {}
## id ikony 32 px (zakladka) i 16 px (bryla Maszyny) w data/assets.json (Grafik).
@export var icon_id: StringName = &""
@export var art_id: StringName = &""
@export var note: String = ""


## Wartosc efektu w rodzinie (sciezka balance.json rozwiazana) albo default, gdy krysztal go nie ma.
func value(family: StringName, effect: StringName, default: float = 0.0) -> float:
	for e: Variant in effects.get(String(family), []):
		if e is Dictionary and StringName(str(e.get("effect", ""))) == effect:
			return DB.balance.resolve_num(e.get("value", null), default)
	return default


## Zlozenie wartosci tego samego efektu z dwoch krysztalow.
static func stack(effect: StringName, a: float, b: float) -> float:
	if STACK_MULT.has(effect):
		return a * b
	return maxf(a, b) if STACK_MAX.has(effect) else a + b


func has_effect(family: StringName, effect: StringName) -> bool:
	for e: Variant in effects.get(String(family), []):
		if e is Dictionary and StringName(str(e.get("effect", ""))) == effect:
			return true
	return false


## Lista efektow rodziny z rozwiazanymi wartosciami (UI tooltip, snapshot): [{effect, value}].
func effects_json(family: StringName) -> Array:
	var out: Array = []
	for e: Variant in effects.get(String(family), []):
		if e is Dictionary:
			out.append({"effect": str(e.get("effect", "")), "value": DB.balance.resolve_num(e.get("value", null), 0.0)})
	return out


## Holder TextFmt opisu rodziny: {desc_key, desc_args, effects} – sciezki "@effects.<rodzina>.<i>.value" dzialaja.
func desc_holder(family: StringName) -> Dictionary:
	return {"desc_key": str(desc_key_by_family.get(String(family), "")), "desc_args": desc_args, "effects": effects}


## Opis rodziny z liczbami z danych (Q-111).
func desc_text(family: StringName) -> String:
	return TextFmt.text(desc_holder(family))


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if name_key == "":
		out.append("brak name_key")
	var known := {}
	for e: Variant in DB.effects:
		if e is Dictionary and str(e.get("kind", "")) == "crystal":
			known[str(e.get("id", ""))] = true
	for fam: Variant in effects:
		if not FAMILIES.has(StringName(str(fam))):
			out.append("nieznana rodzina '%s' w effects" % fam)
			continue
		for e: Variant in effects[fam]:
			if not e is Dictionary:
				out.append("%s: efekt nie jest slownikiem" % fam)
				continue
			var eid := str(e.get("effect", ""))
			if not known.has(eid):
				out.append("%s: efekt '%s' spoza effects_catalog.json (kind crystal)" % [fam, eid])
			var v: Variant = e.get("value", null)
			if v is String and DB.balance != null and not DB.balance.has_value(v):
				out.append("%s.%s: brak sciezki '%s' w balance.json" % [fam, eid, v])
	for fam in MachineDef.FAMILIES:
		if not effects.has(String(fam)):
			out.append("brak efektow dla rodziny %s (M7)" % fam)
	return out
