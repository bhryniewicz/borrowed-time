extends GutTest
# Feedback autora 14.11.2026 (decyzja autora 14.11.2026 (feedback)): A – wezel toru srodkowego wymaga obu torow
# bocznych (requires_all, rury jednokierunkowe), Z2 – efekty wezla; B – pomocnicy bez limitu miejsc (no_free_machine);
# C – Lada +1 SLOT; D – 6 etapow Niepokoju; F – staty Z3–Z13, Z14 (Upust Krwi), Z15.

const LegacyBalance := preload("res://tests/fixtures/legacy_balance.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	LegacyBalance.apply()
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	GameAPI.start_life({"seed": 1411})


func after_each() -> void:
	if rec != null:
		rec.call(&"stop")
		rec = null
	GameAPI.end_life(&"test")
	Hourglass.reset()
	DB.reset_overrides()
	Meta.reset()


func _b(path: String) -> Variant:
	return DB.balance.get_value(path, null)


func _rich() -> void:
	Hourglass.add_sand(DB.balance.s_to_ticks(5000.0), &"debug")
	Run.blood = 100000
	Run.souls = 100000


func _buy_node(node: String) -> Dictionary:
	return GameAPI.decide({"id": "buy_upgrade", "params": {"node": node}})


func _buy(item: String, extra: Dictionary = {}) -> Dictionary:
	var params := {"item": item}
	params.merge(extra)
	return GameAPI.decide({"id": "buy_counter", "params": params})


func _counter_action(item: String) -> Dictionary:
	for a in GameAPI.available_actions():
		if a["id"] == &"buy_counter" and str(a["params"].get("item", "")) == item:
			return a
	return {}


func _state(node: String) -> StringName:
	return Run.upgrades.state(StringName(node))


# --- A: drzewko – wezel laczacy --------------------------------------------------------------------------------

func test_middle_ring2_requires_both_sides_and_predecessor() -> void:
	_rich()
	# D269: tor srodkowy FLOOR (hk); bok sc ma planowane sc_0 i sc_2 – planowany osiagalny bok liczy sie jak spelniony.
	for n: String in ["floor_hk_0", "floor_hk_1"]:
		assert_true(bool(_buy_node(n)["ok"]), n)
	assert_eq(_state("floor_hk_2"), UpgradeTreeSystem.STATE_LOCKED, "bez obu torow bocznych")
	# 21.12.2026: bez Choru floor_ch_1 i _2 sa martwe (EffectSystem.is_dead_stat) – licza sie jak planowane.
	assert_true(bool(_buy_node("floor_ch_0")["ok"]), "floor_ch_0")
	assert_eq(_state("floor_ch_1"), UpgradeTreeSystem.STATE_PLANNED)
	assert_eq(_state("floor_ch_2"), UpgradeTreeSystem.STATE_PLANNED)
	assert_eq(_state("floor_hk_2"), UpgradeTreeSystem.STATE_LOCKED, "jeden bok to za malo")
	assert_true(bool(_buy_node("floor_sc_1")["ok"]), "floor_sc_1 przez planowany sc_0")
	assert_eq(_state("floor_sc_2"), UpgradeTreeSystem.STATE_PLANNED)
	assert_eq(_state("floor_hk_2"), UpgradeTreeSystem.STATE_AVAILABLE, "poprzednik + oba boki (sc_2 planowany)")
	var req: Array = Run.upgrades.node_json(UpgradeTreeSystem.def_of(&"floor_hk_2"))["requirements"]
	assert_eq(req.size(), 3)
	assert_true(req.all(func(r: Dictionary) -> bool: return bool(r["installed"]) or bool(r["planned"])))


func test_no_jump_from_middle_into_side_lane() -> void:
	_rich()
	# Legacy: srodek ring 2 tylko z poprzednikiem, potem skok w CRANK od pierscienia 2.
	DB.balance.override("upgrade_tree.join_rule", "any_neighbor")
	for n: String in ["floor_hk_0", "floor_hk_1", "floor_hk_2"]:
		assert_true(bool(_buy_node(n)["ok"]), "legacy " + n)
	assert_eq(_state("floor_ch_2"), UpgradeTreeSystem.STATE_PLANNED, "martwy wezel Choru; dawna regula: skok ze srodka")
	DB.balance.override("upgrade_tree.join_rule", "requires_all")
	assert_eq(_state("floor_ch_2"), UpgradeTreeSystem.STATE_LOCKED, "rura bok -> srodek jednokierunkowa")


func test_ring0_and_1_middle_unchanged() -> void:
	_rich()
	assert_eq(_state("floor_hk_0"), UpgradeTreeSystem.STATE_AVAILABLE)
	assert_true(bool(_buy_node("floor_hk_0")["ok"]))
	assert_eq(_state("floor_hk_1"), UpgradeTreeSystem.STATE_AVAILABLE)


func test_keystone_pipe_one_way() -> void:
	var d := UpgradeTreeSystem.def_of(&"drive_bs_4")
	assert_true(d.one_way_to.has(&"drive_keystone"), "koniec toru -> keystone")
	Run.upgrades.installed.append(&"drive_keystone")
	assert_eq(_state("drive_bs_4"), UpgradeTreeSystem.STATE_LOCKED, "z keystone nie wraca sie w tor")


func test_generated_structure() -> void:
	for d in UpgradeTreeSystem.all_defs():
		if d.lane == 1 and d.ring >= 2 and d.ring % 2 == 0 and d.kind == &"normal":
			assert_eq(d.requires_all.size(), 3, "%s: poprzednik + 2 boki" % d.id)
		elif d.kind != &"hub":
			assert_true(d.requires_all.is_empty(), "%s bez requires_all" % d.id)
	assert_true(DB.validate().is_empty(), "DB.validate po regeneracji")


func test_node_effects_applied_on_buy() -> void:
	_rich()
	var d := UpgradeTreeSystem.def_of(&"drive_tm_0")
	var old := d.effects.duplicate(true)
	d.effects = [{"type": "counter_item_unlock", "item": "discount"}] as Array[Dictionary]
	var r := _buy_node("drive_tm_0")
	d.effects = old
	assert_true(bool(r["ok"]))
	assert_true(Run.effects.unlocked_items.has(&"discount"))
	assert_eq(Run.effects.unlocked_items[&"discount"], &"node:drive_tm_0")


# --- B: pomocnicy bez limitu ----------------------------------------------------------------------------------

func test_slots_block_restores_limit() -> void:
	DB.balance.override("helpers.slots_block", true)
	Run.helpers.add(&"executioner", HelperSystem.ORIGIN_HIRE)
	Run.helpers.add(&"executioner", HelperSystem.ORIGIN_HIRE)
	assert_false(Run.helpers.can_add())
	DB.balance.override("helpers.slots_block", false)
	assert_true(Run.helpers.can_add())


# --- C: +1 SLOT ------------------------------------------------------------------------------------------------

func test_floor_slot_price_growth_and_limit() -> void:
	rec = Recorder.new(["floor_slot_added"])
	Run.blood = 100000
	var before := Run.slots_total
	var p0 := Run.counter.price(&"floor_slot")
	assert_eq(p0, int(_b("counter.floor_slot_cost")))
	assert_true(bool(_buy("floor_slot")["ok"]))
	assert_eq(Run.slots_total, before + 1)
	assert_eq(Run.counter.price(&"floor_slot"),
		ResolveSystem.round_currency(float(_b("counter.floor_slot_cost")) * float(_b("counter.floor_slot_growth"))))
	assert_eq(rec.call(&"count", "floor_slot_added"), 1)
	Run.slots_total = Run.backroom.max_spots()
	assert_eq(_counter_action("floor_slot")["why_disabled"], CounterSystem.WHY_FLOOR_FULL)


# --- D: 6 etapow Niepokoju -------------------------------------------------------------------------------------

func test_six_stages_one_shackle_each() -> void:
	DB.balance.override("years.enabled", true)  # 21.12.2026: Lata wylaczone w danych – test starej mechaniki
	var ys := Run.years_sys
	assert_eq(ys.stage_pcts().size(), 6)
	assert_eq(ys.stage_counts().map(func(c: Variant) -> int: return int(c)), [1, 1, 1, 1, 1, 1])
	rec = Recorder.new(["unrest_stage"])
	for pct: float in [0.2, 0.4, 0.55, 0.7, 0.8, 0.9]:
		ys.add_years(pct * ys.threshold - Run.years_peak, &"test")
		for i in 5:
			if ys.overlay() != YearsSystem.OVERLAY_PICK:
				break
			GameAPI.decide({"id": "pick_shackle", "params": {"shackle": ys.offer["cards"][0]}})
	assert_eq(ys.unrest_stage, 6)
	var labels: Array = rec.call(&"of", "unrest_stage").map(func(p: Dictionary) -> String: return str(p["label"]))
	assert_eq(labels, ["watchful", "uneasy", "tense", "angry", "wrathful", "furious"])
	assert_eq(ys.shackles.size(), 6)
	assert_eq(str(ys.to_json()["label_key"]), "UI_UNREST_FURIOUS")


func test_demon_phase_by_six_stages() -> void:
	var expect := [1, 1, 1, 2, 2, 3, 3]
	for stage in expect.size():
		Run.years_sys.unrest_stage = stage
		assert_eq(Run.demon.phase(), expect[stage], "etap %d" % stage)


# --- F: staty Z3–Z13 -------------------------------------------------------------------------------------------

func test_wave_lead_hardened() -> void:
	Run.effects.add_mod(&"wave_lead_hardened", &"add", 1, &"node:test")
	for i in Run.chute.rings.size():
		Run.chute.rings[i] = null
	Run.chute.spawn_wave()
	var first: VictimSystem.VictimInst = Run.chute.rings[0]
	assert_eq(first.weight_id, &"hardened")


func test_weight_mult_shifts_share() -> void:
	var base := float(Run.victims.share_table()[&"hardened"])
	Run.effects.add_mod(&"victim_weight_mult_hardened", &"mult", 2.0, &"node:test")
	var t := Run.victims.share_table()
	assert_gt(float(t[&"hardened"]), base * 1.5)
	var sum := 0.0
	for k: Variant in t:
		sum += float(t[k])
	assert_almost_eq(sum, 1.0, 0.0001)


func test_wave_extra_chance_rolls_chute_stream() -> void:
	Run.effects.add_mod(&"wave_extra_chance_pct", &"add", 0.5, &"node:test")
	rec = Recorder.new(["wave_fell"])
	var extras := 0
	for i in 200:
		for k in Run.chute.rings.size():
			Run.chute.rings[k] = null
		Run.chute.spawn_wave()
	for p: Dictionary in rec.call(&"of", "wave_fell"):
		extras += int(p["extra"])
	assert_between(extras, 70, 130, "~50%")


func test_hooks_add() -> void:
	var h := Run.trophies.hooks()
	Run.effects.add_mod(&"hooks_add", &"add", 1, &"node:test")
	assert_eq(Run.trophies.hooks(), h + 1)


func test_free_build_first() -> void:
	Run.effects.add_mod(&"free_build_first", &"add", 1, &"perk:test")
	var def := DB.machine(&"sand_cage") as MachineDef
	assert_eq(float(Run.machines.build_cost(def)["sand_s"]), 0.0)
	var sand := Run.sand_ticks
	Run.machines.build(&"sand_cage")
	assert_eq(Run.sand_ticks, sand, "pierwsza budowa bez piasku")
	assert_gt(float(Run.machines.build_cost(def)["sand_s"]), 0.0, "druga – normalnie")


func test_cycle_double_every_n_and_sand() -> void:
	Run.effects.add_mod(&"cycle_double_every_n", &"set", 2, &"node:test")
	Run.effects.add_mod(&"double_cycle_sand_s", &"add", 2, &"node:test")
	var m: MachineSystem.MachineInst = Run.machines.instances[0]
	m.cycles = 0
	assert_false(Run.resolve.every_n_double(m))
	m.cycles = 1
	assert_true(Run.resolve.every_n_double(m), "cykl nr 2")


func test_trial_death_souls() -> void:
	Run.effects.add_mod(&"trial_death_souls_pct", &"add", 0.25, &"node:test")
	Run.effects.add_mod(&"trial_fixed_chance", &"set", 0.0, &"card:test")
	rec = Recorder.new(["trial_death_souls"])
	var m: MachineSystem.MachineInst = Run.machines.instances[0]
	var v := Run.victims.make_victim(&"medium", &"plain")
	m.victims = [v]
	var souls := Run.souls
	var out: Array = Run.resolve.resolve(m)
	assert_eq(str(out[0]["outcome"]), "died")
	assert_eq(rec.call(&"count", "trial_death_souls"), 1)
	assert_eq(Run.souls - souls, ResolveSystem.round_currency(v.souls * 0.25))


func test_blood_to_sand() -> void:
	Run.effects.add_mod(&"blood_to_sand_s", &"add", 3, &"perk:test")
	var sand := Run.sand_ticks
	Run.earn(&"blood", 250, &"test")
	assert_eq(Run.sand_ticks - sand, DB.balance.s_to_ticks(6.0), "2 × 100 Krwi -> 2 × 0:03")
	assert_eq(Run.blood_sand_acc, 50)


func test_hire_free_first() -> void:
	Run.effects.add_mod(&"hire_free_first", &"add", 1, &"perk:test")
	assert_eq(Run.helpers.recruit_cost_s(), 0.0, "pierwsza rekrutacja za 0")
	Run.helpers.use_free_hire()
	assert_eq(Run.helpers.free_hires_left(), 0)
	assert_gt(Run.helpers.recruit_cost_s(), 0.0)


func test_helper_bonus_mult_positive_only() -> void:
	var m: MachineSystem.MachineInst = Run.machines.instances[0]
	var h := Run.helpers.add(&"confessor", HelperSystem.ORIGIN_HIRE)
	Run.helpers.assign(h, m.id, false)
	var pts := Run.resolve.helper_pts(m)
	Run.effects.add_mod(&"helper_bonus_mult", &"mult", 1.5, &"perk:test")
	assert_almost_eq(Run.resolve.helper_pts(m), pts * 1.5, 0.001)
	Run.helpers.dismiss(h)
	var k := Run.helpers.add(&"executioner", HelperSystem.ORIGIN_HIRE)
	Run.helpers.assign(k, m.id, false)
	assert_almost_eq(Run.resolve.helper_pts(m), -float(_b("helpers.trial_points")), 0.001, "kara Kata bez zmian")


func test_salvage_scrap_and_currency() -> void:
	Run.effects.add_mod(&"salvage_scrap", &"add", 2, &"perk:test")
	Run.effects.add_mod(&"salvage_currency_pct", &"add", 1.0, &"perk:test")
	var m := Run.machines.build(&"sand_cage", true)
	m.paid = {"blood": 40, "souls": 0}
	var scrap := Run.scrap
	var blood := Run.blood
	Run.machines.dismantle(m.id)
	assert_eq(Run.scrap - scrap, 2)
	assert_eq(Run.blood - blood, 40)


func test_choir_slots_add_max_3() -> void:
	Run.effects.add_mod(&"choir_slots_add", &"add", 5, &"perk:test")
	assert_eq(Run.effects.stat(&"choir_slots_add"), 3.0)


# --- Z14: pozycje Lady ------------------------------------------------------------------------------------------

func test_bloodletting_stacks() -> void:
	Run.blood = 100000
	var r0 := Run.effects.stat(&"sand_rate_mult")
	assert_true(bool(_buy("bloodletting")["ok"]))
	assert_true(bool(_buy("bloodletting")["ok"]))
	var step := 1.0 - float(_b("counter.bloodletting_mult"))
	assert_almost_eq(Run.effects.stat(&"sand_rate_mult"), r0 - 2.0 * step, 0.0001, "dwa poziomy sumuja sie")
	for i in 10:
		_buy("bloodletting")
	assert_eq(int(Run.counter.uses[&"bloodletting"]), int(_b("counter.bloodletting_limit")))
