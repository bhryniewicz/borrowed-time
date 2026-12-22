# Sklep: jedna tabliczka resetu (`counter_reset`) – pełna półka = zablokowana z powodem, po zakupie klik odnawia ofertę.
extends GutTest

const SCENE := preload("res://scenes/screens/shop/shop_screen.tscn")


func after_each() -> void:
	GameAPI.end_life(&"test")
	Meta.reset()


func _buy_any() -> bool:
	for id: String in ShopScreen.WARES:
		if bool(GameAPI.decide({"id": "buy_counter", "params": {"item": id}}).get("ok", false)) \
				and bool(Run.counter.can_reset()["ok"]):
			return true
	return false


func test_reset_button_state_and_click() -> void:
	EventBus.disable_log()
	Meta.reset()
	GameAPI.start_life({"seed": 3})
	Run.earn(&"blood", 5000, &"test")
	Run.earn(&"souls", 5000, &"test")
	var s := SCENE.instantiate() as ShopScreen
	add_child_autofree(s)
	await wait_process_frames(3)
	assert_true(s._reset.disabled, "pełna półka")
	assert_true(_buy_any(), "zakup zużywa ofertę")
	await wait_process_frames(3)
	assert_false(s._reset.disabled)
	s._reset.pressed.emit()
	assert_eq(Run.counter.resets, 1)
	assert_true(s._reset.disabled, "po resecie półka znów pełna")
