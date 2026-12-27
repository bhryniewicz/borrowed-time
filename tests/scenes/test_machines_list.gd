# Spis MASZYN (27.12.2026): kategorie = kamienie wyboru postaci na dole, najwyżej cztery druki, kłódka, wybór
# stemplem (po odcisku prośba o gniazdo, bez budowy), odmowa, karteczka „stoi: n” do karty stojącej sztuki, dymek
# nad drukiem.
extends GutTest


func before_each() -> void:
	Save.enabled = false
	Settings.reduce_motion = false
	Meta.reset()  # inne pliki testów zostawiają poznane Maszyny (`Meta.machines_known`)
	GameAPI.start_life({"seed": 3})


func after_each() -> void:
	Settings.reduce_motion = false
	if Run.is_alive:
		GameAPI.decide({"id": "debug_end_life"})
	DB.reset_overrides()


func _open() -> MachinesScreen:
	var ms := MachinesScreen.new()
	ms.size = Vector2(1920, 1080)
	add_child_autofree(ms)
	await get_tree().process_frame
	ms.refresh()
	return ms


func _rich() -> void:
	Run.schematics.grant(&"exorcism_bell", &"debug")
	Run.earn(&"blood", 500, &"test")
	Run.earn(&"souls", 500, &"test")


func test_categories_show_at_most_four_machines() -> void:
	var ms := await _open()
	var field := Rect2(Vector2.ZERO, ms._field.size)  # w headless okno jest wyższe niż 1080
	for f: StringName in MachinesScreen.FAMS:
		ms.pick(f)
		await get_tree().process_frame
		var hits := ms.find_children("Hit_*", "MachinePermit", true, false)
		assert_eq(hits.size(), mini(MachinesScreen.MAX_SLOTS, DB.machines_by_family(f).size()), String(f))
		for i in hits.size():
			assert_eq((hits[i] as MachinePermit).def.family, f, "Maszyna z wybranej kategorii")
			var r := Rect2(ms._slot_at(i, hits.size()), MachinePermit.SIZE)
			assert_true(field.encloses(r), "druk %d w polu" % i)
			assert_lt(r.end.y + MachinePermit.LIFT, ms._stones.position.y, "nad kamieniami kategorii")
			for k in i:
				assert_false(r.intersects(Rect2(ms._slot_at(k, hits.size()), MachinePermit.SIZE)), "nie nakładają się")


func test_category_stones_are_character_stones() -> void:
	var ms := await _open()
	var stones := ms._stones as CharStoneRow
	assert_not_null(stones, "ten sam komponent co na wyborze postaci")
	assert_eq(stones.tiles().size(), MachinesScreen.FAMS.size())
	assert_eq(stones.find_children("*", "Label", true, false).size(), 0, "bez napisów")
	assert_eq(stones.selected(), 0, "start: WYROK")
	for i in MachinesScreen.FAMS.size():
		stones.picked.emit(i)
		assert_eq(stones.selected(), i, "świeci wybrany kamień")
		assert_eq(ms._family, MachinesScreen.FAMS[i])
	assert_almost_eq(stones.position.y + CharStoneRow.row_height(),
		ms._field.size.y - MachinesScreen.STONES_BOTTOM, 1.0, "na dole")
	stones.hovered.emit(1)
	stones.tiles()[1].mouse_entered.emit()
	await get_tree().process_frame
	assert_eq(ms.find_children("*Tip*", "PanelContainer", true, false).size(), 0, "najechanie bez dymka")
	for t: Control in stones.tiles():
		assert_eq(t.tooltip_text, "", "ani dymka systemowego")


func test_locked_has_no_price_and_no_entry() -> void:
	var ms := await _open()
	var s := ms.slot(&"relic_mill")
	assert_eq(s.state, &"locked")
	assert_true(s.costs.is_empty(), "bez ceny")
	assert_eq(s._title, "???", "nieodkryta – bez nazwy")
	ms.press(&"relic_mill")
	assert_null(ms.panel(), "bez wejścia")
	ms.build(&"relic_mill")
	assert_false(s.is_stamping(), "bez schematu nie ma stempla")


func test_stamp_then_asks_for_a_nest() -> void:
	_rich()
	var ms := await _open()
	var closed := [false]
	ms.close_requested.connect(func() -> void: closed[0] = true)
	watch_signals(ms)
	var s := ms.slot(&"exorcism_bell")
	assert_eq(s.state, &"ready")
	var paid := (ms._acts[&"exorcism_bell"]["cost"] as Dictionary).values().filter(
		func(v: Variant) -> bool: return float(v) > 0.0)
	assert_eq(s.costs.size(), paid.size(), "koszt z logiki")
	assert_false(s.card_button().visible, "nic nie stoi – bez karteczki")
	var n := Run.machines.instances.size()
	s.build_pressed.emit(&"exorcism_bell")
	assert_true(s.is_stamping(), "klik – stempel spada")
	assert_eq(Run.machines.instances.size(), n, "stempel nic nie buduje")
	var blood := Run.blood
	ms.build(&"horn_crusher")
	assert_false(ms.slot(&"horn_crusher").is_stamping(), "drugi druk czeka")
	s._process(MachinePermit.FALL_S)
	assert_true(s._stamp.visible, "odcisk w polu")
	s._process(MachinePermit.READ_S)
	assert_signal_emitted_with_parameters(ms, "place_requested", [&"exorcism_bell"])
	assert_eq(Run.machines.instances.size(), n, "buduje dopiero wskazane gniazdo")
	assert_eq(Run.blood, blood, "nic nie zapłacone")
	assert_true(closed[0], "powrót do sali")


func test_closing_during_stamp_builds_nothing() -> void:
	_rich()
	var ms := await _open()
	var n := Run.machines.instances.size()
	ms.build(&"exorcism_bell")
	ms.get_parent().remove_child(ms)
	assert_eq(Run.machines.instances.size(), n, "bez wskazanego gniazda nic nie stoi")
	ms.free()


func test_reduced_motion_stamps_at_once() -> void:
	_rich()
	Settings.reduce_motion = true
	var ms := await _open()
	ms.build(&"exorcism_bell")
	var s := ms.slot(&"exorcism_bell")
	assert_true(s._stamp.visible, "odcisk od razu")
	assert_false(s._tool.visible, "bez spadającego stempla")
	s._process(MachinePermit.SHAKE_STEP_S)
	assert_eq(s._sheet.position, Vector2.ZERO, "bez wstrząsu")


func test_standing_machine_opens_card_and_builds_next() -> void:
	_rich()
	Run.machines.build(&"exorcism_bell", true)
	var ms := await _open()
	var s := ms.slot(&"exorcism_bell")
	assert_eq(s.count, 1)
	assert_true(s.card_button().visible, "karteczka „stoi: 1”")
	assert_eq(s.state, &"ready", "kolejną nadal można zbudować")
	s.card_button().pressed.emit()
	assert_not_null(ms.panel(), "karteczka otwiera kartę")
	assert_eq(ms.focus_inst, int(Run.machines.instances[-1].id), "karta tej sztuki")
	ms.close_panel()
	assert_null(ms.panel(), "powrót do spisu")


## Klik prawdziwą myszą w karteczkę uniesionego druku: karta, nie druga Maszyna.
func test_card_tag_stays_under_cursor_on_lifted_permit() -> void:
	_rich()
	Run.machines.build(&"exorcism_bell", true)
	var vp := SubViewport.new()
	vp.size = Vector2i(1920, 1080)
	add_child_autofree(vp)
	var ms := MachinesScreen.new()
	ms.size = Vector2(1920, 1080)
	vp.add_child(ms)
	await get_tree().process_frame
	ms.refresh()
	var s := ms.slot(&"exorcism_bell")
	var hit := s.card_button().get_global_rect()
	var n := Run.machines.instances.size()
	var low := s._tag_art.get_global_transform() * MachinePermit.TAG
	assert_true(hit.encloses(low), "karteczka leżącego druku w obszarze trafienia")
	for at: Vector2 in [low.get_center(), Vector2(low.get_center().x, low.end.y - 1.0)]:
		_mouse(vp, at)
		await wait_seconds(MachinePermit.MOVE_S + 0.1)
		assert_true(s.hot, "druk uniesiony")
		assert_almost_eq(s._body.position.y, -MachinePermit.LIFT, 0.5)
		assert_eq(s.card_button().get_global_rect(), hit, "obszar trafienia stoi")
		assert_true(hit.encloses(s._tag_art.get_global_transform() * MachinePermit.TAG), "i mieści uniesioną")
		assert_true(s._tag_hot, "karteczka pod kursorem świeci")
		assert_false(s._stamp.visible, "bez zapowiedzi stempla")
		_mouse(vp, at, 1)
		_mouse(vp, at, -1)
		assert_not_null(ms.panel(), "otwarta karta")
		assert_false(s.is_stamping(), "bez stempla")
		assert_eq(Run.machines.instances.size(), n, "bez build_machine")
		ms.close_panel()
		_mouse(vp, Vector2(4, 4))
		await get_tree().process_frame
	_mouse(vp, s.get_global_rect().get_center() + Vector2(60, 0))
	assert_false(s._tag_hot, "obok karteczki")
	assert_true(s._stamp.visible, "druk zapowiada budowę")


## Ruch (0), wciśnięcie (1) albo puszczenie (−1) lewego przycisku w punkcie okna `vp`.
func _mouse(vp: SubViewport, at: Vector2, press := 0) -> void:
	var e: InputEventMouse = InputEventMouseMotion.new() if press == 0 else InputEventMouseButton.new()
	e.position = at
	e.global_position = at
	if e is InputEventMouseButton:
		(e as InputEventMouseButton).button_index = MOUSE_BUTTON_LEFT
		(e as InputEventMouseButton).pressed = press > 0
	vp.push_input(e, true)


func test_refused_build_shows_red_number_and_frame() -> void:
	Run.schematics.grant(&"exorcism_bell", &"debug")
	Run.spend(&"blood", Run.blood, &"test")
	Run.spend(&"souls", Run.souls, &"test")
	var ms := await _open()
	var s := ms.slot(&"exorcism_bell")
	assert_eq(s.state, &"poor")
	for c: Array in s.costs:
		assert_eq(c[2], c[0] != "sand_s", "brakuje wszystkiego poza czasem: %s" % c[0])
		var num := s._print.get_children().filter(func(x: Node) -> bool: return x is Label and (x as Label).text == c[1])
		assert_eq((num[0] as Label).get_theme_color(&"font_color"), Pal.BLOOD if c[2] else Pal.INK, "liczba: %s" % c[1])
	assert_eq(s.why, "", "bez napisu „brak…”")
	ms.hover(&"exorcism_bell")
	assert_false(s._stamp.visible, "bez zapowiedzi stempla")
	var n := Run.machines.instances.size()
	assert_false(s._frame.visible, "obwódka dopiero po kliknięciu")
	s.build_pressed.emit(&"exorcism_bell")
	assert_true(s._frame.visible, "klik – czerwona obwódka")
	assert_false(s.is_stamping(), "odmowa bez stempla")
	assert_eq(Run.machines.instances.size(), n, "nic nie zbudowano")
	s._process(MachinePermit.DENY_S)
	assert_false(s._frame.visible, "obwódka gaśnie")
	assert_eq(s._sheet.position, Vector2.ZERO, "druk wraca na miejsce")
	Run.earn(&"blood", 500, &"test")
	Run.earn(&"souls", 500, &"test")
	DB.balance.override("floor.slots_block", true)
	Run.slots_total = Run.slots_used
	ms.refresh()
	assert_eq(s.state, &"blocked", "limit gniazd przy włączonej fladze")
	assert_eq(s.why, tr("WHY_NO_SLOTS"), "…a druk pokazuje jej powód")


func test_scrap_in_price() -> void:
	Run.schematics.grant(&"exorcism_bell", &"debug")
	var d := DB.machine(&"exorcism_bell") as MachineDef
	var was := d.cost_scrap
	d.cost_scrap = 3
	var ms := await _open()
	assert_true(ms.slot(&"exorcism_bell").costs.any(func(c: Array) -> bool: return c[0] == "scrap" and c[1] == "3"),
		"Złom w cenie, gdy podają go dane")
	d.cost_scrap = was


func test_tip_above_the_row() -> void:
	var ms := await _open()
	for id: StringName in [&"horn_crusher", &"relic_mill"]:
		ms.hover(id)
		await get_tree().process_frame
		await get_tree().process_frame
		var tip := ms.find_child("SlotTip", true, false) as Control
		assert_not_null(tip, "dymek z opisem")
		assert_lt(tip.position.y + tip.size.y, ms.slot(id).position.y, "nie zasłania druków")
		ms.hover(&"")
		await get_tree().process_frame
	assert_null(ms.find_child("SlotTip", true, false), "znika")


func test_tip_leaves_with_its_category() -> void:
	var ms := await _open()
	ms.hover(&"horn_crusher")
	ms.pick(&"tesla")
	await get_tree().process_frame
	assert_eq(ms.find_children("*SlotTip*", "", true, false).size(), 0, "bez osieroconego dymka")


func test_info_rows_fit_the_permit() -> void:
	Run.schematics.grant(&"sacred_light", &"debug")
	var ms := await _open()
	for f: StringName in MachinesScreen.FAMS:
		ms.pick(f)
		for id: StringName in ms._kinds:
			var s := ms.slot(id)
			assert_between(s.info.size(), 1, MachinePermit.INFO_ROWS, "linie druku %s" % id)
			for row: Array in s.info:
				var w := MachinePermit._text_w(row[0], MachinePermit.INFO_MIN_PX, false) \
					+ MachinePermit._text_w(row[1], MachinePermit.INFO_MIN_PX)
				assert_lt(w, MachinePermit.W, "%s: %s" % [id, row])


func test_row_centred_between_banner_and_stones() -> void:
	var ms := await _open()
	var r := Rect2(ms._slot_at(0, 4), MachinePermit.SIZE)
	assert_almost_eq(r.position.y - MachinesScreen.TITLE_END.y, ms._stones.position.y - r.end.y, 1.0)


func test_costs_centred_with_digits_on_the_icon_axis() -> void:
	_rich()
	var ms := await _open()
	for id: StringName in [&"horn_crusher", &"exorcism_bell"]:
		var s := ms.slot(id)
		var row := Rect2()
		for c: Control in s._print.get_children():
			if MachinePermit.COST.intersects(Rect2(c.position, c.size)):
				row = Rect2(c.position, c.size) if not row.has_area() else row.merge(Rect2(c.position, c.size))
		assert_almost_eq(row.get_center().x, MachinePermit.COST.get_center().x, 1.0, "%s: koszt na środku" % id)
	var f := DocFont.BOLD
	var px := MachinePermit.COST_PX
	var mid := (f.get_ascent(px) - f.get_descent(px)) * 0.5 - MachinePermit.DIGIT_MID * px
	assert_almost_eq(mid + MachinePermit.digits_dy(px), 0.0, 0.5, "środek cyfr w osi ikony")


func test_stamp_sits_inside_the_field() -> void:
	var ms := await _open()
	var s := ms.slot(&"horn_crusher")
	assert_true(MachinePermit.FIELD.encloses(s._stamp.get_transform() * Rect2(Vector2.ZERO, s._stamp.size)))
