# Droga do gry na prawdziwym main.tscn: start → wybór postaci → życie; powroty bez zawieszenia stanu;
# po życiu plansza postaci, dopiero potem podsumowanie.
extends GutTest

const MAIN := preload("res://scenes/main/main.tscn")

var _main: Node


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	GameAPI.allow_locked = false
	Meta.reset()
	Meta.tutorial_asked = true  # droga bez pytania o samouczek
	Settings.reset()
	Settings.persist = false
	Settings.reduce_motion = true
	Save.enabled = false
	CharEnterFx.confirm_fx = false
	_main = MAIN.instantiate()
	add_child_autofree(_main)


func after_each() -> void:
	GameAPI.end_life(&"test")
	GameAPI.pending_unlocks.clear()
	GameAPI.between_screen = &""
	GameAPI.main_menu_open = false
	Meta.reset()
	CharEnterFx.confirm_fx = true
	Save.enabled = true
	Settings.reset()


func _router() -> ScreenRouter:
	return _main.get(&"router")


func _top() -> Node:
	return _router()._stack.back()["node"]


func _do(id: String, params: Dictionary = {}) -> void:
	assert_true(bool(GameAPI.decide({"id": id, "params": params}).get("ok", false)), id)


func test_new_game_goes_straight_to_characters() -> void:
	_do("next_life")
	assert_eq(_router().current(), &"character_select")
	(_top() as CharacterSelectScreen)._begin()
	assert_true(Run.is_alive)
	assert_eq(_router().current(), &"cellar")


func test_back_from_characters() -> void:
	_do("next_life")
	assert_eq(_router().current(), &"character_select")
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	_main._unhandled_input(esc)
	assert_eq(_router().current(), &"main_menu", "wstecz z postaci")
	assert_true(GameAPI.main_menu_open)
	_do("next_life")
	assert_eq(_router().current(), &"character_select")


func test_unlock_board_before_summary() -> void:
	_do("next_life")
	Meta.characters_unlocked = [&"condemned", &"butcher"] as Array[StringName]
	_do("begin_life")
	Run.end_reason = &"test"
	GameAPI.end_life(&"test")
	GameAPI.pending_unlocks = [&"butcher"] as Array[StringName]
	GameAPI.between_screen = GameAPI.SCREEN_CHARACTER_UNLOCK
	_router().back_to_base()
	_main._on_life_settled(GameAPI.last_summary)
	assert_eq(_router().current(), &"character_unlock")
	var u := _top() as CharacterUnlockScreen
	u._art.skip()
	u._continue()
	assert_eq(_router().current(), &"life_summary")
	_do("next_life")
	assert_eq(str((_top() as CharacterSelectScreen)._cur().get("id", "")), "butcher", "nowa postać zaznaczona")
