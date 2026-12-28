# Ekran „Co dalej?” (scripts/ui/room_choice/): tyle drzwi, ile daje logika, nazwa, ikona rodzaju i liczba stworów na
# tabliczce, wskazane się uchylają, wybór idzie przez GameAPI, pasek trasy zdradza pokój dopiero po wyborze,
# teksty EN i PL.
extends GutTest

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const SCENE := preload("res://scenes/screens/room_choice/room_choice_screen.tscn")
const Screen := preload("res://scripts/ui/room_choice/room_choice_screen.gd")
const Door := preload("res://scripts/ui/room_choice/room_door.gd")
const Doors := preload("res://scripts/ui/side_deal/side_deal_doors.gd")
const PHOTO := &"level_photo_1_1"
const PATH := "phase.route.choice."
const PLAN := [
	{"kind": "wave", "count": 1, "stops": [], "template": "standard"},
	{"kind": "wave", "count": 8, "stops": ["choice"], "template": "standard"},
	{"kind": "wave", "count": 2, "stops": [], "template": "standard"},
	{"kind": "horde", "count": 1, "stops": [], "template": ""},
]


func before_each() -> void:
	Settings.reduce_motion = true


func after_each() -> void:
	GameAPI.clock_ui = false
	Flow.stop()
	Settings.reduce_motion = false
	TranslationServer.set_locale("en")


func _open(ids: Array) -> Screen:
	DB.reset_overrides()
	var pool: Dictionary = DB.balance.get_value(PATH + "pool")
	var mine := {}
	for id: String in ids:
		mine[id] = pool[id]
	Flow.start({PATH + "pool": mine, PATH + "doors_min": ids.size(), PATH + "doors_max": ids.size()}, [PLAN, PLAN])
	assert_true(Flow.until(PhaseSystem.CHOICE))
	var s: Screen = SCENE.instantiate()
	add_child_autofree(s)
	s.sync(Run.snapshot(), PHOTO)
	return s


func _door_of(s: Screen, kind: String) -> Door:
	for d in s.doors:
		if str(d.data["kind"]) == kind:
			return d
	return null


func _texts(n: Node) -> String:
	var out := ""
	for l: Node in n.find_children("*", "Label", true, false):
		out += (l as Label).text + "\n"
	return out


func _kinds() -> Array:
	return Run.phase.route_nodes().map(func(n: Dictionary) -> String: return n["kind"])


func test_game_waits_for_the_player() -> void:
	assert_false(bool(DB.balance.get_value(PATH + "auto_pick_on_screen")))
	_open(["swarm", "elite"])
	GameAPI.clock_ui = true
	GameAPI.advance(5)
	assert_eq(Run.phase.phase, PhaseSystem.CHOICE)


func test_pictures_are_in_the_manifest() -> void:
	for kind: String in ["battle", "shop"]:
		assert_true(UiAssets.has(StringName("choice_%s_door_frame" % kind)))
		var leaf := StringName("choice_%s_door_leaf" % kind)
		assert_eq(Vector2(UiAssets.frame_size(leaf, Vector2i.ZERO)), Doors.LEAF.size)
		assert_true(UiAssets.has(Door.icon_id({"kind": kind})))


func test_doors_from_the_logic() -> void:
	for ids: Array in [["swarm", "elite"], ["swarm", "elite", "shop"]]:
		var s := _open(ids)
		assert_true(s.visible)
		assert_eq(s.doors.size(), ids.size())
		for d in s.doors:
			var t := _texts(d)
			assert_string_contains(t, tr(str(d.data["name_key"])))
			assert_eq(t.contains(tr("UI_CHOICE_COUNT_FMT").format({"n": d.data["count"]})), int(d.data["count"]) > 0)
			assert_false("{" in t)
			var r := d.get_global_rect()
			assert_true(Rect2(0, 100, 1920, 980).encloses(r), str(r))
		assert_false(s.doors[0].get_global_rect().intersects(s.doors[1].get_global_rect()))


func test_pointed_door_opens_and_shuts_again() -> void:
	var s := _open(["swarm", "shop"])
	s.doors[0].button.grab_focus()
	s.doors[0]._process(0.0)
	assert_eq(s.doors[0].at, Doors.OPEN_FRAMES - 1)
	s.doors[1].button.grab_focus()
	s.doors[0]._process(0.0)
	assert_eq(s.doors[0].at, 0)


func test_click_on_the_door_picks_and_bar_shows_the_room() -> void:
	var s := _open(["swarm", "shop"])
	assert_false(_kinds().has("shop"), "przed wyborem pasek milczy")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	(_door_of(s, "shop").get_node(^"Room") as Control).gui_input.emit(click)
	assert_true(s.locked())
	assert_eq(Run.phase.phase, PhaseSystem.CHOICE, "decyzja dopiero po zgaszeniu ekranu")
	s.hurry()
	assert_eq(Run.phase.phase, PhaseSystem.SHOP)
	assert_true(_kinds().has("shop"))
	s.sync(Run.snapshot(), PHOTO)
	assert_false(s.visible)


func test_menu_hides_and_brings_back() -> void:
	var s := _open(["swarm", "elite"])
	assert_true(Flow.act(&"open_menu"))
	s.sync(Run.snapshot(), PHOTO)
	assert_false(s.visible)
	assert_true(Flow.act(&"resume"))
	s.sync(Run.snapshot(), PHOTO)
	assert_true(s.visible)


func test_every_door_fits_in_both_languages() -> void:
	var pool: Dictionary = DB.balance.get_value(PATH + "pool")
	for loc: String in ["en", "pl"]:
		TranslationServer.set_locale(loc)
		for id: String in pool:
			for w: float in Screen.DOOR_W:
				var d := Door.new()
				add_child_autofree(d)
				var o: Dictionary = (pool[id] as Dictionary).merged({"index": 0, "id": id, "count": 88,
					"firm": "sulphur" if id == "event" else ""})
				d.setup(o, PHOTO, w)
				_check_fit(d, "%s %s %d" % [loc, id, w])


func _check_fit(d: Door, what: String) -> void:
	for n: Node in d.find_children("*", "Label", true, false):
		var l := n as Label
		if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
			continue
		var h := l.get_theme_font(&"font").get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, l.size.x,
			l.get_theme_font_size(&"font_size")).y
		assert_lte(h, l.size.y + 1.0, "%s: %s" % [what, l.text])
		assert_false(l.get_rect().intersects(d.button.get_rect()), "%s: napis pod przyciskiem" % what)
