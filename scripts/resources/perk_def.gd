# Staly perk kupowany za Blizny na ekranie Miedzy zyciami (M5). Dane: data/perks/*.tres (Projektant perkow).
# Dziala od startu nastepnego zycia: LifeSystem nakłada modifiers przez Run.add_modifier(&"perk:<id>", ...).
# Specyfikacja: docs/mechaniki/between_lives.md. Staty: docs/mechaniki/STATY.md.
class_name PerkDef
extends Resource

## Galezie drzewka (kolejnosc kolumn na ekranie 09). M6: AUTOMATION (etapy 4, 6, 7) na koncu – liczby w zapisie bez zmian.
enum Branch { HOURGLASS, TRAPS, VICTIMS, HELPERS, ENVELOPES, GAMBLE, KEYS, AUTOMATION }

const TIER_MAX := 3

@export var id: StringName
@export var name_key: String
@export var desc_key: String
@export var branch: Branch = Branch.HOURGLASS
## 1..3; kupno tieru n wymaga posiadania tieru n-1 w tej samej galezi.
@export_range(1, 3) var tier: int = 1
@export_range(1, 10000) var cost_scars: int = 5            # ROBOCZE (wartosc w .tres)
## Stat Balance -> {"add": float, "mult": float} (brak klucza = add 0 / mult 1).
@export var modifiers: Dictionary[StringName, Dictionary] = {}
## Schematy odblokowane na stale w chwili zakupu (Meta.unlock_schematic).
@export var grants_schematics: Array[StringName] = []
## M8: klucze nadawane na stale w chwili zakupu (Meta.add_key; LifeSystem.apply_perks dopelnia stare zapisy).
@export var grants_keys: Array[StringName] = []
## M8: odnoga spoza siatki galezi x tier – kupno wymaga posiadania tego perka (&"" = perk siatki).
## Odnoga nie liczy sie do drzewka 8 x 3 ani do kolejnosci tierow; branch/tier tylko do opisu.
@export var requires_perk: StringName = &""
## Widoczny w drzewku, ale niekupowalny (mechanika w kolejnym kamieniu: KEYS – M8, GAMBLE III – M7).
@export var coming_soon: bool = false
@export var icon: Texture2D


## Zrodlo modyfikatorow w Run (np. &"perk:hourglass_1").
func source() -> StringName:
	return StringName("perk:%s" % id)


## M8: perk-odnoga (requires_perk ustawione).
func is_extra() -> bool:
	return requires_perk != &""


func add_of(stat_name: StringName) -> float:
	var m: Dictionary = modifiers.get(stat_name, {})
	return float(m.get("add", 0.0))


func mult_of(stat_name: StringName) -> float:
	var m: Dictionary = modifiers.get(stat_name, {})
	return float(m.get("mult", 1.0))


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if tier < 1 or tier > TIER_MAX:
		out.append("tier %d poza 1..%d" % [tier, TIER_MAX])
	if cost_scars < 1:
		out.append("cost_scars < 1")
	if name_key == "" or desc_key == "":
		out.append("brak name_key / desc_key")
	var ranges := Balance.new().stat_ranges()
	for stat_name: StringName in modifiers:
		if not ranges.has(stat_name):
			out.append("modifiers: nieznany stat '%s' (brak pola Balance)" % stat_name)
			continue
		if Balance.NON_PERKABLE.has(stat_name):
			out.append("modifiers: stat '%s' nie jest modyfikowalny perkami" % stat_name)
		var m: Variant = modifiers[stat_name]
		if not m is Dictionary:
			out.append("modifiers['%s'] nie jest slownikiem {add, mult}" % stat_name)
			continue
		for k: Variant in (m as Dictionary):
			if str(k) != "add" and str(k) != "mult":
				out.append("modifiers['%s']: nieznany klucz '%s' (tylko add, mult)" % [stat_name, k])
		if mult_of(stat_name) <= 0.0:
			out.append("modifiers['%s']: mult <= 0" % stat_name)
		if is_zero_approx(add_of(stat_name)) and is_equal_approx(mult_of(stat_name), 1.0):
			out.append("UWAGA: modifiers['%s'] nic nie zmienia (add 0, mult 1)" % stat_name)
	if requires_perk == id and id != &"":
		out.append("requires_perk wskazuje na siebie")
	elif requires_perk != &"" and not ResourceLoader.exists("res://data/perks/%s.tres" % requires_perk):
		out.append("requires_perk: perk '%s' nie istnieje w data/perks/" % requires_perk)
	for kid in grants_keys:
		if kid == &"":
			out.append("grants_keys: pusty klucz")
		elif not Rooms.is_room(kid):
			out.append("grants_keys: klucz '%s' nie otwiera zadnego pomieszczenia (Rooms.ROOMS)" % kid)
	if modifiers.is_empty() and grants_schematics.is_empty() and grants_keys.is_empty() and not coming_soon:
		out.append("UWAGA: perk bez modyfikatorow i schematow")
	for sid in grants_schematics:
		if not ResourceLoader.exists("res://data/schematics/%s.tres" % sid):
			out.append("grants_schematics: schemat '%s' nie istnieje w data/schematics/" % sid)
	return out
