extends GutTest

const TMP := preload("res://tests/tmp_paths.gd")

var file_path: String = TMP.path("test_meta_profile.json")


func after_each() -> void:
	Meta.reset()


func test_to_dict_load_from_dict_identity() -> void:
	Meta.reset()
	Meta.scars = 42
	Meta.lives_played = 3
	Meta.perks_owned = [&"sand_reserve", &"deep_pockets"]
	Meta.perks_paid = {"sand_reserve": 15}
	Meta.characters_unlocked = [&"condemned", &"gambler"]
	Meta.machines_known = [&"sand_cage"]
	Meta.tutorial_flags = {"first_wave": true}
	Meta.circle_unlocked = 2
	Meta.totals["kills"] = 10
	Meta.active_pact = &"pact_of_flesh"
	Meta.best_life_s = 245.5
	Meta.perk_choices = {"pact_of_the_flock": "confessor"}
	Meta.last_life_top_family = &"penance"
	var d1 := Meta.to_dict()
	Meta.reset()
	Meta.load_from_dict(d1)
	assert_eq(Meta.to_dict(), d1)
	# Przez JSON (liczby jako float) – nadal identycznie.
	Meta.reset()
	Meta.load_from_dict(JSON.parse_string(JSON.stringify(d1)))
	assert_eq(JSON.stringify(Meta.to_dict()), JSON.stringify(d1))
	assert_eq(Meta.perk_choices, {"pact_of_the_flock": "confessor"})
	assert_eq(Meta.last_life_top_family, &"penance")


func test_fresh_meta_defaults() -> void:
	Meta.reset()
	var d := Meta.to_dict()
	assert_eq(d["schema"], Meta.SCHEMA_VERSION)
	assert_eq(d["characters_unlocked"], ["condemned"])
	assert_eq(d["circle_unlocked"], 1)


func test_load_from_file_arg() -> void:
	Meta.reset()
	Meta.scars = 77
	Meta.lives_played = 5
	var f := FileAccess.open(file_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(Meta.to_dict()))
	f.close()
	Meta.reset()
	assert_true(Meta.load_from_file(file_path))
	assert_eq(Meta.scars, 77)
	assert_eq(Meta.lives_played, 5)
	DirAccess.remove_absolute(file_path)


## 21.12.2026: perki usuniete z gry znikaja z zapisu, zaplacone Blizny wracaja; drugie wczytanie nic nie dodaje.
func test_removed_perks_refunded() -> void:
	Meta.reset()
	var d := Meta.to_dict()
	d["scars"] = 10
	d["perks_owned"] = ["sand_reserve", "torn_corner", "remembered_drawing", "cheaper_ink"]
	d["perks_paid"] = {"sand_reserve": 15, "torn_corner": 20, "remembered_drawing": 30}
	d["perk_choices"] = {"remembered_drawing": "verdict", "pact_of_the_flock": "confessor"}
	Meta.load_from_dict(d)
	assert_eq(Meta.perks_owned, [&"sand_reserve"] as Array[StringName])
	assert_eq(Meta.scars, 60, "10 + zwrot 20 + 30 (bez zapisanej ceny – bez zwrotu)")
	assert_eq(Meta.perk_choices, {"pact_of_the_flock": "confessor"})
	assert_false(Meta.perks_paid.has("torn_corner"))
	Meta.load_from_dict(Meta.to_dict())
	assert_eq(Meta.scars, 60, "zwrot tylko raz")
	Meta.reset()
