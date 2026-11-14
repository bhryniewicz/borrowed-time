extends GutTest

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: Recorder


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 3})
	rec = Recorder.new(["effect_added", "effect_removed", "sand_added", "sand_removed"])


func after_each() -> void:
	rec.stop()
	GameAPI.end_life(&"test")
	DB.reload()
	Meta.reset()


func test_stat_base_from_json() -> void:
	assert_almost_eq(Run.effects.stat(&"start_sand"), 600.0, 0.0001, "D238")
	assert_almost_eq(Run.effects.stat(&"sand_rate_mult"), 1.0, 0.0001)
	assert_almost_eq(Run.effects.stat(&"alarm_threshold_s"), 30.0, 0.0001)
	assert_almost_eq(Run.effects.stat(&"kill_bonus_cap_s_per_min"), 15.0, 0.0001)
	assert_almost_eq(Run.effects.stat(&"curse_floor_s"), 5.0, 0.0001)
	assert_almost_eq(Run.effects.stat(&"last_chance_sand_s"), 60.0, 0.0001)


func test_stat_base_follows_balance_override() -> void:
	DB.balance.override("hourglass.start_sand", 240)
	assert_almost_eq(Run.effects.stat(&"start_sand"), 240.0, 0.0001)


func test_mult_and_add_order() -> void:
	# (180 + 30 + 60) × (1 + (0.9 − 1) + (1.2 − 1)) = 270 × 1.1 = 297 (baza 180 przypieta – przyklad sprzed D238)
	DB.balance.override("hourglass.start_sand", 180)
	var fx := Run.effects
	fx.add_mod(&"start_sand", &"add", 30.0, &"perk:sand_reserve")
	fx.add_mod(&"start_sand", &"add", 60.0, &"perk:deep_reserve")
	fx.add_mod(&"start_sand", &"mult", 0.9, &"shackle:test")
	fx.add_mod(&"start_sand", &"mult", 1.2, &"card:test")
	assert_almost_eq(fx.stat(&"start_sand"), 297.0, 0.0001)
	fx.add_mod(&"start_sand", &"layer", 2.0, &"test:layer")
	assert_almost_eq(fx.stat(&"start_sand"), 594.0, 0.0001, "ponizej max 900")
	fx.add_mod(&"start_sand", &"layer", 2.0, &"test:layer2")
	assert_almost_eq(fx.stat(&"start_sand"), 900.0, 0.0001, "clamp do max (stats.json)")


func test_formula_example_from_perki_00() -> void:
	# perki/00 §5.3: 15 × (1 + 0.5 + 0.10 + 0.15 + 0.20) × 1.25 = 36.5625 (UI zaokragla do 35 – F8, M2)
	var layer := StatLayer.new([{"id": "blood_test", "default": 15, "min": 0, "max": 1000, "kind": "mult"}])
	for v in [1.5, 1.05, 1.05, 1.15, 1.2]:
		layer.mods.append({"stat": &"blood_test", "op": &"mult", "value": v, "source": &"t", "until_tick": 0})
	layer.mods.append({"stat": &"blood_test", "op": &"layer", "value": 1.25, "source": &"t", "until_tick": 0})
	assert_almost_eq(layer.value(&"blood_test"), 36.5625, 0.0001)


func test_clamp_min_max() -> void:
	Run.effects.add_mod(&"sand_rate_mult", &"mult", 5.0, &"test:x")
	assert_almost_eq(Run.effects.stat(&"sand_rate_mult"), 2.0, 0.0001)
	Run.effects.remove_source(&"test:x")
	Run.effects.add_mod(&"sand_rate_mult", &"add", -10.0, &"test:y")
	assert_almost_eq(Run.effects.stat(&"sand_rate_mult"), 0.5, 0.0001)


func test_remove_source() -> void:
	Run.effects.add_mod(&"start_sand", &"add", 30.0, &"perk:sand_reserve")
	Run.effects.add_mod(&"alarm_threshold_s", &"add", 30.0, &"perk:sand_reserve")
	Run.effects.add_mod(&"start_sand", &"add", 60.0, &"card:x")
	assert_eq(Run.effects.remove_source(&"perk:sand_reserve"), 2)
	assert_almost_eq(Run.effects.stat(&"start_sand"), 660.0, 0.0001)
	assert_eq(Run.effects.remove_all("card:"), 1)
	assert_almost_eq(Run.effects.stat(&"start_sand"), 600.0, 0.0001)
	assert_eq(rec.count("effect_removed"), 3)


func test_same_source_refreshes() -> void:
	var t := DB.balance.s_to_ticks(10.0)
	Run.effects.add_mod(&"sand_rate_mult", &"mult", 2.0, &"card:haste", t)
	Run.effects.add_mod(&"sand_rate_mult", &"mult", 2.0, &"card:haste", t)
	assert_almost_eq(Run.effects.stat(&"sand_rate_mult"), 2.0, 0.0001, "ta sama karta odswieza, nie sumuje (E6)")
	Run.effects.add_mod(&"sand_rate_mult", &"mult", 1.1, &"pact:flesh")
	assert_almost_eq(Run.effects.stat(&"sand_rate_mult"), 2.0, 0.0001, "1 + 1.0 + 0.1 = 2.1 -> max 2.0")


func test_timed_mod_expires_on_tick() -> void:
	Run.effects.add_mod(&"sand_rate_mult", &"mult", 0.8, &"card:test", 20)
	assert_almost_eq(Hourglass.rate(), 0.8, 0.0001)
	GameAPI.advance(19)
	assert_almost_eq(Run.effects.stat(&"sand_rate_mult"), 0.8, 0.0001)
	GameAPI.advance(1)
	assert_almost_eq(Run.effects.stat(&"sand_rate_mult"), 1.0, 0.0001)
	assert_eq(rec.of("effect_removed")[0]["reason"], "expired")


func test_timed_mod_frozen_in_pause() -> void:
	Run.effects.add_mod(&"sand_rate_mult", &"mult", 0.8, &"card:test", 20)
	Hourglass.push_pause(&"debug")
	GameAPI.advance(200)
	assert_almost_eq(Run.effects.stat(&"sand_rate_mult"), 0.8, 0.0001, "E6: efekt na czas stoi w pauzie")
	Hourglass.pop_pause(&"debug")
	GameAPI.advance(20)
	assert_almost_eq(Run.effects.stat(&"sand_rate_mult"), 1.0, 0.0001)


func test_timed_mod_runs_during_stop() -> void:
	Run.effects.add_mod(&"sand_rate_mult", &"mult", 0.8, &"card:test", 20)
	Hourglass.stop_for_ticks(100)
	GameAPI.advance(20)
	assert_almost_eq(Run.effects.stat(&"sand_rate_mult"), 1.0, 0.0001, "Zatrzymana Klepsydra to nie pauza")


func test_apply_effect_stat_mod() -> void:
	assert_true(Run.effects.apply_effect(
		{"type": "stat_mod", "stat": "alarm_threshold_s", "op": "add", "value": 30}, &"shackle:short_fuse"))
	assert_almost_eq(Run.effects.stat(&"alarm_threshold_s"), 60.0, 0.0001)
	assert_true(Run.effects.apply_effect(
		{"type": "stat_mod", "stat": "sand_rate_mult", "op": "mult", "value": 2.0, "duration_s": 15}, &"card:haste"))
	assert_almost_eq(Hourglass.rate(), 2.0, 0.0001)
	var p: Dictionary = rec.of("effect_added").back()
	assert_eq(p["source"], "card:haste")
	assert_almost_eq(float(p["duration_s"]), 15.0, 0.0001)


func test_apply_effect_add_sand_instant() -> void:
	var s := Hourglass.sand_ticks
	assert_true(Run.effects.apply_effect({"type": "add_sand_instant", "value": 30}, &"card:handful"))
	assert_eq(Hourglass.sand_ticks, s + DB.balance.s_to_ticks(30.0))
	assert_eq(rec.of("sand_added")[0]["source"], "card:handful")
	Hourglass.remove_sand(Hourglass.sand_ticks - DB.balance.s_to_ticks(8.0), &"test")
	assert_true(Run.effects.apply_effect({"type": "add_sand_instant", "value": -60}, &"card:demon_hunger"))
	assert_almost_eq(Hourglass.sand_s(), 5.0, 0.0001, "ujemny = przeklenstwo, floor 5 s (E2)")


func test_planned_type_ignored() -> void:
	var r := Run.effects.stat(&"sand_rate_mult")
	# M9: wszystkie typy katalogu implemented – typ planned symuluje wpis dopisany w pamieci.
	DB.effects.append({"id": "test_planned_type", "status": "planned"})
	assert_false(Run.effects.apply_effect({"type": "test_planned_type"}, &"card:haste"))
	DB.effects.pop_back()
	assert_almost_eq(Run.effects.stat(&"sand_rate_mult"), r, 0.0001)
	assert_false(Run.effects.apply_effect({"type": "no_such_type"}, &"card:x"))


func test_catalog_statuses() -> void:
	var status := {}
	for e: Dictionary in DB.effects:
		status[e["id"]] = e["status"]
	assert_eq(status.get("stat_mod"), "implemented")
	assert_eq(status.get("add_sand_instant"), "implemented")
	for id in ["stop_sand_timed", "extra_life_minute_once", "flag_set", "event_hook", "add_blood", "add_souls",
			"add_scrap"]:
		assert_eq(status.get(id), "implemented", id)
	# M4
	for id in ["add_crystal_start", "add_crystal", "room_prebuilt", "room_open_start", "timed_stat_mod",
			"machine_boost_timed", "ransom_step", "counter_item_unlock"]:
		assert_eq(status.get(id), "implemented", id)
	# M9
	for id in ["once_per_life", "seal_shackle", "break_shackle", "last_chance_arm", "periodic"]:
		assert_eq(status.get(id), "implemented", id)
	# M8
	for id in ["sand_rate_mult_timed", "machine_speed_timed", "next_n_loot_mult", "delayed", "set", "shield_bad_card"]:
		assert_eq(status.get(id), "implemented", id)
	# M7
	for id in ["souls_interest", "add_years", "years_stream", "free_envelope", "choir_to_helper_free",
			"trophy_burn:common", "trophy_burn:marked_hourglass", "choir_special:usurer"]:
		assert_eq(status.get(id), "implemented", id)


func test_every_stat_owner_and_balance() -> void:
	assert_eq(DB.validate(), [] as Array[String])
	for e: Dictionary in DB.stats:
		assert_true(Run.effects.has_stat(StringName(e["id"])))
