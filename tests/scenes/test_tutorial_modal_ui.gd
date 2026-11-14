# Samouczek modalny (D240, 14.11.2026): TutorialModal bez pełnej gry.
# - krok z celem: dziura = prostokąt celu + margines, okno nie nachodzi na dziurę (przeciwna strona ekranu),
# - krok bez celu / cel nieznaleziony: całe przyciemnione, okno na środku,
# - licznik `i/n`, ostatni krok – ROZUMIEM, pisanie: pierwszy DALEJ tylko dopisuje tekst,
# - `tutorial_closed` chowa okno; przyciemnienie łapie mysz (STOP).
extends GutTest

var _modal: TutorialModal
var _target: Control


func before_each() -> void:
	Settings.set(&"persist", false)
	_target = Control.new()
	_target.position = Vector2(120, 80)
	_target.size = Vector2(200, 120)
	TutorialHint.tag(_target, "test_target")
	add_child_autofree(_target)
	_modal = TutorialModal.new()
	add_child_autofree(_modal)
	await get_tree().process_frame


func after_each() -> void:
	Settings.set_value(&"reduce_motion", false)


func _step(target: String, index := 0, count := 3) -> Dictionary:
	return {"flag": "TEST", "index": index, "count": count, "key": "UI_TUT_NEXT", "args": {},
		"hint_target": target, "target": ""}


func test_hole_around_target_and_window_opposite() -> void:
	Settings.set_value(&"reduce_motion", true)
	_modal.show_step(_step("test_target"))
	await get_tree().process_frame
	assert_true(_modal.visible)
	var h := _modal.hole()
	assert_true(h.has_area(), "jest dziura wokół celu")
	assert_true(h.encloses(_target.get_global_rect()), "dziura obejmuje cel")
	assert_false(_modal.window_rect().intersects(h), "okno nie zasłania celu")
	assert_gt(_modal.window_rect().get_center().y, h.get_center().y, "cel u góry → okno niżej")


func test_no_target_centered() -> void:
	_modal.show_step(_step(""))
	await get_tree().process_frame
	assert_false(_modal.hole().has_area(), "bez celu – całe przyciemnione")
	var vp := _modal.get_viewport().get_visible_rect().size
	assert_almost_eq(_modal.window_rect().get_center().x, vp.x / 2.0, 1.0, "okno na środku")
	_modal.show_step(_step("no_such_target"))
	await get_tree().process_frame
	assert_false(_modal.hole().has_area(), "cel nieznaleziony – jak bez celu")


func test_counter_and_last_button() -> void:
	_modal.show_step(_step("", 1, 5))
	var labels := _modal.find_children("*", "Label", true, false)
	var texts: Array = labels.map(func(l: Label) -> String: return l.text)
	assert_has(texts, "2/5", "licznik kroków")
	var btn := _modal.find_children("*", "Button", true, false)[0] as Button
	assert_eq(btn.text, tr("UI_TUT_NEXT"))
	_modal.show_step(_step("", 4, 5))
	assert_eq(btn.text, tr("UI_TUT_DONE"), "ostatni krok – ROZUMIEM")


func test_first_click_finishes_typing() -> void:
	Settings.set_value(&"reduce_motion", false)
	_modal.show_step(_step(""))
	var line: Label = null
	for l: Label in _modal.find_children("*", "Label", true, false):
		if l.theme_type_variation == &"LabelBody":
			line = l
	assert_not_null(line)
	assert_eq(line.visible_characters, 0, "tekst pisany od zera")
	_modal.call(&"_on_next")
	assert_eq(line.visible_characters, -1, "pierwszy DALEJ tylko dopisuje do końca")


func test_closed_hides_and_dim_blocks_mouse() -> void:
	_modal.show_step(_step("test_target"))
	var block := _modal.get_child(0) as Control
	assert_eq(block.mouse_filter, Control.MOUSE_FILTER_STOP, "reszta ekranu zablokowana")
	if EventBus.has_signal(&"tutorial_closed"):
		EventBus.emit_signal(&"tutorial_closed", {"flag": "TEST", "count": 3})
	else:
		_modal.close()
	assert_false(_modal.visible)
