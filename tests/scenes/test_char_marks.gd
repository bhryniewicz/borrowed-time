# Rząd sześciu znaków postaci (CharMarksRow; od 25.12.2026 karta pokazuje zamiast niego CharDoneBadge): komplet
# tekstur, dwa stany z `set_marks`, brak dymków.
extends GutTest


func _row(marks: Array) -> CharMarksRow:
	var row := CharMarksRow.new()
	row.set_marks(marks)
	add_child_autofree(row)
	return row


func test_six_marks_with_textures() -> void:
	assert_eq(CharMarksRow.IDS.size(), 6)
	for id in CharMarksRow.IDS:
		for st: StringName in [CharMarksRow.OFF, CharMarksRow.MASTER]:
			assert_true(UiAssets.has_file(StringName("char_mark_%s_%s" % [id, st])), "%s %s" % [id, st])


func test_only_two_states() -> void:
	var row := _row([{"id": "skull", "state": "blood"}, {"id": "gate", "state": "on"}])
	assert_eq(row.state_of(&"skull"), CharMarksRow.MASTER)
	assert_eq(row.state_of(&"gate"), CharMarksRow.OFF, "stanu pośredniego nie ma")
	assert_eq(row.state_of(&"crown"), CharMarksRow.OFF)
	var skull := row.get_node("Mark_skull") as TextureRect
	assert_eq(skull.texture, UiAssets.texture(&"char_mark_skull_blood"))
	row.set_marks([])
	assert_eq((row.get_node("Mark_skull") as TextureRect).texture, UiAssets.texture(&"char_mark_skull_off"))


func test_marks_ignore_cursor() -> void:
	for t: Control in _row(CharMarksRow.demo(&"butcher")).get_children():
		assert_eq(t.mouse_filter, Control.MOUSE_FILTER_IGNORE)
		assert_eq(t.tooltip_text, "")


func test_demo_layouts() -> void:
	var counts := {&"condemned": 0, &"butcher": 2, &"penitent": 6, &"gambler": 4, &"clockmaker": 3}
	for id: StringName in counts:
		var row := _row(CharMarksRow.demo(id))
		var won := CharMarksRow.IDS.filter(func(m: StringName) -> bool: return row.state_of(m) == CharMarksRow.MASTER)
		assert_eq(won.size(), counts[id], String(id))
