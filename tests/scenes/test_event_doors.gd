# Ekran drzwi eventu (scripts/ui/side_deal/side_deal_doors.gd): malowane drzwi obu firm od razu na ekranie, jedno
# zdanie i liczby z danych, wskazane się uchylają, zamknięte mają kłódkę i nie wpuszczają, wybór i „Omiń” idą przez
# GameAPI, teksty mieszczą się w EN i PL; pasek trasy pokazuje znak wybranej firmy.
extends GutTest

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const SCENE := preload("res://scenes/screens/side_deal/side_deal_screen.tscn")
const Screen := preload("res://scripts/ui/side_deal/side_deal_screen.gd")
const Doors := preload("res://scripts/ui/side_deal/side_deal_doors.gd")
const Bits := preload("res://scripts/ui/side_deal/side_deal_bits.gd")
const ROUTE := preload("res://scripts/ui/route/route_bar.gd")
const PLAN := [[{"kind": "wave", "count": 1}, {"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}]]
const FIRMS: Array[String] = ["nimbus", "sulphur"]


func before_each() -> void:
	Settings.reduce_motion = true
	Flow.start({"phase.route.random": false, "phase.route.event": {"enabled": true, "every_floors": 1, "before": [2]},
		"side_deals.doors.enabled": true, "side_deals.doors.single_chance": 0.0}, PLAN)


func after_each() -> void:
	Flow.stop()
	Settings.reduce_motion = false
	TranslationServer.set_locale("en")


func _screen() -> Screen:
	var s: Screen = SCENE.instantiate()
	add_child_autofree(s)
	assert_true(Flow.until(PhaseSystem.EVENT))
	s.sync(Run.snapshot())
	return s


func _texts(n: Node) -> String:
	var out := ""
	for l: Node in n.find_children("*", "Label", true, false):
		out += (l as Label).text + "\n"
	return out


func test_pictures_are_in_the_manifest() -> void:
	for firm in FIRMS:
		assert_true(UiAssets.has(Bits.art(firm, "door_frame")))
		assert_true(UiAssets.has(Bits.art(firm, "door_leaf")))
		assert_eq(Vector2(UiAssets.frame_size(Bits.art(firm, "door_leaf"), Vector2i.ZERO)), Doors.LEAF.size)
	assert_true(UiAssets.has(&"deal_door_lock"))


func test_shown_at_once_with_numbers_from_data() -> void:
	var s := _screen()
	assert_true(s.visible and s.at_doors())
	for i in FIRMS.size():
		var d: Dictionary = Run.snapshot()["side_deals"]["doors"][i]
		var t := _texts(s.doors.find_child("Room_" + FIRMS[i], true, false))
		assert_string_contains(t, tr(str(d["name_key"])))
		assert_string_contains(t, tr("SIDE_DOOR_%s_HINT" % FIRMS[i].to_upper()))
		assert_string_contains(t, Bits.risk(float(d["risk_pct"])))
		assert_string_contains(t, Bits.chance(float(d["chance_before"])) + "%")
		assert_string_contains(t, Bits.chance(float(d["chance_after"])) + "%")
		assert_false("{" in t)


func test_pointed_door_opens_and_shuts_again() -> void:
	var s := _screen()
	s.doors.buttons[1].grab_focus()
	s.doors._process(0.0)
	assert_eq(s.doors.leaf_frame(1), Doors.OPEN_FRAMES - 1, "Ogranicz ruch: od razu otwarte")
	assert_eq(s.doors.leaf_frame(0), 0)
	s.doors.buttons[0].grab_focus()
	s.doors._process(0.0)
	assert_eq(s.doors.leaf_frame(1), 0)


func test_door_swings_frame_by_frame() -> void:
	var s := _screen()
	Settings.reduce_motion = false
	s.doors.buttons[0].grab_focus()
	s.doors._process(Doors.FRAME_S)
	assert_eq(s.doors.leaf_frame(0), 1)


func test_click_on_the_door_itself_enters() -> void:
	var s := _screen()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	(s.doors.find_child("Room_nimbus", true, false) as Control).gui_input.emit(click)
	s.sync(Run.snapshot())
	assert_false(s.at_doors())
	assert_eq(str(s.papers[0].deal["firm"]), "nimbus")
	assert_eq(ROUTE.node_id(_event_node()), &"route_event_nimbus_current")


func test_only_one_door_open() -> void:
	var s := _screen()
	Run.side_deals.doors[1].merge({"open": false, "why": "door_closed"}, true)
	s.sync(Run.snapshot())
	var room := s.doors.find_child("Room_sulphur", true, false)
	assert_not_null(room.find_child("Lock", true, false))
	assert_null(s.doors.find_child("Room_nimbus", true, false).find_child("Lock", true, false))
	assert_true(s.doors.buttons[1].disabled)
	assert_string_contains(_texts(room), tr("WHY_DOOR_CLOSED"))
	assert_eq((room as Control).gui_input.get_connections().size(), 0)


func test_walk_past_is_free() -> void:
	var s := _screen()
	var had := Run.currency_value(&"blood")
	s.refuse()
	s.hurry()
	assert_ne(Run.phase.phase, PhaseSystem.EVENT)
	assert_eq(Run.currency_value(&"blood"), had)
	assert_eq(Run.side_deals.signed.size(), 0)
	assert_eq(ROUTE.node_id(_event_node()), &"route_event_done", "ominięte – bez znaku firmy")


func test_every_door_node_has_its_picture() -> void:
	for firm in FIRMS:
		for st: String in ["current", "done"]:
			assert_eq(ROUTE.node_id({"kind": "event", "state": st, "door": firm}),
				StringName("route_event_%s_%s" % [firm, st]))
	assert_eq(ROUTE.node_id({"kind": "event", "state": "locked", "door": ""}), &"route_event_locked")


func test_texts_fit() -> void:
	for loc: String in ["en", "pl"]:
		TranslationServer.set_locale(loc)
		var d := Doors.new()
		add_child_autofree(d)
		var list: Array = []
		for i in FIRMS.size():
			var f: Dictionary = DB.side_deals["firms"][i]
			list.append({"firm": FIRMS[i], "open": true, "why": "", "name_key": f["name_key"], "deals": 3,
				"risk_pct": 150.0, "chance_before": 0.031, "chance_after": 0.125})
		d.setup(list)
		for n: Node in d.find_children("*", "Label", true, false):
			var l := n as Label
			if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
				continue
			var h := l.get_theme_font(&"font").get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, l.size.x,
				l.get_theme_font_size(&"font_size")).y
			assert_lte(h, l.size.y + 1.0, "%s: %s" % [loc, l.text])


func _event_node() -> Dictionary:
	for n: Dictionary in Run.phase.route_nodes():
		if n["kind"] == "event":
			return n
	return {}
