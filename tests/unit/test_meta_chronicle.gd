# Meta (M4): Kronika, schematy, klucze; to_dict / from_dict pod Save (M5).
extends GutTest

var _meta: Dictionary


func before_each() -> void:
	_meta = Meta.to_dict()
	Meta.reset()
	watch_signals(Events)


func after_each() -> void:
	Meta.from_dict(_meta)


func test_record_card_unique() -> void:
	assert_true(Meta.record_card(&"a"))
	assert_false(Meta.record_card(&"a"))
	assert_true(Meta.record_card(&"b"))
	assert_eq(Meta.chronicle, [&"a", &"b"] as Array[StringName])
	assert_signal_emit_count(Events, "chronicle_changed", 2)


func test_unlock_schematic_and_key_once() -> void:
	assert_true(Meta.unlock_schematic(&"s"))
	assert_false(Meta.unlock_schematic(&"s"))
	assert_true(Meta.add_key(&"k"))
	assert_false(Meta.add_key(&"k"))
	assert_true(Meta.has_schematic(&"s"))
	assert_true(Meta.has_key(&"k"))
	assert_signal_emitted_with_parameters(Events, "schematic_unlocked", [&"s"])
	assert_signal_emitted_with_parameters(Events, "key_unlocked", [&"k"])


func test_dict_round_trip() -> void:
	Meta.scars = 7
	Meta.lives = 2
	Meta.unlock_schematic(&"s")
	Meta.add_key(&"k")
	Meta.record_card(&"c")
	var d := Meta.to_dict()
	var json := JSON.parse_string(JSON.stringify(d)) as Dictionary
	Meta.reset()
	assert_eq(Meta.chronicle.size(), 0)
	Meta.from_dict(json)
	assert_eq(Meta.scars, 7)
	assert_eq(Meta.lives, 2)
	assert_eq(Meta.schematics, [&"s"] as Array[StringName])
	assert_eq(Meta.keys, [&"k"] as Array[StringName])
	assert_eq(Meta.chronicle, [&"c"] as Array[StringName])
