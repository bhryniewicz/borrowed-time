extends GutTest
## M3 §12: ScarTreeSystem – cena, wymagania, zakup, reset, Pakty, akcje GameAPI miedzy zyciami.

const LegacyBalance := preload("res://tests/fixtures/legacy_balance.gd")

const TMP := preload("res://tests/tmp_paths.gd")

const PerkTree := preload("res://tests/fixtures/perk_tree.gd")
const Flow := preload("res://tests/fixtures/flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var tree: PerkTree
var rec: Recorder


func before_each() -> void:
	LegacyBalance.apply()  # Z24/Z25/D227 neutralnie – test starej mechaniki
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	Flow.reset_between()
	Meta.reset()
	Meta.characters_unlocked = [&"condemned", &"butcher"] as Array[StringName]  # bez planszy odblokowania po 1. zyciu
	tree = PerkTree.new()
	tree.install()
	rec = Recorder.new(["perk_carved", "tree_reset", "scars_changed", "tutorial_shown", "screen_opened",
		"screen_closed", "action"])


func after_each() -> void:
	rec.stop()
	GameAPI.end_life(&"test")
	tree.restore()
	DB.reload()
	Meta.reset()


func _buy(id: String) -> Dictionary:
	return GameAPI.decide({"id": "buy_perk", "params": {"perk": id}})


func test_price_base_plus_owned() -> void:
	assert_eq(ScarTreeSystem.price(&"sand_reserve"), 4)
	Meta.perks_owned = [&"fifth_slot", &"longer_queue"]
	assert_eq(ScarTreeSystem.price(&"sand_reserve"), 6, "4 bazowo + 2 wyryte (B3)")
	DB.balance.override("scar_tree.price_step_per_perk", 3)
	assert_eq(ScarTreeSystem.price(&"sand_reserve"), 10, "krok z danych")


func test_requires_all() -> void:
	assert_true(ScarTreeSystem.is_unlocked(&"sand_reserve"))
	assert_false(ScarTreeSystem.is_unlocked(&"slow_grains"))
	Meta.perks_owned = [&"sand_reserve"]
	assert_true(ScarTreeSystem.is_unlocked(&"slow_grains"))
	assert_false(ScarTreeSystem.is_unlocked(&"clockwork_heart"), "zbieg wymaga III obu galezi")
	Meta.perks_owned = [&"borrowed_minute"]
	assert_false(ScarTreeSystem.is_unlocked(&"clockwork_heart"))
	Meta.perks_owned = [&"borrowed_minute", &"quartz_seed"]
	assert_true(ScarTreeSystem.is_unlocked(&"clockwork_heart"))


func test_requires_any_2_of_3() -> void:
	Meta.perks_owned = [&"pact_of_hours"]
	assert_false(ScarTreeSystem.is_unlocked(&"one_more_chance"))
	Meta.perks_owned = [&"pact_of_hours", &"pact_of_the_flock"]
	assert_true(ScarTreeSystem.is_unlocked(&"one_more_chance"), "Druga Szansa po 2 Paktach")


func test_buy_deducts_and_saves_paid() -> void:
	Meta.scars = 20
	var r := _buy("sand_reserve")
	assert_true(r["ok"])
	assert_eq(r["result"]["price"], 4)
	assert_eq(Meta.scars, 16)
	assert_eq(Meta.perks_owned, [&"sand_reserve"] as Array[StringName])
	assert_eq(Meta.perks_paid, {"sand_reserve": 4})
	var r2 := _buy("fifth_slot")
	assert_eq(r2["result"]["price"], 6, "kolejny perk drozszy o 1 (5 + 1)")
	assert_eq(Meta.scars, 10)
	var carved := rec.of("perk_carved")
	assert_eq(carved.size(), 2)
	assert_eq(carved[0], {"perk": "sand_reserve", "price": 4, "base_cost": 4, "carved_before": 0,
		"branch": "hourglass", "tier": 1, "status": "implemented", "scars": 16, "perks_owned": 1})
	assert_eq(rec.of("scars_changed")[0], {"delta": -4, "scars": 16, "source": "perk:sand_reserve"})


func test_buy_saves_meta_to_disk() -> void:
	var old_path := Save.path
	Save.path = TMP.path("test_scar_tree_save.json")
	Save.enabled = true
	Meta.scars = 10
	_buy("sand_reserve")
	Meta.reset()
	assert_true(Save.load_meta())
	assert_eq(Meta.perks_owned, [&"sand_reserve"] as Array[StringName])
	assert_eq(Meta.scars, 6)
	Save.delete_save()
	Save.enabled = false
	Save.path = old_path


func test_reset_full_refund_free() -> void:
	Meta.scars = 40
	_buy("sand_reserve")
	_buy("fifth_slot")
	_buy("longer_queue")
	var spent: int = 40 - Meta.scars
	assert_eq(spent, 4 + 6 + 6)
	var preview: Dictionary = _listed("reset_tree")["preview"]
	assert_eq(preview, {"count": 3, "refund": 16})
	var r := GameAPI.decide({"id": "reset_tree"})
	assert_true(r["ok"])
	assert_eq(Meta.scars, 40, "pelny zwrot, reset darmowy (B3)")
	assert_true(Meta.perks_owned.is_empty())
	assert_true(Meta.perks_paid.is_empty())
	assert_eq(rec.of("tree_reset")[0], {"count": 3, "refund": 16, "scars": 40})
	assert_false(_listed("reset_tree")["enabled"], "pusty drzewo – reset wylaczony")
	assert_eq(_listed("reset_tree")["why_disabled"], &"no_perks")


func test_cannot_buy_twice() -> void:
	Meta.scars = 50
	assert_true(_buy("sand_reserve")["ok"])
	var r := _buy("sand_reserve")
	assert_false(r["ok"])
	assert_eq(r["reason"], "not_available")
	assert_eq(r["result"]["why_disabled"], "owned")
	assert_eq(Meta.perks_owned.size(), 1)


func test_why_disabled_order() -> void:
	Meta.scars = 0
	assert_eq(ScarTreeSystem.can_buy(&"slow_grains")["why"], &"locked")
	assert_eq(ScarTreeSystem.can_buy(&"sand_reserve")["why"], &"no_scars")
	assert_eq(ScarTreeSystem.can_buy(&"nope")["why"], &"unknown")
	Meta.scars = 100
	assert_true(ScarTreeSystem.can_buy(&"wax_seal")["ok"], "waiting_for_effect nie blokuje zakupu")
	assert_eq(_listed("buy_perk", "wax_seal")["preview"]["waiting"], true)


func test_state_names() -> void:
	Meta.scars = 4
	assert_eq(ScarTreeSystem.state(&"sand_reserve"), &"open")
	assert_eq(ScarTreeSystem.state(&"fifth_slot"), &"poor")
	assert_eq(ScarTreeSystem.state(&"slow_grains"), &"locked")
	_buy("sand_reserve")
	assert_eq(ScarTreeSystem.state(&"sand_reserve"), &"carved")


func test_active_pacts_below_circle_5_all() -> void:
	Meta.perks_owned = [&"sand_reserve", &"pact_of_hours", &"pact_of_flesh"]
	assert_eq(ScarTreeSystem.active_pacts(1), [&"pact_of_hours", &"pact_of_flesh"] as Array[StringName])
	assert_eq(ScarTreeSystem.active_pacts(4).size(), 2)


func test_active_pact_circle_5_one() -> void:
	Meta.perks_owned = [&"pact_of_hours", &"pact_of_flesh"]
	assert_eq(ScarTreeSystem.active_pacts(5), [] as Array[StringName], "NO PACT – zadne")
	Meta.active_pact = &"pact_of_flesh"
	assert_eq(ScarTreeSystem.active_pacts(5), [&"pact_of_flesh"] as Array[StringName])
	Meta.active_pact = &"pact_of_the_flock"
	assert_eq(ScarTreeSystem.active_pacts(6), [] as Array[StringName], "aktywny, ale niewyryty – nie dziala")


func test_reset_clears_active_pact() -> void:
	Meta.perks_owned = [&"pact_of_hours"]
	Meta.perks_paid = {"pact_of_hours": 60}
	Meta.active_pact = &"pact_of_hours"
	ScarTreeSystem.reset()
	assert_eq(Meta.active_pact, &"")
	assert_eq(Meta.scars, 60)


func test_meta_actions_only_between_lives() -> void:
	GameAPI.start_life({"seed": 1})
	assert_eq(GameAPI.state, &"in_life")
	assert_true(_listed("buy_perk", "sand_reserve").is_empty(), "w zyciu Drzewa nie ma (F6)")
	assert_true(_listed("begin_life").is_empty())
	assert_false(_buy("sand_reserve")["ok"])
	GameAPI.end_life(&"test")
	assert_eq(GameAPI.state, &"between_lives")
	assert_eq(GameAPI.between_screen, &"life_summary")
	assert_false(_listed("buy_perk", "sand_reserve").is_empty())
	assert_true(_listed("begin_life")["enabled"])
	assert_eq(_listed("buy_perk", "sand_reserve")["cost"], {"scars": 4})


func test_open_close_scar_tree() -> void:
	GameAPI.start_life({"seed": 1})
	GameAPI.end_life(&"test")
	assert_false(_listed("close_scar_tree")["enabled"])
	var r := GameAPI.decide({"id": "open_scar_tree"})
	assert_true(r["ok"])
	assert_eq(r["result"]["tutorial_key"], "TUT_FIRST_SCAR_TREE")
	assert_eq(GameAPI.between_screen, &"scar_tree")
	assert_eq(rec.of("screen_opened")[0]["id"], "scar_tree")
	var shown: Dictionary = rec.of("tutorial_shown")[-1]
	for k: String in ["flag", "key", "target"]:
		assert_eq(shown[k], {"flag": "FIRST_SCAR_TREE", "key": "TUT_FIRST_SCAR_TREE", "target": "scar_tree"}[k])
	assert_false(_listed("open_scar_tree")["enabled"])
	assert_true(GameAPI.decide({"id": "close_scar_tree"})["ok"])
	assert_eq(GameAPI.between_screen, &"life_summary")
	assert_eq(GameAPI.decide({"id": "open_scar_tree"})["result"]["tutorial_key"], "", "kwestia raz na gre")


func test_first_perk_tutorial() -> void:
	Meta.scars = 20
	assert_eq(_buy("sand_reserve")["result"]["tutorial_key"], "TUT_FIRST_PERK")
	assert_eq(_buy("fifth_slot")["result"]["tutorial_key"], "")


func test_begin_life_action_starts_life_with_seed() -> void:
	var r := GameAPI.decide({"id": "begin_life", "params": {"seed": 42}})
	assert_true(r["ok"])
	assert_true(Run.is_alive)
	assert_eq(Run.run_seed, 42)
	assert_eq(GameAPI.between_screen, &"")


func test_snapshot_scar_tree_fields() -> void:
	Meta.scars = 10
	Meta.perks_owned = [&"sand_reserve"]
	Meta.perks_paid = {"sand_reserve": 4}
	var snap := GameAPI.snapshot()
	assert_eq(snap["state"], "between_lives")
	var st: Dictionary = snap["scar_tree"]
	assert_eq(st["scars"], 10)
	assert_eq(st["perks_count"], 1)
	assert_eq(st["perks_max"], PerkTree.defs().size())
	assert_eq(st["refund"], 4)
	var node: Dictionary = {}
	for n: Dictionary in st["nodes"]:
		if n["perk"] == "slow_grains":
			node = n
	assert_eq(node["state"], "open")
	assert_eq(node["price"], 9)
	assert_eq(node["base_cost"], 8)
	assert_eq(node["carved_count"], 1)
	assert_eq(node["requires"], [{"perk": "sand_reserve", "carved": true}])
	assert_eq(JSON.parse_string(JSON.stringify(snap))["scar_tree"]["perks_count"], 1.0, "typy JSON")


func test_debug_add_scars() -> void:
	var r := GameAPI.decide({"id": "debug_add_scars", "params": {"n": 50}})
	assert_true(r["ok"])
	assert_eq(Meta.scars, int(DB.balance.get_value("debug.scars_step", 0)))


func _listed(id: String, perk: String = "") -> Dictionary:
	for a in GameAPI.available_actions():
		if String(a["id"]) == id and (perk == "" or String(a["params"].get("perk", "")) == perk):
			return a
	return {}
