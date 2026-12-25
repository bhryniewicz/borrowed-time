# Teczka przedmiotów (GearFolder), druk „Wykaz wyposażenia” (GearSheet), kafelki w Sklepie (GearShelf).
extends GutTest

const Calm := preload("res://tests/fixtures/calm.gd")
const SHOP := preload("res://scenes/screens/shop/shop_screen.tscn")

var _host: Control


func before_each() -> void:
	EventBus.disable_log()
	Meta.reset()
	Settings.persist = false
	Settings.set_value(&"reduce_motion", true)
	GearItems.sample = []
	Calm.apply()  # towary na czas i za czas sa w Sklepie tylko ze zrodlem counter
	GameAPI.start_life({"seed": 3})
	_host = Control.new()
	_host.size = Vector2(1920, 1080)
	add_child_autofree(_host)


func after_each() -> void:
	GearItems.sample = []
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Settings.set_value(&"reduce_motion", false)
	Meta.reset()


func _buy(id: String) -> void:
	Run.counter.shelf.assign([StringName(id)])
	Run.earn(&"blood", 2000, &"test")
	Run.earn(&"souls", 2000, &"test")
	assert_true(GameAPI.decide({"id": "buy_counter", "params": {"item": id}}).get("ok"), "kupno %s" % id)


func _folder() -> GearFolder:
	var f := GearFolder.new()
	f.host = _host
	_host.add_child(f)
	return f


static func _click(at := Vector2.ZERO) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = at
	e.global_position = at
	return e


func test_list_reads_kept_items_only() -> void:
	assert_eq(GearItems.list().size(), 0, "nowe życie – nic")
	_buy("hour_vial")
	assert_eq(GearItems.list().size(), 0, "piasek zużyty od razu – nie ma czego nosić")
	_buy("bloodletting")
	_buy("bloodletting")
	Run.effects.unlocked_items[&"grace"] = &"test"  # od 25.12.2026 poza pula (Laska bez skutku na pulapki)
	_buy("grace")
	var l := GearItems.list()
	assert_eq(l.map(func(i: Dictionary) -> String: return i["id"]), ["bloodletting", "grace"])
	assert_eq(int(l[0]["count"]), 2, "dwie sztuki w jednym wierszu")
	assert_eq(str(l[0]["scope"]), "life")
	for it in l:
		assert_false(str(it["desc"]).contains("{"), "liczby wstawione: %s" % it["desc"])


func test_folder_opens_sheet_and_three_ways_close() -> void:
	_buy("bloodletting")
	var f := _folder()
	for way: String in ["tło", "X", "Esc"]:
		f._gui_input(_click())
		var s := f.sheet
		assert_true(is_instance_valid(s) and s.is_inside_tree(), "klik w teczkę otwiera druk")
		assert_eq(s.rows.size(), 1)
		assert_false(Hourglass.is_paused(), "czas leci przy otwartym druku")
		assert_eq(s._sheet.position, ((s.size - s._sheet.size) * 0.5).round(), "na środku ekranu")
		var got: Array[int] = []  # bez watch_signals: druk zwalnia się w trakcie testu
		s.closed.connect(func() -> void: got.append(1))
		match way:
			"tło":
				get_viewport().push_input(_click(Vector2(60, 500)), true)
			"X":
				s.close_button.pressed.emit()
			"Esc":
				var e := InputEventAction.new()
				e.action = &"ui_cancel"
				e.pressed = true
				get_viewport().push_input(e)
		assert_eq(got.size(), 1, "zamyka: %s" % way)
		await wait_process_frames(2)


func test_click_on_paper_keeps_sheet_open() -> void:
	_buy("bloodletting")
	var f := _folder()
	f.open()
	await wait_process_frames(1)
	var row := f.sheet.rows[0]
	for at: Vector2 in [Vector2(960, 700), row.global_position + row.size * 0.5]:
		get_viewport().push_input(_click(at), true)
		assert_false(f.sheet.is_queued_for_deletion())
	assert_eq(row.mouse_filter, Control.MOUSE_FILTER_IGNORE, "wiersz tylko do czytania")
	assert_eq(f.sheet.find_children("*", "BaseButton", true, false), [f.sheet.close_button], "jedyny przycisk: ×")
	f.sheet.close()


func test_empty_folder_is_inactive() -> void:
	var f := _folder()
	assert_eq(f._count.text, "", "pusta teczka bez liczby")
	f.hover(true)
	assert_false(f._tip.visible, "bez reakcji na najechanie")
	assert_eq(f.mouse_default_cursor_shape, Control.CURSOR_ARROW)
	f._gui_input(_click())
	assert_null(f.sheet, "bez przedmiotów wykaz się nie otwiera")
	_buy("bloodletting")
	f._gui_input(_click())
	assert_not_null(f.sheet, "pierwszy przedmiot – wykaz od razu dostępny")
	f.sheet.close()


func test_life_end_closes_sheet() -> void:
	_buy("bloodletting")
	var f := _folder()
	f.open()
	GameAPI.end_life(&"test")
	await wait_process_frames(2)
	assert_false(is_instance_valid(f.sheet), "druk znika z końcem zlecenia")


## Wiersze mieszczą się na papierze, a opisy w wierszach – w obu językach.
func test_rows_fit_paper() -> void:
	var was := TranslationServer.get_locale()
	for loc: String in ["en", "pl"]:
		TranslationServer.set_locale(loc)
		for n: int in [1, 6, 7, 15]:
			GearItems.sample = []
			for i in n:
				var e := GearItems.entry(DB.counter_item(&"bloodletting"), 2)
				e["desc"] = PerkStrip.perk_item(DB.perk(&"clockwork_heart"))["desc"]  # długi, zawijany
				GearItems.sample.append(e)
			var s := GearSheet.new()
			_host.add_child(s)
			await wait_process_frames(1)
			var last := s.rows[-1]
			assert_lte(last.position.y + last.size.y, s._sheet.size.y - GearSheet.ROWS.y + 1.0, "%d pozycji" % n)
			for l: Node in last.find_children("*", "Label", true, false):
				assert_lte((l as Label).position.x + (l as Label).size.x, last.size.x + 1.0, "%s w wierszu" % l.name)
				assert_lte((l as Label).size.y, last.size.y + 1.0, "%s: wysokość" % l.name)
			s.close()
			await wait_process_frames(1)
	TranslationServer.set_locale(was)


func test_shop_tiles_follow_purchases() -> void:
	if not GearShelf.ENABLED:
		pass_test("wyłączone")
		return
	var s := SHOP.instantiate() as ShopScreen
	add_child_autofree(s)
	await wait_process_frames(3)
	assert_eq(s._gear.tiles().size(), 0, "nic nie kupione – bez kafelków")
	_buy("bloodletting")
	await wait_process_frames(3)
	assert_eq(s._gear.tiles().size(), 1, "kupiony przedmiot dostaje kafelek")
	s._gear.point(0)
	assert_not_null(s._gear.find_child("Tip", false, false), "dymek po najechaniu")


## Teczka ma stałe miejsce: pasek perków zaczyna się daleko za nią (przy 12 płytkach bliżej) i mieści się w polu.
func test_perk_strip_leaves_room_for_folder() -> void:
	var strip := PerkStrip.new()
	_host.add_child(strip)
	var field := 1920.0 - SidePanelJ4.frame_width()
	strip.place(field, GearFolder.KEEP, GearFolder.KEEP_MIN)
	for n: int in [1, 10, 12]:
		strip.set_items(PerkStrip.demo_items(n))
		var t := strip.tiles()
		assert_eq(t.size(), n)
		assert_gte(t[0].position.x, GearFolder.KEEP if n <= 10 else GearFolder.KEEP_MIN, "%d płytek: teczka stoi osobno" % n)
		assert_lte(t[-1].position.x + PerkStrip.TILE.x + 4.0, field - 20.0, "%d płytek: w polu" % n)
		if n > 1:
			assert_gte(t[1].position.x - t[0].position.x, PerkStrip.TILE.x + 4.0, "%d płytek: bez nakładania" % n)
		if n == 10:  # maksimum na bieg – równy odstęp
			var step := t[1].position.x - t[0].position.x
			for i in range(2, n):
				assert_eq(t[i].position.x - t[i - 1].position.x, step, "odstęp %d" % i)
