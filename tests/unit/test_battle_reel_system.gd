extends GutTest
# Automat bitewny: linia -> zaklecie -> skutek, ladunki, przelaczanie akcji miedzy trybami, zapis w srodku hordy.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const BOSS_HP := 20
const LINES := 8
## Horda, ktorej test nie zdazy skonczyc.
const PLANS := [[{"kind": "horde", "count": 30}], [{"kind": "horde", "count": 1}]]

var rec: RefCounted = null


func before_each() -> void:
	rec = Recorder.new(["battle_reels_spun", "spell_cast", "boss_hit", "machine_cycle_finished", "sand_added"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _horde(overrides: Dictionary = {}) -> void:
	var o := {"phase.boss.mini_hp": BOSS_HP}
	o.merge(overrides, true)
	Flow.start(o, PLANS)
	assert_true(Flow.until(PhaseSystem.HORDE))


## Worek z jednym symbolem = wszystkie 8 linii trafione tym zakleciem.
func _only(spell: String) -> Dictionary:
	return {"battle_reels.symbols": [{"id": spell, "weight": 1, "spell": spell}]}


func _spell_num(spell: String, key: String) -> float:
	return float(DB.balance.get_value("battle_reels.spells.%s.effect.%s" % [spell, key]))


func _cast_one(spell: String) -> void:
	Run.battle._cast(spell, 1)


func _until_working() -> void:
	while Run.machines.instances[0].state != MachineSystem.ACTIVE:
		GameAPI.advance(1)


func test_modes_switch_actions() -> void:
	Flow.start({}, PLANS)
	assert_eq(Flow.action(&"battle_pull")["why_disabled"], PhaseSystem.WHY_WRONG_PHASE)
	assert_true(bool(Flow.action(&"pull_lever")["enabled"]))
	assert_true(Flow.until(PhaseSystem.HORDE))
	assert_true(bool(Flow.action(&"battle_pull")["enabled"]))
	assert_eq(Flow.action(&"battle_pull")["kind"], BattleReelSystem.KIND)
	assert_eq(Flow.action(&"pull_lever")["why_disabled"], BattleReelSystem.WHY_BATTLE_MODE)
	assert_false(Flow.act(&"pull_lever"))


func test_flag_off_has_no_battle_reels() -> void:
	GameAPI.start_life({"seed": 1})
	assert_true(Flow.action(&"battle_pull").is_empty())
	assert_true(bool(Flow.action(&"pull_lever")["enabled"]))
	assert_eq(Run.battle.to_json(), {"enabled": false})


func test_charges_spend_and_refill() -> void:
	_horde()
	var cap := BattleReelSystem.charges_max()
	assert_eq(Run.battle.charges, cap, "komplet na wejsciu")
	var sand := Run.sand_ticks
	assert_true(Flow.act(&"battle_pull"))
	assert_lte(sand, Run.sand_ticks, "bez kosztu czasu")
	for i in cap - 1:
		assert_true(Flow.act(&"battle_pull"))
	assert_eq(Flow.action(&"battle_pull")["why_disabled"], BattleReelSystem.WHY_NO_CHARGE)
	assert_false(Flow.act(&"battle_pull"))
	var every := DB.balance.s_to_ticks(float(DB.balance.get_value("battle_reels.charge_every_s")))
	GameAPI.advance(every - 1)
	assert_eq(Run.battle.charges, 0)
	Hourglass.push_pause(&"debug")
	GameAPI.advance(every)
	assert_eq(Run.battle.charges, 0, "stoi w pauzie")
	Hourglass.pop_pause(&"debug")
	GameAPI.advance(1)
	assert_eq(Run.battle.charges, 1)
	GameAPI.advance(every * cap)
	assert_eq(Run.battle.charges, cap)
	assert_eq(Run.battle.charge_left_ticks, 0)


func test_line_reads_grid() -> void:
	var g := ["bolt", "bolt", "bolt", "mark", "overtime", "mark", "mark", "frenzy", "overtime"]
	assert_eq(BattleReelSystem.spells_for(g), [{"id": "bolt", "count": 1, "lines": [0]}])
	g[4] = "bolt"
	g[7] = "bolt"
	assert_eq(BattleReelSystem.spells_for(g), [{"id": "bolt", "count": 2, "lines": [0, 6]}])
	assert_eq(BattleReelSystem.spells_for(["a", "b", "c", "d", "e", "f", "g", "h", "i"]), [])


func test_pull_casts_and_reports() -> void:
	_horde(_only("overtime"))
	var sand := Run.sand_ticks
	assert_true(Flow.act(&"battle_pull"))
	var spun: Dictionary = rec.call(&"of", "battle_reels_spun")[0]
	assert_eq((spun["grid"] as Array).size(), ReelSystem.cols() * ReelSystem.rows())
	assert_eq((spun["lines"] as Array).size(), LINES)
	assert_eq(int(spun["spells"][0]["count"]), LINES)
	assert_eq(int(spun["charges"]), BattleReelSystem.charges_max() - 1)
	assert_eq(str(rec.call(&"of", "spell_cast")[0]["id"]), "overtime")
	assert_eq(Run.sand_ticks - sand, DB.balance.s_to_ticks(_spell_num("overtime", "value") * LINES))
	var j: Dictionary = GameAPI.snapshot()["run"]["battle_reels"]
	for k: String in ["enabled", "grid", "charges", "charges_max", "next_charge_s", "symbols", "last", "active"]:
		assert_true(j.has(k), k)
	assert_eq(j["last"]["spells"], spun["spells"])


func test_bolt_finishes_cycle_and_hits_boss_outside() -> void:
	_horde()
	_until_working()
	while Run.machines.instances[0].victims[0].boss != &"":
		GameAPI.advance(1)
		_until_working()
	rec.call(&"clear")
	var hp := Run.phase.boss_hp
	_cast_one("bolt")
	assert_eq(rec.call(&"count", "machine_cycle_finished"), 1)
	assert_eq(Run.phase.boss_hp, hp - 1)
	assert_eq(int(rec.call(&"of", "boss_hit")[0]["machine"]), -1)
	assert_true(bool(rec.call(&"of", "spell_cast")[0]["applied"]))
	_cast_one("bolt")
	assert_eq(Run.phase.boss_hp, hp - 1, "bez pracujacej Maszyny nic")
	assert_false(bool(rec.call(&"of", "spell_cast")[1]["applied"]))


func test_bolt_with_boss_inside_hits_once() -> void:
	_horde()
	_until_working()
	assert_ne(Run.machines.instances[0].victims[0].boss, &"", "boss wchodzi pierwszy")
	_cast_one("bolt")
	assert_eq(Run.phase.boss_hp, BOSS_HP - 1)


func test_spell_never_finishes_boss() -> void:
	_horde()
	_until_working()
	while Run.machines.instances[0].victims[0].boss != &"":
		GameAPI.advance(1)
		_until_working()
	Run.phase.boss_hp = 2
	_cast_one("blast")
	assert_eq(Run.phase.boss_hp, 1)


func test_mark_doubles_machine_hits() -> void:
	_horde()
	_until_working()
	_cast_one("mark")
	assert_almost_eq(BattleReelSystem.spell_left_s("mark"), _spell_num("mark", "duration_s"), 0.001)
	_cast_one("bolt")
	assert_eq(Run.phase.boss_hp, BOSS_HP - int(_spell_num("mark", "value")))
	GameAPI.advance(DB.balance.s_to_ticks(_spell_num("mark", "duration_s")))
	assert_eq(Run.effects.stat(&"boss_damage_mult"), 1.0)


func test_mark_without_boss_takes_best_waiting() -> void:
	_horde({"phase.auto_feed": false})
	GameAPI.advance(DB.balance.s_to_ticks(10.0))
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		if v.boss != &"":
			Run.chute.take(v.id)
	Run.phase.boss_hp = 0
	var waiting := Run.chute.waiting()
	var best: VictimSystem.VictimInst = waiting[0]
	for v: VictimSystem.VictimInst in waiting:
		if v.blood + v.souls > best.blood + best.souls:
			best = v
	var before := best.work_time_mult
	_cast_one("mark")
	assert_almost_eq(best.work_time_mult, before / _spell_num("mark", "value"), 0.001)


func test_frenzy_and_blood_rain_expire() -> void:
	_horde()
	var m := Run.machines.instances[0]
	_cast_one("frenzy")
	_cast_one("blood_rain")
	assert_almost_eq(Run.machines.speed(m), _spell_num("frenzy", "value"), 0.001)
	assert_almost_eq(Run.effects.stat(&"blood_mult"), _spell_num("blood_rain", "value"), 0.001)
	var ids: Array = Run.battle.to_json()["active"].map(func(a: Dictionary) -> String: return str(a["id"]))
	assert_eq(ids, ["frenzy", "blood_rain"])
	assert_eq(Run.effects.active_chips().size(), 0, "zaklecia nie robia zetonow HUD")
	GameAPI.advance(DB.balance.s_to_ticks(_spell_num("blood_rain", "duration_s")))
	assert_almost_eq(Run.machines.speed(m), 1.0, 0.001)
	assert_almost_eq(Run.effects.stat(&"blood_mult"), 1.0, 0.001)
	assert_eq(Run.battle.to_json()["active"], [])


func test_leaving_battle_ends_spells() -> void:
	Flow.start({}, [[{"kind": "horde", "count": 1}], [{"kind": "horde", "count": 1}]])
	assert_true(Flow.until(PhaseSystem.HORDE))
	Run.battle._cast("blood_rain", LINES)
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_eq(BattleReelSystem.spell_left_s("blood_rain"), 0.0)
	assert_eq(Run.battle.charges, 0)


func test_blast_locked_by_weight() -> void:
	Flow.start()
	assert_eq(BattleReelSystem.symbol_ids(), ["bolt", "mark", "frenzy", "blood_rain", "overtime"] as Array[String])
	assert_true((DB.balance.get_value("battle_reels.spells") as Dictionary).has("blast"))
	assert_eq(BattleReelSystem.validate(), [] as Array[String])


func test_save_mid_horde_keeps_spells_and_rng() -> void:
	_horde()
	_until_working()
	Flow.act(&"battle_pull")
	_cast_one("frenzy")
	GameAPI.advance(20)
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	var before := JSON.stringify(Run.snapshot())
	var play := func() -> String:
		Flow.act(&"battle_pull")
		GameAPI.advance(300)
		return JSON.stringify(Run.snapshot())
	var straight: String = play.call()
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_eq(JSON.stringify(Run.snapshot()), before)
	assert_eq(play.call(), straight)
