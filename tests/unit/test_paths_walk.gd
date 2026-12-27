# Marsz stworow i bossa po drodze: tempo, spowolnienie, trzymanie, odrzut, kolejka przed wejsciem, areszt, okrazenia.
extends GutTest

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const RoomLayout := preload("res://scripts/systems/room_layout.gd")
## Jedna dluga fala bez atakow; pulapka startowa rozebrana, zeby nikt nie ginal.
const PLANS := [[{"kind": "horde", "count": 1}], [{"kind": "horde", "count": 1}]]


func before_each() -> void:
	Flow.start({"phase.paths.enabled": true, "phase.floor_time_s.min": 3000, "phase.floor_time_s.max": 3000}, PLANS)
	Flow.until(PhaseSystem.HORDE_READY)
	Flow.act(&"start_horde")
	for m in Run.machines.instances:  # zyja, ale nie strzelaja
		m.immune_until = 1 << 30
		m.stall_until_tick = 1 << 30
	Run.phase.queue = 0
	GameAPI.advance(1)
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		if v.boss == &"":
			Run.chute.take(v.id)


func after_each() -> void:
	Flow.stop()


func _boss() -> VictimSystem.VictimInst:
	return Run.chute.victim_at_ring(Run.phase.boss_id)


func _land(weight: StringName, path: StringName = &"n") -> VictimSystem.VictimInst:
	if _boss().path_id == path and _boss().dist < 90.0:
		_boss().dist = 200.0  # odchodzi od wejscia
	var v := Run.victims.make_victim(weight, &"plain")
	assert_true(Run.chute.land_victim(v, path))
	return v


func _walked(v: VictimSystem.VictimInst, seconds: float) -> float:
	var from := v.dist
	GameAPI.advance(DB.balance.s_to_ticks(seconds))
	return v.dist - from


func test_speed_by_kind() -> void:
	assert_almost_eq(_walked(_land(&"medium", &"n"), 1.0), 70.0, 0.01)
	assert_almost_eq(_walked(_land(&"light", &"e"), 1.0), 87.5, 0.01)
	assert_almost_eq(_walked(_boss(), 1.0), 45.0, 0.01)


func test_slow_hold_and_stun() -> void:
	var v := _land(&"medium")
	Run.traps.field.add_status(v, &"slow", 10.0, 0.5, -1)
	assert_almost_eq(_walked(v, 1.0), 35.0, 0.01)
	Run.traps.field.add_status(v, &"stun", 1.0, 0.0, -1)
	assert_almost_eq(_walked(v, 0.5), 0.0, 0.01)
	assert_eq(v.to_json()["state"], "held")
	v.held_until = Run.life_time_ticks + 1000
	assert_almost_eq(_walked(v, 2.0), 0.0, 0.01)


func test_push_moves_back_but_not_past_the_entry() -> void:
	var v := _land(&"medium")
	_walked(v, 3.0)
	Run.traps.field.push(v, 1.0, -1)
	assert_almost_eq(v.dist, 140.0, 0.01)
	Run.traps.field.push(v, 60.0, -1)
	assert_eq(v.dist, 0.0)
	var waiting := _land(&"medium")
	Run.traps.field.push(waiting, 1.0, -1)
	assert_eq(waiting.dist, -90.0, "stwor za wejsciem nie wskakuje na sale")


func test_queue_in_front_of_the_entry() -> void:
	var a := _land(&"medium")
	var b := _land(&"medium")
	assert_eq([a.dist, b.dist], [0.0, -90.0])
	assert_eq(b.to_json()["state"], "enter")
	var wait := b.walk_left
	_walked(b, 1.0)
	assert_eq(b.walk_left, wait, "czas do bicia liczy sie od wejscia na sale")
	assert_eq(Run.phase.to_json()["incoming"]["count"], 1, "stoi jeszcze za wejsciem")
	assert_eq(_land(&"medium", &"e").dist, 0.0, "inne wejscie jest wolne")


func test_jail_returns_to_the_same_place() -> void:
	var v := _land(&"medium")
	_walked(v, 2.0)
	var at := v.dist
	assert_true(Run.traps.field.jail(v, 1.0, -1))
	GameAPI.advance(DB.balance.s_to_ticks(1.0) + 1)
	assert_gte(Run.chute.ring_of(v.id), 0)
	assert_eq(String(v.path_id), "n")
	assert_almost_eq(v.dist, at, 8.0)


func test_boss_walks_around_the_room() -> void:
	var lap_s := (RoomLayout.entry_len(_boss().path_id) + RoomLayout.loop_len()) / 45.0
	GameAPI.advance(DB.balance.s_to_ticks(lap_s + 1.0))
	assert_true(Run.phase.is_fighting(), "okrazenie nic nie konczy")
	var j := _boss().to_json()
	assert_eq(j["lap"], 1)
	assert_between(j["progress"], 0.0, 1.0)


func test_events_carry_the_place() -> void:
	var v := _land(&"medium")
	_walked(v, 1.0)
	watch_signals(EventBus)
	Run.traps.hurt(v, v.hp_max * 2.0, Run.machines.instances[0], &"single")
	var where := RoomLayout.where(v)
	for e: String in ["trap_hit", "enemy_killed"]:
		var p: Dictionary = get_signal_parameters(EventBus, e)[0]
		assert_eq({"path_id": p["path_id"], "x": p["x"], "y": p["y"]}, where, e)
