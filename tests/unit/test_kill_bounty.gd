extends GutTest
# Premia za zabite stwory (KillBounty, efekt kill_bounty): Deszcz monet w trybie reels.rain_mode "bounty".

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const SPELL := "blood_rain"
const PATH := "battle_reels.spells.blood_rain.effect_bounty."
const PLANS := [[{"kind": "wave", "count": 4}, {"kind": "wave", "count": 2}, {"kind": "horde", "count": 1}]]

var rec: RefCounted = null


func before_each() -> void:
	rec = Recorder.new(["enemy_killed", "kill_bounty_started", "kill_bounty_ended", "spell_cast", "currency_changed"])
	Flow.start({}, PLANS)
	assert_true(Flow.until(PhaseSystem.WAVE))
	GameAPI.advance(1)


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _num(key: String) -> float:
	return float(DB.balance.get_value(PATH + key))


func _snap() -> Dictionary:
	return GameAPI.snapshot()["run"]["battle_reels"]["bounty"]


func _kill() -> void:
	var v: VictimSystem.VictimInst = Run.chute.waiting()[0]
	Run.traps.hurt(v, v.hp / Run.traps.taken_mult(v), null, &"test")


## Zabija wszystko, az fala sie skonczy.
func _clear_wave() -> void:
	for i in DB.balance.s_to_ticks(60.0):
		while not Run.chute.waiting().is_empty():
			_kill()
		if Run.phase.phase != PhaseSystem.WAVE:
			return
		GameAPI.advance(1)


func test_default_mode_pays_for_kills() -> void:
	assert_eq(ReelCoinRain.mode(), ReelCoinRain.MODE_BOUNTY)
	var before := Run.blood
	_kill()
	assert_eq(Run.blood, before, "bez premii za stwora nic")
	assert_false(_snap()["active"])
	Run.battle._cast(SPELL, 1)
	var per := roundi(_num("base") * _num("value"))
	assert_eq(int(_snap()["per_kill"]), per)
	assert_eq(float(_snap()["mult"]), _num("value"))
	assert_eq(int(_snap()["enemies_left"]), 3)
	_kill()
	assert_eq(Run.blood, before, "premia czeka na koniec fali")
	assert_eq(Run.phase.loot.totals(), {"blood": per})
	assert_eq(int(_snap()["enemies_left"]), 2)
	var kills: Array = rec.call(&"of", "enemy_killed")
	assert_eq(int(kills[0]["bounty"]), 0)
	assert_eq(int(kills[1]["bounty"]), per)
	assert_eq(rec.call(&"count", "currency_changed"), 0)
	var cast: Dictionary = rec.call(&"of", "spell_cast")[0]
	assert_true(cast["applied"])
	assert_eq(float(cast["mult"]), _num("value"))
	assert_false(Run.reels.rain.active(), "bebny zostaja w spokoju")


func test_stronger_cast_raises_and_weaker_keeps() -> void:
	Run.battle._cast(SPELL, 3)
	var strong := _num("value") + 2.0 * _num("per_count")
	assert_eq(float(_snap()["mult"]), strong)
	Run.battle._cast(SPELL, 1)
	assert_eq(float(_snap()["mult"]), strong)
	assert_true(bool((rec.call(&"of", "kill_bounty_started") as Array).back()["extended"]))


func test_ends_with_the_wave() -> void:
	Run.battle._cast(SPELL, 1)
	_clear_wave()
	var per := roundi(_num("base") * _num("value"))
	assert_eq(rec.call(&"of", "kill_bounty_ended"), [{"kills": 4, "paid": 4 * per, "currency": "blood",
		"source": "spell:blood_rain"}])
	assert_false(_snap()["active"])
	assert_false(Run.effects.apply_effect(DB.balance.get_value(PATH.trim_suffix(".")), &"test"), "poza walka nie dziala")
	assert_true(Flow.until(PhaseSystem.WAVE))
	GameAPI.advance(1)
	assert_false(_snap()["active"], "nastepna fala bez premii")


func test_save_mid_wave() -> void:
	Run.battle._cast(SPELL, 2)
	var before := _snap()
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_eq(_snap(), before)


func test_data_is_valid() -> void:
	assert_true(EffectSystem.is_implemented(KillBounty.EFFECT))
	assert_eq(BattleReelSystem.validate(), [] as Array[String])
	DB.balance.override(PATH + "currency", "nope")
	DB.balance.override(PATH + "base", 0)
	assert_eq(BattleReelSystem.validate().size(), 2)
