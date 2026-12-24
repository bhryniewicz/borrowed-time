# Droga do gry na prawdziwym main.tscn: start → wybór postaci → życie; teczki (poza drogą, `back_to_levels`) → druk →
# pieczątka → wybór postaci;
# powroty bez zawieszenia stanu; po życiu plansza postaci, dopiero potem podsumowanie.
extends GutTest

const MAIN := preload("res://scenes/main/main.tscn")
const SAMPLE := preload("res://tests/fixtures/levels_sample.gd")

var _main: Node


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	GameAPI.allow_locked = false
	Meta.reset()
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
	GameAPI.chosen_level = {}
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
	assert_eq(_router().current(), &"character_select", "bez teczek")
	(_top() as CharacterSelectScreen)._begin()
	assert_true(Run.is_alive)
	assert_eq(_router().current(), &"cellar")


## Teczki: z wyboru postaci (`back_to_levels`).
func _open_levels() -> void:
	_do("next_life")
	_do("back_to_levels")


func test_full_path_starts_chosen_level() -> void:
	assert_eq(_router().current(), &"main_menu")
	_open_levels()
	assert_eq(_router().current(), &"level_select")
	var s := _top() as LevelSelectScreen
	assert_eq(s._cases.size(), 9)
	assert_null(s.find_child("Back", true, false), "bez przycisków")
	s._open_circle(1, false)
	assert_eq(s.forms().size(), 3)
	_click(s.form(1), true)
	assert_false(s._sent, "drugi klik podwójnego kliknięcia teczki nie startuje")
	_click(s.form(2))
	_click(s.form(2))
	assert_eq(_router().current(), &"level_select", "postać dopiero po pieczątce")
	await wait_until(func() -> bool: return _router().current() == &"character_select", 5.0)
	assert_eq(_router().current(), &"character_select", "także na świeżym koncie")
	await wait_seconds(1.0)
	assert_null(get_tree().root.get_node_or_null("LevelEnterStamp"))
	assert_false(Run.is_alive, "życie dopiero po wyborze postaci")
	(_top() as CharacterSelectScreen)._begin()
	assert_true(Run.is_alive)
	assert_eq([Run.circle, Run.level, _router().current()], [1, 2, &"cellar"], "poziom z druku, choć 1. nie był zaliczony")


func _click(c: Control, double := false) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.double_click = double
	c._gui_input(e)


func _sample(closed: Array) -> LevelSelectScreen:
	var s := (load("res://scenes/screens/level_select/level_select.tscn") as PackedScene).instantiate() \
		as LevelSelectScreen
	s.setup({"levels": SAMPLE.make(1, closed)})
	add_child_autofree(s)
	return s


func test_orders_keys() -> void:
	var s := _sample([1])
	watch_signals(s)
	_act(s, &"ui_accept")
	_act(s, &"ui_accept")
	assert_eq([s.circle, s.level], [2, 2], "z klawiatury wskazany pierwszy niezamknięty")
	assert_not_null(s.form(1).find_child("Stamp", true, false))
	assert_null(s.form(2).find_child("Stamp", true, false))
	var texts := s.form(1).find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_does_not_have(texts, "14:32", "druk bez rekordu czasu")
	assert_has(texts, tr("UI_LEVEL_ORDER_FMT").format({"circle": 2, "level": 1}))
	for f in s.forms():
		assert_true(f.photo.visible, "druk od razu wypełniony")
	_act(s, &"ui_right")
	assert_eq(s.level, 3)
	assert_signal_not_emitted(s, "chosen")
	_act(s, &"ui_accept")
	_act(s, &"ui_accept")
	assert_signal_emit_count(s, "chosen", 1)


func _act(s: LevelSelectScreen, action: StringName) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	s._input(e)


func test_back_from_characters_and_from_folders() -> void:
	_do("next_life")
	assert_eq(_router().current(), &"character_select")
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	_main._unhandled_input(esc)
	assert_eq(_router().current(), &"main_menu", "wstecz z postaci")
	assert_true(GameAPI.main_menu_open)
	_open_levels()
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_LEVEL_SELECT)
	(_top() as LevelSelectScreen)._back()
	assert_eq(_router().current(), &"main_menu")
	assert_true(GameAPI.main_menu_open, "logika wraca do stanu menu")
	_do("next_life")
	assert_eq(_router().current(), &"character_select")


func test_unlock_board_before_summary() -> void:
	_do("next_life")
	Meta.characters_unlocked = [&"condemned", &"butcher"] as Array[StringName]
	_do("begin_life", {"circle": 1, "level": 1})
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
	_open_levels()
	(_top() as LevelSelectScreen)._back()
	assert_eq(_router().current(), &"life_summary", "wstecz z teczek po życiu")
	assert_eq(str(GameAPI.snapshot()["screen"]), "life_summary", "logika też wraca do raportu")
	_do("next_life")
	assert_eq(str((_top() as CharacterSelectScreen)._cur().get("id", "")), "butcher", "nowa postać zaznaczona")
