# Wybór poziomu (LevelSelectScreen): teczki i druki z klawiatury / pada, zamknięty Krąg i druk nie dają się otworzyć.
extends GutTest

const SCENE := preload("res://scenes/screens/level_select/level_select.tscn")
const SAMPLE := preload("res://tests/fixtures/levels_sample.gd")


func before_each() -> void:
	Settings.set_value(&"reduce_motion", true)  # kroki od razu


func after_each() -> void:
	Settings.set_value(&"reduce_motion", false)


func _screen(args: Dictionary) -> LevelSelectScreen:
	var s: LevelSelectScreen = SCENE.instantiate()
	s.setup(args)
	add_child_autofree(s)
	return s


func _act(s: LevelSelectScreen, action: StringName) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	s._input(e)


func test_board_and_orders_by_actions() -> void:
	var s := _screen({"levels": SAMPLE.make(1, [1])})
	watch_signals(s)
	assert_eq(s.cursor, 2, "wskaźnik na ostatnim otwartym Kręgu")
	_act(s, &"ui_down")
	assert_eq(s.cursor, 2, "pierwszy ruch tylko pokazuje wskaźnik")
	_act(s, &"ui_down")
	assert_eq(s.cursor, 7)
	_act(s, &"ui_accept")
	assert_eq(s.circle, 0, "zamknięty Krąg nie otwiera się")
	_act(s, &"ui_up")
	_act(s, &"ui_accept")
	assert_eq(s.circle, 2)
	assert_eq(s.level, 2, "pierwszy niezamknięty poziom")
	_act(s, &"ui_right")
	_act(s, &"ui_accept")
	assert_signal_not_emitted(s, "chosen", "zablokowany druk nie startuje")
	_act(s, &"ui_left")
	_act(s, &"ui_left")
	_act(s, &"ui_accept")
	_act(s, &"ui_accept")  # drugi Enter w trakcie pieczątki
	assert_signal_emit_count(s, "chosen", 1)
	assert_signal_emitted_with_parameters(s, "chosen", [1])
	_act(s, &"ui_cancel")
	assert_eq(s.circle, 2, "w trakcie pieczątki ekran nie przyjmuje wejścia")
	s.release()
	_act(s, &"ui_cancel")
	assert_eq(s.circle, 0)
	assert_signal_not_emitted(s, "back_pressed")
	_act(s, &"ui_cancel")
	assert_signal_emitted(s, "back_pressed")


func test_stick_moves_once_per_push() -> void:
	var s := _screen({"levels": SAMPLE.make()})
	for v: float in [0.7, 0.9, 1.0, 0.0, 0.8]:
		var e := InputEventJoypadMotion.new()
		e.axis = JOY_AXIS_LEFT_X
		e.axis_value = v
		s._input(e)
	assert_eq(s.cursor, 2, "pierwsze wychylenie pokazuje, drugie przesuwa")


func test_only_done_circle_has_stamp() -> void:
	var s := _screen({"levels": SAMPLE.make(2)})
	assert_eq(s._cases.size(), 9)
	assert_not_null(s.case_card(2).find_child("Done", true, false))
	assert_null(s.case_card(3).find_child("Done", true, false))
	assert_false(s.case_card(4).open)


func test_nothing_pointed_until_mouse_or_keys() -> void:
	var s := _screen({"levels": SAMPLE.make(1)})
	assert_false(_any_pointed(s), "po wejściu żadna teczka nie jest wskazana")
	s.case_card(1).hovered.emit(1, true)
	assert_true(s.case_card(1)._pointed)
	s.case_card(1).hovered.emit(1, false)
	assert_false(_any_pointed(s), "kursor zszedł z teczki")
	s._open_circle(2, false)
	s._back()
	assert_false(_any_pointed(s), "powrót po otwarciu myszą")
	_act(s, &"ui_accept")
	assert_true(s.case_card(2)._pointed, "klawiatura pokazuje fokus")
	_act(s, &"ui_accept")
	_act(s, &"ui_cancel")
	assert_true(s.case_card(2)._pointed, "po klawiaturze fokus zostaje")


func _any_pointed(s: LevelSelectScreen) -> bool:
	return s._cases.any(func(c: LevelCaseCard) -> bool: return c._pointed)


func test_pointed_case_slides_document_and_sealed_shows_why() -> void:
	var s := _screen({"levels": SAMPLE.make(1)})
	var doc := s.case_card(2)._doc
	var y := doc.position.y
	_act(s, &"ui_left")
	assert_eq(doc.position.y, y - LevelCaseCard.DOC_OUT)
	var tip := s.case_card(3)._tip
	assert_false(tip.visible)
	_act(s, &"ui_right")
	assert_eq(doc.position.y, y)
	assert_true(tip.visible)
	assert_string_contains((tip.find_children("*", "Label", true, false)[0] as Label).text,
		tr("UI_CIRCLE_UNLOCK_FMT"))


func test_locked_order_shows_only_blank_form() -> void:
	var s := _screen({"levels": SAMPLE.make(3), "step": 2, "circle": 4})
	var f := s.form(2)
	assert_eq([f.photo, f.texts], [null, []], "bez zdjęcia i treści")
	assert_not_null(f.blank_photo)
	for l: Label in f.find_children("*", "Label", true, false):
		assert_false(l.text in [tr("UI_LEVEL_4_2_NAME"), tr("UI_LEVEL_4_2_DESC")])
		assert_ne(l.text, tr("UI_LEVEL_BEST"), "zablokowany druk bez rekordu")
	assert_eq(s.form(1).texts[2].text, "—")
	assert_null(s.form(1).blank_photo)


## Wszystkie nazwy (jeden wiersz), opisy (dwa wiersze) i etykieta rekordu mieszczą się na druku, EN i PL.
func test_texts_fit() -> void:
	var was := TranslationServer.get_locale()
	for loc: String in ["en", "pl"]:
		TranslationServer.set_locale(loc)
		for c: Dictionary in SAMPLE.make(9)["circles"]:
			for lv: Dictionary in c["levels"]:
				var f := LevelOrderForm.new()
				f.setup(int(c["circle"]), lv)
				add_child(f)
				var what := "%s %s" % [loc, lv["name_key"]]
				assert_eq(f.texts[0].get_theme_font(&"font"), DocFont.REGULAR as Font, what)
				assert_lte(f.texts[0].get_combined_minimum_size().x, LevelOrderForm.W, what)
				assert_lte(f.texts[1].get_line_count(), 2, what)
				assert_lte(f.texts[1].get_line_count() * f.texts[1].get_line_height() + f.texts[1].position.y,
					LevelOrderForm.FOOT_Y - 24.0, what)
				for l: Label in f.find_children("*", "Label", true, false):
					if l.text == tr("UI_LEVEL_BEST") or l == f.texts[2]:
						assert_lt(l.position.x + l.get_combined_minimum_size().x, LevelOrderForm.STAMP.position.x, what)
				f.free()
	TranslationServer.set_locale(was)


## Każdy z 27 poziomów ma własne zdjęcie w rozmiarze pola i maluje się pędzlem do końca.
func test_every_level_has_own_painted_photo() -> void:
	Settings.set_value(&"reduce_motion", false)
	var seen: Array[Texture2D] = []
	for c: Dictionary in SAMPLE.make(9)["circles"]:
		for lv: Dictionary in c["levels"]:
			var f := LevelOrderForm.new()
			f.setup(int(c["circle"]), lv)
			add_child(f)
			var id := &"level_photo_%d_%d" % [c["circle"], lv["level"]]
			assert_eq(f.art_id, id)
			assert_true(UiAssets.has_file(id), id)
			assert_eq(f.photo.texture.get_size(), LevelOrderForm.PHOTO.size, id)
			assert_false(f.photo.texture in seen, id)
			seen.append(f.photo.texture)
			var p := LevelPhotoPaint.new()
			p.size = LevelOrderForm.PHOTO.size
			f.add_child(p)
			p.paint_photo(f.art_id)
			assert_eq(p.texture, f.photo.texture, id)
			assert_gt(p._strokes.size(), 0, "%s – pociągnięcia, nie przenikanie" % id)
			assert_not_null(p._mat.get_shader_parameter(&"under_tex"), id)
			p.skip()
			assert_false(p.busy(), id)
			f.free()
	assert_eq(seen.size(), 27)


func test_locked_order_dimmed_with_centred_lock() -> void:
	var s := _screen({"levels": SAMPLE.make(), "step": 2, "circle": 1})
	s.point_form(1)
	var f := s.form(2)
	assert_eq(f.lock.get_rect().get_center(), LevelOrderForm.SIZE * 0.5)
	assert_eq(f._sheet.modulate, LevelPaper.shade(LevelOrderForm.LOCKED_DIM))
	assert_eq(f.lock.modulate, LevelPaper.shade(LevelOrderForm.LOCK_DIM))


## Teczki: nazwa w jednym wierszu, opis w trzech, nic poza tym; każdy Krąg ma swój znak.
func test_case_texts_fit() -> void:
	var was := TranslationServer.get_locale()
	for loc: String in ["en", "pl"]:
		TranslationServer.set_locale(loc)
		for c: Dictionary in SAMPLE.make(9)["circles"]:
			var card := LevelCaseCard.new()
			card.setup(c)
			add_child(card)
			var what := "%s %s" % [loc, c["name_key"]]
			var title := card.find_child("Title", true, false) as Label
			var desc := card.find_child("Desc", true, false) as Label
			assert_lte(title.get_combined_minimum_size().x, title.size.x, what)
			assert_lte(desc.position.y + desc.get_line_count() * desc.get_line_height(), 376.0, what)
			for l: Label in card.find_children("*", "Label", true, false):
				assert_true(l in [title, desc], what + " – bez numeru i nazwy firmy")
			assert_not_null(card.find_child("Mark", true, false), what)
			card.free()
	TranslationServer.set_locale(was)


func test_sealed_cases_have_own_seals_and_no_lock() -> void:
	var s := _screen({"levels": SAMPLE.make()})
	var seen: Array[Texture2D] = []
	for n in range(2, 10):
		var c := s.case_card(n)
		assert_false(c._seal.texture in seen, "Krąg %d ma swoją pieczęć" % n)
		seen.append(c._seal.texture)
		assert_null(c.find_child("Lock", true, false))
		assert_null(c.find_child("Title", true, false))
		assert_eq(c._dark.modulate, LevelPaper.shade(LevelCaseCard.DIM[0]))


func test_resume_bar_only_with_save() -> void:
	assert_null(_screen({"levels": SAMPLE.make()})._resume)
	var s := _screen({"levels": SAMPLE.make(0, [], {"circle": 1, "level": 1})})
	watch_signals(s)
	for a: StringName in [&"ui_down", &"ui_down", &"ui_down", &"ui_accept", &"ui_accept"]:
		_act(s, a)
	assert_signal_emit_count(s, "resume_pressed", 1)


## Wejście do poziomu: druk idzie na nakładkę z odciskiem, a pod czernią wraca na miejsce bez śladu.
func test_enter_stamp_uses_clicked_form_and_gives_it_back() -> void:
	for calm: bool in [true, false]:
		Settings.reduce_motion = calm
		var s := _screen({"levels": SAMPLE.make(0, [1]), "step": 2, "circle": 1})
		var f := s.form(1)
		var was := [f.get_parent(), f.get_index(), f.position, s.form(2).position]
		var st := LevelEnterStamp.new()
		add_child_autofree(st)
		watch_signals(st)
		st.play(f, s.forms())
		assert_true(st.is_ancestor_of(f), "ten sam druk, bez osobnej kartki")
		assert_eq(f.find_child("Imprint", true, false).visible, calm, "bez ruchu – odcisk od razu")
		await wait_for_signal(st.finished, 4.0)
		assert_signal_emit_count(st, "stamp_hit", 1)
		assert_eq([f.get_parent(), f.get_index(), f.position, s.form(2).position], was)
		assert_eq([f.scale, f.done_stamp().modulate.a], [Vector2.ONE, 1.0])
		await wait_frames(2)
		assert_null(f.find_child("Imprint", true, false))
