extends GutTest

const M4 := preload("res://tests/fixtures/m4_cards.gd")

var es: Node
var _meta: Dictionary


func before_each() -> void:
	es = M4.envelopes(self)
	_meta = M4.reset(es)
	watch_signals(Events)


func after_each() -> void:
	M4.restore(es, _meta)


func test_gives_parts() -> void:
	var e := AddParts.new()
	e.part = DB.part(&"chain")
	e.count = 2
	var before := Run.part_count(&"chain")
	assert_true(e.apply(Run, &"card:x"))
	assert_eq(Run.part_count(&"chain"), before + 2)
	assert_signal_emitted(Events, "parts_changed")


func test_without_part_invalid_and_noop() -> void:
	var e := AddParts.new()
	assert_eq(e._validate().size(), 1)
	assert_false(e.apply(Run, &"card:x"))
