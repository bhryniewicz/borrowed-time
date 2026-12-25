extends GutTest
# Zetony EffectChip (M4 §12, E6): to samo zrodlo odswieza, rozne zrodla tego samego statu dodaja sie (nie mnoza),
# licznik stoi w pauzie, wygasniecie emituje boost_ended / effect_removed.

const Calm := preload("res://tests/fixtures/calm.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const CHIP := {"id": "grace", "label_key": "CHIP_GRACE", "icon_id": "chip_grace", "kind": "good"}

var rec: RefCounted = null


func before_each() -> void:
	Calm.apply()
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 51})


func after_each() -> void:
	if rec != null:
		rec.call(&"stop")
		rec = null
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _timed(source: StringName, value: float, s: float) -> bool:
	return Run.effects.apply_effect({"type": "timed_stat_mod", "stat": "trial_survive_add", "op": "add",
		"value": value, "duration_s": s, "chip": CHIP}, source)


func test_same_id_refreshes_not_stacks() -> void:
	assert_true(_timed(&"counter:grace", 20, 30))
	GameAPI.advance(DB.balance.s_to_ticks(10.0))
	assert_true(_timed(&"counter:grace", 20, 30))
	assert_almost_eq(Run.effects.stat(&"trial_survive_add"), 20.0, 0.0001)
	assert_eq(Run.effects.active_chips().size(), 1)
	assert_almost_eq(float(Run.effects.active_chips()[0]["remaining_s"]), 30.0, 0.001)


func test_different_ids_add_not_multiply() -> void:
	_timed(&"counter:grace", 20, 30)
	_timed(&"card:lucky", 5, 30)
	assert_almost_eq(Run.effects.stat(&"trial_survive_add"), 25.0, 0.0001)
	assert_eq(Run.effects.active_chips().size(), 2)
	# mnożniki z różnych źródeł: odchylenia się sumują (E6) – 1 + 0.5 + 0.5 = 2.0, nie 2.25.
	Run.effects.add_mod(&"blood_mult", &"mult", 1.5, &"card:a", 100)
	Run.effects.add_mod(&"blood_mult", &"mult", 1.5, &"card:b", 100)
	assert_almost_eq(Run.effects.stat(&"blood_mult"), 2.0, 0.0001)


func test_timer_frozen_in_pause() -> void:
	_timed(&"counter:grace", 20, 30)
	Hourglass.push_pause(&"debug")
	GameAPI.advance(DB.balance.s_to_ticks(60.0))
	assert_almost_eq(float(Run.effects.active_chips()[0]["remaining_s"]), 30.0, 0.001, "Lada = pauza")
	Hourglass.pop_pause(&"debug")
	GameAPI.advance(DB.balance.s_to_ticks(10.0))
	assert_almost_eq(float(Run.effects.active_chips()[0]["remaining_s"]), 20.0, 0.001)


func test_expires_emits() -> void:
	rec = Recorder.new(["boost_started", "boost_ended", "effect_removed"])
	_timed(&"counter:grace", 20, 30)
	Run.effects.add_machine_boost(&"frenzy", Run.machines.instances[0].id, 1.5, &"counter:frenzy",
		DB.balance.s_to_ticks(10.0), {"id": "frenzy"})
	assert_eq(rec.call(&"count", "boost_started"), 2)
	GameAPI.advance(DB.balance.s_to_ticks(10.0))
	assert_eq(rec.call(&"count", "boost_ended"), 1)
	assert_eq(str(rec.call(&"of", "boost_ended")[0]["id"]), "frenzy")
	assert_eq(str(rec.call(&"of", "boost_ended")[0]["reason"]), "expired")
	GameAPI.advance(DB.balance.s_to_ticks(20.0))
	assert_eq(rec.call(&"count", "boost_ended"), 2)
	assert_eq(rec.call(&"count", "effect_removed"), 1)
	assert_eq(Run.effects.active_chips(), [])


func test_dismantle_removes_machine_boost() -> void:
	Run.slots_total += 1
	var m := Run.machines.build(&"salt_pump", true)
	Run.effects.add_machine_boost(&"frenzy", m.id, 1.5, &"counter:frenzy", 600, {"id": "frenzy"})
	Run.machines.dismantle(m.id)
	assert_eq(Run.effects.active_chips(), [])
