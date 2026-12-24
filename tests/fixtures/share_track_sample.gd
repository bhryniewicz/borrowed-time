# PRZYKŁADOWA oś „kursu udziałów” dla sondy i testów – kolejność i progi wymyślone na potrzeby podglądu, to NIE jest
# balans ani kanon gry. Nazwy i ikony pochodzą z prawdziwych rzeczy w grze; zdania: UI_SHARES_D_<ID>.
extends RefCounted

# rodzaj, id, ikona (data/assets.json), klucz nazwy, próg w udziałach
const TRACK: Array = [
	["machine", "needle_chair", "icon_machine_needle_chair", "MACHINE_NEEDLE_CHAIR_NAME", 5],
	["person", "butcher", "char_glyph_butcher", "CHAR_BUTCHER_NAME", 15],
	["crystal", "garnet", "icon_crystal_garnet", "CRYSTAL_GARNET_NAME", 30],
	["machine", "iron_maiden", "icon_machine_iron_maiden", "MACHINE_IRON_MAIDEN_NAME", 50],
	["form", "cheap_envelopes", "icon_perk_cheap_envelopes", "PERK_CHEAP_ENVELOPES_NAME", 75],
	["symbol", "seal", "reel_sym_seal", "UI_SHARES_SYM_SEAL", 105],
	["person", "penitent", "char_glyph_penitent", "CHAR_PENITENT_NAME", 140],
	["machine", "acid_vat", "icon_machine_acid_vat", "MACHINE_ACID_VAT_NAME", 180],
	["form", "sand_reserve", "icon_perk_sand_reserve", "PERK_SAND_RESERVE_NAME", 225],
	["machine", "cage_of_shame", "icon_machine_cage_of_shame", "MACHINE_CAGE_OF_SHAME_NAME", 275],
	["crystal", "onyx", "icon_crystal_onyx", "CRYSTAL_ONYX_NAME", 330],
	["job", "circle_2", "level_case_seal_2", "UI_CIRCLE_TITLE_2", 390],
	["form", "free_reroll", "icon_perk_free_reroll", "PERK_FREE_REROLL_NAME", 455],
	["machine", "clock_collar", "icon_machine_clock_collar", "MACHINE_CLOCK_COLLAR_NAME", 525],
	["helper", "confessor", "helper_confessor_icon_hd", "HELPER_CONFESSOR_NAME", 600],
	["person", "gambler", "char_glyph_gambler", "CHAR_GAMBLER_NAME", 680],
	["symbol", "crown", "reel_sym_crown", "UI_SHARES_SYM_CROWN", 765],
	["machine", "great_wheel", "icon_machine_great_wheel", "MACHINE_GREAT_WHEEL_NAME", 855],
	["form", "masters_workshop", "icon_perk_masters_workshop", "PERK_MASTERS_WORKSHOP_NAME", 950],
	["machine", "breath_chamber", "icon_machine_breath_chamber", "MACHINE_BREATH_CHAMBER_NAME", 1050],
	["crystal", "opal", "icon_crystal_opal", "CRYSTAL_OPAL_NAME", 1155],
	["job", "circle_5", "level_case_seal_5", "UI_CIRCLE_TITLE_5", 1265],
	["machine", "blood_jar", "icon_machine_blood_jar", "MACHINE_BLOOD_JAR_NAME", 1380],
	["person", "clockmaker", "char_glyph_clockmaker", "CHAR_CLOCKMAKER_NAME", 1500],
	["form", "pact_of_flesh", "icon_perk_pact_of_flesh", "PERK_PACT_OF_FLESH_NAME", 1625],
	["symbol", "survivor", "reel_sym_survivor", "UI_SHARES_SYM_SURVIVOR", 1755],
	["machine", "coil_of_fate", "icon_machine_coil_of_fate", "MACHINE_COIL_OF_FATE_NAME", 1890],
	["job", "circle_9", "level_case_seal_9", "UI_CIRCLE_TITLE_9", 2030],
]


# Poziomy kursu: próg w udziałach i to, co odblokowuje. Nie każdy poziom coś daje, a niektóre dają 2–3 rzeczy naraz.
const LEVELS: Array = [
	[5, ["needle_chair"]], [15, ["butcher", "garnet"]], [30, []], [50, ["iron_maiden"]],
	[75, ["cheap_envelopes", "seal", "penitent"]], [105, []], [140, []], [180, ["acid_vat"]],
	[225, ["sand_reserve", "cage_of_shame"]], [275, []], [330, ["onyx", "circle_2", "free_reroll"]], [390, []],
	[455, ["clock_collar"]], [525, ["confessor", "gambler"]], [600, []], [680, []],
	[765, ["crown", "great_wheel", "masters_workshop"]], [855, []], [950, ["breath_chamber"]],
	[1050, ["opal", "circle_5"]], [1155, []], [1265, ["blood_jar"]], [1380, []],
	[1500, ["clockmaker", "pact_of_flesh", "survivor"]], [1625, []], [1755, ["coil_of_fate"]], [1890, []],
	[2030, ["circle_9"]],
]


## Poziomy z rzeczami: `[{at, items: [{kind, id, icon, name_key, desc_key}, …]}, …]`.
static func make() -> Array:
	var by_id := {}
	for it: Dictionary in make_flat():
		by_id[it["id"]] = it
	return LEVELS.map(func(l: Array) -> Dictionary:
		return {"at": l[0], "items": (l[1] as Array).map(func(id: String) -> Dictionary: return by_id[id])})


## Jeden próg = jedna rzecz (poprzedni koncept, wersja 1).
static func make_flat() -> Array:
	return TRACK.map(func(r: Array) -> Dictionary:
		return {"kind": r[0], "id": r[1], "icon": r[2], "name_key": r[3], "at": r[4],
			"desc_key": "UI_SHARES_D_" + str(r[1]).to_upper()})
