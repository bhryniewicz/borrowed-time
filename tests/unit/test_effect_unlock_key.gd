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


func test_unlocks_key_permanently() -> void:
	var e := UnlockKey.new()
	e.key_id = &"chapel"
	assert_false(e.is_redundant())
	assert_true(e.apply(Run, &"card:k"))
	assert_true(Meta.has_key(&"chapel"))
	assert_signal_emitted_with_parameters(Events, "key_unlocked", [&"chapel"])
	assert_true(e.is_redundant())
	LifeSystem.start_new_life()
	assert_true(Meta.has_key(&"chapel"))


func test_empty_key_invalid() -> void:
	var e := UnlockKey.new()
	assert_eq(e._validate().size(), 1)
	assert_false(e.apply(Run, &"card:k"))


func test_unknown_room_key_invalid() -> void:
	var e := UnlockKey.new()
	e.key_id = &"no_such_room"
	assert_string_contains("\n".join(e._validate()), "nie otwiera")
	e.key_id = &"trial_room"
	assert_eq(e._validate().size(), 0)
