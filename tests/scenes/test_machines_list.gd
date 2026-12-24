# Spis MASZYN (26.12.2026): kategorie na kamiennych tabliczkach, najwyżej cztery sloty, kłódka, budowa ze spisu,
# odmowa, karta tylko dla stojącej sztuki, brak pasa gniazd. Oba układy ekranu.
extends GutTest

var _was_layout: StringName


func before_each() -> void:
	_was_layout = MachinesScreen.layout
	Save.enabled = false
	GameAPI.start_life({"seed": 3})


func after_each() -> void:
	MachinesScreen.layout = _was_layout
	GameAPI.decide({"id": "debug_end_life"})


func _open(layout := MachinesScreen.LAYOUT) -> MachinesScreen:
	MachinesScreen.layout = layout
	var ms := MachinesScreen.new()
	ms.size = Vector2(1920, 1080)
	add_child_autofree(ms)
	await get_tree().process_frame
	ms.refresh()
	return ms


func test_categories_show_at_most_four_machines() -> void:
	for layout: StringName in [&"a", &"b"]:
		var ms := await _open(layout)
		assert_true(ms.family_tab(&"verdict").selected, "start: WYROK")
		for f: StringName in MachinesScreen.FAMS:
			ms.pick(f)
			await get_tree().process_frame
			var hits := ms.find_children("Hit_*", "MachineBuildSlot", true, false)
			assert_eq(hits.size(), mini(MachinesScreen.MAX_SLOTS, DB.machines_by_family(f).size()), "%s %s" % [layout, f])
			var field := Rect2(Vector2.ZERO, Vector2(1920 - SidePanelJ4.frame_width(), 1080))
			for i in hits.size():
				var s := hits[i] as MachineBuildSlot
				assert_eq(s.def.family, f, "Maszyna z wybranej kategorii")
				assert_true(field.encloses(Rect2(ms._slot_at(i, hits.size()), s.size)), "slot %d w polu" % i)
				for k in i:
					assert_false(Rect2(ms._slot_at(i, hits.size()), s.size).intersects(
						Rect2(ms._slot_at(k, hits.size()), s.size)), "sloty się nie nakładają")
			for t: StringName in MachinesScreen.FAMS:
				assert_eq(ms.family_tab(t).selected, t == f, "zapalona tylko wybrana tabliczka")
		assert_eq(ms.family_tab(&"verdict").position.y if layout == &"a" else ms._slot_at(0, 4).y,
			ms._title.position.y + MachinesScreen.CLOTH_TOP, "górna krawędź równo z tkaniną sztandaru")


func test_no_cellar_slots_band() -> void:
	var ms := await _open()
	for id: String in ["Cell_*", "Free_*", "Sealed_*"]:
		assert_eq(ms.find_children(id, "", true, false).size(), 0, id)


func test_locked_has_padlock_and_no_entry() -> void:
	var ms := await _open()
	assert_eq(ms.slot(&"great_wheel").state, &"locked")
	assert_false(ms.slot(&"great_wheel").button().visible, "bez ZBUDUJ i ceny")
	assert_eq(ms.slot(&"great_wheel")._title, "???", "nieodkryta – bez nazwy")
	ms.press(&"great_wheel")
	assert_null(ms.panel(), "bez wejścia")


func test_build_from_list() -> void:
	Run.schematics.grant(&"iron_maiden", &"debug")
	Run.earn(&"blood", 500, &"test")
	Run.earn(&"souls", 500, &"test")
	var ms := await _open()
	var closed := [false]
	ms.close_requested.connect(func() -> void: closed[0] = true)
	assert_eq(ms.slot(&"iron_maiden").state, &"ready")
	assert_eq(ms.slot(&"iron_maiden")._costs.size(), 3, "czas, Krew, Dusze")
	ms.press(&"iron_maiden")
	assert_null(ms.panel(), "niezbudowana – klik w rysunek nie otwiera karty")
	var n := Run.machines.instances.size()
	ms.slot(&"iron_maiden").button().pressed.emit()
	assert_eq(Run.machines.instances.size(), n + 1, "build_machine")
	assert_true(closed[0], "po zakupie – powrót do Piwnicy")
	ms.refresh()
	assert_eq(ms.slot(&"iron_maiden")._count, 1, "plakietka STOI ×1")
	ms.press(&"iron_maiden")
	assert_not_null(ms.panel(), "stojąca – klik otwiera kartę")
	assert_eq(ms.focus_inst, int(Run.machines.instances[-1].id), "karta tej sztuki")
	ms.close_panel()
	assert_null(ms.panel(), "powrót do spisu")


func test_refused_build_marks_missing() -> void:
	Run.schematics.grant(&"iron_maiden", &"debug")
	Run.spend(&"blood", Run.blood, &"test")
	Run.spend(&"souls", Run.souls, &"test")
	var ms := await _open()
	var s := ms.slot(&"iron_maiden")
	assert_eq(s.state, &"blocked")
	assert_eq(s._costs.map(func(c: Array) -> bool: return c[2]), [false, true, true], "brakuje Krwi i Dusz, czasu nie")
	assert_eq(s._why, tr("WHY_NO_BLOOD"), "powód z logiki")
	var n := Run.machines.instances.size()
	s.button().pressed.emit()
	assert_eq(Run.machines.instances.size(), n, "nic nie zbudowano")
	Run.earn(&"blood", 500, &"test")
	Run.earn(&"souls", 500, &"test")
	Run.slots_total = Run.slots_used
	ms.refresh()
	assert_eq(s.state, &"blocked", "limit gniazd zostaje w logice")
	assert_eq(s._why, tr("WHY_NO_SLOTS"), "…a slot pokazuje jej powód")


func test_hover_tip() -> void:
	var ms := await _open()
	ms.hover(&"sand_cage")
	assert_not_null(ms.find_child("SlotTip", true, false), "dymek z opisem")
	ms.hover(&"")
	await get_tree().process_frame
	assert_null(ms.find_child("SlotTip", true, false), "znika")
