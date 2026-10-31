# Nierownowaga pomocnikow (HelperSystem, M6): znudzony demon (Katowie) / rozzloszczony (Spowiednicy).
extends GutTest

const W6 := preload("res://tests/fixtures/m6_world.gd")
const EPS := 0.0001

var hs: Node


func before_each() -> void:
	W6.reset()
	var h := W6.helpers()
	hs = h[0]
	if h[1]:
		autofree(hs)
	hs.reset()
	watch_signals(Events)


func after_each() -> void:
	W6.restore()


func _add(cls: StringName, n: int) -> void:
	for i in n:
		W6.add_helper(cls)


func test_rule_threshold() -> void:
	var thr := int(Run.stat(&"imbalance_threshold"))
	assert_eq(hs.imbalance_for(thr, 0), hs.IMBALANCE_NONE)
	assert_eq(hs.imbalance_for(thr + 1, 0), hs.IMBALANCE_BORED)
	assert_eq(hs.imbalance_for(0, thr + 1), hs.IMBALANCE_ANGRY)
	assert_eq(hs.imbalance_for(thr + 3, 3), hs.IMBALANCE_NONE)


func test_bored_lowers_soul_price() -> void:
	var base := Run.stat(&"soul_sand_value")
	_add(hs.EXECUTIONER, int(Run.stat(&"imbalance_threshold")) + 1)
	Run.blood = 100
	hs.tick(0.01)
	assert_eq(hs.imbalance(), hs.IMBALANCE_BORED)
	assert_signal_emitted_with_parameters(Events, "imbalance_changed", [hs.IMBALANCE_BORED])
	assert_almost_eq(DemonShop.soul_price(), base * Run.stat(&"imbalance_bored_soul_mult"), EPS)


func test_angry_raises_curse_weight() -> void:
	var base := Run.stat(&"curse_weight_mult")
	_add(hs.CONFESSOR, int(Run.stat(&"imbalance_threshold")) + 1)
	Hourglass.add_sand(1000.0, &"test")
	hs.tick(0.01)
	assert_eq(hs.imbalance(), hs.IMBALANCE_ANGRY)
	assert_almost_eq(Run.stat(&"curse_weight_mult"), base * Run.stat(&"imbalance_angry_curse_mult"), EPS)


func test_balance_restored_removes_modifier() -> void:
	var base := Run.stat(&"soul_sand_value")
	var n := int(Run.stat(&"imbalance_threshold")) + 1
	_add(hs.EXECUTIONER, n)
	Run.blood = 100
	hs.tick(0.01)
	_add(hs.CONFESSOR, n)
	Hourglass.add_sand(1000.0, &"test")
	hs.tick(0.01)
	assert_eq(hs.imbalance(), hs.IMBALANCE_NONE)
	assert_almost_eq(DemonShop.soul_price(), base, EPS)
	assert_signal_emitted_with_parameters(Events, "imbalance_changed", [hs.IMBALANCE_NONE])


func test_reset_reapplies_after_reset_life() -> void:
	var base := Run.stat(&"soul_sand_value")
	_add(hs.EXECUTIONER, int(Run.stat(&"imbalance_threshold")) + 1)
	hs.reset()
	assert_eq(hs.imbalance(), hs.IMBALANCE_BORED)
	assert_almost_eq(DemonShop.soul_price(), base * Run.stat(&"imbalance_bored_soul_mult"), EPS)
