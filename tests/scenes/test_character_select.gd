# Wybór postaci „Szereg skazańców” (Grafik, 18.12.2026): strzałki przesuwają karuzelę, klik w postać z boku ją
# wybiera, zablokowana nie startuje życia, start woła `begin_life {character}`; snapshot postaci ma moc klasy.
extends GutTest

const SCENE := preload("res://scenes/screens/character_select/character_select.tscn")
const EventRecorder := preload("res://tests/fixtures/event_recorder.gd")


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	GameAPI.allow_locked = false
	Meta.reset()
	Meta.lives_played = 2
	Meta.characters_unlocked = [&"condemned", &"butcher", &"penitent"] as Array[StringName]
	Settings.set_value(&"reduce_motion", true)  # natychmiastowe przejście (bez czekania na tween)


func after_each() -> void:
	GameAPI.end_life(&"test")
	Meta.reset()
	Settings.set_value(&"reduce_motion", false)


func _screen(selected: String) -> CharacterSelectScreen:
	var s: CharacterSelectScreen = SCENE.instantiate()
	s.setup({"selected": selected})
	add_child_autofree(s)
	return s


func _id(s: CharacterSelectScreen) -> String:
	return str(s._cur().get("id", ""))


func _key(s: CharacterSelectScreen, k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	s._input(e)


func test_snapshot_has_class_power_for_every_character() -> void:
	for c: Dictionary in GameAPI.snapshot()["characters"]:
		var cp: Dictionary = c.get("class_power", {})
		assert_false(cp.is_empty(), "moc klasy: %s" % c["id"])
		assert_gt(int(cp.get("max", 0)), 0)
		assert_ne(str(cp.get("effect", "")), "")


func test_arrows_change_selection_with_wrap() -> void:
	var s := _screen("condemned")
	assert_eq(_id(s), "condemned")
	_key(s, KEY_RIGHT)
	assert_eq(_id(s), "butcher", "→ następna postać")
	_key(s, KEY_D)
	assert_eq(_id(s), "penitent", "D też w prawo")
	_key(s, KEY_LEFT)
	_key(s, KEY_A)
	assert_eq(_id(s), "condemned")
	_key(s, KEY_LEFT)
	assert_eq(_id(s), "clockmaker", "← z pierwszej – ostatnia (karuzela)")
	(s.get_node("ArrowRight") as Button).pressed.emit()
	assert_eq(_id(s), "condemned", "strzałka na ekranie")
	# wybrana stoi na środku, sąsiedzi po bokach
	var hero: Control = s._figs[s._sel].art
	assert_almost_eq(hero.position.x + hero.size.x * 0.5, CharacterSelectScreen.CENTER_X, 0.5)


func test_click_on_side_figure_selects_it() -> void:
	var s := _screen("condemned")
	var right: Control = s._figs[1].art  # Rzeźnik – miejsce po prawej
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = right.position + right.size * 0.5
	s._on_row_input(e)
	assert_eq(_id(s), "butcher")


func test_light_color_follows_start_machine_family() -> void:
	var s := _screen("butcher")
	var chars := s._chars
	var fam := {}
	for c: Dictionary in chars:
		fam[c["id"]] = CharacterSelectScreen.light_family(c)
	assert_eq(fam["butcher"], &"verdict")
	assert_eq(fam["penitent"], &"penance")
	assert_eq(fam["condemned"], &"trial")
	assert_eq(s._light.outer, Pal.ALARM, "Rzeźnik – czerwony snop")
	_key(s, KEY_RIGHT)
	assert_eq(s._light.outer, Pal.GRACE_DARK, "Pokutnik – zielony snop")
	_key(s, KEY_RIGHT)
	assert_eq(_id(s), "gambler")
	assert_eq(s._light.outer, Pal.ASH_LIGHT, "zablokowana – szary snop")


func test_locked_does_not_begin_life() -> void:
	var s := _screen("gambler")
	var b := s.get_node("UI/BeginLife") as Button
	assert_true(b.disabled, "start zablokowanej wyłączony")
	assert_ne(s._begin_l.text, "")
	var rec := EventRecorder.new(["character_selected"])
	_key(s, KEY_ENTER)
	s._begin()
	rec.stop()
	assert_false(Run.is_alive, "zablokowana nie startuje życia")
	assert_eq(rec.events.size(), 0)


func test_begin_life_calls_action_with_character() -> void:
	var s := _screen("condemned")
	_key(s, KEY_RIGHT)
	var b := s.get_node("UI/BeginLife") as Button
	assert_false(b.disabled)
	var rec := EventRecorder.new(["character_selected"])
	b.pressed.emit()
	rec.stop()
	assert_true(Run.is_alive, "start życia")
	assert_eq(Run.character, &"butcher", "begin_life {character: butcher}")
	assert_eq(rec.events.size(), 1)
	assert_eq(str(rec.events[0]["p"].get("source", "")), "begin_life")
