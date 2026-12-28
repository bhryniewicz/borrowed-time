extends GutTest
# Wyzwalanie zaklec automatu bitewnego: domyslnie same, z kompletem czesci pelna komora czeka na akcje battle_cast.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Trigger := preload("res://scripts/systems/battle_trigger.gd")
const RICH := 100000
const PARTS := ["part_a", "part_b"]
const PLANS := [[{"kind": "horde", "count": 30}], [{"kind": "horde", "count": 1}]]
## Kazde krecenie zbiera dokladnie jedno zaklecie (dolewka czasu).
const ONE_SPELL := {"battle_reels.symbols": [{"id": "overtime", "weight": 1, "spell": "overtime"}],
	"battle_reels.spells.overtime.charge_need": 9, "battle_reels.manual.parts": PARTS}
## Magazyn na wiecej niz jeden ladunek (w podstawie: 1, bez nadwyzki).
const BIG_STORAGE := {"battle_reels.storage": {"max_charges": 3, "overflow": true}}

var rec: RefCounted = null


func before_each() -> void:
	rec = Recorder.new(["battle_reels_spun", "spell_cast", "battle_trigger_changed"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _horde(overrides: Dictionary = {}) -> void:
	Flow.start({"phase.boss.mini_hp": RICH}.merged(ONE_SPELL).merged(overrides, true), PLANS)
	assert_true(Flow.until(PhaseSystem.HORDE))
	_rich()


func _rich() -> void:
	Run.blood = RICH
	Run.souls = RICH


func _give(part: String, source: StringName = &"counter:test") -> void:
	assert_true(Run.effects.apply_effect({"type": "battle_manual_part", "part": part}, source))


func _give_both() -> void:
	_give(PARTS[0], &"counter:a")
	_give(PARTS[1], &"perk:b")


func _pull(n: int = 1) -> void:
	for i in n:
		assert_true(Flow.act(&"battle_pull"))


func _state() -> Dictionary:
	return GameAPI.snapshot()["run"]["battle_reels"]["trigger"]


func _meter(id: String = "overtime") -> Dictionary:
	for m: Dictionary in GameAPI.snapshot()["run"]["battle_reels"]["meters"]:
		if m["id"] == id:
			return m
	return {}


func _cast(id: String = "overtime") -> bool:
	return bool(GameAPI.decide({"id": "battle_cast", "params": {"spell": id}})["ok"])


func _casts() -> Array:
	return rec.call(&"of", "spell_cast").map(func(p: Dictionary) -> String: return str(p["trigger"]))


func test_default_casts_by_itself_without_action() -> void:
	_horde()
	assert_eq(Flow.action(&"battle_cast"), {}, "gracz nie ma tej decyzji")
	assert_false(_cast())
	_pull()
	assert_eq(_casts(), ["auto"])
	assert_eq(_state()["mode"], "auto")
	assert_eq(_meter(), {"id": "overtime", "have": 0, "need": 9, "ready": false})
	assert_eq(rec.call(&"of", "battle_reels_spun")[0]["fired"], ["overtime"])


func test_one_part_or_same_part_twice_is_not_enough() -> void:
	_horde()
	_give(PARTS[0], &"counter:a")
	_give(PARTS[0], &"perk:a")
	assert_eq(_state()["mode"], "auto")
	assert_eq(_state()["parts"], [{"id": PARTS[0], "have": true}, {"id": PARTS[1], "have": false}])
	assert_eq(rec.call(&"count", "battle_trigger_changed"), 1)
	_pull()
	assert_eq(_casts(), ["auto"])


func test_ready_chamber_waits_for_click() -> void:
	_horde()
	_give_both()
	var ev: Dictionary = rec.call(&"of", "battle_trigger_changed")[1]
	assert_eq(ev, {"mode": "manual", "prev": "auto", "parts": PARTS, "have": 2, "need": 2})
	assert_eq(_state(), {"mode": "manual", "parts": [{"id": PARTS[0], "have": true}, {"id": PARTS[1], "have": true}]})
	assert_eq(Flow.action(&"battle_cast")["why_disabled"], Trigger.WHY_NOT_READY)
	assert_false(_cast())
	var sand := Run.sand_ticks
	_pull()
	assert_eq(_casts(), [])
	assert_eq(Run.sand_ticks, sand, "zaklecie jeszcze nie zadzialalo")
	assert_eq(_meter(), {"id": "overtime", "have": 9, "need": 9, "ready": true})
	var spun: Dictionary = rec.call(&"of", "battle_reels_spun")[0]
	assert_eq([spun["spells"], spun["fired"], spun["gained"]], [[], [], {"overtime": 9}])
	assert_true(bool(spun["meters"][0]["ready"]))
	var a := Flow.action(&"battle_cast")
	assert_eq([a["kind"], a["params"], a["cost"], a["preview"]],
		[&"battle", {"spell": "overtime"}, {}, {"count": 1, "overload": false}])
	assert_true(_cast())
	assert_eq(_casts(), ["manual"])
	assert_gt(Run.sand_ticks, sand)
	assert_eq(_meter(), {"id": "overtime", "have": 0, "need": 9, "ready": false})
	assert_false(_cast(), "drugi klik nic nie rzuca")


func test_symbols_over_ready_are_lost() -> void:
	_horde()
	_give_both()
	_pull(3)
	assert_eq(rec.call(&"of", "battle_reels_spun")[2]["gained"], {"overtime": 0})
	assert_true(_cast())
	assert_eq(int(rec.call(&"of", "spell_cast")[0]["count"]), 1)
	assert_eq([_meter()["have"], _meter()["ready"]], [0, false], "symbole z dwoch krecen przepadly")
	_pull()
	assert_true(bool(_meter()["ready"]), "po rzucie zbiera od nowa")


## Jeden ladunek: 9 symboli przy progu 4 to nadal jeden rzut, a nadwyzka przepada.
func test_surplus_of_the_filling_spin_is_lost() -> void:
	_horde({"battle_reels.spells.overtime.charge_need": 4})
	_give_both()
	_pull()
	assert_eq([_meter()["have"], _meter()["ready"]], [4, true])
	assert_eq(Flow.action(&"battle_cast")["preview"], {"count": 1, "overload": false})
	assert_eq(rec.call(&"of", "battle_reels_spun")[0]["gained"], {"overtime": 4}, "tyle przyjela komora")
	assert_true(_cast())
	assert_eq(int(rec.call(&"of", "spell_cast")[0]["count"]), 1)
	assert_eq([_meter()["have"], _meter()["ready"]], [0, false])


## Z wiekszym magazynem (przyszly przedmiot albo perk): progi wzmacniaja rzut, reszta zostaje.
func test_bigger_storage_keeps_surplus() -> void:
	_horde(BIG_STORAGE.merged({"battle_reels.spells.overtime.charge_need": 4}))
	_give_both()
	_pull()
	assert_eq([_meter()["have"], _meter()["ready"]], [4, true])
	assert_true(_cast())
	assert_eq(int(rec.call(&"of", "spell_cast")[0]["count"]), 2)
	assert_eq([_meter()["have"], _meter()["ready"]], [1, false])


## Najwyzsza stawka tez nie robi z ladunku dwoch.
func test_top_stake_still_gives_one_charge() -> void:
	_horde({"battle_reels.stakes": [{"cost_mult": 1, "gain_mult": 6, "overload": true}]})
	assert_false(bool(BattleReelSystem.stakes_json()[0]["overload"]), "stawka nie obiecuje przeladowania")
	_pull()
	_give_both()
	_pull()
	assert_true(_cast())
	assert_eq(rec.call(&"of", "spell_cast").map(func(p: Dictionary) -> Array:
		return [p["trigger"], int(p["count"]), p["overload"]]), [["auto", 1, false], ["manual", 1, false]])


## Bez kompletu czesci leca wszystkie pelne komory naraz; z kompletem wszystkie czekaja.
func test_all_full_chambers_cast_or_wait(parts: int = use_parameters([0, 1, 2])) -> void:
	_horde({"battle_reels.symbols": DB.balance.get_value("battle_reels.symbols")})
	for i in parts:
		_give(PARTS[i])
	var ids := BattleReelSystem.meter_ids()
	for id in ids:
		DB.balance.override("battle_reels.spells.%s.charge_need" % id, 1)
		Run.battle.meters[id] = 1
	_pull()
	var manual := parts == PARTS.size()
	assert_eq(rec.call(&"count", "spell_cast"), 0 if manual else ids.size())
	for id in ids:
		assert_eq(bool(_meter(id)["ready"]), manual, id)
		assert_eq(_cast(id), manual, id)
	assert_eq(rec.call(&"count", "spell_cast"), ids.size())


func test_old_save_with_double_charge_is_trimmed() -> void:
	_horde()
	_give_both()
	Run.battle.trigger.hold("overtime", 2, true)
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_eq(Flow.action(&"battle_cast")["preview"], {"count": 1, "overload": false})


func test_each_chamber_is_its_own_button() -> void:
	_horde({"battle_reels.symbols": [{"id": "overtime", "weight": 1, "spell": "overtime"},
		{"id": "frenzy", "weight": 1, "spell": "frenzy"}],
		"battle_reels.spells.overtime.charge_need": 1, "battle_reels.spells.frenzy.charge_need": 1})
	_give_both()
	_pull()
	assert_true(bool(_meter("overtime")["ready"]) and bool(_meter("frenzy")["ready"]))
	assert_true(_cast("frenzy"))
	assert_eq(rec.call(&"of", "spell_cast").map(func(p: Dictionary) -> String: return p["id"]), ["frenzy"])
	assert_false(bool(_meter("frenzy")["ready"]))
	assert_true(bool(_meter("overtime")["ready"]))
	assert_false(_cast("nope"))


func test_overload_waits_with_the_chamber() -> void:
	_horde(BIG_STORAGE.merged({"battle_reels.stakes": [{"cost_mult": 1, "gain_mult": 1, "overload": true}]}))
	_give_both()
	_pull()
	assert_true(_cast())
	var cast: Dictionary = rec.call(&"of", "spell_cast")[0]
	assert_true(bool(cast["overload"]))
	assert_eq(int(cast["count"]), 1 + int(DB.balance.get_value("battle_reels.overload_count")))


func test_losing_part_in_battle_casts_at_once() -> void:
	_horde()
	_give_both()
	_pull(2)
	Run.effects.remove_source(&"perk:b")
	assert_eq(_casts(), ["auto"])
	assert_eq(_state()["mode"], "auto")
	assert_eq(Flow.action(&"battle_cast"), {})
	assert_false(bool(_meter()["ready"]))


func test_losing_part_outside_battle_casts_with_next_spin() -> void:
	var h := {"kind": "horde", "count": 1}
	Flow.start(ONE_SPELL, [[h, {"kind": "horde", "count": 30}], [h]])
	assert_true(Flow.until(PhaseSystem.HORDE))
	_rich()
	_give_both()
	_pull()
	assert_true(Flow.until(PhaseSystem.REWARD))
	Run.effects.remove_source(&"perk:b")
	assert_eq(_casts(), [], "poza walka czeka")
	Flow.take_reward()
	if Run.phase.phase == PhaseSystem.OFFER:
		assert_true(Flow.act(&"stay_floor"))
	assert_true(Flow.until(PhaseSystem.HORDE))
	_rich()
	_pull()
	assert_eq(_casts(), ["auto", "auto"], "zalegle i swiezo zebrane")
	assert_eq((rec.call(&"of", "battle_reels_spun")[1]["spells"] as Array).size(), 2)


func test_ready_stays_between_waves_and_ends_with_descent() -> void:
	var h := {"kind": "horde", "count": 1}
	Flow.start(ONE_SPELL, [[h, h], [h]])
	assert_true(Flow.until(PhaseSystem.HORDE))
	_rich()
	_give_both()
	_pull()
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_true(bool(_meter()["ready"]))
	assert_true(Flow.act(&"descend_floor"))
	assert_eq([_meter()["have"], _meter()["ready"]], [0, false])


func test_cast_only_in_battle() -> void:
	Flow.start(ONE_SPELL, PLANS)
	_give_both()
	Run.battle.trigger.hold("overtime", 1, false)
	assert_eq(Flow.action(&"battle_cast")["why_disabled"], PhaseSystem.WHY_WRONG_PHASE)
	assert_false(_cast())


func test_last_boss_of_floor_resets_chambers() -> void:
	for parts in [0, 2]:
		Flow.start(ONE_SPELL.merged({"battle_reels.spells.overtime.charge_need": 10}, true),
			[[{"kind": "horde", "count": 1}], [{"kind": "horde", "count": 1}]])
		assert_true(Flow.until(PhaseSystem.HORDE))
		_rich()
		if parts > 0:
			_give_both()
			_pull()
		_pull()
		assert_gt(int(_meter()["have"]), 0)
		assert_eq(bool(_meter()["ready"]), parts > 0)
		assert_true(Flow.until(PhaseSystem.REWARD))
		assert_eq([_meter()["have"], _meter()["ready"]], [0, false], "boss konczacy pietro")


func test_lines_mode_has_no_chambers() -> void:
	_horde({"battle_reels.mode": "lines"})
	_give_both()
	assert_eq(_state()["mode"], "auto")
	assert_eq(Flow.action(&"battle_cast"), {})
	_pull()
	assert_eq(_casts(), ["auto"])


func test_shop_sells_part_once() -> void:
	var saved := DB.counter_items
	DB.counter_items = PARTS.map(func(p: String) -> Dictionary:
		return {"id": p, "section": "blood", "currency": "blood", "price": {"mode": "fixed", "value": 10}, "limit": 1,
			"effect": {"type": "battle_manual_part", "part": p}, "milestone": "M4"})
	Flow.start(ONE_SPELL.merged({"counter.part_chance_first": 1.0}), PLANS)
	_rich()
	assert_eq(Run.counter.to_json()["items"][0]["part"], PARTS[0])
	_give(PARTS[0], &"perk:a")
	assert_eq(Run.counter.can_buy(StringName(PARTS[0]))["why"], CounterSystem.WHY_LIMIT, "ma ja z perka")
	assert_true(bool(Run.counter.can_buy(StringName(PARTS[1]))["ok"]))
	Run.counter.buy(StringName(PARTS[1]))
	assert_eq(_state()["mode"], "manual")
	DB.counter_items = saved


func test_perk_block_returns_part() -> void:
	_horde()
	_give_both()
	var stash := PerkBlock.block(&"b")
	assert_eq(_state()["mode"], "auto")
	PerkBlock.restore(stash)
	assert_eq(_state()["mode"], "manual")


func test_save_keeps_ready_and_parts() -> void:
	_horde(BIG_STORAGE.merged({"battle_reels.spells.overtime.charge_need": 4}))
	_give_both()
	_pull()
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	var before := JSON.stringify(Run.snapshot())
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_eq(JSON.stringify(Run.snapshot()), before)
	assert_true(bool(_meter()["ready"]))
	assert_true(_cast())
	assert_eq(_casts(), ["manual"])
	assert_eq(int(_meter()["have"]), 1)


func test_bot_casts_at_once() -> void:
	_horde()
	_give_both()
	BotRandom.new(1).phase_step()
	assert_eq(_casts(), ["manual"])
	assert_false(bool(_meter()["ready"]))


func test_floor_bot_casts_at_once() -> void:
	_horde()
	_give_both()
	var bot: BotBase = load("res://scripts/sim/bots/bot_floor.gd").new(3)
	assert_true(bot.call(&"load_profile", "zrownowazony"))
	Run.battle.trigger.hold("overtime", 1, false)
	bot.phase_step()
	assert_has(_casts(), "manual")
	assert_false(bool(_meter()["ready"]))


func test_part_descriptions_follow_the_parts_list() -> void:
	var need := Trigger.parts()
	for i in need.size():
		var args: Dictionary = DB.counter_item(StringName(need[i]))["desc_args"]
		assert_eq([args["part"][0], args["parts"][0]], [i + 1.0, float(need.size())])


func test_validation() -> void:
	Flow.start()
	assert_eq(Trigger.validate(), [] as Array[String])
	assert_eq(Trigger.parts().size(), 2, "dokladnie dwie czesci")
	assert_eq(Trigger.validate_effect({"part": "nope"}).size(), 1)
	assert_eq(Trigger.validate_effect({"part": Trigger.parts()[0]}).size(), 0)
	DB.balance.override("battle_reels.manual", {"parts": ["x", "x"]})
	assert_eq(Trigger.validate().size(), 1)
