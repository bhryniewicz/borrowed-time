extends GutTest
# Tykacz (time_bomb.gd): kradnie dopiero przy Maszynie, sam nie odchodzi; smierc zabiera kill_time_s (dzis 0).
# Same kradzieze: test_reach_effects.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const TimeBomb := preload("res://scripts/systems/time_bomb.gd")
const PLANS := [[{"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}]]

var rec: RefCounted = null
var bomb: VictimSystem.VictimInst = null


## Fala z jednym stworem, zamieniona na samego Tykacza.
func before_each() -> void:
	rec = Recorder.new(["enemy_killed", "time_bomb_exploded", "sand_removed", "wave_cleared"])
	Flow.start({}, PLANS)
	assert_true(Flow.until(PhaseSystem.WAVE))
	GameAPI.advance(1)
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		Run.chute.take(v.id)
	bomb = Run.victims.make_victim(&"timebomb", &"plain")
	assert_true(Run.chute.land_victim(bomb))


func after_each() -> void:
	(DB.victim(&"timebomb") as VictimDef).kill_time_s = 0.0
	rec.call(&"stop")
	Flow.stop()


func _of(ev: String) -> Array:
	return rec.call(&"of", ev)


func _kill(v: VictimSystem.VictimInst) -> void:
	Run.traps.hurt(v, v.hp / Run.traps.taken_mult(v), null, &"test")


func test_kill_is_free() -> void:
	var before := Hourglass.sand_s()
	_kill(bomb)
	assert_eq(Hourglass.sand_s(), before)
	assert_eq(float(_of("time_bomb_exploded")[0]["lost_s"]), 0.0)
	assert_eq(_of("sand_removed").size(), 0)
	assert_eq(_of("enemy_killed").size(), 1)


func test_kill_price_from_data() -> void:
	(DB.victim(&"timebomb") as VictimDef).kill_time_s = 10.0
	var before := Hourglass.sand_s()
	_kill(bomb)
	assert_almost_eq(Hourglass.sand_s(), before - 10.0, 0.001)
	assert_eq(_of("sand_removed")[0]["source"], String(TimeBomb.SOURCE))


func test_plain_creature_and_boss_have_no_bomb() -> void:
	var v := Run.victims.make_victim(&"light", &"plain")
	Run.chute.land_victim(v)
	_kill(v)
	assert_eq(_of("time_bomb_exploded").size(), 0)
	assert_false(v.to_json().has("bomb"))
	assert_eq(float(bomb.to_json()["bomb"]["steal_s"]), float(DB.balance.get_value("phase.reach.steal_time.steal_s")))
	bomb.boss = PhaseSystem.BOSS_MINI
	assert_false(TimeBomb.has_bomb(bomb))


func test_never_leaves_on_its_own() -> void:
	TrapSystem.set_hp(bomb, 1000000.0)
	GameAPI.advance(DB.balance.s_to_ticks(60.0))
	assert_gte(Run.chute.ring_of(bomb.id), 0)
	assert_true(Run.phase.is_fighting())
	assert_eq(_of("wave_cleared").size(), 0)
