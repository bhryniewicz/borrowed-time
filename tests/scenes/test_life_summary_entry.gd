# Wejście podsumowania życia (Grafik, 21.12.2026): przyciski nie łapią kliknięć, dopóki ich nie widać; klik oraz
# `ui_accept` / `ui_cancel` pomijają wejście i niczego nie wybierają.
extends GutTest

const SCENE := preload("res://scenes/screens/life_summary/life_summary.tscn")


func before_each() -> void:
	GameAPI.end_life(&"test")
	GameAPI.between_screen = &""
	Settings.set_value(&"reduce_motion", false)


func after_each() -> void:
	GameAPI.pending_unlocks.clear()
	GameAPI.between_screen = &""


func _screen(extra := {}) -> LifeSummaryScreen:
	var s: LifeSummaryScreen = SCENE.instantiate()
	var sum := {"life": 1, "reason": "sand_out", "time_s": 60.0, "scar_rows": []}
	sum.merge(extra, true)
	s.setup(sum)
	add_child_autofree(s)
	return s


func _action(id: StringName) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = id
	e.pressed = true
	return e


func test_buttons_ignore_mouse_until_shown() -> void:
	var s := _screen()
	assert_true(s.busy())
	assert_eq(s._begin_btn.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_gt(s._begin_btn.size.x, 0.0, "prostokąt dla samouczka zostaje")
	s._finish_all()
	assert_eq(s._begin_btn.mouse_filter, Control.MOUSE_FILTER_STOP)
	assert_eq(s._art.modulate.a, 1.0)


func test_actions_skip_entry() -> void:
	for id: StringName in [&"ui_accept", &"ui_cancel"]:
		var s := _screen()
		s._unhandled_input(_action(id))
		assert_false(s.busy(), "%s – od razu gotowy ekran" % id)


func test_entry_waits_for_character_unlock() -> void:
	var had := Meta.characters_unlocked.duplicate()
	if not had.has(&"butcher"):
		Meta.characters_unlocked.append(&"butcher")
	GameAPI.pending_unlocks.assign([&"butcher"])  # bez oczekującej postaci GameAPI samo schodzi z planszy
	GameAPI.between_screen = GameAPI.SCREEN_CHARACTER_UNLOCK
	var s := _screen()
	s._unhandled_input(_action(&"ui_accept"))
	assert_true(s.busy(), "pod planszą odblokowania wejście czeka")
	Meta.characters_unlocked.assign(had)
	GameAPI.pending_unlocks.clear()
	GameAPI.between_screen = &""
	s._try_enter()
	s._unhandled_input(_action(&"ui_accept"))
	assert_false(s.busy())


func test_begin_has_no_life_number() -> void:
	var s := _screen()
	assert_eq(s._begin_btn.text, tr("UI_BEGIN"))
	assert_ne(s._begin_btn.text, "UI_BEGIN", "klucz ma tekst")


func test_stamp_only_after_win() -> void:
	assert_null(_screen()._sheet._stamp, "przegrana – bez pieczątki")
	assert_null(_screen({"won": false})._sheet._stamp)
	assert_not_null(_screen({"won": true, "reason": "game_won"})._sheet._stamp, "wygrana – pieczątka")
