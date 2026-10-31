extends GutTest

const M4 := preload("res://tests/fixtures/m4_cards.gd")
const EPS := 0.0001

var es: Node
var _meta: Dictionary


func before_each() -> void:
	es = M4.envelopes(self)
	_meta = M4.reset(es)
	watch_signals(Events)


func after_each() -> void:
	M4.restore(es, _meta)


func test_adds_and_removes_sand() -> void:
	var sand := Hourglass.sand
	assert_true(M4.add_sand(45.0).apply(Run, &"card:x"))
	assert_almost_eq(Hourglass.sand, sand + 45.0, EPS)
	assert_true(M4.add_sand(-30.0).apply(Run, &"card:x"))
	assert_almost_eq(Hourglass.sand, sand + 15.0, EPS)


func test_negative_can_end_life() -> void:
	M4.add_sand(-100000.0).apply(Run, &"card:x")
	assert_true(Hourglass.is_life_over())
	assert_signal_emitted(Events, "life_ended")
	assert_false(M4.add_sand(45.0).apply(Run, &"card:x"), "po koncu zycia nic")


func test_zero_amount_invalid() -> void:
	assert_eq(M4.add_sand(0.0)._validate().size(), 1)
	assert_eq(M4.add_sand(10.0)._validate().size(), 0)
