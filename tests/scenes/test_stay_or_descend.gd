# Ekran „Co dalej?” (StayScreen): dwie karty od pierwszej klatki, stempel daje właściwą decyzję, na wyczyszczonym
# piętrze zostaje sama karta zejścia.
extends GutTest


func _data(can_stay: bool, kind := "wave") -> Dictionary:
	return {"floor_no": 1, "photo": "level_photo_1_1", "wave": 4, "waves": 7, "can_stay": can_stay,
		"chance": 1, "chances": 2, "next_wave": {"kind": kind, "count": 14} if can_stay else {"kind": "", "count": 0},
		"next": {"no": 2, "photo": "level_photo_1_2", "time_min": 600.0, "time_max": 900.0}}


func _open(data: Dictionary) -> StayScreen:
	var s := StayScreen.new()
	add_child_autofree(s)
	watch_signals(s)
	s.ask(data)
	return s


func _texts(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func test_cards_stand_from_the_first_frame() -> void:
	var s := _open(_data(true))
	assert_eq(s.state, ChoiceFullscreen.St.OPEN)
	assert_eq(s.modulate.a, 1.0)
	assert_eq(s.forms().size(), 2)
	for f in s.forms():
		assert_eq(f.position.y, ChoiceFullscreen.TOP)
	assert_almost_eq((s.forms()[0].position.x + s.forms()[1].position.x + ChoiceSheet.SIZE.x) * 0.5, 960.0, 1.0)


func test_firm_seal_only_on_the_way_down() -> void:
	assert_null(_open(_data(true)).find_child("FirmSeal", true, false))
	for firm: String in ["nimbus", "sulphur"]:
		var data := _data(true)
		data["next"]["firm"] = firm
		var s := _open(data)
		assert_null(s.forms()[0].find_child("FirmSeal", true, false))
		var seal := s.forms()[1].find_child("FirmSeal", true, false) as Control
		assert_eq([seal.tooltip_text, seal.mouse_filter], ["", Control.MOUSE_FILTER_IGNORE], "bez dymka, klik w karte")


func test_title_is_plain_document_type() -> void:
	var s := _open(_data(true))
	assert_true(s._title.visible)
	assert_eq(s._title.get_theme_font(&"font"), DocFont.REGULAR)
	assert_eq(s.find_children("*", "ScreenBannerCenter", true, false).size(), 0, "bez sztandaru")


func test_cards_show_only_what_the_offer_says() -> void:
	TranslationServer.set_locale("en")
	var s := _open(_data(true, "horde"))
	assert_has(_texts(s), "Floor 1 · Wave 4 of 7")
	assert_has(_texts(s.forms()[0]), "HORDE")
	assert_has(_texts(s.forms()[0]), "14")
	assert_has(_texts(s.forms()[1]), "10:00–15:00")
	assert_has(_texts(s.forms()[1]), "1 OF 2")


func test_stamped_card_is_the_decision() -> void:
	for i in 2:
		var s := _open(_data(true))
		s.pick(i)
		await wait_for_signal(s.closed, 4.0)
		assert_signal_emitted_with_parameters(s, "decided", [s.options()[i]])
		assert_signal_emit_count(s, "decided", 1)
		assert_false(s.visible)


func test_keyboard() -> void:
	var s := _open(_data(true))
	for action: StringName in [&"ui_right", &"ui_right", &"ui_accept"]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = true
		s._input(e)
	await wait_for_signal(s.decided, 2.0)
	assert_signal_emitted_with_parameters(s, "decided", [StayScreen.DESCEND])


func test_cleared_floor_leaves_only_the_way_down() -> void:
	var s := _open(_data(false))
	assert_eq(s.forms().size(), 1)
	assert_almost_eq(s.forms()[0].position.x + ChoiceSheet.SIZE.x * 0.5, 960.0, 1.0)
	s.pick(0)
	await wait_for_signal(s.decided, 2.0)
	assert_signal_emitted_with_parameters(s, "decided", [StayScreen.DESCEND])


## Boss konczacy przebieg padl, a glebia jest otwarta: zamknac zlecenie albo zejsc do bossa na dnie.
func test_base_boss_offers_close_or_deeper() -> void:
	var d := _data(false)
	d["can_close"] = true
	d["next"]["name"] = "Archiwum Umarłych"
	d["next"]["goal"] = {"floor_no": 8, "boss": "Kontroler"}
	var s := _open(d)
	assert_eq(s.forms().size(), 2)
	s.pick(0)
	await wait_for_signal(s.decided, 2.0)
	assert_signal_emitted_with_parameters(s, "decided", [StayScreen.CLOSE])


## Zejście na dno: lista finałów z procentami zamiast wiersza z bossem, pieczęć firmy w wierszu jej piętra.
func test_bottom_floor_lists_the_finals_with_chances() -> void:
	TranslationServer.set_locale("en")
	var d := _data(false)
	d["next"].merge({"no": 8, "goal": {"floor_no": 8, "boss": "???"}, "firm": "nimbus", "paths": [
		{"id": "nimbus", "name": "NIMBUS floors", "boss": "Fallen Angel", "pct": 75},
		{"id": "wander", "name": "Unmarked", "boss": "The Biggest Order", "pct": 25}]}, true)
	var card := _open(d).forms()[0]
	for s: String in ["75%", "25%", "FALLEN ANGEL", "THE BIGGEST ORDER"]:
		assert_has(_texts(card), s)
	assert_does_not_have(_texts(card), "???")
	assert_lt((card.find_child("FirmSeal", true, false) as Control).size.x, 100.0)


## Na piętrach po drodze boss jest losowy – oferta nie daje listy.
func test_only_the_bottom_has_a_list() -> void:
	var path := {"id": "hell", "name_key": "UI_FLOOR_PATH_HELL", "boss": "", "boss_name": "", "pct": 100}
	assert_eq(PhaseOfferFlow._paths([path]), [])
	path.merge({"boss": "lucifer", "boss_name": "UI_BOSS_LUCIFER_NAME"}, true)
	assert_eq(PhaseOfferFlow._paths([path])[0]["pct"], 100)
