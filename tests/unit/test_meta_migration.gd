extends "res://tests/fixtures/legacy_test.gd"
## M3 §12: Meta schemat 2 (perki) – migracja 1 → 2, round-trip, plik z nowszego schematu nie jest nadpisywany.

const TMP := preload("res://tests/tmp_paths.gd")

var test_path: String = TMP.path("test_meta_migration.json")

var _old_path: String
var _old_enabled: bool


func before_each() -> void:
	_old_path = Save.path
	_old_enabled = Save.enabled
	Save.path = test_path
	Save.enabled = true
	Save.delete_save()
	Meta.reset()


func after_each() -> void:
	Save.delete_save()
	Save.path = _old_path
	Save.enabled = _old_enabled
	Save.read_only = false
	Meta.reset()


func _v1() -> Dictionary:
	return {
		"schema": 1, "scars": 17, "lives_played": 4, "perks_owned": ["sand_reserve", "fifth_slot"],
		"perks_paid": {"sand_reserve": 4}, "characters_unlocked": ["condemned"], "character_goals": {},
		"machines_known": ["key_chest"], "tutorial_flags": {"FIRST_SAND": true}, "circle_unlocked": 1,
		"totals": {"kills": 9, "spared": 3, "survivors": 1, "lives": 4, "time_s": 700},
	}


func test_v1_loads() -> void:
	var m := Meta.migrate(_v1())
	assert_eq(int(m["schema"]), Meta.SCHEMA_VERSION)
	assert_eq(m["best_life_s"], 0.0)
	assert_eq(m["totals"]["trials_won"], 0)
	assert_eq(int(m["scars"]), 21, "17 na koncie + 4 wydane")
	Meta.load_from_dict(_v1())
	assert_eq(Meta.scars, 21)
	assert_eq(Meta.shares_seen, 0, "ekran dorysuje cala linie")
	assert_eq(int(Meta.totals["trials_won"]), 0)
	assert_eq(Meta.to_dict()["schema"], Meta.SCHEMA_VERSION)


func test_v1_save_file_loads() -> void:
	var f := FileAccess.open(test_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "meta": _v1(), "rng": {}}))
	f.close()
	assert_true(Save.load_meta())
	assert_eq(Meta.lives_played, 4)
	assert_true(Save.save_meta())
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(test_path))
	assert_eq(int(d["meta"]["schema"]), Meta.SCHEMA_VERSION, "zapis po wczytaniu – nowy schemat")


func test_roundtrip() -> void:
	Meta.scars = 30
	Meta.lives_played = 7
	Meta.shares_seen = 12
	Meta.best_life_s = 412.5
	Meta.totals["trials_won"] = 6
	var d := Meta.to_dict()
	Meta.reset()
	Meta.load_from_dict(JSON.parse_string(JSON.stringify(d)))
	assert_eq(JSON.stringify(Meta.to_dict()), JSON.stringify(d))
	assert_true(Save.save_meta())
	Meta.reset()
	assert_true(Save.load_meta())
	assert_almost_eq(Meta.best_life_s, 412.5, 0.0001)
	assert_eq(Meta.shares_seen, 12)


func test_newer_schema_is_read_only() -> void:
	var meta := _v1()
	meta["schema"] = Meta.SCHEMA_VERSION + 1
	var f := FileAccess.open(test_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "meta": meta}))
	f.close()
	Meta.scars = 3
	assert_false(Save.load_meta())
	assert_true(Save.read_only)
	assert_eq(Meta.scars, 3, "Meta bez zmian")
	assert_false(Save.save_meta(), "nie nadpisuje pliku z nowszej wersji")
	assert_push_warning_count(2)


# M5 (recenzja M5 uwaga 1): schemat 2 -> 3 dodaje last_life_top_family "".
func _v2() -> Dictionary:
	var d := _v1()
	d.erase("last_life_top_family")
	d.erase("carried_helper")
	d["schema"] = 2
	return d


func test_v2_to_v3_adds_top_family() -> void:
	var m := Meta.migrate(_v2())
	assert_eq(int(m["schema"]), Meta.SCHEMA_VERSION)
	assert_eq(m["last_life_top_family"], "")
	Meta.last_life_top_family = &"penance"
	Meta.load_from_dict(_v2())
	assert_eq(Meta.last_life_top_family, &"")
	assert_eq(Meta.scars, 21)
	assert_eq(int(Meta.to_dict()["schema"]), Meta.SCHEMA_VERSION)


# M6: schemat 3 -> 4 dodaje carried_helper "" (One Stays).
func test_v3_to_v4_adds_carried_helper() -> void:
	var d := Meta.migrate(_v1())
	d.erase("carried_helper")
	d["schema"] = 3
	var m := Meta.migrate(d)
	assert_eq(int(m["schema"]), Meta.SCHEMA_VERSION)
	assert_eq(m["carried_helper"], "")
	Meta.carried_helper = &"executioner"
	Meta.load_from_dict(d)
	assert_eq(Meta.carried_helper, &"")
	Meta.carried_helper = &"confessor"
	var once := Meta.to_dict()
	Meta.load_from_dict(once)
	assert_eq(Meta.to_dict(), once, "round-trip z carried_helper")


## M11: zapis schematu 5 (M9/M10) bez pol postaci – wczytuje sie jako Skazaniec, schemat 6 po zapisie.
func test_v5_save_without_characters_loads_as_condemned() -> void:
	var v5 := {"schema": 5, "scars": 33, "lives_played": 12, "perks_owned": ["pact_of_hours"],
		"perks_paid": {"pact_of_hours": 30}, "active_pact": "pact_of_hours", "best_life_s": 410.0, "wins": 0,
		"best_years": 21.0, "circle_unlocked": 5}
	var f := FileAccess.open(test_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "meta": v5, "rng": {}}))
	f.close()
	assert_true(Save.load_meta())
	assert_eq(Meta.last_character, &"condemned")
	assert_eq(Meta.character_goals, {})
	assert_eq(Meta.scars, 63, "33 + 30 wydane na usuniety Pakt")
	assert_eq(Meta.characters_unlocked, _passed(63), "postacie z minietych progow kursu")
	assert_true(Save.save_meta())
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(test_path))
	assert_eq(int(d["meta"]["schema"]), Meta.SCHEMA_VERSION)
	assert_eq(d["meta"]["last_character"], "condemned")
	for k: String in ["best_years", "active_pact", "pact_circle", "tutorial_flags"]:
		assert_false((d["meta"] as Dictionary).has(k), "22.12.2026: dawne pole %s ignorowane" % k)


## 7 -> 8: czas zamkniecia z level_best tylko dla zamknietego poziomu z rekordem na ostatniej fali.
func test_v7_best_times() -> void:
	var last := LevelSystem.waves(1, 1)
	var m := Meta.migrate({"schema": 7, "levels_closed": ["1:1", "1:2"], "level_best": {
		"1:1": {"wave": last, "time_s": 420.5}, "1:2": {"wave": 3, "time_s": 50.0}, "1:3": {"wave": 5, "time_s": 9.0}}})
	assert_eq(int(m["schema"]), Meta.SCHEMA_VERSION)
	assert_eq(m["level_times"], {"1:1": 420.5})
	Meta.load_from_dict(m)
	assert_almost_eq(LevelSystem.best_time(1, 1), 420.5, 0.001)
	Meta.reset()


## Skazaniec i postacie, ktorych prog kursu <= shares.
func _passed(shares: int) -> Array[StringName]:
	var out: Array[StringName] = [&"condemned"]
	for d in CharacterSystem.all_defs():
		if not d.is_starter() and ShareTrackSystem.threshold("person", d.id) <= shares:
			out.append(d.id)
	return out


## 9 -> 10 (Kurs udzialow): kurs laczny = konto + wszystko wydane w Aktach, raz; odblokowane postacie zostaja, minięte
## progi odblokowuja od razu; pola perkow (takze nieznanych) znikaja.
func test_v9_shares_become_total() -> void:
	var d := {"schema": 9, "scars": 7, "lives_played": 20, "perks_owned": ["sand_reserve", "pact_of_hours", "nope"],
		"perks_paid": {"sand_reserve": 4, "pact_of_hours": 60, "nope": 40}, "perk_choices": {"nope": "x"},
		"characters_unlocked": ["condemned", "clockmaker"], "some_future_field": [1, {"a": 2}]}
	var f := FileAccess.open(test_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "meta": d, "rng": {}}))
	f.close()
	assert_true(Save.load_meta())
	assert_eq(Meta.scars, 111)
	assert_true(Meta.characters_unlocked.has(&"clockmaker"), "juz odblokowana zostaje mimo wyzszego progu")
	for c in _passed(111):
		assert_true(Meta.characters_unlocked.has(c), String(c))
	assert_true(Save.save_meta())
	assert_true(Save.load_meta())
	assert_eq(Meta.scars, 111, "drugie wczytanie nic nie dodaje")
	for k: String in ["perks_owned", "perks_paid", "perk_choices", "some_future_field"]:
		assert_false(Meta.to_dict().has(k), k)
	GameAPI.start_life({"seed": 1})
	GameAPI.advance(5)
	assert_true(Run.is_alive)
	GameAPI.end_life(&"test")


## Zepsute wartosci pol perkow nie wysypuja wczytania.
func test_v9_broken_perk_fields() -> void:
	Meta.load_from_dict({"schema": 9, "scars": 5, "perks_owned": "x", "perks_paid": [1], "characters_unlocked": null})
	assert_eq(Meta.scars, 5)
	assert_eq(Meta.characters_unlocked, [&"condemned"] as Array[StringName])
