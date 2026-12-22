# Droga do poziomu na prawdziwym main.tscn (Grafik, 21.12.2026): start → wybór postaci (zawsze) → teczki → druk →
# pieczątka → życie; powroty bez zawieszenia stanu; po życiu plansze postaci i Kręgu, dopiero potem podsumowanie.
extends GutTest

const MAIN := preload("res://scenes/main/main.tscn")

var _main: Node


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	GameAPI.allow_locked = false
	Meta.reset()
	Settings.reset()
	Settings.persist = false
	Settings.reduce_motion = true
	Settings.tutorial_skip = true
	Settings.content_warning_seen = true
	Settings.intro_seen = true
	Save.enabled = false
	CharEnterFx.confirm_fx = false
	_main = MAIN.instantiate()
	add_child_autofree(_main)


func after_each() -> void:
	GameAPI.end_life(&"test")
	GameAPI.pending_unlocks.clear()
	GameAPI.pending_circles.clear()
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


func test_full_path_starts_chosen_level() -> void:
	assert_eq(_router().current(), &"main_menu")
	_do("next_life")
	assert_eq(_router().current(), &"character_select", "także na świeżym koncie")
	(_top() as CharacterSelectScreen)._begin()
	assert_eq(_router().current(), &"level_select")
	var s := _top() as LevelSelectScreen
	assert_eq(s._cases.size(), 9)
	s._open_circle(1, false)
	s._confirm()
	s._confirm()  # drugi Enter
	assert_false(Run.is_alive, "życie dopiero po pieczątce")
	await wait_until(func() -> bool: return Run.is_alive, 5.0)
	assert_true(Run.is_alive)
	assert_eq([Run.circle, _router().current()], [1, &"cellar"])
	await wait_seconds(1.0)
	assert_null(get_tree().root.get_node_or_null("LevelEnterStamp"))


func test_back_from_folders_and_from_characters() -> void:
	_do("next_life")
	(_top() as CharacterSelectScreen)._begin()
	(_top() as LevelSelectScreen)._back()
	assert_eq(_router().current(), &"character_select")
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	_main._unhandled_input(esc)
	assert_eq(_router().current(), &"main_menu")
	assert_true(GameAPI.main_menu_open, "logika wraca do stanu menu")
	_do("next_life")
	assert_eq(_router().current(), &"character_select")


func test_unlock_boards_before_summary() -> void:
	_do("next_life")
	Meta.characters_unlocked = [&"condemned", &"butcher"] as Array[StringName]
	Meta.circle_unlocked = 2
	_do("begin_life", {"circle": 1, "level": 1})
	Run.end_reason = &"test"
	GameAPI.end_life(&"test")
	GameAPI.pending_unlocks = [&"butcher"] as Array[StringName]
	GameAPI.pending_circles = [2] as Array[int]
	GameAPI.between_screen = GameAPI.SCREEN_CHARACTER_UNLOCK
	_router().back_to_base()
	_main._on_life_settled(GameAPI.last_summary)
	assert_eq(_router().current(), &"character_unlock")
	var u := _top() as CharacterUnlockScreen
	u._art.skip()
	u._continue()
	assert_eq(_router().current(), &"circle_unlock")
	var c := _top() as CircleUnlockScreen
	assert_eq(int(c.args.get("circle", 0)), 2)
	c._art.skip()
	c._continue()
	assert_eq(_router().current(), &"life_summary")
	_do("next_life")
	assert_eq(str((_top() as CharacterSelectScreen)._cur().get("id", "")), "butcher", "nowa postać zaznaczona")
