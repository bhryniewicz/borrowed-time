# Znaki ukończeń na karcie postaci (CharMarksRow): komplet tekstur, dwa stany z `set_marks`, brak dymków, rząd na środku
# druku i w papierze.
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


func test_row_centered_on_print() -> void:
	var body := Control.new()
	add_child_autofree(body)
	CharInfoBody.fill(body, {"id": "butcher", "marks": CharMarksRow.demo(&"butcher")})
	var row := body.get_node("Marks") as CharMarksRow
	assert_almost_eq(row.position.x + row.size.x * 0.5, CharInfoBody.HEAD.get_center().x, 0.5)
	assert_gte(row.position.x, CharInfoBody.X)
	assert_lte(row.position.y + row.size.y, CharInfoBody.H - 28.0, "nad oderwanym brzegiem")
