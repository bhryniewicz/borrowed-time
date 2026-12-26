extends GutTest
# Czyszczenie ogolne (zaklecie cleanup, efekt enemies_smoke_timed, hall_smoke.gd): obrazenia w czasie i spowolnienie
# calej sali, dluzszy dym przy silniejszym rzuceniu, pauza, koniec fali, zapis w trakcie.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const HallSmoke := preload("res://scripts/systems/hall_smoke.gd")
const SPELL := "cleanup"
const SOURCE := "spell:cleanup"
const HP := 100000.0
const PLANS := [[{"kind": "horde", "count": 30}], [{"kind": "horde", "count": 1}]]

var rec: RefCounted = null


func before_each() -> void:
	rec = Recorder.new(["spell_cast", "trap_hit", "enemy_killed", "hall_smoke_started", "hall_smoke_ended"])
	Flow.start({"phase.boss.mini_hp": int(HP)}, PLANS)
	assert_true(Flow.until(PhaseSystem.HORDE))
	while Run.chute.waiting().size() < 2:
		GameAPI.advance(1)
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		if v.boss == &"":
			TrapSystem.set_hp(v, HP)


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _num(key: String) -> float:
	return float(DB.balance.get_value("battle_reels.spells.%s.effect.%s" % [SPELL, key]))


func _ticks(key: String) -> int:
	return DB.balance.s_to_ticks(_num(key))


## Obrazenia dymu, ktore dostal stwor.
func _smoked(victim: int) -> int:
	var out := 0
	for p: Dictionary in rec.call(&"of", "trap_hit"):
		if str(p["effect"]) == SOURCE and int(p["victim"]) == victim:
			out += int(p["damage"])
	return out


func _creature() -> VictimSystem.VictimInst:
	return Run.chute.waiting().filter(func(v: VictimSystem.VictimInst) -> bool: return v.boss == &"")[0]


func test_hurts_everyone_over_time() -> void:
	var v := _creature()
	var hp := v.hp
	Run.battle._cast(SPELL, 1)
	assert_eq(v.hp, hp, "nic od razu")
	assert_true(bool(rec.call(&"of", "spell_cast")[0]["applied"]))
	assert_almost_eq(float(rec.call(&"of", "spell_cast")[0]["duration_s"]), _num("duration_s"), 0.001)
	assert_eq(Run.battle.to_json()["active"], [{"id": SPELL, "left_s": _num("duration_s")}])
	GameAPI.advance(_ticks("duration_s"))
	var want := roundi(_num("value") * _num("duration_s") * TrapSystem.depth_mult())
	assert_almost_eq(_smoked(v.id), want, 1)
	assert_almost_eq(_smoked(Run.phase.boss_id), want, 1)
	assert_eq(rec.call(&"of", "hall_smoke_ended"), [{"reason": HallSmoke.END_EXPIRED, "source": SOURCE}])
	var before := _smoked(v.id)
	GameAPI.advance(_ticks("duration_s"))
	assert_eq(_smoked(v.id), before, "po dymie juz nic")


func test_slows_the_hall_while_it_lasts() -> void:
	assert_eq(TrapSystem.slow(), 0.0)
	Run.battle._cast(SPELL, 1)
	assert_almost_eq(TrapSystem.slow(), _num("slow"), 0.001)
	assert_true(_creature().to_json()["slowed"])
	var v := _creature()
	v.walk_left = 100.0
	GameAPI.advance(10)
	assert_almost_eq(v.walk_left, 100.0 - 10.0 * (1.0 - _num("slow")), 0.001)
	GameAPI.advance(_ticks("duration_s"))
	assert_eq(TrapSystem.slow(), 0.0)


func test_stronger_cast_lasts_longer() -> void:
	Run.battle._cast(SPELL, 3)
	assert_eq(Run.battle.smoke.left_ticks, _ticks("duration_s") * 3)
	Run.battle._cast(SPELL, 1)
	assert_eq(Run.battle.smoke.left_ticks, _ticks("duration_s") * 3, "krotszy nie skraca")
	assert_true(bool(rec.call(&"of", "hall_smoke_started")[1]["extended"]))
	assert_eq(Run.battle.smoke.dps, _num("value"), "liczby sie nie sumuja")


func test_newcomers_breathe_it_too() -> void:
	DB.balance.override("battle_reels.spells.cleanup.effect.duration_s", 60)
	var known := Run.chute.waiting().map(func(v: VictimSystem.VictimInst) -> int: return v.id)
	Run.battle._cast(SPELL, 1)
	var late := -1
	for i in _ticks("duration_s"):
		GameAPI.advance(1)
		for v: VictimSystem.VictimInst in Run.chute.waiting():
			if not known.has(v.id):
				late = v.id
		if late >= 0:
			break
	assert_gte(late, 0, "ktos wszedl")
	GameAPI.advance(_ticks("every_s"))
	assert_gt(_smoked(late), 0)


func test_kills_as_a_spell_but_not_the_boss() -> void:
	var v := _creature()
	v.hp = 1.0
	Run.chute.victim_at_ring(Run.phase.boss_id).hp = 1.0
	Run.battle._cast(SPELL, 1)
	Run.battle.smoke._bite()
	assert_eq(Run.phase.boss_hp, int(HP), "boss na ostatnim punkcie nie dostaje pustych ciosow")
	var dead: Dictionary = rec.call(&"of", "enemy_killed")[0]
	assert_eq([int(dead["victim"]), str(dead["cause"])], [v.id, "spell"])
	assert_not_null(Run.chute.victim_at_ring(Run.phase.boss_id))


func test_stands_in_pause() -> void:
	Run.battle._cast(SPELL, 1)
	Hourglass.push_pause(&"debug")
	GameAPI.advance(_ticks("duration_s"))
	assert_eq(Run.battle.smoke.left_ticks, _ticks("duration_s"))
	Hourglass.pop_pause(&"debug")
	GameAPI.advance(1)
	assert_eq(Run.battle.smoke.left_ticks, _ticks("duration_s") - 1)


func test_ends_with_the_fight() -> void:
	Flow.start({}, [[{"kind": "horde", "count": 1}], [{"kind": "horde", "count": 1}]])
	assert_true(Flow.until(PhaseSystem.HORDE))
	Run.battle._cast(SPELL, 1000)
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_false(Run.battle.smoke.active())
	assert_eq(str(rec.call(&"of", "hall_smoke_ended")[0]["reason"]), HallSmoke.END_WAVE)
	assert_eq(TrapSystem.slow(), 0.0)


func test_save_in_the_smoke() -> void:
	Run.battle._cast(SPELL, 1)
	GameAPI.advance(7)
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	var before := JSON.stringify(Run.snapshot())
	GameAPI.advance(200)
	var straight := JSON.stringify(Run.snapshot())
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_eq(JSON.stringify(Run.snapshot()), before)
	GameAPI.advance(200)
	assert_eq(JSON.stringify(Run.snapshot()), straight)


func test_bad_data_is_reported() -> void:
	assert_eq(BattleReelSystem.validate(), [] as Array[String])
	assert_eq(HallSmoke.validate({"value": 0, "slow": 1.0, "every_s": 0, "duration_s": 0}).size(), 4)
