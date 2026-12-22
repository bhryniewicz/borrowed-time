extends GutTest
# Autor 19.12.2026: usuniete stany i pola – Maszyna bez przerwy po cyklu (cooldown) i bez licznika bezczynnosci
# (idle_ticks / idle_long), pomocnik bez stanu waiting (idle + reason). Stary zapis zycia z tymi polami ma sie
# wczytac: SaveCodec pomija nieznane pola, after_load mapuje cooldown -> idle i waiting -> idle (reason zostaje).
# Stara Meta z flaga samouczka FIRST_HELPER_WAITING (wpis usuniety) tez sie wczytuje.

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


## Pola obiektu w zapisie (systems.<root>.<pole>[i].f).
static func _fields(state: Dictionary, root: String, field: String, i: int) -> Dictionary:
	return ((state["systems"][root][field] as Array)[i] as Dictionary)["f"]


func test_old_run_save_with_removed_states_loads() -> void:
	GameAPI.start_life({"seed": 5})
	var h := Run.helpers.add(&"executioner", HelperSystem.ORIGIN_HIRE)
	assert_not_null(h)
	GameAPI.advance(5)
	var d := Save.run_to_dict()
	var state: Dictionary = JSON.to_native(d["state"])
	# Zapis „sprzed zmiany”: Maszyna w przerwie z licznikami, pomocnik czekajacy z licznikiem czekania.
	var mf := _fields(state, "machines", "instances", 0)
	mf["state"] = &"cooldown"
	mf["cooldown_left_ticks"] = 10
	mf["idle_ticks"] = 300
	mf["idle_long"] = true
	var hf := _fields(state, "helpers", "list", 0)
	hf["state"] = &"waiting"
	hf["reason"] = &"no_match"
	hf["waiting_ticks"] = 40
	(state["systems"]["helpers"] as Dictionary)["_gone_waiting_ticks"] = 7
	d["state"] = JSON.from_native(state)
	var r := GameAPI.resume_from_save(JSON.parse_string(JSON.stringify(d)))
	assert_true(bool(r["ok"]), str(r))
	var m: MachineSystem.MachineInst = Run.machines.instances[0]
	assert_eq(m.state, MachineSystem.IDLE, "cooldown -> idle")
	var h2: HelperSystem.HelperInst = Run.helpers.list[0]
	assert_eq(h2.state, HelperSystem.IDLE, "waiting -> idle")
	assert_eq(h2.reason, HelperSystem.REASON_NO_MATCH, "powod zostaje")
	GameAPI.advance(20)
	assert_true(Run.is_alive)
	var snap: Dictionary = Run.snapshot()
	assert_false((snap["machines"][0] as Dictionary).has("idle_long"))
	# Round-trip po wczytaniu – stabilny (bez usunietych pol).
	var d2 := Save.run_to_dict()
	var text := JSON.stringify(d2["state"])
	assert_false(text.contains("cooldown_left_ticks") or text.contains("idle_ticks") or text.contains("waiting_ticks"))


func test_legacy_cooldown_with_onyx_repeat_starts_cycle() -> void:
	GameAPI.start_life({"seed": 5})
	var m: MachineSystem.MachineInst = Run.machines.instances[0]
	var v := Run.victims.make_victim(&"medium", &"plain")
	m.state = MachineSystem.LEGACY_COOLDOWN
	m.repeat_victims = [v]
	Run.machines.after_load()
	assert_eq(m.state, MachineSystem.ACTIVE, "Onyks: drugi cykl rusza od razu")
	assert_true(m.repeating)


## 22.12.2026: konto sprzed usuniecia samouczka, Kopert i wyboru Paktu wczytuje sie; nieznane pola ignorowane.
func test_old_meta_with_removed_fields_loads() -> void:
	Meta.scars = 31
	Meta.lives_played = 9
	var d := Meta.to_dict()
	d["tutorial_flags"] = {"FIRST_SAND": true, "FIRST_ENVELOPE": true}
	d["active_pact"] = "pact_of_hours"
	d["pact_circle"] = 5
	d["perks_owned"] = ["cheap_envelopes", "wax_seal", "pact_of_hours", "pact_of_flesh"]
	d["perks_paid"] = {"cheap_envelopes": 8, "wax_seal": 25, "pact_of_hours": 60, "pact_of_flesh": 62}
	Meta.reset()
	Meta.load_from_dict(JSON.parse_string(JSON.stringify(d)))
	assert_eq(Meta.scars, 31)
	assert_eq(Meta.lives_played, 9)
	assert_eq(Meta.perks_owned.size(), 4, "wyryte perki bez efektu zostaja do resetu")
	for k: String in ["tutorial_flags", "active_pact", "pact_circle"]:
		assert_false(Meta.to_dict().has(k), k)
	GameAPI.start_life({"seed": 1})
	GameAPI.advance(20)
	assert_true(Run.is_alive)
	GameAPI.end_life(&"test")
	assert_eq(ScarTreeSystem.reset()["refund"], 155, "reset oddaje takze Blizny za perki bez efektu")
