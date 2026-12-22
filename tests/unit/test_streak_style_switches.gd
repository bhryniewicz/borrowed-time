extends GutTest
# Q-308 (P-099, decyzja autora 15.11.2026): przelaczniki rozdzialu stylow w balance.json → streak.
# (1) break_on_spare: false = kanon (ocalenie nie rusza Passy), true = ocalenie zeruje Passe (reason "spare").
# (2) marked_years_per_level: 0 = bez zmian, >0 = zabity Naznaczony + stopien Passy × wartosc lat.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const PENANCE: StringName = &"needle_chair"
const VERDICT: StringName = &"sand_cage"
const LEVEL: int = 4

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	# Bez lat z czasu – Run.years tylko z Naznaczonych.
	DB.balance.override("years.time_rates", [[0, 0.0]])


func after_each() -> void:
	if rec != null:
		rec.call(&"stop")
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _start() -> void:
	GameAPI.start_life({"seed": 308})
	rec = Recorder.new(["streak_changed", "years_changed"])


func _build_streak(n: int) -> void:
	for i in n + 1:
		Run.streak.on_kill()
	assert_eq(Run.streak.level, n)


func _resolve(def_id: StringName, v: VictimSystem.VictimInst) -> Dictionary:
	var m := Run.machines.build(def_id, true)
	m.victims.append(v)
	var o: Dictionary = Run.resolve.resolve(m)[0]
	m.victims.clear()
	return o


func test_defaults_in_data() -> void:
	assert_eq(DB.balance.get_value("streak.break_on_spare", null), false, "kanon: false")
	assert_eq(float(DB.balance.get_value("streak.marked_years_per_level", -1.0)), 0.0, "domyslnie 0")


func test_break_on_spare_off_keeps_streak() -> void:
	_start()
	_build_streak(LEVEL)
	rec.call(&"clear")
	var o := _resolve(PENANCE, Run.victims.make_victim(&"medium", &"plain"))
	assert_eq(o["outcome"], "spared")
	assert_eq(Run.streak.level, LEVEL, "Pokuta nie rusza Passy (kanon)")
	assert_eq(rec.call(&"count", "streak_changed"), 0)
	Run.streak.on_kill()
	assert_eq(Run.streak.level, LEVEL + 1, "okno nadal zywe")


func test_break_on_spare_on_resets_streak() -> void:
	DB.balance.override("streak.break_on_spare", true)
	_start()
	_build_streak(LEVEL)
	rec.call(&"clear")
	var o := _resolve(PENANCE, Run.victims.make_victim(&"medium", &"plain"))
	assert_eq(o["outcome"], "spared")
	assert_eq(Run.streak.level, 0, "ocalenie zeruje Passe")
	var ev: Array = rec.call(&"of", "streak_changed")
	assert_eq(ev.size(), 1)
	assert_eq(ev[0]["reason"], "spare")
	assert_eq(int(ev[0]["prev"]), LEVEL)
	Run.streak.on_kill()
	assert_eq(Run.streak.level, 0, "okno wygaszone – seria od nowa")


func test_break_on_spare_cli_value_parses_bool() -> void:
	assert_eq(Balance.parse_cli_value("true"), true, "--override=streak.break_on_spare=true -> bool")


func test_trial_spare_resets_when_on() -> void:
	DB.balance.override("streak.break_on_spare", true)
	DB.override_def("machines/key_chest", "trial_base_survive", 100)
	_start()
	var o := {}
	for i in 20:
		_build_streak(LEVEL)
		o = _resolve(&"key_chest", Run.victims.make_victim(&"medium", &"plain"))
		if o["outcome"] == "spared":
			break
		Run.streak.reset()
		Run.streak.last_kill_tick = -1
	assert_eq(o["outcome"], "spared", "cap – do skutku")
	assert_eq(Run.streak.level, 0, "przezyta Proba zeruje Passe")
	assert_eq(rec.call(&"of", "streak_changed").back()["reason"], "spare")


func _spare_trial() -> Dictionary:
	var o := {}
	for i in 20:
		_build_streak(LEVEL)
		o = _resolve(&"key_chest", Run.victims.make_victim(&"medium", &"plain"))
		if o["outcome"] == "spared":
			break
		Run.streak.reset()
		Run.streak.last_kill_tick = -1
	return o


# Q-322 (P-102): rozdzial zrodel.
func test_break_on_spare_sources_default_both() -> void:
	assert_eq(DB.balance.get_value("streak.break_on_spare_sources", null), ["penance", "trial"],
		"domyslnie oba = zachowanie Q-308")


func test_break_on_spare_sources_penance_only_trial_keeps_streak() -> void:
	DB.balance.override("streak.break_on_spare", true)
	DB.balance.override("streak.break_on_spare_sources", ["penance"])
	DB.override_def("machines/key_chest", "trial_base_survive", 100)
	_start()
	var o := _spare_trial()
	assert_eq(o["outcome"], "spared", "cap – do skutku")
	assert_eq(Run.streak.level, LEVEL, "przezyta Proba nie rusza Passy")
	for e: Dictionary in rec.call(&"of", "streak_changed"):
		assert_ne(e["reason"], "spare")


func test_break_on_spare_sources_penance_only_penance_resets() -> void:
	DB.balance.override("streak.break_on_spare", true)
	DB.balance.override("streak.break_on_spare_sources", ["penance"])
	_start()
	_build_streak(LEVEL)
	rec.call(&"clear")
	var o := _resolve(PENANCE, Run.victims.make_victim(&"medium", &"plain"))
	assert_eq(o["outcome"], "spared")
	assert_eq(Run.streak.level, 0, "Pokuta nadal zeruje Passe")
	assert_eq(rec.call(&"of", "streak_changed").back()["reason"], "spare")


func test_break_on_spare_sources_trial_only_penance_keeps_streak() -> void:
	DB.balance.override("streak.break_on_spare", true)
	DB.balance.override("streak.break_on_spare_sources", ["trial"])
	_start()
	_build_streak(LEVEL)
	rec.call(&"clear")
	_resolve(PENANCE, Run.victims.make_victim(&"medium", &"plain"))
	assert_eq(Run.streak.level, LEVEL, "Pokuta poza lista -> Passa zostaje")
	assert_eq(rec.call(&"count", "streak_changed"), 0)


func test_break_on_spare_sources_cli_value_parses_array() -> void:
	assert_eq(Balance.parse_cli_value("[\"penance\"]"), ["penance"], "--override=...=[\"penance\"] -> Array")


func test_marked_years_per_level_off() -> void:
	DB.balance.override("years.enabled", true)  # 21.12.2026: Lata wylaczone w danych – test starej mechaniki
	_start()
	_build_streak(LEVEL)
	var v := Run.victims.make_victim(&"heavy", &"plain")
	v.marked = true
	_resolve(VERDICT, v)
	assert_almost_eq(Run.years, float(DB.balance.get_value("victims.marked_kill_years", 0.0)), 0.0001,
		"0 -> bez premii za Passe")


func test_marked_years_per_level_on() -> void:
	DB.balance.override("years.enabled", true)  # 21.12.2026: Lata wylaczone w danych – test starej mechaniki
	var per := 0.25
	DB.balance.override("streak.marked_years_per_level", per)
	_start()
	_build_streak(LEVEL)
	var v := Run.victims.make_victim(&"heavy", &"plain")
	v.marked = true
	var base := float(DB.balance.get_value("victims.marked_kill_years", 0.0))
	assert_almost_eq(float(v.to_json()["marked_years"]["kill"]), base + LEVEL * per, 0.0001, "podglad = wyplata")
	_resolve(VERDICT, v)
	assert_almost_eq(Run.years, base + LEVEL * per, 0.0001, "stopien w chwili zabojstwa (przed +1)")
	var yc: Array = rec.call(&"of", "years_changed")
	assert_eq(yc.back()["source"], "marked_kill", "zrodlo bez zmian")
