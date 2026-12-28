extends GutTest
# Podstawa umiejetnosci bossow (boss_abilities/_hub.gd, _ctx.gd) na wzorcu _example: zapowiedz przed PLAY, tick, zapis,
# dzialania ctx. Boss bez pliku dziala jak dotad.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const DATA := "res://data/boss_abilities/_example.json"
const BOSS := "_example"
const HP := 100000
const Reach := preload("res://scripts/systems/reach_effects.gd")

var rec: RefCounted = null
var cfg: Dictionary = {}


func before_each() -> void:
	cfg = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	rec = Recorder.new(["boss_ability_announced", "boss_ability_fired", "boss_healed", "boss_teleported",
		"machine_disrupted", "sand_removed", "battle_chamber_drained", "boss_shield_changed", "nest_blocked"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _start(boss: String = BOSS, overrides: Dictionary = {}) -> void:
	var plans := [[{"kind": "horde", "count": 1}], [{"kind": "wave", "count": 1}]]
	Flow.start({"phase.paths.enabled": true, "phase.boss.mini_hp": HP, "phase.floor_time_s.min": 600,
		"phase.floor_time_s.max": 600, "boss_abilities.%s" % BOSS: cfg}.merged(overrides, true), plans)
	Run.phase.bosses.floor_id = boss
	Run.phase.ability.prepare(boss)


func _fight(boss: String = BOSS) -> void:
	_start(boss)
	assert_true(Flow.until(PhaseSystem.HORDE))
	GameAPI.advance(1)


func _wait(seconds: float) -> void:
	GameAPI.advance(DB.balance.s_to_ticks(seconds))


func _of(ev: String) -> Array:
	return rec.call(&"of", ev)


func _json() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]["boss"]["ability"]


func _ctx() -> Dictionary:
	return Run.phase.ability.ctx.to_dict()


func _boss() -> VictimSystem.VictimInst:
	return Run.phase.ability.ctx.victim()


func _hit(amount: float) -> void:
	Run.traps.hurt(_boss(), amount, Run.machines.instances[0], &"single")


func test_preview_before_play_and_idle_until_start() -> void:
	_start()
	assert_false(Run.phase.is_fighting())
	var j := _json()
	assert_eq(j["id"], BOSS)
	assert_eq((j["preview"] as Array).size(), 3)
	assert_eq(j["preview"][0]["args"]["s"], cfg["disable_s"])
	assert_false(j["active"])
	_wait(1.0)
	assert_eq(_json()["state"]["next_s"], float(cfg["every_s"]))


func test_boss_without_file_has_no_ability() -> void:
	_fight("no_such_boss")
	assert_eq(_json(), {})
	_hit(10.0)
	assert_eq(Run.phase.boss_hp, HP - 10)


func test_switch_turns_abilities_off() -> void:
	_start(BOSS, {"phase.boss.abilities": false})
	assert_eq(_json(), {})


func test_tick_announces_then_fires() -> void:
	_fight()
	_wait(float(cfg["every_s"]))
	assert_eq(_of("boss_ability_announced").size(), 1)
	assert_eq(_of("boss_ability_announced")[0]["lead_s"], float(cfg["lead_s"]))
	assert_eq(_json()["announced"]["ability"], "disable")
	assert_eq(_of("machine_disrupted").size(), 0)
	_wait(float(cfg["lead_s"]) + 0.1)
	var fired := _of("boss_ability_fired").filter(func(p: Dictionary) -> bool: return p["ability"] == "disable")
	assert_eq(fired.size(), 1)
	assert_eq(fired[0]["boss"], BOSS)
	assert_true(MachineSystem.Reach.is_disabled(Run.machines.instances[0]))
	assert_eq(_json()["announced"], {})


func test_hp_change_and_speed() -> void:
	_fight()
	_wait(0.5)
	var base := PhaseSystem.RoomLayout.speed_of(_boss())
	_hit(HP * 0.6)
	assert_true(_json()["state"]["raged"])
	assert_almost_eq(_boss().speed, base * float(cfg["rage_speed_mult"]), 0.001)
	_wait(float(cfg["rage_s"]) + 0.1)
	assert_almost_eq(_boss().speed, base, 0.001)


func test_reached_machine_once_per_visit() -> void:
	_fight()
	var hits := func() -> int: return _of("boss_ability_fired").filter(
		func(p: Dictionary) -> bool: return p["ability"] == "steal").size()
	for i in DB.balance.s_to_ticks(200.0):
		if hits.call() > 0 or not Run.is_alive:
			break
		GameAPI.advance(1)
	assert_eq(hits.call(), 1)
	GameAPI.advance(5)
	assert_eq(hits.call(), 1)
	var took := _of("sand_removed").filter(func(p: Dictionary) -> bool: return p["source"] == "boss_ability")
	assert_eq(took[0]["amount_s"], float(cfg["steal_s"]))


func test_save_roundtrip_keeps_state() -> void:
	_fight()
	_wait(float(cfg["every_s"]) + 0.5)
	_hit(HP * 0.6)
	_ctx()["set_boss_shield"].call(true)
	_ctx()["block_nest"].call(1, 30.0)
	var before := JSON.stringify(Run.snapshot())
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	assert_eq(JSON.stringify(Run.snapshot()), before)
	assert_true(_json()["state"]["charging"])
	assert_true(_json()["shield"])
	rec.call(&"clear")
	_wait(float(cfg["lead_s"]))
	var fired := _of("boss_ability_fired").map(func(p: Dictionary) -> String: return p["ability"])
	assert_eq(fired.count("disable"), 1, str(fired))
	assert_false(fired.has("rage"), str(fired))


func test_shield_damage_mult_and_heal() -> void:
	_fight()
	var ctx := _ctx()
	ctx["set_boss_shield"].call(true)
	_hit(100.0)
	assert_eq(Run.phase.boss_hp, HP)
	ctx["set_boss_shield"].call(false)
	ctx["set_damage_taken_mult"].call(0.5, 1.0)
	_hit(100.0)
	assert_eq(Run.phase.boss_hp, HP - 50)
	assert_eq(ctx["heal_boss"].call(20.0), 20.0)
	assert_eq(ctx["heal_boss"].call(500.0), 30.0)
	assert_eq(Run.phase.boss_hp, HP)
	_wait(1.1)
	_hit(100.0)
	assert_eq(Run.phase.boss_hp, HP - 100)
	assert_eq(_of("boss_shield_changed").size(), 2)


func test_teleport_and_spawn_from_entrance() -> void:
	_fight()
	_wait(3.0)
	var ctx := _ctx()
	var doors: Array = ctx["entrances"].call()
	assert_gt(doors.size(), 1)
	assert_true(ctx["teleport_boss_to_entrance"].call(1))
	assert_eq(String(_boss().path_id), str(doors[1]["path_id"]))
	assert_eq(ctx["boss_pos"].call(), Vector2(doors[1]["x"], doors[1]["y"]))
	assert_false(ctx["teleport_boss_to_entrance"].call(doors.size()))
	var before := Run.phase.enemies_left()
	assert_eq(ctx["spawn_creatures"].call("hardened", 2, 0), 2)
	assert_eq(Run.phase.enemies_left(), before + 2)
	GameAPI.advance(1)
	var came := Run.chute.waiting().filter(func(v: VictimSystem.VictimInst) -> bool:
		return v.boss == &"" and v.weight_id == &"hardened" and String(v.path_id) == str(doors[0]["path_id"]))
	assert_gte(came.size(), 2)


func test_machines_nests_and_resources() -> void:
	_fight()
	var ctx := _ctx()
	var m := Run.machines.instances[0]
	assert_eq(ctx["machines"].call()[0]["index"], m.id)
	assert_true(ctx["slow_machine"].call(m.id, 0.4, 5.0))
	assert_almost_eq(MachineSystem.Reach.slow_pct(m), 0.4, 0.001)
	var nest: int = ctx["free_nests"].call()[0]["index"]
	assert_true(ctx["block_nest"].call(nest, 5.0))
	assert_eq(Run.machines.slot_error(nest), MachineSystem.WHY_NEST_BLOCKED)
	assert_ne(ctx["free_nests"].call()[0]["index"], nest)
	assert_true(ctx["block_nest"].call(m.cells[0], 5.0))
	assert_true(MachineSystem.Reach.is_disabled(m))
	Run.souls = 5
	Run.blood = 100
	assert_eq(ctx["take_souls"].call(8), 5)
	assert_eq(ctx["take_coins"].call(30), 30)
	assert_eq([Run.souls, Run.blood], [0, 70])
	var had := Hourglass.sand_s()
	assert_eq(ctx["steal_time"].call(4.0), 4.0)
	assert_true(ctx["add_time"].call(4.0))
	assert_almost_eq(Hourglass.sand_s(), had, 0.001)
	_wait(5.1)
	assert_eq(Run.machines.slot_error(nest), &"")


func test_hold_release_and_restore_machine() -> void:
	_fight()
	var ctx := _ctx()
	var m := Run.machines.instances[0]
	rec.call(&"clear")
	assert_true(ctx["hold_machine"].call(m.id))
	_wait(3.0)
	assert_true(Run.machines.is_stalled(m))
	var row: Dictionary = GameAPI.snapshot()["run"]["machines"][0]
	assert_true(row["disabled_held"])
	assert_gt(float(row["disabled_s"]), 0.0)
	assert_eq(_of("machine_disrupted").filter(func(p: Dictionary) -> bool: return p.has("boss")).size(), 0, "po cichu")
	assert_true(ctx["release_machine"].call(m.id))
	assert_false(ctx["release_machine"].call(m.id))
	Reach.clear(m)
	ctx["hold_machine"].call(m.id, 0.3)
	assert_almost_eq(Reach.slow_pct(m), 0.3, 0.001)
	ctx["disable_machine"].call(m.id, 5.0)
	assert_true(ctx["restore_machine"].call(m.id))
	assert_eq([Reach.is_disabled(m), Reach.slow_pct(m)], [false, 0.0])
	ctx["disable_machine"].call(m.id, 5.0)
	m.disabled_until += 100  # dluzszy cios stwora
	ctx["restore_machine"].call(m.id)
	assert_true(Reach.is_disabled(m), "skutek stwora zostaje")


func test_unblock_nest_wakes_the_machine() -> void:
	_fight()
	var ctx := _ctx()
	var m := Run.machines.instances[0]
	Reach.clear(m)
	ctx["block_nest"].call(m.cells[0], 30.0)
	assert_true(ctx["unblock_nest"].call(m.cells[0]))
	assert_false(Reach.is_disabled(m))
	assert_false(ctx["unblock_nest"].call(m.cells[0]))


func test_named_creature_from_queue_to_removal() -> void:
	_fight()
	var ctx := _ctx()
	var gate: int = ctx["boss_entrance"].call()
	assert_eq(ctx["entrances"].call()[gate]["path_id"], String(Run.phase.boss_path))
	while Run.chute.free_rings() > 0:
		Run.chute.land_victim(Run.victims.roll_victim_as(&"light"))
	var queue := Run.phase.queue
	var id: int = ctx["spawn_creature"].call("heavy", 0, 77.0)
	assert_eq(ctx["creature"].call(id)["state"], "waiting")
	assert_eq(ctx["creature"].call(-1)["state"], "gone")
	Run.chute.take((Run.chute.waiting().back() as VictimSystem.VictimInst).id)
	GameAPI.advance(1)
	var c: Dictionary = ctx["creature"].call(id)
	assert_eq([c["state"], c["hp_max"], c["path_id"]], ["out", 77, str(ctx["entrances"].call()[0]["path_id"])])
	assert_eq(String(Run.chute.victim_at_ring(id).weight_id), "heavy")
	Run.traps.field.jail(Run.chute.victim_at_ring(id), 9.0, -1)
	assert_eq(ctx["creature"].call(id)["state"], "jailed")
	assert_true(ctx["remove_creature"].call(id))
	assert_eq(ctx["creature"].call(id)["state"], "gone")
	assert_false(ctx["remove_creature"].call(id))
	while Run.chute.free_rings() > 0:
		Run.chute.land_victim(Run.victims.roll_victim_as(&"light"))
	id = ctx["spawn_creature"].call("light")
	assert_true(ctx["remove_creature"].call(id), "takze z kolejki")
	assert_eq(Run.phase.queue, queue)


func test_creatures_speed_and_clock_reads() -> void:
	_fight()
	var ctx := _ctx()
	Run.chute.land_victim(Run.victims.roll_victim_as(&"light"))
	var v: VictimSystem.VictimInst = Run.chute.waiting().back()
	var base := PhaseSystem.RoomLayout.speed_of(v)
	var own := _boss().speed
	assert_true(ctx["set_creatures_speed_mult"].call(1.5, 2.0))
	assert_almost_eq(v.speed, base * 1.5, 0.001)
	assert_eq(_boss().speed, own)
	_wait(2.1)
	assert_almost_eq(v.speed, base, 0.001)
	Run.souls = 7
	Run.blood = 9
	assert_eq([ctx["souls"].call(), ctx["coins"].call()], [7, 9])
	assert_eq(ctx["time_left"].call(), Hourglass.sand_s())


func test_announcements_are_a_list() -> void:
	_fight()
	var ctx := _ctx()
	ctx["announce"].call("BOSS_EXAMPLE_STEAL", {"ability": "a"}, 5.0)
	ctx["announce"].call("BOSS_EXAMPLE_RAGE", {"ability": "b"}, 2.0)
	var names := func() -> Array: return _json()["announced_all"].map(func(x: Dictionary) -> String: return x["ability"])
	assert_eq(names.call(), ["a", "b"])
	assert_eq(_json()["announced"]["ability"], "b")
	ctx["announce"].call("BOSS_EXAMPLE_STEAL", {"ability": "a"}, 5.0)
	assert_eq(names.call(), ["b", "a"], "ta sama umiejetnosc nie dubluje sie")
	_wait(2.1)
	assert_eq(names.call(), ["a"])
	ctx["cancel_announce"].call("a")
	assert_eq(_json()["announced"], {})


func test_drain_chamber() -> void:
	_fight()
	var ctx := _ctx()
	var first: Dictionary = ctx["chambers"].call()[0]
	Run.battle.meters[first["id"]] = 1.0
	assert_eq(ctx["drain_chamber"].call(0), 1)
	assert_eq(ctx["chambers"].call()[0]["have"], 0)
	assert_eq(_of("battle_chamber_drained")[0]["spell"], first["id"])


## Kazdy boss z puli: 40 s prawdziwej walki, zapis w polowie, potem to samo w grze wczytanej i niewczytanej.
func test_every_boss_fights_and_survives_a_save() -> void:
	for b: Dictionary in DB.bosses:
		if b["pool"] != "random":
			continue
		_fight(b["id"])
		assert_eq(_json()["id"], b["id"])
		_wait(10.0)
		_hit(HP * 0.35)
		_wait(10.0)
		var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
		_wait(20.0)
		var straight := JSON.stringify(_json())
		assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
		_wait(20.0)
		assert_eq(JSON.stringify(_json()), straight, str(b["id"]))
		Flow.stop()


func test_kill_clears_everything() -> void:
	_fight()
	var ctx := _ctx()
	ctx["set_boss_speed_mult"].call(2.0, 60.0)
	ctx["block_nest"].call(1, 60.0)
	ctx["hold_machine"].call(Run.machines.instances[0].id)
	_hit(HP * 2.0)
	assert_false(Run.machines.instances[0].held_off)
	assert_eq(Run.phase.bosses_killed, 1)
	var j := _json()
	assert_false(j["active"])
	assert_eq([j["speed_mult"], j["blocked_nests"]], [1.0, []])


func test_rng_is_repeatable() -> void:
	_fight()
	var rng: RefCounted = _ctx()["rng"]
	Rng.set_seed(3)
	var a := [rng.call(&"randf"), rng.call(&"randi_range", 1, 9), rng.call(&"pick", [1, 2, 3])]
	Rng.set_seed(3)
	assert_eq([rng.call(&"randf"), rng.call(&"randi_range", 1, 9), rng.call(&"pick", [1, 2, 3])], a)


func test_data_is_valid() -> void:
	assert_eq(PhaseSystem.BossAbility.validate(DB._string_keys()), [] as Array[String])
