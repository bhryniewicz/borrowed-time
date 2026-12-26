extends GutTest
# Tykacz (time_bomb.gd): smierc zabiera czas, odejscie nie, akcja spare_enemy.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const TimeBomb := preload("res://scripts/systems/time_bomb.gd")
const PLANS := [[{"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}]]

var rec: RefCounted = null
var bomb: VictimSystem.VictimInst = null


## Fala z jednym stworem, zamieniona na samego Tykacza.
func before_each() -> void:
	rec = Recorder.new(["enemy_killed", "enemy_left", "enemy_spared", "time_bomb_exploded", "sand_removed",
		"wave_cleared"])
	Flow.start({}, PLANS)
	assert_true(Flow.until(PhaseSystem.WAVE))
	GameAPI.advance(1)
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		Run.chute.take(v.id)
	bomb = Run.victims.make_victim(&"timebomb", &"plain")
	assert_true(Run.chute.land_victim(bomb))


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _of(ev: String) -> Array:
	return rec.call(&"of", ev)


func _def() -> VictimDef:
	return DB.victim(&"timebomb") as VictimDef


func _spare() -> Dictionary:
	return GameAPI.decide({"id": TimeBomb.ACTION_SPARE, "params": {"victim": bomb.id}})


func _kill(v: VictimSystem.VictimInst) -> void:
	Run.traps.hurt(v, v.hp / Run.traps.taken_mult(v), null, &"test")


func test_kill_takes_time_from_clock() -> void:
	var before := Hourglass.sand_s()
	_kill(bomb)
	assert_almost_eq(Hourglass.sand_s(), before - _def().kill_time_s, 0.001)
	assert_eq(_of("time_bomb_exploded").size(), 1)
	assert_eq(float(_of("time_bomb_exploded")[0]["lost_s"]), _def().kill_time_s)
	assert_eq(_of("sand_removed")[0]["source"], String(TimeBomb.SOURCE))
	assert_eq(_of("enemy_killed").size(), 1)


func test_plain_creature_takes_nothing() -> void:
	var v := Run.victims.make_victim(&"light", &"plain")
	Run.chute.land_victim(v)
	_kill(v)
	assert_eq(_of("time_bomb_exploded").size(), 0)
	assert_false(v.to_json().has("bomb"))


func test_boss_never_has_bomb() -> void:
	bomb.boss = PhaseSystem.BOSS_MINI
	assert_false(TimeBomb.has_bomb(bomb))


func test_leaves_without_loss_and_wave_ends() -> void:
	assert_true(bool(_spare()["ok"]))
	var kills := Run.kills
	var wait := _def().leave_s + float(DB.balance.get_value("phase.creature.walk_s"))
	GameAPI.advance(DB.balance.s_to_ticks(wait) - 2)
	assert_eq(_of("enemy_left").size(), 0, "jeszcze stoi")
	GameAPI.advance(4)
	assert_eq(_of("enemy_left").size(), 1)
	assert_true(_of("enemy_left")[0]["spared"])
	assert_eq(_of("sand_removed").size(), 0)
	assert_eq(Run.kills, kills, "nie liczy sie jako zabity")
	assert_eq(_of("wave_cleared").size(), 1)


func test_spared_is_not_hurt_nor_targeted() -> void:
	_spare()
	assert_eq(_of("enemy_spared")[0]["spared"], true)
	_kill(bomb)
	assert_eq(bomb.hp, float(bomb.hp_max))
	Run.machines.build(&"salt_pump")
	for m in Run.machines.instances:
		if [&"single", &"splash", &"chain", &"beam", &"burn_all"].has(TrapSystem.def_of(m).effect):
			assert_false(Run.traps.act(m), "pulapka czeka na inny cel")
	_spare()
	assert_false(bomb.spared, "drugi raz cofa")
	_kill(bomb)
	assert_eq(_of("time_bomb_exploded").size(), 1)


func test_action_only_for_bombs_in_hall() -> void:
	var listed := GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == TimeBomb.ACTION_SPARE)
	assert_eq(listed.size(), 1)
	assert_eq(float(listed[0]["preview"]["kill_time_s"]), _def().kill_time_s)
	_kill(bomb)
	assert_eq(_spare()["reason"], "not_available")


func test_save_keeps_bomb() -> void:
	_spare()
	GameAPI.advance(DB.balance.s_to_ticks(3.0))
	var before := JSON.stringify(Run.snapshot())
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_eq(JSON.stringify(Run.snapshot()), before)
	var v := Run.chute.victim_at_ring(bomb.id)
	assert_true(v.spared)
	assert_eq(v.leave_left, bomb.leave_left)
