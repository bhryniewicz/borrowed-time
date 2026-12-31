# Sklep: rząd 3–7 towarów i ostatni kamień = reset (`counter_reset`) – klik wymienia towary na półce; bez waluty
# wyszarzony, cena na kamieniu; po użyciu na tym piętrze zablokowany; w sklepie bez resetu kamienia nie ma.
extends GutTest

const Calm := preload("res://tests/fixtures/calm.gd")
const SCENE := preload("res://scenes/screens/shop/shop_screen.tscn")


func before_each() -> void:
	DB.balance.override("counter.reset_chance", 1.0)
	Calm.apply()  # towary na czas w puli: bez nich pula = polka i reset nie ma czego wymienic


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func test_reset_button_state_and_click() -> void:
	EventBus.disable_log()
	Meta.reset()
	GameAPI.start_life({"seed": 3})
	Run.blood = 0
	var s := SCENE.instantiate() as ShopScreen
	add_child_autofree(s)
	await wait_process_frames(3)
	var stone := s._reset["ctrl"] as Button
	assert_eq(stone.position.y, (s._slots[0]["ctrl"] as Button).position.y, "ten sam rząd co towary")
	assert_gt(stone.position.x, (s._slots[-1]["ctrl"] as Button).position.x, "za ostatnim towarem")
	assert_eq(_price(stone).text, str(Run.counter.reset_price()), "cena na kamieniu jak u towarów")
	assert_eq(_price(stone).get_theme_color(&"font_color"), Pal.ALARM, "nie stać – liczba alarm")
	stone.pressed.emit()
	assert_eq(Run.counter.resets, 0, "brak Krwi – nic")
	s.hover(ShopScreen.RESET_KEY)
	assert_eq(s._note.why(), tr("WHY_NO_CURRENCY"))
	assert_eq(s._note.title(), tr("ACTION_COUNTER_RESET"))
	Run.earn(&"blood", 5000, &"test")
	await wait_process_frames(3)
	assert_true(s._reset_ok())
	var before := Run.counter.shelf.duplicate()
	stone.pressed.emit()
	assert_eq(Run.counter.resets, 1)
	assert_ne(Run.counter.shelf, before, "reset zmienia towary")
	assert_true(stone.disabled, "raz na piętro – zablokowany")
	assert_eq(stone.find_child("Price", false, false).find_children("*", "Label", true, false).size(), 0, "sama kłódka")
	s.hover(ShopScreen.RESET_KEY)
	assert_eq(s._hover_key, "", "zużyty – bez najechania")
	assert_false(s._note.visible, "i bez druczka")
	stone.pressed.emit()
	assert_eq(Run.counter.resets, 1)


## Każda liczba towarów, z resetem i bez: rząd wyśrodkowany, w polu, kamienie nie nachodzą na siebie.
func test_row_fits_every_shelf() -> void:
	EventBus.disable_log()
	Meta.reset()
	GameAPI.start_life({"seed": 3})
	var ids := DB.counter_items.map(func(i: Dictionary) -> StringName: return StringName(str(i["id"])))
	var s := SCENE.instantiate() as ShopScreen
	add_child_autofree(s)
	await wait_process_frames(3)
	for n in range(3, int(DB.balance.get_value("counter.shelf_max")) + 1):
		for with_reset: bool in [true, false]:
			Run.counter.shelf.assign(ids.slice(0, n))
			Run.counter.reset_here = with_reset
			s.refresh()
			var row: Array[Control] = []
			for x: Dictionary in s._slots:
				row.append(x["ctrl"] as Control)
				assert_eq((x["frame"] as Control).size, row[-1].size, "rysunek ramki = kamień")
			var stone := s._reset["ctrl"] as Control
			assert_eq(stone.visible, with_reset)
			if with_reset:
				row.append(stone)
			var tag := "%d towarów, reset %s" % [n, with_reset]
			assert_eq(row.size(), n + int(with_reset), tag)
			var right := s._axis() * 2.0 - row[-1].get_rect().end.x
			assert_almost_eq(row[0].position.x, right, 2.0, tag + " – środek")
			assert_gte(right, ShopScreen.MARGIN - 1.0, tag + " – w polu")
			for i in range(1, row.size()):
				assert_gte(row[i].position.x - row[i - 1].get_rect().end.x, ShopScreen.GAP_MIN, tag + " – odstęp")


func _price(stone: Control) -> Label:
	return stone.find_child("Price", false, false).find_children("*", "Label", true, false)[0] as Label


## Każdy opis z puli mieści się na obu druczkach, w obu językach; numery towarów stałe i różne.
func test_note_fits_every_item() -> void:
	EventBus.disable_log()
	Meta.reset()
	GameAPI.start_life({"seed": 3})
	Run.counter.shelf.assign(DB.counter_items.map(func(i: Dictionary) -> StringName: return StringName(str(i["id"]))))
	var was := TranslationServer.get_locale()
	var items: Array = (Run.snapshot().get("counter", {}) as Dictionary).get("items", [])
	assert_eq(items.size(), DB.counter_items.size())
	var nos := {}
	for where: StringName in ShopItemNote.SHEETS:
		var note := ShopItemNote.new(where)
		add_child_autofree(note)
		for loc: String in ["en", "pl"]:
			TranslationServer.set_locale(loc)
			for it: Dictionary in items:
				nos[ShopItemNote.item_no(str(it["id"]))] = true
				note.fill(1, tr(str(it["name_key"])), tr(str(it["desc_key"])).format(it.get("desc_args", {})), "")
				assert_between(note.used_rows(), 1, note.rows(), "%s %s %s" % [where, loc, it["id"]])
			note.fill(0, "", tr("UI_SHOP_RESET_DESC"), "")
			assert_between(note.used_rows(), 1, note.rows())
	TranslationServer.set_locale(was)
	assert_eq(nos.size(), items.size())
	assert_false(nos.has(ShopItemNote.RESET_NO), "reset ma własny numer")


func test_keyboard_reaches_reset() -> void:
	EventBus.disable_log()
	Meta.reset()
	GameAPI.start_life({"seed": 3})
	Run.earn(&"blood", 5000, &"test")
	var s := SCENE.instantiate() as ShopScreen
	add_child_autofree(s)
	await wait_process_frames(3)
	for a: StringName in [&"ui_left", &"ui_accept"]:
		var e := InputEventAction.new()
		e.action = a
		e.pressed = true
		s._input(e)
		if a == &"ui_left":
			assert_eq(s._hover_key, ShopScreen.RESET_KEY, "w lewo od początku = ostatni kamień")
	assert_eq(Run.counter.resets, 1)
	assert_eq(s._hover_key, "", "po użyciu zablokowany – klawiatura go omija")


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
	for id: StringName in [&"exorcism_bell", &"fear_condenser"]:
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


## Płyty towarów i resetu to kamień zakładek: zwykła, ciemna (nie stać), wciśnięta (wykupione), jaśniejsza pod kursorem.
func test_stones_use_tab_rows() -> void:
	EventBus.disable_log()
	Meta.reset()
	GameAPI.start_life({"seed": 3})
	Run.blood = 0
	Run.counter.shelf.assign([&"trigger_coil", &"crowd"])
	var s := SCENE.instantiate() as ShopScreen
	add_child_autofree(s)
	await wait_process_frames(3)
	var at := func(k: String) -> int: return s._slots[s._slot_index(k)]["frame"].shown_row()
	assert_eq(at.call("w:crowd"), PanelTabButton.ROW_OFF, "nie stać")
	assert_eq(s._reset["frame"].shown_row(), PanelTabButton.ROW_OFF)
	Run.earn(&"blood", 5000, &"test")
	await wait_process_frames(3)
	assert_eq(at.call("w:crowd"), PanelTabButton.ROW_IDLE)
	s.hover("w:crowd")
	assert_eq(at.call("w:crowd"), PanelTabButton.ROW_HOVER)
	s.buy("w:trigger_coil")
	assert_eq(at.call("w:trigger_coil"), PanelTabButton.ROW_DOWN, "wykupione")
