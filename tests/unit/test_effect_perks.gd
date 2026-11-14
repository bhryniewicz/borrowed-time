extends GutTest
## M3 §12 (test_effect_system – rozszerzenie): perki na starcie zycia, ceny Paktow, hooki, flagi, typy M3.

const LegacyBalance := preload("res://tests/fixtures/legacy_balance.gd")

const PerkTree := preload("res://tests/fixtures/perk_tree.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var tree: PerkTree
var rec: Recorder


func before_each() -> void:
	LegacyBalance.apply()  # Z24/Z25/D227 neutralnie – test starej mechaniki
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	GameAPI.max_ticks = 0
	Meta.reset()
	tree = PerkTree.new()
	tree.install()
	rec = Recorder.new(["effect_added", "effect_removed", "effect_triggered", "sand_added", "sand_stopped",
		"currency_changed", "life_started"])


func after_each() -> void:
	rec.stop()
	GameAPI.end_life(&"test")
	tree.restore()
	DB.reload()
	Meta.reset()


func _start(perks: Array, circle: int = 1) -> void:
	var owned: Array[StringName] = []
	for p: Variant in perks:
		owned.append(StringName(str(p)))
	Meta.perks_owned = owned
	GameAPI.start_life({"seed": 5, "circle": circle})


func test_apply_perks_on_start() -> void:
	_start(["sand_reserve"])
	assert_almost_eq(Run.effects.stat(&"start_sand"), 630.0, 0.0001)
	assert_almost_eq(Hourglass.sand_s(), 630.0, 0.0001, "Sand Reserve daje 10:30 (D238)")
	assert_eq(rec.of("life_started")[0]["perks"], ["sand_reserve"])
	assert_eq(rec.of("effect_added")[0]["source"], "perk:sand_reserve")


func test_sand_reserve_and_deep_reserve_stack() -> void:
	_start(["sand_reserve", "deep_reserve"])
	assert_almost_eq(Hourglass.sand_s(), 690.0, 0.0001, "600 + 30 + 60 = 11:30 (D238)")


func test_fifth_slot_and_longer_queue() -> void:
	_start(["fifth_slot", "longer_queue"])
	assert_eq(Run.slots_total, 5, "SLOTS 1/5")
	assert_eq(Run.chute.rings.size(), 5, "5 pierscieni")


func test_pact_price_applied() -> void:
	_start(["pact_of_hours"])
	assert_almost_eq(Hourglass.sand_s(), 540.0, 0.0001, "cena Paktu: −1:00 na start")
	assert_almost_eq(Run.effects.stat(&"machine_cycle_mult"), 0.85, 0.0001)
	var sources: Array = rec.of("effect_added").map(func(p: Dictionary) -> String: return p["source"])
	assert_true(sources.has("pact:pact_of_hours"), "cena ze zrodlem pact:<id>")
	assert_true(sources.has("perk:pact_of_hours"))


func test_pact_inactive_from_circle_5() -> void:
	# M11 D13c: jedyny wyryty Pakt na Kregu V wlacza sie sam (bez ekranu wyboru).
	_start(["pact_of_hours"], 5)
	assert_almost_eq(Hourglass.sand_s(), 540.0, 0.0001, "Krag V, 1 Pakt – dziala sam (D13c)")
	GameAPI.end_life(&"test")
	# NO PACT wybrany na tym Kregu (pact_choose "") – ani efekt, ani cena.
	Meta.active_pact = &""
	Meta.pact_circle = 5
	_start(["pact_of_hours"], 5)
	assert_almost_eq(Hourglass.sand_s(), 600.0, 0.0001, "Krag V, NO PACT – ani efekt, ani cena")
	Meta.pact_circle = 0


func test_event_hook_machine_built_adds_sand() -> void:
	_start(["clockwork_heart"])
	Run.scrap = 99
	var s := Hourglass.sand_ticks
	Run.schematics.grant(&"sand_cage", &"debug")
	var def := DB.machine(&"sand_cage") as MachineDef
	var cost := DB.balance.s_to_ticks(def.cost_sand_s)
	assert_true(GameAPI.decide({"id": "build_machine", "params": {"machine": "sand_cage"}})["ok"])
	assert_eq(Hourglass.sand_ticks, s - cost + DB.balance.s_to_ticks(10.0), "Clockwork Heart +0:10 przy budowie")
	var added := rec.of("sand_added")
	assert_eq(added[-1]["source"], "perk:clockwork_heart")
	assert_eq(rec.of("effect_triggered")[0], {"source": "perk:clockwork_heart", "event": "machine_built",
		"type": "add_sand_instant"})


func test_event_hook_ignores_free_build() -> void:
	_start(["clockwork_heart"])
	# Maszyna startowa (free: true) postawiona w start_floor – hook jej nie liczy.
	assert_eq(rec.count("effect_triggered"), 0)
	assert_eq(rec.of("sand_added").size(), 0)


func test_hook_disconnected_after_life() -> void:
	_start(["clockwork_heart"])
	var fx := Run.effects
	assert_eq(fx.hooks.size(), 1)
	GameAPI.end_life(&"test")
	Meta.perks_owned = []
	GameAPI.start_life({"seed": 6})
	assert_eq(fx.hooks.size(), 0, "dispose rozlacza hooki starego zycia")
	assert_false(EventBus.machine_built.get_connections().any(
		func(c: Dictionary) -> bool: return (c["callable"] as Callable).get_object() == fx))


func test_pact_of_flesh_hooks() -> void:
	_start(["pact_of_flesh"])
	assert_almost_eq(Run.effects.stat(&"sand_rate_mult"), 1.1, 0.0001, "cena: piasek ×1.1")
	assert_almost_eq(Run.effects.stat(&"wave_interval_mult"), 0.8, 0.0001)
	EventBus.emit(&"victim_died", {"machine": 0, "victim": 1})
	EventBus.emit(&"victim_spared", {"machine": 0, "victim": 2})
	assert_eq(Run.souls, 5)
	assert_eq(Run.blood, 5)
	var src: Array = rec.of("currency_changed").map(func(p: Dictionary) -> String: return p["source"])
	assert_eq(src, ["perk:pact_of_flesh", "perk:pact_of_flesh"])


func test_pact_of_hours_first_kill_per_machine() -> void:
	_start(["pact_of_hours"])
	EventBus.emit(&"victim_died", {"machine": 0, "victim": 1})
	assert_eq(Hourglass.stopped_ticks(), DB.balance.s_to_ticks(15.0))
	EventBus.emit(&"victim_died", {"machine": 0, "victim": 2})
	assert_eq(rec.count("sand_stopped"), 1, "drugie zabojstwo tej samej Maszyny – bez zatrzymania")
	EventBus.emit(&"victim_died", {"machine": 3, "victim": 4})
	assert_eq(rec.count("sand_stopped"), 2, "pierwsze zabojstwo innej Maszyny")


func test_stop_sand_timed_is_not_pause() -> void:
	_start([])
	assert_true(Run.effects.apply_effect({"type": "stop_sand_timed", "duration_s": 2}, &"card:stilled"))
	assert_true(Hourglass.is_stopped())
	assert_false(Hourglass.is_paused())
	var s := Hourglass.sand_ticks
	var t := Run.life_time_ticks
	GameAPI.advance(DB.balance.s_to_ticks(2.0))
	assert_eq(Hourglass.sand_ticks, s, "piasek stoi")
	assert_eq(Run.life_time_ticks, t + DB.balance.s_to_ticks(2.0), "czas zycia plynie")
	GameAPI.advance(DB.balance.s_to_ticks(1.0))
	assert_lt(Hourglass.sand_ticks, s)


func test_flag_set_and_remove() -> void:
	_start(["wax_seal"])
	assert_true(Run.effects.has_flag(&"black_first_safe"))
	assert_false(Run.effects.has_flag(&"room_chapel_open_at_start"))
	assert_eq(Run.effects.remove_source(&"perk:wax_seal"), 1)
	assert_false(Run.effects.has_flag(&"black_first_safe"))
	assert_false(Run.effects.set_flag(&"start_sand", true, &"test:x"), "stat liczbowy to nie flaga")
	assert_push_error("nie jest flaga")


func test_unknown_effect_warns_not_crashes() -> void:
	_start(["quartz_seed", "fifth_slot"])
	assert_true(Run.is_alive)
	assert_eq(Run.slots_total, 5, "perk z typem planned nie psuje pozostalych")
	assert_eq(rec.of("life_started")[0]["perks"], ["quartz_seed", "fifth_slot"])
	GameAPI.advance(DB.balance.s_to_ticks(5.0))
	assert_true(Run.is_alive)


func test_unknown_perk_id_skipped() -> void:
	_start(["no_such_perk", "sand_reserve"])
	assert_almost_eq(Hourglass.sand_s(), 630.0, 0.0001)
	assert_eq(rec.of("life_started")[0]["perks"], ["sand_reserve"])


func test_remove_all_on_reset() -> void:
	_start(["sand_reserve", "clockwork_heart", "borrowed_minute", "wax_seal"])
	var fx := Run.effects
	assert_eq(fx.remove_all("perk:"), 4, "mod + hook + ratunek + flaga")
	assert_eq(fx.hooks.size(), 0)
	assert_eq(fx.rescues.size(), 0)
	assert_almost_eq(fx.stat(&"start_sand"), 600.0, 0.0001)


func test_survivor_chance_mult_read_by_resolve() -> void:
	_start(["pact_of_the_flock"])
	assert_almost_eq(Run.effects.stat(&"survivor_chance_mult"), 1.5, 0.0001)
	assert_eq(Run.chute.rings.size(), 3, "cena: 1 pierscien mniej")


func test_add_currency_types() -> void:
	_start([])
	assert_true(Run.effects.apply_effect({"type": "add_scrap", "value": 6}, &"card:x"))
	assert_eq(Run.scrap, 6)
	assert_true(Run.effects.apply_effect({"type": "add_blood", "value": 10}, &"card:x"))
	assert_eq(Run.blood, 10)


func test_fixture_tres_valid() -> void:
	for d in PerkTree.defs():
		var errs := Array(d._validate()).filter(func(m: String) -> bool: return not m.begins_with("UWAGA:"))
		assert_eq(errs, [], String(d.id))
	# Teksty PERK_* dopisuje Projektant – tu tylko kontrakt efektow.
	var data_errs := DB._validate_perks().filter(func(m: String) -> bool: return not m.contains("strings.csv"))
	assert_eq(data_errs, [], "fixture zgodne z katalogiem i rejestrem")


func test_validate_perks_catches_errors() -> void:
	var bad := PerkTree.make(&"bad", &"hourglass", 1, 4, [PerkTree.stat("no_such_stat", "add", 1),
		{"type": "flag_set", "flag": "start_sand"}, PerkTree.stat("trial_survive_cap", "add", 0.1),
		{"type": "event_hook", "event": "no_event", "effect": {"type": "add_sand_instant", "value": 1}}],
		[&"ghost"])
	DB.defs[&"perks"][&"bad"] = bad
	var errs := DB._validate_perks()
	var text := "\n".join(errs)
	assert_string_contains(text, "requires 'ghost'")
	assert_string_contains(text, "nieznany stat 'no_such_stat'")
	assert_string_contains(text, "flag_set: 'start_sand'")
	assert_string_contains(text, "twardy limit")
	assert_string_contains(text, "zdarzenie 'no_event'")
	var waiting := PerkTree.make(&"bad2", &"hourglass", 1, 4, [{"type": "delayed", "delay_s": 1, "effect": {}}])
	DB.defs[&"perks"][&"bad2"] = waiting
	assert_string_contains("\n".join(DB._validate_perks()), "perks/bad2: status implemented")


# Q-077: dwa hooki na tym samym zdarzeniu – oba dzialaja (jedno podlaczenie na sygnal), kolejnosc po zrodle.
func test_two_hooks_same_event_both_fire() -> void:
	_start(["pact_of_hours", "pact_of_flesh"])
	assert_eq(EventBus.victim_died.get_connections().filter(
		func(c: Dictionary) -> bool: return (c["callable"] as Callable).get_object() == Run.effects).size(), 1,
		"jedno podlaczenie EffectSystem na victim_died")
	EventBus.emit(&"victim_died", {"machine": 0, "victim": 1})
	var sources: Array = rec.of("effect_triggered").map(func(p: Dictionary) -> String: return p["source"])
	assert_eq(sources, ["perk:pact_of_flesh", "perk:pact_of_hours"], "oba hooki, posortowane po zrodle")
	assert_eq(Run.souls, 5, "Pact of Flesh: +5 Dusz")
	assert_eq(Hourglass.stopped_ticks(), DB.balance.s_to_ticks(15.0), "Pact of Hours: zatrzymanie piasku")


func test_hook_order_independent_of_perks_owned() -> void:
	var turned := PerkTree.make(&"turned_glass_fx", &"junction", 0, 28, [{"type": "event_hook",
		"event": "victim_died", "where": {"trial": true, "reason": ""},
		"effect": {"type": "add_sand_instant", "value": 5}}])
	(DB.defs[&"perks"] as Dictionary)[&"turned_glass_fx"] = turned
	var orders: Array = []
	for owned: Array in [["turned_glass_fx", "pact_of_hours"], ["pact_of_hours", "turned_glass_fx"]]:
		rec.events.clear()
		_start(owned)
		EventBus.emit(&"victim_died", {"machine": 0, "victim": 1, "trial": true, "reason": ""})
		orders.append(rec.of("effect_triggered").map(func(p: Dictionary) -> String: return p["source"]))
		assert_eq(rec.count("sand_stopped"), 1, "Pact of Hours dziala obok Turned Glass")
		GameAPI.end_life(&"test")
	assert_eq(orders[0], ["perk:pact_of_hours", "perk:turned_glass_fx"])
	assert_eq(orders[0], orders[1], "kolejnosc niezalezna od perks_owned")


func test_remove_one_hook_keeps_other() -> void:
	_start(["pact_of_hours", "pact_of_flesh"])
	Run.effects.remove_source(&"perk:pact_of_flesh")
	EventBus.emit(&"victim_died", {"machine": 0, "victim": 1})
	assert_eq(rec.of("effect_triggered").map(func(p: Dictionary) -> String: return p["source"]),
		["perk:pact_of_hours"])
	Run.effects.remove_source(&"perk:pact_of_hours")
	assert_false(EventBus.victim_died.get_connections().any(
		func(c: Dictionary) -> bool: return (c["callable"] as Callable).get_object() == Run.effects),
		"ostatni hook zdarzenia rozlacza sygnal")


# Q-078: nadpisanie efektow perka w pamieci dziala na starcie zycia.
func test_override_def_effects_applies_on_life_start() -> void:
	var v: Variant = JSON.parse_string('[{"type": "stat_mod", "stat": "start_sand", "op": "add", "value": 90}]')
	assert_eq(DB.try_override_def("perks/sand_reserve", "effects", v), "")
	_start(["sand_reserve"])
	assert_almost_eq(Run.effects.stat(&"start_sand"), 690.0, 0.0001, "efekty z nadpisania (JSON)")
	GameAPI.end_life(&"test")
	assert_eq(DB.try_override_def("perks/sand_reserve", "effects.0.value", 45.0), "")
	_start(["sand_reserve"])
	assert_almost_eq(Run.effects.stat(&"start_sand"), 645.0, 0.0001, "sciezka do wartosci efektu")
	DB.reset_overrides()


# P-026: piasek z Turned Glass (hook na victim_died) liczy sie do limitu kill_bonus_cap_s_per_min razem z bazowym
# dodatkiem; Open Door (wiecej fal) i Pact of Flesh (Dusze na victim_died) nie omijaja limitu.
func test_turned_glass_counts_to_kill_cap() -> void:
	var defs: Dictionary = DB.defs[&"perks"]
	defs[&"turned_glass_fx"] = PerkTree.make(&"turned_glass_fx", &"junction", 0, 28, [{"type": "event_hook",
		"event": "victim_died", "where": {"trial": true, "reason": ""},
		"effect": {"type": "add_sand_instant", "value": 5}}])
	defs[&"open_door_fx"] = PerkTree.make(&"open_door_fx", &"chute", 0, 10, [
		{"type": "stat_mod", "stat": "wave_interval_mult", "op": "mult", "value": 0.85}])
	_start(["turned_glass_fx", "open_door_fx", "pact_of_flesh"])
	var cap := Run.effects.stat(&"kill_bonus_cap_s_per_min")
	var kill_s := Run.effects.stat(&"kill_bonus_s")
	var killed := func(i: int) -> void:
		var bonus := Hourglass.kill_bonus()
		EventBus.emit(&"victim_died", {"machine": i % 3, "victim": i, "trial": true, "reason": "",
			"kill_bonus_s": bonus})
	killed.call(0)
	assert_almost_eq(_kill_sand_s(), kill_s + 5.0, 0.0001, "pierwsze zabojstwo: bazowy + Turned Glass")
	for i in range(1, 40):
		killed.call(i)
		GameAPI.advance(10)
	assert_true(_kill_sand_s() <= cap + 0.0001, "Turned Glass + Open Door + Pact of Flesh <= limit (%s)" % cap)
	assert_almost_eq(Hourglass.kill_bonus_given_s(), cap, 0.0001, "limit wyczerpany w oknie")
	assert_true(rec.count("effect_triggered") >= 40, "hooki dalej dzialaja (Dusze z Pact of Flesh)")
	assert_eq(Run.souls, 40 * 5)


func test_kill_capped_explicit_false_bypasses_cap() -> void:
	_start([])
	for i in 10:
		Run.effects.apply_effect({"type": "add_sand_instant", "value": 5, "kill_capped": true}, &"perk:x")
	assert_almost_eq(Hourglass.kill_bonus_given_s(), Run.effects.stat(&"kill_bonus_cap_s_per_min"), 0.0001)
	var before := Hourglass.sand_s()
	Run.effects.apply_effect({"type": "add_sand_instant", "value": 5}, &"perk:y")
	assert_almost_eq(Hourglass.sand_s(), before + 5.0, 0.0001, "bez kill_capped – poza limitem")


func _kill_sand_s() -> float:
	var s := 0.0
	for p: Dictionary in rec.of("sand_added"):
		if p["source"] in ["kill", "perk:turned_glass_fx"]:
			s += float(p["amount_s"])
	return s
