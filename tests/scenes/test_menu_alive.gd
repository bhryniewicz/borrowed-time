extends GutTest
# Ożywione tło menu (1.01.2027): ruch tylko w menu głównym; „Ogranicz ruch” = obraz bez materiału, jak plik;
# ruch narasta od zera i nie rusza oryginału.


func before_each() -> void:
	Settings.reset()


func after_each() -> void:
	Settings.reset()


func _backdrop(alive: bool) -> MenuBackdrop:
	var b := MenuBackdrop.new()
	b.alive = alive
	add_child_autofree(b)
	return b


func _art(b: MenuBackdrop) -> TextureRect:
	return b.get_node(^"Graveyard") as TextureRect


func test_still_by_default() -> void:
	var b := _backdrop(false)
	assert_false(b.is_processing())
	assert_null(_art(b).material)


func test_moves_from_rest() -> void:
	var b := _backdrop(true)
	b._process(0.001)
	var m := _art(b).material as ShaderMaterial
	assert_not_null(m)
	assert_lt(float(m.get_shader_parameter(&"amount")), 0.01, "start od nieruchomego obrazu")
	b._process(60.0)
	assert_eq(float(m.get_shader_parameter(&"amount")), 1.0)
	assert_between(float(m.get_shader_parameter(&"loop")), 0.0, 1.0)
	for k: StringName in [&"depth_map", &"sway_map", &"light_map", &"fog", &"plate", &"parts"]:
		assert_not_null(m.get_shader_parameter(k), k)


func test_reduce_motion_is_plain_picture() -> void:
	var b := _backdrop(true)
	b._process(5.0)
	Settings.reduce_motion = true
	b._process(0.1)
	assert_null(_art(b).material)
	assert_false((_art(b).get_node(^"Embers") as Control).visible)
	assert_eq(_art(b).texture, UiAssets.texture(MenuBackdrop.STILL))


func test_lamps_are_gold_and_flags_stay_red() -> void:
	var im := UiAssets.texture(MenuBackdrop.STILL).get_image()
	for f in MenuBackdrop.FLAMES:
		var c := im.get_pixel(int(f.x), int(f.y) + 5)
		assert_gt(c.g - c.b, 0.1, "świeca %d złota" % int(f.x))
	var flag := im.get_pixel(826, 380)
	assert_gt(flag.r - flag.g, 0.12, "chorągiew czerwona")


func test_events_come_and_go() -> void:
	var keep := MenuBackdrop._clock
	for key: String in ["gust", "blink", "sheet", "sheet_2"]:
		var a: Array = DB.balance.get_value("ui.menu_anim." + key)
		MenuBackdrop._clock = float(a[2]) + float(a[1]) * 0.5
		assert_almost_eq(MenuBackdrop._event(key), 0.5, 0.01, key)
		MenuBackdrop._clock = float(a[2]) + float(a[1]) + 0.1
		assert_eq(MenuBackdrop._event(key), -1.0, key)
	MenuBackdrop._clock = keep


func test_embers_stay_off_the_menu_text() -> void:
	var q := MenuBackdrop._quiet()
	assert_true(q.encloses(Rect2(820, 404, 280, 420)), "strefa napisów: %s" % q)


func test_wheel_ticks_and_rests_between() -> void:
	var keep := MenuBackdrop._clock
	var a: Array = DB.balance.get_value("ui.menu_anim.ring_tick")
	MenuBackdrop._clock = float(a[0]) * 3.9
	var rest := MenuBackdrop._tick().x
	MenuBackdrop._clock = float(a[0]) * 3.99
	assert_almost_eq(MenuBackdrop._tick().x, rest, 0.001, "między tyknięciami stoi")
	MenuBackdrop._clock = float(a[0]) * 4.9
	assert_almost_eq(MenuBackdrop._tick().x - rest, float(a[1]), 0.001, "jedno tyknięcie")
	var turns := float(DB.balance.get_value("ui.menu_anim.loop_s")) / float(a[0]) * float(a[1]) / 360.0
	assert_almost_eq(turns, roundf(turns), 0.001, "pętla bez szwu")
	MenuBackdrop._clock = keep


func test_clerks_work_and_come_back_to_rest() -> void:
	var keep := MenuBackdrop._clock
	var moves: Dictionary = DB.balance.get_value("ui.menu_anim.moves")
	for part in MenuBackdrop.PARTS:
		if part.id == &"ring":
			continue
		assert_true(moves.has(String(part.id)), "%s ma gest" % part.id)
		var m: Dictionary = moves[String(part.id)]
		var keys: Array = m.keys
		assert_lt(float(keys[-1][0]), float(m.every), "%s: gest mieści się w okresie" % part.id)
		MenuBackdrop._clock = float(m.at) + float(keys[0][0])
		assert_gt(MenuBackdrop._move(part.id).length(), 1.0, "%s się rusza" % part.id)
		MenuBackdrop._clock = float(m.at) + float(keys[-1][0]) + 0.05
		assert_almost_eq(MenuBackdrop._move(part.id).length(), 0.0, 0.001, "%s wraca do spoczynku" % part.id)
	MenuBackdrop._clock = keep
