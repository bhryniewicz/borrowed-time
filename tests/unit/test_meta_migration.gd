extends GutTest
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
		"machines_known": ["horn_crusher"], "tutorial_flags": {"FIRST_SAND": true}, "circle_unlocked": 1,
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


## 12 -> 13: wspolna glebia -> kazda postac z wygrana; poziom 2 („bez umow”) -> pierwszy znak; pieczatki osobno.
func test_v12_shared_depth_goes_to_winners() -> void:
	var first := str(PhaseSystem.Depth.base())
	var d := {"schema": 12, "deep_unlocked": true, "boss_stamps": {first: 4, "8": 1}, "character_goals": {
		"recruited_total": 3, "done_by_character": {"butcher": 1, "penitent": 2}}}
	Meta.load_from_dict(JSON.parse_string(JSON.stringify(d)))
	assert_eq(Meta.boss_stamps, {"butcher": {first: 1}, "penitent": {first: 1}})
	assert_eq(Meta.character_goals, {"recruited_total": 3, "marks_by_character": {"penitent": ["clean"]}})
	assert_true(PhaseSystem.Depth.is_open(&"butcher") and not PhaseSystem.Depth.is_open(&"condemned"))
	assert_false(Meta.to_dict().has("deep_unlocked"))
	d["character_goals"]["done_by_character"] = {"butcher": 1}
	Meta.load_from_dict(d)
	assert_eq(Meta.boss_stamps, {"butcher": {first: 4, "8": 1}}, "jedyny zwyciezca przejmuje wszystko")


## Wygrane sprzed 5 pieter (schemat < 12) nie otwieraja glebi; w schemacie 10 poziom 2 nic nie znaczyl.
func test_old_wins_open_nothing() -> void:
	var d := {"schema": 10, "wins": 9, "deep_unlocked": true, "character_goals": {"recruited_total": 3,
		"done_by_character": {"butcher": 1, "penitent": 2}}}
	Meta.load_from_dict(d)
	assert_eq([Meta.wins, Meta.boss_stamps, Meta.character_goals], [9, {}, {"recruited_total": 3}])
	assert_eq(int(d["character_goals"]["done_by_character"]["penitent"]), 2, "zrodlo bez zmian")
	d["schema"] = 11
	Meta.load_from_dict(d)
	assert_eq(CharacterSystem.marks_of(&"penitent"), ["clean"])
	Meta.load_from_dict({"schema": 10, "character_goals": {"done_by_character": [1]}})
	assert_eq(Meta.character_goals, {}, "zepsute pole znika")


## Licznik przystankow na pelnym ekranie (napis pod paskiem trasy); stary zapis bez pola = 0.
func test_full_stops_roundtrip() -> void:
	Meta.full_stops = 4
	var d: Dictionary = JSON.parse_string(JSON.stringify(Meta.to_dict()))
	Meta.reset()
	assert_eq(Meta.full_stops, 0)
	Meta.load_from_dict(d)
	assert_eq(Meta.full_stops, 4)
	d.erase("full_stops")
	Meta.load_from_dict(d)
	assert_eq(Meta.full_stops, 0)
