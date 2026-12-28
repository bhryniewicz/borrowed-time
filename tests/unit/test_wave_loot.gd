extends GutTest
# Pula fali (WaveLoot, phase.loot.pay_after_wave): waluty z zabojstw wchodza na liczniki dopiero z zaplata za fale.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const PLANS := [[{"kind": "wave", "count": 4}, {"kind": "wave", "count": 2}, {"kind": "horde", "count": 1}]]
const SOULS_SOURCE: StringName = &"trap:test"
const SOULS := 4

var rec: RefCounted = null


func after_each() -> void:
	if rec != null:
		rec.call(&"stop")
	Flow.stop()


## Pierwsza fala z premia Deszczu monet; `overrides` jak w Flow.start.
func _fight(overrides: Dictionary = {}) -> void:
	Flow.start(overrides, PLANS)
	assert_true(Flow.until(PhaseSystem.WAVE))
	GameAPI.advance(1)
	Run.battle._cast("blood_rain", 1)
	rec = Recorder.new(["wave_paid", "currency_changed", "enemy_killed"])


func _kill() -> int:
	var v: VictimSystem.VictimInst = Run.chute.waiting()[0]
	Run.traps.hurt(v, v.hp / Run.traps.taken_mult(v), null, &"test")
	return int((rec.call(&"of", "enemy_killed") as Array).back()["bounty"])


func _clear_wave() -> void:
	var idx := Run.phase.wave_idx
	for i in DB.balance.s_to_ticks(60.0):
		while not Run.chute.waiting().is_empty():
			_kill()
		if Run.phase.wave_idx != idx:
			return
		GameAPI.advance(1)


func _wave_loot() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]["wave_loot"]


func test_kill_waits_in_the_pool() -> void:
	_fight()
	assert_eq(_wave_loot(), {})
	var n := _kill()
	assert_gt(n, 0, "dymek nad stworem ma kwote")
	assert_eq(_wave_loot(), {"blood": n})
	assert_eq([Run.blood, Run.souls], [0, 0])
	assert_eq(rec.call(&"count", "currency_changed"), 0)


func test_pool_is_paid_with_the_wave() -> void:
	_fight()
	Run.phase.loot.add(&"souls", SOULS, SOULS_SOURCE)
	_clear_wave()
	var per := Run.battle.bounty.paid
	var base: Dictionary = DB.balance.get_value("phase.wave_pay.wave")
	var paid: Array = rec.call(&"of", "wave_paid")
	assert_eq(paid.size(), 1)
	var p: Dictionary = paid[0]
	assert_eq(p["base"], {"blood": int(base["blood"]), "scrap": int(base["scrap"])})
	assert_eq(p["loot"], {"souls": SOULS, "blood": per})
	assert_eq(p["loot_sources"], {String(SOULS_SOURCE): {"souls": SOULS}, "kill_bounty": {"blood": per}})
	assert_eq([Run.blood, Run.souls, Run.scrap], [int(base["blood"]) + per, SOULS, int(base["scrap"])])
	assert_eq(p["pay"], {"blood": Run.blood, "scrap": Run.scrap, "souls": Run.souls}, "pay = wszystko razem")
	assert_eq(_wave_loot(), {})


func test_switch_off_pays_at_once() -> void:
	_fight({"phase.loot.pay_after_wave": false})
	var n := _kill()
	assert_eq(Run.blood, n)
	assert_eq(_wave_loot(), {})
	_clear_wave()
	assert_eq(rec.call(&"of", "wave_paid")[0]["loot"], {})


func test_outside_a_wave_pays_at_once() -> void:
	Flow.start({}, PLANS)
	Run.phase.loot.add(&"souls", SOULS, SOULS_SOURCE)
	assert_eq(Run.souls, SOULS)
	assert_eq(_wave_loot(), {})


func test_save_mid_wave_keeps_the_pool() -> void:
	_fight()
	var n := _kill()
	Run.phase.loot.add(&"souls", SOULS, SOULS_SOURCE)
	var before := JSON.stringify(Run.snapshot())
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_eq(JSON.stringify(Run.snapshot()), before)
	assert_eq(_wave_loot(), {"blood": n, "souls": SOULS})
	_clear_wave()
	assert_eq(Run.souls, SOULS)


func test_death_mid_wave_loses_the_pool() -> void:
	_fight()
	Run.phase.loot.add(&"souls", SOULS, SOULS_SOURCE)
	Hourglass.set_sand(1, &"test")
	for i in DB.balance.s_to_ticks(5.0):
		if not Run.is_alive:
			break
		GameAPI.advance(1)
	assert_false(Run.is_alive)
	assert_eq([Run.souls, rec.call(&"count", "wave_paid")], [0, 0])
