extends GutTest
# Stare zapisy Meta: pola usunietych systemow (samouczek, Koperty, Pakty) sa pomijane, konto sie wczytuje.
# Zapis zycia dawnej gry odrzuca Save – test_phase_save_roundtrip.gd.

const TMP := preload("res://tests/tmp_paths.gd")

var _old: Dictionary = {}


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	_old = {"enabled": Save.enabled, "path": Save.path, "run_path": Save.run_path}
	Save.enabled = false
	Save.path = TMP.path("test_save_legacy_meta.json")
	Save.run_path = TMP.path("test_save_legacy_run.json")


func after_each() -> void:
	GameAPI.menu_open = false
	GameAPI.main_menu_open = false
	if Run.is_alive:
		GameAPI.end_life(&"test")
	Save.enabled = true
	Save.clear_run(&"test")
	Save.delete_save()
	Save.enabled = bool(_old["enabled"])
	Save.path = str(_old["path"])
	Save.run_path = str(_old["run_path"])
	DB.reset_overrides()
	Meta.reset()


## 22.12.2026: konto sprzed usuniecia samouczka, Kopert i wyboru Paktu wczytuje sie; nieznane pola ignorowane.
func test_old_meta_with_removed_fields_loads() -> void:
	Meta.scars = 31
	Meta.lives_played = 9
	var d := Meta.to_dict()
	d["schema"] = 9
	d["tutorial_flags"] = {"FIRST_SAND": true, "FIRST_ENVELOPE": true}
	d["active_pact"] = "pact_of_hours"
	d["pact_circle"] = 5
	d["perks_owned"] = ["cheap_envelopes", "wax_seal", "pact_of_hours", "pact_of_flesh"]
	d["perks_paid"] = {"cheap_envelopes": 8, "wax_seal": 25, "pact_of_hours": 60, "pact_of_flesh": 62}
	Meta.reset()
	Meta.load_from_dict(JSON.parse_string(JSON.stringify(d)))
	assert_eq(Meta.scars, 31 + 8 + 25 + 60 + 62, "kurs laczny = stan konta + wszystko wydane")
	assert_eq(Meta.lives_played, 9)
	for k: String in ["tutorial_flags", "active_pact", "pact_circle", "perks_owned", "perks_paid"]:
		assert_false(Meta.to_dict().has(k), k)
	GameAPI.start_life({"seed": 1})
	GameAPI.advance(20)
	assert_true(Run.is_alive)
	GameAPI.end_life(&"test")
