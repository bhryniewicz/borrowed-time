extends GutTest
# Goraca seria automatu (ReelHotStreak; decyzja autora 23.12.2026): start po N wygranych pod rzad, mnoznik rosnie do
# limitu, pusty spin konczy, tylko postac z cecha reels_hot_streak (Hazardzista), zapis zycia, determinizm.

const EventRecorder := preload("res://tests/fixtures/event_recorder.gd")
const BAG_DUD := [{"id": "dud", "weight": 1}]
const BAG_BLOOD := [{"id": "blood", "weight": 1, "res": "blood", "amount": 6, "grade": 1}]
const BAG_SAND := [{"id": "hourglass", "weight": 1, "res": "sand", "amount": 30, "grade": 1}]
const HOT_EVENTS := ["reels_hot_started", "reels_hot_stepped", "reels_hot_ended"]
const LINES := 8

var rec: EventRecorder


func before_each() -> void:
	DB.balance.override("reels.fuel", "time")  # monety: test_reel_fuel
	DB.balance.override("phase.reels_sand_mult", 1.0)
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	GameAPI.allow_locked = true
	Meta.reset()
	rec = EventRecorder.new(HOT_EVENTS)
	_start(&"gambler")


func after_each() -> void:
	rec.stop()
	GameAPI.end_life(&"test")
	GameAPI.allow_locked = false
	DB.reset_overrides()
	Meta.reset()


func _start(character: StringName, life_seed: int = 100) -> void:
	if Run.is_alive:
		GameAPI.end_life(&"test")
	GameAPI.start_life({"seed": life_seed, "character": character})
	Run.sand_ticks = DB.balance.s_to_ticks(100000.0)
	DB.balance.override("reels.bonus.spins", 0)


func _cfg(key: String) -> float:
	return float(DB.balance.get_value("reels.hot_streak." + key, 0.0))


func _pull(bag: Array, n: int = 1) -> Dictionary:
	DB.balance.override("reels.symbols", bag)
	var out := {}
	for _i in n:
		var r := GameAPI.decide({"id": "pull_lever"})
		assert_true(bool(r["ok"]), str(r))
		out = r["result"]
	return out


func _snap() -> Dictionary:
	return Run.snapshot()["reels"]["hot_streak"]


func test_starts_after_n_wins() -> void:
	var n := int(_cfg("wins_to_start"))
	assert_gt(n, 1)
	_pull(BAG_BLOOD, n - 1)
	assert_false(bool(_snap()["active"]))
	assert_eq(int(_snap()["wins"]), n - 1)
	assert_eq(int(_snap()["wins_needed"]), n)
	var r := _pull(BAG_BLOOD)
	assert_true(bool(_snap()["active"]))
	assert_eq(int(_snap()["level"]), 1)
	assert_eq(float(_snap()["mult"]), _cfg("mult_start"))
	assert_eq(int(r["total"]["blood"]), 6 * LINES, "spin startowy placi zwyczajnie")
	assert_eq(r["hot_streak"]["change"], "started")
	assert_eq(rec.of("reels_hot_started").size(), 1)
	assert_eq(int(rec.of("reels_hot_started")[0]["wins"]), n)


func test_empty_spin_breaks_the_count() -> void:
	_pull(BAG_BLOOD, int(_cfg("wins_to_start")) - 1)
	_pull(BAG_DUD)
	_pull(BAG_BLOOD, int(_cfg("wins_to_start")) - 1)
	assert_false(bool(_snap()["active"]))
	assert_eq(rec.events.size(), 0)


func test_mult_grows_to_cap_and_pays() -> void:
	_pull(BAG_BLOOD, int(_cfg("wins_to_start")))
	var steps := ReelHotStreak.max_level()
	for i in steps + 2:
		var want := minf(_cfg("mult_start") + _cfg("mult_step") * i, _cfg("mult_max"))
		var before := Run.blood
		var r := _pull(BAG_BLOOD)
		assert_eq(float(r["hot_streak"]["mult"]), want, "wygrana %d w serii" % (i + 1))
		assert_eq(int(r["total"]["blood"]), roundi(6 * LINES * want))
		assert_eq(Run.blood - before, roundi(6 * LINES * want), "wyplacone = pokazane")
		assert_eq(int(r["wins"][0]["amount"]), 6, "linie bez premii")
	assert_eq(float(_snap()["mult"]), _cfg("mult_max"))
	assert_eq(int(_snap()["level"]), steps)
	var ev := rec.of("reels_hot_stepped")
	assert_eq(ev.size(), steps - 1, "na szczycie bez kolejnych stopni")
	assert_true(bool(ev[-1]["at_max"]))


func test_empty_spin_ends_series() -> void:
	_pull(BAG_BLOOD, int(_cfg("wins_to_start")) + 1)
	var r := _pull(BAG_DUD)
	assert_eq(r["hot_streak"]["change"], "ended")
	assert_false(bool(_snap()["active"]))
	assert_eq(float(_snap()["mult"]), 1.0)
	var ev := rec.of("reels_hot_ended")
	assert_eq(ev.size(), 1)
	assert_eq(int(ev[0]["wins"]), 1)
	assert_eq(int(ev[0]["extra"]["blood"]), roundi(6 * LINES * (_cfg("mult_start") - 1.0)))
	assert_eq(int(_pull(BAG_BLOOD)["total"]["blood"]), 6 * LINES, "po serii zwykla wyplata")


func test_sand_not_multiplied() -> void:
	_pull(BAG_BLOOD, int(_cfg("wins_to_start")))
	var r := _pull(BAG_SAND)
	assert_eq(float(r["total"]["sand"]), 30.0 * LINES)
	assert_eq(r["hot_streak"]["extra"], {})


func test_bonus_spin_keeps_series() -> void:
	_pull(BAG_BLOOD, int(_cfg("wins_to_start")))
	var before := _snap()
	Run.reels.spin_bonus()
	assert_eq(_snap(), before)


func test_other_characters_have_no_series() -> void:
	for d in CharacterSystem.all_defs():
		if d.id == &"gambler":
			continue
		_start(d.id)
		var r := _pull(BAG_BLOOD, 6)
		assert_false(r.has("hot_streak"), String(d.id))
		assert_false(bool(_snap()["available"]), String(d.id))
		assert_false(bool(_snap()["active"]), String(d.id))
	assert_eq(rec.events.size(), 0)


func test_zero_wins_to_start_disables() -> void:
	DB.balance.override("reels.hot_streak.wins_to_start", 0)
	assert_false(_pull(BAG_BLOOD, 5).has("hot_streak"))


func test_save_round_trip_continues_series() -> void:
	_pull(BAG_BLOOD, int(_cfg("wins_to_start")) + 1)
	var before := _snap()
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	_pull(BAG_DUD)
	assert_eq(Save.apply_run_dict(d), "")
	assert_eq(_snap(), before)
	assert_eq(float(_pull(BAG_BLOOD)["hot_streak"]["mult"]), float(before["mult"]))


func test_old_save_without_field_loads() -> void:
	_pull(BAG_BLOOD, int(_cfg("wins_to_start")))
	var d := Save.run_to_dict()
	var state: Dictionary = JSON.to_native(d["state"])
	assert_eq(_erase_key(state, "hot"), 1, "pole hot w zapisie")
	d["state"] = JSON.from_native(state)
	assert_eq(Save.apply_run_dict(d), "")
	assert_false(bool(_snap()["active"]))
	_pull(BAG_BLOOD)


func _erase_key(node: Variant, key: String) -> int:
	var n := 0
	if node is Dictionary:
		if (node as Dictionary).erase(key):
			n += 1
		for k: Variant in node:
			n += _erase_key(node[k], key)
	elif node is Array:
		for v: Variant in node:
			n += _erase_key(v, key)
	return n


func _play(character: StringName) -> Array:
	_start(character, 7)
	var out: Array = []
	for _i in 200:
		Run.reels.survivor_pending = 0
		out.append(Run.reels.spin_normal())
	return out


func test_deterministic_and_draws_unchanged() -> void:
	var a := _play(&"gambler")
	assert_gt(rec.of("reels_hot_started").size(), 0, "seria wypada na prawdziwych bebnach")
	assert_eq(JSON.stringify(_play(&"gambler")), JSON.stringify(a))
	var grids := func(l: Array) -> Array: return l.map(func(p: Dictionary) -> Array: return p["grid"])
	assert_eq(grids.call(_play(&"condemned")), grids.call(a), "seria nie rusza losowan")


func test_character_texts() -> void:
	var g := CharacterSystem.character_json(CharacterSystem.def_of(&"gambler"))
	assert_eq(g["trait_key"], "CHAR_GAMBLER_TRAIT")
	assert_eq(g["trait_args"]["n"], str(int(_cfg("wins_to_start"))))
	assert_false(tr(g["trait_key"]).format(g["trait_args"]).contains("{"))
	assert_eq(CharacterSystem.character_json(CharacterSystem.def_of(&"butcher"))["traits"], [])
