extends GutTest
# PhaseSystem: przejscia faz, HORDE_READY bez limitu, kolejka nadwyzki, boss, limit ofert, wygrana, flaga wylaczona.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	rec = Recorder.new(["phase_changed", "wave_started", "wave_cleared", "boss_spawned", "boss_hit", "boss_killed",
		"descend_offered", "floor_entered", "wave_fell", "wave_lost", "life_ended"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _phases() -> Array:
	return rec.call(&"of", "phase_changed").map(func(p: Dictionary) -> String: return str(p["phase"]))


func test_flag_off_keeps_old_game() -> void:
	GameAPI.start_life({"seed": 1})
	assert_false(PhaseSystem.on())
	assert_eq(Run.phase.to_json(), {"enabled": false})
	assert_eq(Run.chute.waiting().size(), int(DB.balance.get_value("chute.start_count")))
	assert_true(Flow.action(&"start_wave").is_empty())
	GameAPI.advance(DB.balance.s_to_ticks(30.0))
	assert_gt(Run.chute.waves, 0)
	assert_eq(_phases(), [])


func test_prep_counts_down_to_wave() -> void:
	Flow.start()
	assert_eq(Run.phase.phase, PhaseSystem.PREP_START)
	assert_eq(Run.chute.waiting().size(), 0, "bez ofiar startowych")
	var left := Run.phase.phase_left_ticks
	assert_eq(left, DB.balance.s_to_ticks(float(DB.balance.get_value("phase.prep_start_s"))))
	GameAPI.advance(left - 1)
	assert_eq(Run.phase.phase, PhaseSystem.PREP_START)
	GameAPI.advance(1)
	assert_eq(Run.phase.phase, PhaseSystem.WAVE)
	GameAPI.advance(1)
	assert_gt(Run.phase.to_spawn + Run.phase.queue + Run.machines.placed_total + Run.chute.waiting().size(), 0)


func test_break_counts_down_and_clock_flows() -> void:
	Flow.start({}, [[{"kind": "wave", "count": 1}, {"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}]])
	assert_true(Flow.until(PhaseSystem.BREAK))
	var sand := Run.sand_ticks
	GameAPI.advance(Run.phase.phase_left_ticks)
	assert_eq(Run.phase.phase, PhaseSystem.WAVE)
	assert_lt(Run.sand_ticks, sand)


func test_full_run_order_and_win() -> void:
	Flow.start()
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_eq(_phases(), ["prep_start", "wave", "horde_ready", "horde", "reward", "offer"])
	assert_true(Flow.act(&"stay_floor"))
	assert_eq(Run.phase.phase, PhaseSystem.BREAK)
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_false(Flow.act(&"stay_floor"), "plan pietra skonczony")
	assert_true(Flow.act(&"descend_floor"))
	assert_eq(Run.phase.depth, 2)
	assert_eq(Run.phase.phase, PhaseSystem.PREP_START)
	Flow.until(&"nigdy")
	assert_false(Run.is_alive)
	assert_eq(Run.end_reason, LevelSystem.REASON_CLOSED)
	assert_eq(str(GameAPI.last_summary["outcome"]), LevelSystem.OUTCOME_COMPLETED)
	assert_eq(int(GameAPI.last_summary["phase"]["bosses"]), 3)
	assert_eq(int(GameAPI.last_summary["waves"]), 6)
	assert_eq(int(GameAPI.last_summary["waves_total"]), 6)
	var kinds: Array = rec.call(&"of", "boss_spawned").map(func(p: Dictionary) -> String: return str(p["kind"]))
	assert_eq(kinds, ["mini", "mini", "main"])


func test_horde_ready_waits_forever_clock_flows() -> void:
	Flow.start()
	assert_true(Flow.until(PhaseSystem.HORDE_READY))
	var sand := Run.sand_ticks
	GameAPI.advance(DB.balance.s_to_ticks(300.0))
	assert_eq(Run.phase.phase, PhaseSystem.HORDE_READY)
	assert_eq(Run.chute.waiting().size(), 0)
	assert_lt(Run.sand_ticks, sand)
	GameAPI.advance(Run.sand_ticks * 2)
	assert_eq(Run.end_reason, &"sand_out", "zwlekanie konczy zegar pietra")


func test_surplus_waits_in_queue() -> void:
	Flow.start({"phase.auto_feed": false, "phase.spawn_batch": 3, "phase.spawn_every_s": 1.0},
		[[{"kind": "wave", "count": 9}, {"kind": "horde", "count": 1}]])
	Flow.act(&"start_wave")
	GameAPI.advance(DB.balance.s_to_ticks(5.0))
	var rings := Run.chute.rings.size()
	assert_eq(Run.chute.waiting().size(), rings)
	assert_eq(Run.phase.to_spawn, 0)
	assert_eq(Run.phase.queue, 9 - rings)
	assert_eq(rec.call(&"count", "wave_lost"), 0)
	assert_eq(Run.chute.lost_total, 0)
	Run.chute.take((Run.chute.waiting()[0] as VictimSystem.VictimInst).id)
	GameAPI.advance(1)
	assert_eq(Run.phase.queue, 9 - rings - 1, "wolny pierscien bierze nastepnego")
	assert_eq(Run.phase.phase, PhaseSystem.WAVE)


func test_auto_feed_and_manual_place() -> void:
	Flow.start({"phase.auto_feed": false})
	Flow.act(&"start_wave")
	GameAPI.advance(2)
	assert_eq(Run.machines.placed_total, 0)
	assert_true(Flow.act_place())
	assert_eq(Run.machines.instances[0].placed_by, MachineSystem.PLACED_BY_PLAYER)
	Flow.stop()
	Flow.start()
	Flow.act(&"start_wave")
	GameAPI.advance(2)
	assert_eq(Run.machines.instances[0].placed_by, MachineSystem.PLACED_BY_AUTO)


func test_boss_takes_hits_and_returns_to_ring() -> void:
	Flow.start({"phase.boss.mini_hp": 3}, [[{"kind": "horde", "count": 1}], [{"kind": "horde", "count": 1}]])
	assert_true(Flow.until(PhaseSystem.HORDE_READY))
	assert_true(Flow.until(PhaseSystem.HORDE))
	assert_eq(Run.phase.boss_hp, 3)
	while (rec.call(&"of", "boss_hit") as Array).is_empty():
		GameAPI.advance(1)
	assert_eq(Run.phase.boss_hp, 2)
	assert_not_null(Run.phase.boss_out)
	assert_eq(Run.kills + Run.spared, 0, "zywy boss nie jest rozliczony")
	assert_true(Flow.until(PhaseSystem.OFFER))
	var hps: Array = rec.call(&"of", "boss_hit").map(func(p: Dictionary) -> int: return int(p["hp"]))
	assert_eq(hps, [2, 1, 0])
	assert_eq(rec.call(&"count", "boss_killed"), 1)
	assert_eq(Run.kills + Run.spared, 2, "boss i jeden stwor")


func test_offer_limit_then_final() -> void:
	var h := {"kind": "horde", "count": 1}
	Flow.start({"phase.descend_offers_max": 2, "phase.boss.mini_hp": 1}, [[h, h, h, h], [h]])
	for i in 2:
		assert_true(Flow.until(PhaseSystem.OFFER))
		assert_eq(Run.phase.wave_idx, i)
		Flow.act(&"stay_floor")
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_eq(Run.phase.wave_idx, 3, "trzecia horda bez oferty – limit; potem oferta po koncu planu")
	assert_true(bool(rec.call(&"of", "descend_offered")[2]["final"]))


func test_mode_follows_battle_phases() -> void:
	Flow.start()
	assert_eq(Run.phase.mode(), PhaseSystem.MODE_PREP)
	assert_true(Flow.until(PhaseSystem.HORDE))
	assert_eq(Run.phase.mode(), PhaseSystem.MODE_BATTLE)
	DB.balance.override("phase.battle_phases", ["wave"])
	assert_eq(Run.phase.mode(), PhaseSystem.MODE_PREP)


func test_shackles_controller_helpers_off() -> void:
	Flow.start()
	assert_eq(Run.years_sys.wearable().size(), 0)
	assert_false(Run.helpers.can_add())
	assert_eq(ControllerVisit.cells_in(["controller"], 1).size(), 0)


func test_data_valid() -> void:
	DB.reload()
	assert_eq(PhaseSystem.validate(), [] as Array[String])
	assert_false(PhaseSystem.enabled(), "flaga domyslnie wylaczona")


func test_last_machine_stays() -> void:
	Flow.start()
	assert_eq(Run.machines.instances.size(), 1)
	assert_eq(Flow.action(&"dismantle")["why_disabled"], MachineSystem.WHY_LAST_MACHINE)
	Run.machines.build(Run.machines.instances[0].def_id, true)
	assert_true(bool(Flow.action(&"dismantle")["enabled"]), "przy dwoch wolno")
	Flow.stop()
	GameAPI.start_life({"seed": 1})
	assert_ne(Run.machines.can_dismantle(Run.machines.instances[0].id)["why"], MachineSystem.WHY_LAST_MACHINE)
