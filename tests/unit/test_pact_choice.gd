extends GutTest
# M11 §12, mechaniki/16: wybor Paktu od Kregu V (L5, D13, D13b, D13c) – ekran tylko przy >= 2 wyrytych,
# wybor na cala gre na Kregu, NO PACT zeruje efekty i ceny, reset drzewa przywraca ekran.

const EventRecorder := preload("res://tests/fixtures/event_recorder.gd")
const HOURS: StringName = &"pact_of_hours"
const FLESH: StringName = &"pact_of_flesh"
const FLOCK: StringName = &"pact_of_the_flock"


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	GameAPI.max_ticks = 0
	GameAPI.forced_circle = 0
	Meta.reset()


func after_each() -> void:
	GameAPI.end_life(&"test")
	GameAPI.forced_circle = 0
	Meta.reset()


func _carve(ids: Array[StringName], circle: int = 5) -> void:
	Meta.perks_owned = ids.duplicate()
	for id in ids:
		Meta.perks_paid[String(id)] = 0
	Meta.circle_unlocked = circle


func _picks() -> Array:
	return GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
		return a["id"] == &"pact_choose" and bool(a["enabled"])).map(func(a: Dictionary) -> String:
			return str(a["params"]["pact"]))


func _begin_enabled() -> bool:
	for a in GameAPI.available_actions():
		if a["id"] == &"begin_life" and (a["params"] as Dictionary).is_empty():
			return bool(a["enabled"])
	return false


func test_screen_hidden_below_circle5() -> void:
	_carve([HOURS, FLESH] as Array[StringName], 4)
	assert_false(ScarTreeSystem.pact_choice_needed(4))
	assert_false(bool(StartFlow.to_json()["pact_choice"]))
	assert_eq(_picks(), [])
	assert_eq(ScarTreeSystem.active_pacts(4), [HOURS, FLESH] as Array[StringName], "ponizej V – wszystkie")
	assert_true(_begin_enabled())


func test_screen_skipped_with_zero_pacts() -> void:
	_carve([] as Array[StringName])
	assert_false(ScarTreeSystem.pact_choice_needed(5))
	assert_eq(ScarTreeSystem.active_pacts(5), [] as Array[StringName])
	assert_true(_begin_enabled())


func test_screen_skipped_with_one_pact_auto() -> void:
	_carve([FLESH] as Array[StringName])
	assert_false(ScarTreeSystem.pact_choice_needed(5), "D13c: 1 Pakt – ekran pomijany")
	assert_eq(ScarTreeSystem.active_pacts(5), [FLESH] as Array[StringName], "jedyny Pakt wlacza sie sam")
	GameAPI.decide({"id": "begin_life", "params": {"seed": 2}})
	assert_almost_eq(Run.effects.stat(&"sand_rate_mult"), 1.1, 0.0001, "cena Pact of Flesh dziala")


func test_only_carved_pacts_listed() -> void:
	_carve([FLOCK, HOURS] as Array[StringName])
	assert_true(ScarTreeSystem.pact_choice_needed(5))
	assert_eq(_picks(), ["pact_of_hours", "pact_of_the_flock", ""], "kolejnosc kart + NO PACT")
	assert_true(_begin_enabled(), "begin_life otwiera ekran Paktu")
	assert_true(bool(StartFlow.to_json()["pact_choice"]))


## 21.12.2026: Pakt po wyborze poziomu (begin_life), przed Piwnica; wybor rusza zycie z tymi samymi polami.
func test_begin_life_opens_pact_then_life() -> void:
	_carve([HOURS, FLESH] as Array[StringName])
	var r := GameAPI.decide({"id": "begin_life", "params": {"circle": 5, "level": 1, "seed": 77}})
	assert_true(r["ok"])
	assert_false(Run.is_alive, "najpierw Pakt")
	assert_eq(r["result"]["screen"], "pact_choice")
	assert_eq(r["result"]["tutorial_key"], "TUT_PACT_CHOICE_FIRST")
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_PACT_CHOICE)
	assert_true(bool(GameAPI.decide({"id": "pact_choose", "params": {"pact": "pact_of_hours"}})["ok"]))
	assert_true(Run.is_alive)
	assert_eq([Run.circle, Run.level, Run.run_seed], [5, 1, 77])
	assert_eq(ScarTreeSystem.active_pacts(5), [HOURS] as Array[StringName])


## Krag ponizej V przy odblokowanym V: bez ekranu Paktu.
func test_lower_circle_skips_pact() -> void:
	_carve([HOURS, FLESH] as Array[StringName])
	assert_true(GameAPI.decide({"id": "begin_life", "params": {"circle": 2, "level": 3, "seed": 1}})["ok"])
	assert_true(Run.is_alive)
	assert_eq([Run.circle, Run.level], [2, 3])


func test_choice_persists_across_lives() -> void:
	_carve([HOURS, FLESH] as Array[StringName])
	var rec := EventRecorder.new(["pact_chosen"])
	GameAPI.decide({"id": "pact_choose", "params": {"pact": "pact_of_flesh"}})
	rec.stop()
	assert_eq(rec.events.size(), 1)
	assert_eq(rec.events[0]["p"], {"pact": "pact_of_flesh", "circle": 5, "auto": false,
		"carved": ["pact_of_hours", "pact_of_flesh"]})
	assert_eq(Meta.active_pact, FLESH)
	for i in 3:
		assert_false(ScarTreeSystem.pact_choice_needed(5), "kolejne zycia bez ekranu (%d)" % i)
		assert_true(GameAPI.decide({"id": "begin_life", "params": {"seed": 30 + i}})["ok"])
		assert_eq(ScarTreeSystem.active_pacts(Run.circle), [FLESH] as Array[StringName])
		GameAPI.end_life(&"test")
		preload("res://tests/fixtures/flow.gd").skip_unlocks()
	var d := Meta.to_dict()
	Meta.load_from_dict(JSON.parse_string(JSON.stringify(d)))
	assert_eq(Meta.active_pact, FLESH, "restart gry zachowuje wybor")
	assert_false(ScarTreeSystem.pact_choice_needed(5))


func test_no_pact_zeroes_effects_and_prices() -> void:
	_carve([HOURS, FLESH] as Array[StringName])
	var r := GameAPI.decide({"id": "pact_choose", "params": {"pact": null}})
	assert_true(r["ok"], "null = NO PACT")
	assert_eq(Meta.active_pact, &"")
	GameAPI.decide({"id": "begin_life", "params": {"seed": 6}})
	assert_almost_eq(Hourglass.sand_s(), Run.effects.stat(&"start_sand"), 0.0001)
	assert_almost_eq(Run.effects.stat(&"start_sand"), EffectSystem.base_value(&"start_sand"), 0.0001,
		"bez ceny Pact of Hours")
	assert_almost_eq(Run.effects.stat(&"sand_rate_mult"), 1.0, 0.0001, "bez ceny Pact of Flesh")
	for m: Dictionary in Run.effects.mods_json():
		assert_false(str(m["source"]).contains("pact_of"), "zaden efekt Paktu: %s" % m["source"])


func test_active_pact_prices_only_active() -> void:
	_carve([HOURS, FLESH] as Array[StringName])
	GameAPI.decide({"id": "pact_choose", "params": {"pact": "pact_of_flesh"}})
	GameAPI.decide({"id": "begin_life", "params": {"seed": 6}})
	assert_almost_eq(Run.effects.stat(&"sand_rate_mult"), 1.1, 0.0001, "cena aktywnego")
	assert_almost_eq(Run.effects.stat(&"start_sand"), EffectSystem.base_value(&"start_sand"), 0.0001,
		"cena nieaktywnego Pact of Hours nie dziala")
	var srcs: Array = Run.effects.mods_json().map(func(m: Dictionary) -> String: return str(m["source"]))
	assert_true(srcs.has("pact:pact_of_flesh"))
	assert_false(srcs.has("pact:pact_of_hours"))
	assert_false(srcs.has("perk:pact_of_hours"))


func test_screen_returns_after_tree_reset() -> void:
	_carve([HOURS, FLESH] as Array[StringName])
	GameAPI.decide({"id": "pact_choose", "params": {"pact": "pact_of_hours"}})
	assert_false(ScarTreeSystem.pact_choice_needed(5))
	GameAPI.decide({"id": "reset_tree"})
	assert_eq(Meta.active_pact, &"")
	assert_eq(Meta.pact_circle, 0)
	_carve([HOURS, FLOCK] as Array[StringName])
	assert_true(ScarTreeSystem.pact_choice_needed(5), "po resecie i ponownym wyryciu – ekran wraca")


func test_new_circle_asks_again() -> void:
	_carve([HOURS, FLESH] as Array[StringName])
	GameAPI.decide({"id": "pact_choose", "params": {"pact": "pact_of_hours"}})
	Meta.circle_unlocked = 6
	assert_true(ScarTreeSystem.pact_choice_needed(6), "nowy Krag – wybor od nowa")


func test_not_carved_rejected() -> void:
	_carve([HOURS, FLESH] as Array[StringName])
	var r := GameAPI.decide({"id": "pact_choose", "params": {"pact": "pact_of_the_flock"}})
	assert_false(r["ok"], "niewyryty Pakt – brak na liscie")
	assert_eq(Meta.pact_circle, 0)


func test_no_pact_choice_disabled_without_screen() -> void:
	_carve([HOURS] as Array[StringName])
	var r := GameAPI.decide({"id": "pact_choose", "params": {"pact": ""}})
	assert_false(r["ok"])
	assert_eq(r["result"]["why_disabled"], "no_pact_choice")


func test_forced_circle_for_runner() -> void:
	_carve([HOURS, FLESH] as Array[StringName], 1)
	assert_false(ScarTreeSystem.pact_choice_needed(StartFlow.pact_circle()))
	GameAPI.forced_circle = 5
	assert_eq(_picks(), ["pact_of_hours", "pact_of_flesh", ""], "--circle=5: wybor dla Kregu V")
