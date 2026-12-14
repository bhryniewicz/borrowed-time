extends GutTest
## D240 (perki specjalne, feedback 14.11.2026): RED FIRST (free_envelope na start zycia) i wezly drzewka
## Maszyny z nowymi efektami – HANGMAN'S CLOCK (periodic summon_next_victim), SHARED BOWL (utrzymanie, D269 –
## zamiast IRON HEART), NOTABLE (counter_item_unlock + mod). Dane prawdziwe (data/perks, data/upgrade_nodes).

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: Recorder


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	rec = Recorder.new(["victim_summoned", "upgrade_installed"])


func after_each() -> void:
	rec.stop()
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


func _counter_action(item: String) -> Dictionary:
	for a in GameAPI.available_actions():
		if a["id"] == &"buy_counter" and str(a["params"].get("item", "")) == item:
			return a
	return {}


func _buy_node(id: StringName) -> Dictionary:
	Hourglass.add_sand(DB.balance.s_to_ticks(float(Run.upgrades.price(id)) * 2.0), &"debug")
	return Run.upgrades.buy(id)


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


## HANGMAN'S CLOCK: periodic co every_s czasu zycia → summon_next_victim medium ze zrodlem node:hook_wv_2.
func test_hangmans_clock_summons_medium_periodically() -> void:
	GameAPI.start_life({"seed": 74})
	var d: MachineNodeDef = Run.upgrades.def_of(&"hook_wv_2")
	var every := float(d.effects[0]["every_s"])
	var p := _buy_node(&"hook_wv_2")
	assert_true(bool((p["effects"] as Array)[0]["ok"]), "periodic przyjety")
	assert_eq(Run.effects.periodics.size(), 1)
	Hourglass.add_sand(DB.balance.s_to_ticks(every * 3.0), &"debug")
	var start := Run.life_time_ticks
	while Run.life_time_ticks - start < DB.balance.s_to_ticks(every) and Run.is_alive:
		GameAPI.advance(1)
	var ev := rec.of("victim_summoned")
	assert_eq(ev.size(), 1, "jedno wezwanie po every_s")
	if not ev.is_empty():
		assert_eq(str(ev[0]["weight"]), "medium")
		assert_eq(str(ev[0]["source"]), "node:hook_wv_2")


## SHARED BOWL (D269, drive_hp_2): mody stat + extra – utrzymanie obu klas × wartosc z danych. NIGHT SHIFT
## (drive_keystone, nastepca IRON HEART) jest planowany (N2) – test w test_upgrade_tree_system.gd.
func test_shared_bowl_upkeep() -> void:
	GameAPI.start_life({"seed": 75})
	var d: MachineNodeDef = Run.upgrades.def_of(&"drive_hp_2")
	var kat := Run.effects.stat(&"helper_upkeep_mult_executioner")
	var spo := Run.effects.stat(&"helper_upkeep_mult_confessor")
	_buy_node(&"drive_hp_2")
	var want := {}
	for m in d.mods():
		want[String(m["stat"])] = float(m["value"])
	var we := float(want["helper_upkeep_mult_executioner"])
	var wc := float(want["helper_upkeep_mult_confessor"])
	assert_almost_eq(Run.effects.stat(&"helper_upkeep_mult_executioner"), kat * we, 0.0001)
	assert_almost_eq(Run.effects.stat(&"helper_upkeep_mult_confessor"), spo * wc, 0.0001)
	assert_true(Run.upgrades.def_of(&"drive_keystone").planned, "NIGHT SHIFT – N2")


## NOTABLE (Coil / Tempering Anvil): counter_item_unlock odblokowuje pozycje Lady (why != locked) + mod statu.
func test_notables_unlock_counter_items() -> void:
	GameAPI.start_life({"seed": 76})
	# D269: jedyny NOTABLE to PRASA (spring_so_3); KOWADLO (temper) wypadlo z drzewka.
	for pair: Array in [[&"spring_so_3", "press"]]:
		var node: StringName = pair[0]
		var item: String = pair[1]
		var before := _counter_action(item)
		assert_false(before.is_empty(), "%s w available_actions" % item)
		assert_eq(StringName(before.get("why_disabled", &"")), CounterSystem.WHY_LOCKED, "%s zablokowany" % item)
		var d: MachineNodeDef = Run.upgrades.def_of(node)
		var stat_before := Run.effects.stat(d.stat) if d.stat != &"" else 0.0
		_buy_node(node)
		var after := _counter_action(item)
		assert_ne(StringName(after.get("why_disabled", &"")), CounterSystem.WHY_LOCKED, "%s odblokowany po %s" % [item, node])
		assert_true(Run.effects.unlocked_items.has(StringName(item)))
		if d.stat != &"":
			assert_ne(Run.effects.stat(d.stat), stat_before, "mod statu %s z wezla" % d.stat)
