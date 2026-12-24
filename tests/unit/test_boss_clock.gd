extends GutTest
# Limit zegara bossa „z przycieciem”: nadwyzka -> Krew, mniej czasu niz limit = bez zmian, mini-boss bez limitu.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const ONE_FLOOR := [[{"kind": "horde", "count": 1}]]
const LIMIT := 120.0

var rec: RefCounted = null


func before_each() -> void:
	rec = Recorder.new(["boss_clock_set", "sand_added"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _ready_with(sand_s: float, overrides: Dictionary = {}, plans: Array = ONE_FLOOR) -> void:
	var o := {"phase.boss.limit_s.main": LIMIT, "phase.boss.surplus_blood_per_s": 0.5}
	o.merge(overrides, true)
	Flow.start(o, plans)
	assert_true(Flow.until(PhaseSystem.HORDE_READY))
	Hourglass.set_sand(DB.balance.s_to_ticks(sand_s), &"test")


func test_surplus_becomes_blood() -> void:
	_ready_with(LIMIT + 200.0)
	var blood := Run.blood
	assert_true(Flow.act(&"start_horde"))
	assert_eq(Run.phase.boss_kind, PhaseSystem.BOSS_MAIN)
	assert_eq(Hourglass.sand_s(), LIMIT)
	assert_eq(Run.blood - blood, 100)
	var p: Dictionary = rec.call(&"of", "boss_clock_set")[0]
	assert_eq(p, {"limit_s": LIMIT, "surplus_s": 200.0, "bonus": 100})
	assert_eq(Run.phase.to_json()["boss"]["limit_s"], LIMIT)


func test_short_clock_unchanged() -> void:
	_ready_with(LIMIT - 30.0)
	var blood := Run.blood
	Flow.act(&"start_horde")
	assert_eq(Hourglass.sand_s(), LIMIT - 30.0)
	assert_eq(Run.blood, blood)
	assert_eq(rec.call(&"of", "boss_clock_set")[0]["surplus_s"], 0.0)


func test_mini_has_no_limit_by_default() -> void:
	_ready_with(600.0, {}, [[{"kind": "horde", "count": 1}], [{"kind": "horde", "count": 1}]])
	Flow.act(&"start_horde")
	assert_eq(Hourglass.sand_s(), 600.0)
	assert_eq(rec.call(&"count", "boss_clock_set"), 0)


func test_mini_end_limit_only_on_last_entry() -> void:
	var h := {"kind": "horde", "count": 1}
	_ready_with(600.0, {"phase.boss.limit_s.mini_end": 90}, [[h, h], [h]])
	Flow.act(&"start_horde")
	assert_eq(Hourglass.sand_s(), 600.0, "mini-boss w srodku pietra")
	assert_true(Flow.until(PhaseSystem.OFFER))
	Flow.act(&"stay_floor")
	assert_true(Flow.until(PhaseSystem.HORDE_READY))
	Flow.act(&"start_horde")
	assert_eq(Hourglass.sand_s(), 90.0)


func test_limit_zero_turns_it_off() -> void:
	_ready_with(600.0, {"phase.boss.limit_s.main": 0})
	Flow.act(&"start_horde")
	assert_eq(Hourglass.sand_s(), 600.0)


func test_main_boss_gives_no_time_and_wins() -> void:
	_ready_with(600.0)
	Flow.act(&"start_horde")
	Flow.until(&"nigdy")
	assert_eq(Run.end_reason, LevelSystem.REASON_CLOSED)
	assert_true(rec.call(&"of", "sand_added").all(
		func(p: Dictionary) -> bool: return p["source"] != String(PhaseSystem.SOURCE_BOSS_KILL)))
