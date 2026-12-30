# PRZYKŁADOWA oś „kursu udziałów” dla sondy i testów – kolejność i progi wymyślone na potrzeby podglądu, to NIE jest
# balans ani kanon gry. Nazwy i ikony pochodzą z prawdziwych rzeczy w grze; zdania: UI_SHARES_D_<ID>.
extends RefCounted

# rodzaj, id, ikona (data/assets.json; dawne Maszyny i Spowiednik – ikony zastępcze), klucz nazwy, próg w udziałach
const TRACK: Array = [
	["machine", "needle_chair", "icon_machine_fear_condenser", "MACHINE_NEEDLE_CHAIR_NAME", 5],
	["person", "butcher", "char_glyph_butcher", "CHAR_BUTCHER_NAME", 15],
	["crystal", "garnet", "icon_crystal_garnet", "CRYSTAL_GARNET_NAME", 30],
	["machine", "iron_maiden", "icon_machine_horn_crusher", "MACHINE_IRON_MAIDEN_NAME", 50],
	["form", "scrap_stash", "icon_perk_scrap_stash", "PERK_SCRAP_STASH_NAME", 75],
	["symbol", "seal", "reel_sym_seal", "UI_SHARES_SYM_SEAL", 105],
	["person", "penitent", "char_glyph_penitent", "CHAR_PENITENT_NAME", 140],
	["machine", "acid_vat", "icon_machine_ecto_still", "MACHINE_ACID_VAT_NAME", 180],
	["form", "sand_reserve", "icon_perk_sand_reserve", "PERK_SAND_RESERVE_NAME", 225],
	["machine", "cage_of_shame", "icon_machine_resonance_cage", "MACHINE_CAGE_OF_SHAME_NAME", 275],
	["crystal", "onyx", "icon_crystal_onyx", "CRYSTAL_ONYX_NAME", 330],
	["job", "circle_2", "level_case_seal_2", "UI_CIRCLE_TITLE_2", 390],
	["form", "steady_hand", "icon_perk_steady_hand", "PERK_STEADY_HAND_NAME", 455],
	["machine", "clock_collar", "icon_machine_penance_clock", "MACHINE_CLOCK_COLLAR_NAME", 525],
	["helper", "confessor", "char_glyph_penitent", "HELPER_CONFESSOR_NAME", 600],
	["person", "gambler", "char_glyph_gambler", "CHAR_GAMBLER_NAME", 680],
	["symbol", "wanted", "reel_sym_wanted", "UI_SHARES_SYM_WANTED", 765],
	["machine", "great_wheel", "icon_machine_relic_mill", "MACHINE_GREAT_WHEEL_NAME", 855],
	["form", "quick_recruit", "icon_perk_quick_recruit", "PERK_QUICK_RECRUIT_NAME", 950],
	["machine", "breath_chamber", "icon_machine_mist_compressor", "MACHINE_BREATH_CHAMBER_NAME", 1050],
	["crystal", "opal", "icon_crystal_opal", "CRYSTAL_OPAL_NAME", 1155],
	["job", "circle_5", "level_case_seal_5", "UI_CIRCLE_TITLE_5", 1265],
	["machine", "blood_jar", "icon_machine_soul_separator", "MACHINE_BLOOD_JAR_NAME", 1380],
	["person", "clockmaker", "char_glyph_clockmaker", "CHAR_CLOCKMAKER_NAME", 1500],
	["symbol", "survivor", "reel_sym_survivor", "UI_SHARES_SYM_SURVIVOR", 1755],
	["machine", "coil_of_fate", "icon_machine_sigil_projector", "MACHINE_COIL_OF_FATE_NAME", 1890],
	["job", "circle_9", "level_case_seal_9", "UI_CIRCLE_TITLE_9", 2030],
]


# Poziomy kursu: próg w udziałach i to, co odblokowuje. Nie każdy poziom coś daje, a niektóre dają 2–3 rzeczy naraz.
const LEVELS: Array = [
	[5, ["needle_chair"]], [15, ["butcher", "garnet"]], [30, []], [50, ["iron_maiden"]],
	[75, ["scrap_stash", "seal", "penitent"]], [105, []], [140, []], [180, ["acid_vat"]],
	[225, ["sand_reserve", "cage_of_shame"]], [275, []], [330, ["onyx", "circle_2", "steady_hand"]], [390, []],
	[455, ["clock_collar"]], [525, ["confessor", "gambler"]], [600, []], [680, []],
	[765, ["wanted", "great_wheel", "quick_recruit"]], [855, []], [950, ["breath_chamber"]],
	[1050, ["opal", "circle_5"]], [1155, []], [1265, ["blood_jar"]], [1380, []],
	[1500, ["clockmaker", "survivor"]], [1625, []], [1755, ["coil_of_fate"]], [1890, []],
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
