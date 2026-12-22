# Sklep: jedna tabliczka resetu (`counter_reset`) – klik wymienia towary na półce; bez waluty zablokowana.
extends GutTest

const SCENE := preload("res://scenes/screens/shop/shop_screen.tscn")


func after_each() -> void:
	GameAPI.end_life(&"test")
	Meta.reset()


func test_reset_button_state_and_click() -> void:
	EventBus.disable_log()
	Meta.reset()
	GameAPI.start_life({"seed": 3})
	Run.blood = 0
	var s := SCENE.instantiate() as ShopScreen
	add_child_autofree(s)
	await wait_process_frames(3)
	assert_true(s._reset.disabled, "brak Krwi")
	Run.earn(&"blood", 5000, &"test")
	await wait_process_frames(3)
	assert_false(s._reset.disabled)
	var before := Run.counter.shelf.duplicate()
	s._reset.pressed.emit()
	assert_eq(Run.counter.resets, 1)
	assert_ne(Run.counter.shelf, before, "reset zmienia towary")


func test_frenzy_is_shown_and_asks_for_machine() -> void:
	EventBus.disable_log()
	Meta.reset()
	GameAPI.start_life({"seed": 3})
	Run.earn(&"blood", 5000, &"test")
	Run.machines.instances.clear()
	Run.counter.shelf.assign([&"crowd", &"frenzy"])
	var s := SCENE.instantiate() as ShopScreen
	add_child_autofree(s)
	await wait_process_frames(3)
	assert_eq(s._slots.size(), 2, "cała półka widoczna – towar z celem też")
	assert_eq(str(s._find("w:frenzy")["why"]), "no_machine")
	for id: StringName in [&"iron_maiden", &"key_chest"]:
		assert_not_null(Run.machines.build(id, true))
	s.refresh()
	s.buy("w:frenzy")
	assert_not_null(s._target, "kilka Maszyn – okienko wyboru")
	assert_eq(int(Run.counter.uses.get(&"frenzy", 0)), 0, "zakup dopiero po wyborze")
	var opts := s._target.find_children("Machine_*", "", true, false)
	assert_eq(opts.size(), 2)
	(opts[1] as BaseButton).pressed.emit()
	assert_eq(int(Run.counter.uses.get(&"frenzy", 0)), 1)
	assert_null(s._target, "po zakupie okienko znika")
