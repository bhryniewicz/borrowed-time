extends GutTest
# Automat bitewny: komory (collect) i linie (lines) -> zaklecie -> skutek, platnosc waluta i ladunkami, przelaczanie
# akcji miedzy trybami, zapis w srodku hordy.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const BOSS_HP := 100000
const LINES := 8
const CELLS := 9
const RICH := 1000
## Dotychczasowe zasady: trojki w linii za ladunki.
const OLD_RULES := {"battle_reels.mode": "lines", "battle_reels.pay": "charges"}
## Horda, ktorej test nie zdazy skonczyc.
const PLANS := [[{"kind": "horde", "count": 30}], [{"kind": "horde", "count": 1}]]
## Magazyn na wiecej niz jeden ladunek (w podstawie: 1, bez nadwyzki).
const BIG_STORAGE := {"battle_reels.storage": {"max_charges": 3, "overflow": true}}

var rec: RefCounted = null


func before_each() -> void:
	rec = Recorder.new(["battle_reels_spun", "spell_cast", "boss_hit", "trap_hit", "sand_added"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _horde(overrides: Dictionary = {}) -> void:
	var o := {"phase.boss.mini_hp": BOSS_HP}
	o.merge(overrides, true)
	Flow.start(o, PLANS)
	assert_true(Flow.until(PhaseSystem.HORDE))
	_set_blood(RICH)


func _set_blood(n: int) -> void:
	Run.blood = n


## Worek z jednym symbolem: 9 symboli do jednej komory albo wszystkie 8 linii tego zaklecia.
func _only(spell: String) -> Dictionary:
	return {"battle_reels.symbols": [{"id": spell, "weight": 1, "spell": spell}]}


func _need(spell: String, n: int) -> Dictionary:
	return {"battle_reels.spells.%s.charge_need" % spell: n}


func _all(parts: Array) -> Dictionary:
	var out := {}
	for p: Dictionary in parts:
		out.merge(p, true)
	return out


func _meter(spell: String) -> Dictionary:
	for m: Dictionary in Run.battle.meters_json():
		if m["id"] == spell:
			return m
	return {}


func _spell_num(spell: String, key: String) -> float:
	return float(DB.balance.get_value("battle_reels.spells.%s.effect.%s" % [spell, key]))


func _cast_one(spell: String) -> void:
	Run.battle._cast(spell, 1)


## Boss i pierwszy stwor stoja na pierscieniach.
func _until_landed() -> void:
	while Run.chute.waiting().size() < 2:
		GameAPI.advance(1)


func _boss() -> VictimSystem.VictimInst:
	return Run.chute.victim_at_ring(Run.phase.boss_id)


func _other() -> VictimSystem.VictimInst:
	return Run.chute.waiting().filter(func(v: VictimSystem.VictimInst) -> bool: return v.boss == &"")[0]


func test_modes_switch_actions() -> void:
	Flow.start({}, PLANS)
	assert_eq(Flow.action(&"battle_pull")["why_disabled"], PhaseSystem.WHY_WRONG_PHASE)
	assert_true(bool(Flow.action(&"pull_lever")["enabled"]))
	assert_true(Flow.until(PhaseSystem.HORDE))
	_set_blood(RICH)
	assert_true(bool(Flow.action(&"battle_pull")["enabled"]))
	assert_eq(Flow.action(&"battle_pull")["kind"], BattleReelSystem.KIND)
	assert_eq(Flow.action(&"pull_lever")["why_disabled"], BattleReelSystem.WHY_BATTLE_MODE)
	assert_false(Flow.act(&"pull_lever"))


func test_charges_spend_and_refill() -> void:
	_horde(OLD_RULES)
	_set_blood(0)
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


func test_lines_mode_casts_and_reports() -> void:
	_horde(_all([OLD_RULES, _only("overtime")]))
	var sand := Run.sand_ticks
	assert_true(Flow.act(&"battle_pull"))
	var spun: Dictionary = rec.call(&"of", "battle_reels_spun")[0]
	assert_eq((spun["grid"] as Array).size(), ReelSystem.cols() * ReelSystem.rows())
	assert_eq((spun["lines"] as Array).size(), LINES)
	assert_eq(int(spun["spells"][0]["count"]), LINES)
	assert_eq(int(spun["charges"]), BattleReelSystem.charges_max() - 1)
	assert_eq(str(rec.call(&"of", "spell_cast")[0]["id"]), "overtime")
	assert_eq(str(rec.call(&"of", "spell_cast")[0]["source"]), BattleReelSystem.FROM_LINE)
	assert_eq(spun["meters"], [])
	assert_eq(spun["fired"], ["overtime"])
	assert_eq(Run.sand_ticks - sand, DB.balance.s_to_ticks(_spell_num("overtime", "value") * LINES))
	var j: Dictionary = GameAPI.snapshot()["run"]["battle_reels"]
	for k: String in ["enabled", "grid", "charges", "charges_max", "next_charge_s", "symbols", "last", "active"]:
		assert_true(j.has(k), k)
	assert_eq(j["last"]["spells"], spun["spells"])


func test_bolt_damages_everyone_on_field() -> void:
	_horde()
	_cast_one("bolt")
	assert_false(bool(rec.call(&"of", "spell_cast")[0]["applied"]), "pusta sala")
	_until_landed()
	TrapSystem.set_hp(_other(), 1000.0)
	rec.call(&"clear")
	var hp := Run.phase.boss_hp
	_cast_one("bolt")
	var value := roundi(_spell_num("bolt", "value"))
	assert_eq(Run.phase.boss_hp, hp - value)
	assert_eq(TrapSystem.points(_other()), 1000 - value)
	assert_eq(int(rec.call(&"of", "boss_hit")[0]["machine"]), -1)
	assert_eq(str(rec.call(&"of", "trap_hit")[0]["effect"]), "spell:bolt")
	assert_true(bool(rec.call(&"of", "spell_cast")[0]["applied"]))


func test_bolt_grows_with_depth() -> void:
	_horde()
	_until_landed()
	Run.phase.depth = 2
	var hp := Run.phase.boss_hp
	_cast_one("bolt")
	assert_eq(hp - Run.phase.boss_hp, roundi(_spell_num("bolt", "value") * TrapSystem.depth_mult()))


func test_spell_never_finishes_boss() -> void:
	_horde()
	_until_landed()
	_boss().hp = 2.0
	_cast_one("blast")
	assert_eq(Run.phase.boss_hp, 1)
	assert_not_null(_boss())


func test_mark_doubles_boss_damage() -> void:
	_horde()
	_until_landed()
	_cast_one("mark")
	assert_almost_eq(BattleReelSystem.spell_left_s("mark"), _spell_num("mark", "duration_s"), 0.001)
	var hp := Run.phase.boss_hp
	_cast_one("bolt")
	assert_eq(hp - Run.phase.boss_hp, roundi(_spell_num("bolt", "value") * _spell_num("mark", "value")))
	GameAPI.advance(DB.balance.s_to_ticks(_spell_num("mark", "duration_s")))
	assert_eq(Run.effects.stat(&"boss_damage_mult"), 1.0)


func test_mark_without_boss_takes_healthiest() -> void:
	_horde()
	_until_landed()
	Run.chute.take(Run.phase.boss_id)
	Run.phase.boss_hp = 0
	GameAPI.advance(DB.balance.s_to_ticks(1.0))
	var v := _other()
	TrapSystem.set_hp(v, 1000.0)
	_cast_one("mark")
	assert_true(v.is_marked())
	assert_true(v.to_json()["marked"])
	assert_eq(TrapSystem.taken_mult(v), _spell_num("mark", "value"))
	GameAPI.advance(DB.balance.s_to_ticks(_spell_num("mark", "duration_s")))
	assert_eq(TrapSystem.taken_mult(v), 1.0)


func test_frenzy_and_blood_rain_expire() -> void:
	_horde({"reels.rain_mode": "legacy"})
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
	Flow.start({"reels.rain_mode": "legacy"}, [[{"kind": "horde", "count": 1}], [{"kind": "horde", "count": 1}]])
	assert_true(Flow.until(PhaseSystem.HORDE))
	Run.battle._cast("blood_rain", LINES)
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_eq(BattleReelSystem.spell_left_s("blood_rain"), 0.0)
	assert_eq(Run.battle.charges, 0)


func test_seven_meters_in_symbol_order() -> void:
	Flow.start()
	var ids: Array[String] = ["bolt", "mark", "frenzy", "blood_rain", "overtime", "repair", "cleanup"]
	assert_eq(BattleReelSystem.symbol_ids().size(), ids.size())
	assert_eq(BattleReelSystem.meter_ids(), ids)
	assert_eq(BattleReelSystem.validate(), [] as Array[String])


func test_pull_collects_every_symbol() -> void:
	_horde()
	assert_true(Flow.act(&"battle_pull"))
	var last: Dictionary = Run.battle.to_json()["last"]
	var sum := 0
	for id: String in last["gained"]:
		var hits := Run.battle.grid.filter(func(sym: String) -> bool: return BattleReelSystem._spell_of(sym) == id).size()
		assert_eq(int(last["gained"][id]), hits, id)
		sum += int(last["gained"][id])
	assert_eq(sum, CELLS)
	var spun: Dictionary = rec.call(&"of", "battle_reels_spun")[0]
	for k: String in ["mode", "pay", "cost", "meters", "gained", "fired", "spells", "lines"]:
		assert_true(spun.has(k), k)
	assert_eq(spun["meters"], Run.battle.to_json()["meters"])


func test_meter_fires_at_need_and_keeps_surplus() -> void:
	_horde(_all([BIG_STORAGE, _only("overtime"), _need("overtime", CELLS + 2)]))
	assert_true(Flow.act(&"battle_pull"))
	assert_eq(_meter("overtime"), {"id": "overtime", "have": CELLS, "need": CELLS + 2, "ready": false})
	assert_eq(rec.call(&"count", "spell_cast"), 0)
	assert_eq(Run.battle.to_json()["last"]["fired"], [])
	var sand := Run.sand_ticks
	assert_true(Flow.act(&"battle_pull"))
	assert_eq(int(_meter("overtime")["have"]), CELLS - 2, "nadwyzka przechodzi dalej")
	assert_eq(Run.battle.to_json()["last"]["fired"], ["overtime"])
	assert_eq(Run.sand_ticks - sand, DB.balance.s_to_ticks(_spell_num("overtime", "value")))
	assert_eq(str(rec.call(&"of", "spell_cast")[0]["source"]), BattleReelSystem.FROM_METER)


func test_base_storage_is_one_charge_without_surplus() -> void:
	_horde(_all([_only("overtime"), _need("overtime", 4)]))
	var sand := Run.sand_ticks
	assert_true(Flow.act(&"battle_pull"))
	assert_eq(int(_meter("overtime")["have"]), 0, "nadwyzka przepada")
	assert_eq(rec.call(&"of", "spell_cast").map(func(p: Dictionary) -> int: return int(p["count"])), [1])
	assert_eq(Run.sand_ticks - sand, DB.balance.s_to_ticks(_spell_num("overtime", "value")))


func test_exact_need_empties_and_double_need_casts_stronger() -> void:
	_horde(_all([BIG_STORAGE, _only("overtime"), _need("overtime", 4)]))
	var sand := Run.sand_ticks
	assert_true(Flow.act(&"battle_pull"))
	assert_eq(int(_meter("overtime")["have"]), 1)
	assert_eq(rec.call(&"count", "spell_cast"), 1)
	assert_eq(int(rec.call(&"of", "spell_cast")[0]["count"]), 2)
	assert_eq(Run.sand_ticks - sand, DB.balance.s_to_ticks(_spell_num("overtime", "value") * 2))
	DB.balance.override("battle_reels.spells.overtime.charge_need", CELLS + 1)
	assert_true(Flow.act(&"battle_pull"))
	assert_eq(int(_meter("overtime")["have"]), 0, "dokladnie prog")


func test_many_spells_in_one_pull_keep_symbol_order() -> void:
	var o := {"battle_reels.symbols": [{"id": "x", "weight": 1, "spell": "frenzy"}]}
	_horde(_all([o, _need("frenzy", 1)]))
	DB.balance.override("battle_reels.symbols", DB.balance.get_value("battle_reels.symbols") + [
		{"id": "y", "weight": 1, "spell": "overtime"}, {"id": "z", "weight": 1, "spell": "blood_rain"}])
	for id: String in ["overtime", "blood_rain"]:
		Run.battle.meters[id] = 1
		DB.balance.override("battle_reels.spells.%s.charge_need" % id, 1)
	assert_true(Flow.act(&"battle_pull"))
	var ids: Array = rec.call(&"of", "spell_cast").map(func(p: Dictionary) -> String: return str(p["id"]))
	assert_eq(ids.slice(ids.size() - 2), ["overtime", "blood_rain"], "kolejnosc z listy symboli")
	assert_eq(Run.battle.to_json()["last"]["fired"], ids)


func test_currency_pays_and_blocks() -> void:
	_horde(_all([_only("frenzy"), {"battle_reels.cost": {"blood": 30}}]))
	_set_blood(65)
	assert_eq(Flow.action(&"battle_pull")["cost"], {"blood": 30})
	assert_true(Flow.act(&"battle_pull"))
	assert_true(Flow.act(&"battle_pull"))
	assert_eq(Run.blood, 5)
	assert_eq(Flow.action(&"battle_pull")["why_disabled"], CounterSystem.WHY_NO_CURRENCY)
	assert_false(Flow.act(&"battle_pull"))
	assert_eq(Run.blood, 5)
	assert_eq(Run.battle.charges, 0)
	assert_eq(BattleReelSystem.charges_max(), 0)
	assert_eq(Run.battle.to_json()["cost"], {"blood": 30})


func test_pay_both_needs_charge_and_currency() -> void:
	_horde({"battle_reels.pay": "both", "battle_reels.cost": {"blood": 10}})
	var cap := BattleReelSystem.charges_max()
	assert_gt(cap, 0)
	_set_blood(5)
	assert_eq(Flow.action(&"battle_pull")["why_disabled"], CounterSystem.WHY_NO_CURRENCY)
	_set_blood(RICH)
	for i in cap:
		assert_true(Flow.act(&"battle_pull"))
	assert_eq(Flow.action(&"battle_pull")["why_disabled"], BattleReelSystem.WHY_NO_CHARGE)
	assert_eq(Run.blood, RICH - cap * 10)


func test_overtime_pause_is_only_exposed() -> void:
	_horde(_all([_only("overtime"), _need("overtime", 1)]))
	assert_eq(Run.battle.to_json()["spell_pause_s"], {"overtime": 0.0})
	DB.balance.override("battle_reels.spells.overtime.pause_s", 1.5)
	assert_true(Flow.act(&"battle_pull"))
	assert_eq(float(GameAPI.snapshot()["run"]["battle_reels"]["spell_pause_s"]["overtime"]), 1.5)
	assert_false(Hourglass.is_paused(), "pauza to sprawa widoku")


func test_meters_persist() -> void:
	var h := {"kind": "horde", "count": 1}
	for mode: String in ["floor", "battle"]:
		Flow.start({"battle_reels.meters_persist": mode}, [[h, h], [h]])
		assert_true(Flow.until(PhaseSystem.HORDE))
		Run.battle.meters["bolt"] = 3
		assert_true(Flow.until(PhaseSystem.OFFER))
		assert_eq(int(_meter("bolt")["have"]), 3 if mode == "floor" else 0, mode)
		Flow.act(&"descend_floor")
		assert_eq(int(_meter("bolt")["have"]), 0, "nowe pietro")
		Flow.stop()


func test_save_mid_horde_keeps_spells_and_rng() -> void:
	_horde()
	_until_landed()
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
