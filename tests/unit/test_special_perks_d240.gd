extends GutTest
## D240 (perki specjalne, feedback 14.11.2026): RED FIRST (free_envelope na start zycia). Dane prawdziwe (data/perks).


func before_each() -> void:
	DB.balance.override("counter.shelf_size", 99)  # cala pula na polce
	DB.balance.override("levels.waves.1.1", 0)  # poziom bez konca: bez Kajdan od fal i bez wygranej
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()


func after_each() -> void:
	GameAPI.end_life(&"test")
	Hourglass.reset()
	DB.reset_overrides()
	Meta.reset()


func _effect_value(perk: StringName, type: String) -> int:
	var n := 0
	for e: Dictionary in DB.perk(perk).effects:
		if str(e.get("type", "")) == type:
			n += int(e.get("value", 0))
	return n


## RED FIRST: free_envelope nakladany w apply_life_start – Run.start zeruje licznik PRZED efektami, nic po nich.
func test_red_first_free_envelope_survives_life_start() -> void:
	var n := _effect_value(&"cheap_envelopes", "free_envelope")
	assert_gt(n, 0)
	Meta.perks_owned.assign([&"cheap_envelopes"])
	GameAPI.start_life({"seed": 71})
	assert_eq(Run.free_envelopes, n, "po start_life (start_floor, after_life_started)")
	GameAPI.advance(20)
	assert_eq(Run.free_envelopes, n, "po pierwszych tickach")
	assert_eq(int(GameAPI.snapshot()["run"]["free_envelopes"]), n, "snapshot")
	GameAPI.end_life(&"test")
	GameAPI.start_life({"seed": 72})
	assert_eq(Run.free_envelopes, n, "kolejne zycie – znow n, nie 2n")
	Meta.perks_owned.assign([])
	GameAPI.end_life(&"test")
	GameAPI.start_life({"seed": 73})
	assert_eq(Run.free_envelopes, 0, "bez perka – 0")
