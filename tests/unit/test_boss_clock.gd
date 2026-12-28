extends GutTest
# Zegar bossow. Mini: walka na zegarze pietra, zabity dolewa mini_kill_time_s. Glowny: min(limit_max_s, limit_s.main +
# floor(reszta zegara / surplus_s_per_time_s)). time_drain_s z planu pietra zabiera czas przy pojawieniu sie bossa.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const HORDE := {"kind": "horde", "count": 1}
const ONE_FLOOR := [[HORDE]]
const TWO_FLOORS := [[HORDE], [HORDE]]
const NUMBERS := {"phase.boss.limit_s.main": 120, "phase.boss.limit_max_s": 150, "phase.boss.surplus_s_per_time_s": 12,
	"phase.boss.mini_kill_time_s": 10}

var rec: RefCounted = null


func before_each() -> void:
	rec = Recorder.new(["boss_clock_set", "sand_added", "sand_removed"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


## Horda rusza z `sand_s` na zegarze pietra.
func _start(sand_s: float, plans: Array = ONE_FLOOR, overrides: Dictionary = {}) -> void:
	var o := NUMBERS.duplicate()
	o.merge(overrides, true)
	Flow.start(o, plans)
	assert_true(Flow.until(PhaseSystem.HORDE_READY))
	Hourglass.set_sand(DB.balance.s_to_ticks(sand_s), &"test")
	assert_true(Flow.act(&"start_horde"))


func test_main_time_formula() -> void:
	Flow.start(NUMBERS)
	for row: Array in [[0.0, 120.0], [11.9, 120.0], [12.0, 121.0], [120.0, 130.0], [359.0, 149.0], [360.0, 150.0],
			[900.0, 150.0]]:
		assert_eq(PhaseSystem.Depth.boss_time_s(row[0]), row[1], str(row))
	DB.balance.override("phase.time_sources", ["reels"])
	assert_eq(PhaseSystem.Depth.boss_time_s(900.0), 120.0, "boss_surplus wylaczony")


func test_main_clock_is_set_with_surplus() -> void:
	_start(240.0)
	assert_eq(Run.phase.boss_kind, PhaseSystem.BOSS_MAIN)
	assert_eq(Hourglass.sand_s(), 140.0)
	assert_eq(rec.call(&"of", "boss_clock_set"), [{"limit_s": 140.0, "left_s": 240.0, "surplus_s": 100.0,
		"bonus_s": 20.0, "bonus": 0}])
	assert_eq(Run.phase.to_json()["boss"]["limit_s"], 140.0)


func test_main_short_clock_is_raised() -> void:
	_start(30.0)
	assert_eq(Hourglass.sand_s(), 122.0)
	assert_eq(rec.call(&"of", "boss_clock_set")[0]["surplus_s"], 0.0)


func test_main_limit_zero_keeps_floor_clock() -> void:
	_start(600.0, ONE_FLOOR, {"phase.boss.limit_s.main": 0})
	assert_eq(Hourglass.sand_s(), 600.0)
	assert_eq(rec.call(&"count", "boss_clock_set"), 0)


func test_main_kill_gives_no_time_and_wins() -> void:
	_start(600.0)
	Flow.until(&"nigdy")
	assert_eq(Run.end_reason, LevelSystem.REASON_CLOSED)
	assert_eq(rec.call(&"count", "sand_added"), 0)


func test_mini_fights_on_floor_clock_and_kill_adds_time() -> void:
	_start(300.0, TWO_FLOORS)
	assert_eq(Run.phase.boss_kind, PhaseSystem.BOSS_MINI)
	assert_eq(Hourglass.sand_s(), 300.0)
	assert_eq(rec.call(&"count", "boss_clock_set"), 0)
	assert_eq(Run.phase.to_json()["boss"]["limit_s"], 0.0)
	var started := Run.life_time_ticks
	while Run.phase.bosses_killed == 0:
		GameAPI.advance(1)
	var fought := DB.balance.ticks_to_s(Run.life_time_ticks - started)
	assert_almost_eq(Hourglass.sand_s(), 300.0 - fought + 10.0, 0.1)
	var added: Array = rec.call(&"of", "sand_added")
	assert_eq(added.size(), 1)
	assert_eq(added[0]["source"], String(PhaseSystem.SOURCE_BOSS_KILL))


func test_mini_kill_time_needs_its_source() -> void:
	_start(300.0, TWO_FLOORS, {"phase.time_sources": ["reels"]})
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_eq(rec.call(&"count", "sand_added"), 0)


func test_boss_can_take_time() -> void:
	_start(300.0, [[{"kind": "horde", "count": 1, "time_drain_s": 25}], [HORDE]])
	assert_eq(Hourglass.sand_s(), 275.0)
	assert_eq(rec.call(&"of", "sand_removed")[0]["source"], String(PhaseSystem.SOURCE_BOSS_DRAIN))


func test_default_data() -> void:
	DB.reload()
	assert_eq(PhaseSystem.Checks.validate(), [] as Array[String])
	assert_eq(float(DB.balance.get_value("phase.boss.surplus_blood_per_s")), 0.0)
	DB.balance.override("phase.boss.limit_s", {"mini": 60, "main": 1})
	assert_eq(PhaseSystem.Checks.validate().size(), 1, "mini-boss nie ma limitu")
