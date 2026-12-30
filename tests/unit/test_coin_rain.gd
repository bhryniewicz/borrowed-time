extends GutTest
# Deszcz monet (ReelCoinRain, efekt reel_convert): zaklecie z walki zamienia pola zwyklego automatu, zanim policza
# sie linie.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const COIN := "blood"
const SPELL := "blood_rain"
const SOURCE := "spell:blood_rain"
const RICH_S := 100000.0
const SAMPLE := 2000
const PLANS := [[{"kind": "horde", "count": 30}]]

var rec: RefCounted = null


func before_each() -> void:
	rec = Recorder.new(["reels_spun", "reels_rain_started", "reels_rain_spun", "reels_rain_ended", "spell_cast"])
	_life()


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


## Zwykle zycie bez bonusu, Ocalonych i kontrolera – wajcha nigdy nie staje.
func _life(life_seed: int = 7) -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	var syms: Array = (DB.balance.get_value("reels.symbols") as Array).filter(func(s: Dictionary) -> bool:
		return not s["id"] in ["survivor", "controller"])
	GameAPI.start_life({"seed": life_seed, "overrides": {"reels.bonus.spins": 0, "reels.symbols": syms,
		"reels.fuel": "time",
		_path("keep"): []}})
	Run.sand_ticks = DB.balance.s_to_ticks(RICH_S)


func _path(key: String) -> String:
	return "battle_reels.spells.%s.effect_convert.%s" % [SPELL, key]


func _num(key: String) -> int:
	return int(DB.balance.get_value(_path(key)))


func _rain(spins: int, cells: int, keep: Array = []) -> bool:
	return Run.effects.apply_effect({"type": "reel_convert", "symbol": COIN, "spins": spins, "cells": cells,
		"keep": keep}, SOURCE)


func _spin() -> Dictionary:
	assert_true(Flow.act(&"pull_lever"))
	return (rec.call(&"of", "reels_spun") as Array).back()


func _snap() -> Dictionary:
	return GameAPI.snapshot()["run"]["reels"]["rain"]


func test_lasts_n_spins_and_reports() -> void:
	assert_false(_spin().has("rain"))
	assert_true(_rain(2, 3))
	assert_eq(rec.call(&"of", "reels_rain_started"), [{"symbol": COIN, "spins_left": 2, "cells_per_spin": 3,
		"extended": false, "source": SOURCE}])
	assert_true(_snap()["active"])
	var total := 0
	for left in [1, 0]:
		var p := _spin()
		var r: Dictionary = p["rain"]
		assert_eq(int(r["spins_left"]), left)
		assert_eq(int(_snap()["spins_left"]), left)
		assert_eq(_snap()["cells"], r["cells"])
		assert_eq((r["from"] as Array).size(), (r["cells"] as Array).size())
		assert_between((r["cells"] as Array).size(), 1, 3)
		total += (r["cells"] as Array).size()
		for i in (r["cells"] as Array).size():
			assert_eq(p["grid"][r["cells"][i]], COIN)
			assert_ne(r["from"][i], COIN)
	assert_eq(rec.call(&"count", "reels_rain_spun"), 2)
	assert_eq(rec.call(&"of", "reels_rain_ended"), [{"symbol": COIN, "spins": 2, "cells": total, "source": SOURCE}])
	assert_false(_snap()["active"])
	assert_false(_spin().has("rain"))
	assert_eq(_snap()["cells"], [])
	assert_eq(rec.call(&"count", "reels_rain_spun"), 2)


func test_lines_counted_after_conversion() -> void:
	DB.balance.override("reels.symbols", [{"id": COIN, "weight": 0, "res": "blood", "amount": 6},
		{"id": "scrap", "weight": 1, "res": "souls", "amount": 9}])
	var cells := ReelSystem.cols() * ReelSystem.rows()
	var before := Run.blood
	_rain(1, cells)
	var p := _spin()
	var lines := ReelSystem.line_defs().size()
	assert_eq((p["wins"] as Array).size(), lines)
	for w: Dictionary in p["wins"]:
		assert_eq(w["sym"], COIN)
	assert_eq(int(p["total"]["souls"]), 0)
	assert_eq(Run.blood - before, lines * 6)
	assert_eq(p["rain"]["from"].count("scrap"), cells)


func test_keeps_wild_visit_and_listed() -> void:
	DB.balance.override("reels.symbols", DB.balance.get_value("reels.symbols") + [{"id": "controller", "weight": 0,
		"visit": true}])
	_rain(1, 9, ["wanted"])
	var g: Array[String] = ["seal", "wanted", "controller", "scrap", "soul", COIN, "skull", "scrap", "hourglass"]
	var r := Run.reels.rain.convert(g)
	assert_eq(r["cells"], [3, 4, 6, 7, 8])
	assert_eq(r["from"], ["scrap", "soul", "skull", "scrap", "hourglass"])
	assert_eq(g, ["seal", "wanted", "controller", COIN, COIN, COIN, COIN, COIN, COIN] as Array[String])


func test_recast_keeps_longer_time() -> void:
	_rain(3, 2)
	_spin()
	_rain(1, 2)
	assert_eq(int(_snap()["spins_left"]), 2)
	_rain(5, 2)
	assert_eq(int(_snap()["spins_left"]), 5)
	assert_true(bool((rec.call(&"of", "reels_rain_started") as Array).back()["extended"]))


func test_respin_forgets_redrawn_column() -> void:
	_rain(2, 9)
	_spin()
	Run.reels._respin(0)
	for i: int in _snap()["cells"]:
		assert_ne(i % ReelSystem.cols(), 0)
	assert_eq(int(_snap()["spins_left"]), 1, "respin nie zuzywa")


func test_same_seed_same_grids() -> void:
	var play := func() -> Array:
		_life(21)
		_rain(3, 3)
		return range(5).map(func(_i: int) -> Array: return _spin()["grid"])
	assert_eq(play.call(), play.call())


func test_raises_chance_of_coin_lines() -> void:
	var hits := func(rain: bool) -> int:
		_life(5)
		if rain:
			_rain(SAMPLE, _num("cells"))
		var n := 0
		for _i in SAMPLE:
			var p := Run.reels.spin()
			n += int((p["wins"] as Array).any(func(w: Dictionary) -> bool: return w["sym"] == COIN))
		return n
	var dry: int = hits.call(false)
	var wet: int = hits.call(true)
	gut.p("linia monet: bez deszczu %d, w deszczu %d na %d krecen" % [dry, wet, SAMPLE])
	assert_gt(wet, dry * 2)


func test_save_mid_rain() -> void:
	_rain(4, 3)
	_spin()
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	var before := _snap()
	var play := func() -> Array:
		return range(5).map(func(_i: int) -> Array:
			var p := _spin()
			return [p["grid"], p.get("rain", {})])
	var straight: Array = play.call()
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_eq(_snap(), before)
	assert_eq(int(_snap()["spins_left"]), 3)
	assert_eq(play.call(), straight)


func _to_horde(overrides: Dictionary) -> void:
	Flow.stop()
	var o := {"phase.boss.mini_hp": 100000}
	o.merge(overrides)
	Flow.start(o, PLANS)
	assert_true(Flow.until(PhaseSystem.HORDE))


func test_spell_starts_rain_that_outlives_battle() -> void:
	_to_horde({"reels.rain_mode": "convert"})
	Run.battle._cast(SPELL, 2)
	var cast: Dictionary = rec.call(&"of", "spell_cast")[0]
	assert_true(cast["applied"])
	assert_eq(int(cast["spins"]), _num("spins") * 2)
	assert_eq(int(_snap()["spins_left"]), _num("spins") * 2)
	assert_eq(Run.effects.stat(&"blood_mult"), 1.0)
	Run.effects.remove_all(BattleReelSystem.SOURCE_PREFIX)
	assert_true(_snap()["active"], "czeka na zwykly automat")


func test_legacy_mode_unchanged() -> void:
	_to_horde({"reels.rain_mode": "legacy"})
	Run.battle._cast(SPELL, 1)
	var base := "battle_reels.spells.%s.effect." % SPELL
	assert_eq(Run.effects.stat(&"blood_mult"), float(DB.balance.get_value(base + "value")))
	assert_eq(BattleReelSystem.spell_left_s(SPELL), float(DB.balance.get_value(base + "duration_s")))
	assert_false(_snap()["active"])
	assert_eq(rec.call(&"count", "reels_rain_started"), 0)


func test_data_is_valid() -> void:
	assert_true(EffectSystem.is_implemented(ReelCoinRain.EFFECT))
	assert_eq(BattleReelSystem.validate(), [] as Array[String])
	DB.balance.override(_path("symbol"), "nope")
	DB.balance.override("reels.rain_mode", "nope2")
	assert_eq(BattleReelSystem.validate().size(), 1, "nieznany tryb – zostaje effect")
	DB.balance.override("reels.rain_mode", "convert")
	assert_eq(BattleReelSystem.validate().size(), 1)
