# Znaki ukończeń na karcie postaci (CharMarksRow): komplet tekstur i tekstów, stany z `set_marks`, dymek, brak wyjścia
# poza papier.
extends GutTest

const STATES: Array[StringName] = [CharMarksRow.OFF, CharMarksRow.ON, CharMarksRow.BLOOD]


func after_each() -> void:
	CharMarksRow.hide_all = CharMarksRow.HIDE_ALL
	TranslationServer.set_locale("en")


func _row(marks: Array) -> CharMarksRow:
	var row := CharMarksRow.new()
	row.set_marks(marks)
	add_child_autofree(row)
	return row


func _tip_texts(row: CharMarksRow) -> Array:
	return row._tip.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func test_every_mark_has_textures_and_texts() -> void:
	for id in CharMarksRow.IDS:
		for st in STATES:
			assert_true(UiAssets.has_file(StringName("char_mark_%s_%s" % [id, st])), "%s %s" % [id, st])
		for locale: String in ["pl", "en"]:
			TranslationServer.set_locale(locale)
			for suffix: String in ["", "_DESC"]:
				var key := "UI_CS_MARK_%s%s" % [String(id).to_upper(), suffix]
				assert_ne(tr(key), key)


func test_unknown_and_missing_marks_are_black() -> void:
	var row := _row([{"id": "skull", "state": "on"}, {"id": "eye", "state": "zzz"}])
	assert_eq(row.state_of(&"skull"), CharMarksRow.ON)
	assert_eq(row.state_of(&"eye"), CharMarksRow.OFF)
	assert_eq(row.state_of(&"crown"), CharMarksRow.OFF)
	var skull := row.get_node("Mark_skull") as TextureRect
	assert_eq(skull.texture, UiAssets.texture(&"char_mark_skull_on"))
	row.set_marks([])
	assert_eq((row.get_node("Mark_skull") as TextureRect).texture, UiAssets.texture(&"char_mark_skull_off"))


func test_tip_name_condition_and_hidden_variant() -> void:
	var row := _row([{"id": "gate", "state": "on"}])
	var skull := row.get_node("Mark_skull") as Control
	skull.mouse_entered.emit()
	assert_has(_tip_texts(row), tr("UI_CS_MARK_SKULL_DESC"))
	skull.mouse_exited.emit()
	assert_null(row._tip)
	CharMarksRow.hide_all = true
	skull.mouse_entered.emit()
	assert_does_not_have(_tip_texts(row), tr("UI_CS_MARK_SKULL_DESC"))
	assert_has(_tip_texts(row), tr("UI_CS_MARK_HIDDEN"))
	(row.get_node("Mark_gate") as Control).mouse_entered.emit()
	assert_has(_tip_texts(row), tr("UI_CS_MARK_GATE_DESC"), "zdobyty zawsze jawny")


func test_card_has_marks_inside_paper() -> void:
	var body := Control.new()
	add_child_autofree(body)
	CharInfoBody.fill(body, {"id": "butcher", "marks": CharMarksRow.demo(&"butcher")})
	var row := body.get_node("Marks") as CharMarksRow
	assert_eq(row.state_of(&"axe"), CharMarksRow.ON)
	assert_gte(row.position.x, 28.0)
	assert_lte(row.position.x + row.size.x, 580.0, "w polu druku")
	assert_lte(row.position.y + row.size.y, CharInfoBody.H - 28.0, "nad oderwanym brzegiem")
