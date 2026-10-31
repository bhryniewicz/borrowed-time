# Wspolne przygotowanie testow M5 (Miedzy zyciami) – nie jest testem (brak prefiksu test_).
# Czysta Meta, perki z tests/fixtures/perks w DB, osobny plik zapisu, recznie tikowana klepsydra.
extends RefCounted

const World := preload("res://tests/fixtures/m2_world.gd")
const SAVE_PATH := "user://test_save_m5.json"
const PERKS := [&"test_sand_1", &"test_sand_2", &"test_sand_3", &"test_nests_1", &"test_keys_1"]


static func reset() -> void:
	Meta.reset()
	Run.clear_modifiers()
	World.reset_world()
	for id: StringName in PERKS:
		DB.register(&"perks", load("res://tests/fixtures/perks/%s.tres" % id))
	Save.path = SAVE_PATH
	Save.read_only = false
	Save.delete_save()
	LifeSystem.start_new_life()


static func restore() -> void:
	Save.delete_save()
	Save.path = Save.TEST_PATH
	Save.read_only = false
	Meta.reset()
	Run.clear_modifiers()
	World.restore_world()
	LifeSystem.start_new_life()


## Perk zbudowany w kodzie (do testow pojedynczych statow), wpiety do DB.
static func perk(id: StringName, stat_name: StringName, add := 0.0, mult := 1.0) -> PerkDef:
	var p := PerkDef.new()
	p.id = id
	p.branch = PerkDef.Branch.HELPERS
	p.tier = 1
	p.cost_scars = 1
	if stat_name != &"":
		p.modifiers = {stat_name: {"add": add, "mult": mult}}
	DB.register(&"perks", p)
	return p


## Klepsydra do zera przez _process (piasek plynie, life_time rosnie).
static func drain_to_death(step := 5.0) -> void:
	var guard := 0
	while not Hourglass.is_life_over() and guard < 100000:
		Hourglass._process(step)
		guard += 1


## Oczekiwane Blizny z samego czasu (bez premii) dla life_time s.
static func expected_scars(seconds: float, bonuses := 0) -> int:
	var t := floori(seconds / 60.0 * Run.stat(&"scars_per_minute") * Run.stat(&"scar_mult")) + bonuses
	return maxi(t, int(Run.stat(&"scars_min_per_life")))


static func expected_years(seconds: float) -> int:
	return int(Run.stat(&"years_per_life")) + floori(seconds / 60.0 * Run.stat(&"years_per_minute"))
