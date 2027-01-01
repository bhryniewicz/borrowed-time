# „Co dalej?” (RoomChoiceScreen + ChoiceOffers.room): scena jak na spotkaniach (tło, sztandar, pasek trasy), każda
# opcja to portal ilustracji i tabliczka pod nim (znak pokoju z paska trasy, nazwa, opis, liczba stworów); klik w portal
# albo tabliczkę, strzałki i Enter → stempel → wejście w portal → `choice_pick`; menu pauzy, teksty EN i PL.
extends GutTest

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const SCREEN := preload("res://scripts/ui/route/room_choice_screen.gd")
const PATH := "phase.route.choice."
const PLAN := [
	{"kind": "wave", "count": 1, "stops": [], "template": "standard"},
	{"kind": "wave", "count": 8, "stops": ["choice"], "template": "standard"},
	{"kind": "wave", "count": 2, "stops": [], "template": "standard"},
	{"kind": "horde", "count": 1, "stops": [], "template": ""},
]

var _flow: PhaseOfferFlow


func before_each() -> void:
	Settings.reduce_motion = true


func after_each() -> void:
	GameAPI.clock_ui = false
	Flow.stop()
	Settings.reduce_motion = false
	TranslationServer.set_locale("en")


func _open(ids: Array, over := {}) -> ChoiceFullscreen:
	DB.reset_overrides()
	var pool: Dictionary = DB.balance.get_value(PATH + "pool")
	var mine := {}
	for id: String in ids:
		mine[id] = pool[id]
	Flow.start({PATH + "pool": mine, PATH + "doors_min": ids.size(), PATH + "doors_max": ids.size()}.merged(over, true),
		[PLAN, PLAN])
	assert_true(Flow.until(PhaseSystem.CHOICE))
	_flow = PhaseOfferFlow.new()
	add_child_autofree(_flow)
	_flow.sync(Run.snapshot())
	return _flow.rooms


func _options() -> Array:
	return Run.phase.choice.options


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


func test_one_sheet_per_door() -> void:
	for ids: Array in [["swarm", "elite"], ["swarm", "elite", "shop"]]:
		var s := _open(ids)
		assert_eq(s.state, ChoiceFullscreen.St.OPEN)
		assert_eq(s.forms().size(), ids.size())
		for i in ids.size():
			var o: Dictionary = _options()[i]
			var t := _texts(s.forms()[i])
			assert_string_contains(t, tr(str(o["name_key"])).to_upper())
			assert_string_contains(t, tr(str(o["desc_key"])))
			var count := tr("UI_CHOICE_COUNT_FMT").format({"n": o["count"]}).to_upper()
			assert_eq(t.contains(count), int(o["count"]) > 0)
			assert_false("{" in t)


func test_scene_looks_like_an_encounter() -> void:
	for ids: Array in [["swarm", "elite"], ["swarm", "elite", "shop"]]:
		var s := _open(ids)
		var field := s.get_node("Field") as Control
		assert_eq(field.size, s.size, "tło na cały ekran")
		assert_eq((field.get_node("ScreenBanner") as ScreenBanner).title_key, "UI_ROUTE_CHOICE")
		assert_true(UiAssets.has_file(SCREEN.BG))
		var stop := s.get_node("RouteStop") as SCREEN.ROUTE_STOP
		stop._process(0.0)
		assert_true(stop.bar.visible)
		assert_false(stop.hint.visible, "tu idzie się drzwiami, nie paskiem")
		_check_row(s)
		_flow.drop()
		assert_null(s._stop, "pasek znika z ekranem")


## Portale i tabliczki: po jednym na opcję, tabliczka pod swoim portalem, nic nie nachodzi i nie wystaje.
func _check_row(s: SCREEN) -> void:
	s.set_anchors_preset(Control.PRESET_TOP_LEFT, true)
	for px: Vector2 in [Vector2(1920, 1080), Vector2(1920, 1200), Vector2(1920, 1440)]:  # 16:9, 16:10, 4:3
		s.size = px
		_check_row_at(s)


func _check_row_at(s: SCREEN) -> void:
	var gates := s.portals.gates()
	var row := s.forms()
	assert_eq(gates.size(), row.size())
	var screen := Rect2(Vector2.ZERO, s.size)
	for i in row.size():
		var slip := Rect2(row[i].position, SCREEN.SLIP.BOX)
		var gate: Rect2 = (gates[i] as Control).get_rect()
		assert_true(screen.encloses(slip) and screen.encloses(gate), "na ekranie")
		assert_almost_eq(slip.get_center().x, s.portals.base_of(i).x, 1.0, "pod swoim portalem")
		assert_gt(slip.position.y, gate.end.y, "nie zasłania portalu")
		if i > 0:
			assert_gt(slip.position.x, row[i - 1].position.x + SCREEN.SLIP.BOX.x)


func test_one_option_has_the_middle_portal() -> void:
	var s: SCREEN = _open(["swarm", "elite"])
	s.drop()
	s.open({}, [ChoiceOffers.room(_options()[0])])
	assert_eq(s.portals.slot(0), 1)
	_check_row(s)


func test_portal_points_and_picks() -> void:
	var s: SCREEN = _open(["swarm", "elite", "shop"])
	var gate := s.portals.gates()[2] as Control
	gate.mouse_entered.emit()
	assert_eq(s._cursor, 2)
	assert_eq(s.portals._cursor, 2)
	gate.mouse_exited.emit()
	assert_eq(s._cursor, -1)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	gate.gui_input.emit(click)
	assert_eq(s.state, ChoiceFullscreen.St.PICK)
	assert_eq(s._cursor, 2)


func test_keys_move_between_portals_and_enter_picks() -> void:
	var s: SCREEN = _open(["swarm", "elite"])
	for at: int in [0, 1, 0]:
		s._input(_press(&"ui_right"))
		assert_eq(s.portals._cursor, at)
	s._input(_press(&"ui_accept"))
	assert_eq(s.state, ChoiceFullscreen.St.PICK)


func _press(action: StringName) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	return e


## Bez „Ogranicz ruch”: po stemplu kadr wchodzi w portal, a decyzja zapada dopiero na końcu.
func test_camera_enters_the_portal_before_the_decision() -> void:
	var s: SCREEN = _open(["swarm", "elite"])
	Settings.reduce_motion = false
	var mat := (s.get_node(^"Field/Background") as TextureRect).material as ShaderMaterial
	s._on_hit(1)
	s._point(1)
	s.state = ChoiceFullscreen.St.PICK
	s._process(SCREEN.PORTALS.value("rest_s"))
	assert_eq(s.state, ChoiceFullscreen.St.OUT)
	s._process(SCREEN.PORTALS.value("enter_s") * 0.8)
	assert_gt(float(mat.get_shader_parameter(&"zoom")), 1.5)
	assert_gt(float(mat.get_shader_parameter(&"flood")), 0.3)
	assert_eq(Run.phase.phase, PhaseSystem.CHOICE)
	s._process(SCREEN.PORTALS.value("enter_s"))
	assert_ne(Run.phase.phase, PhaseSystem.CHOICE)


## Powrót z menu pauzy: wózek nie podjeżdża drugi raz.
func test_cart_rides_in_once() -> void:
	var s := _open(["swarm", "elite"])
	assert_true((s._stop as SCREEN.ROUTE_STOP).ride)
	assert_true(Flow.act(&"open_menu"))
	_flow.sync(Run.snapshot())
	assert_true(Flow.act(&"resume"))
	_flow.sync(Run.snapshot())
	assert_false((s._stop as SCREEN.ROUTE_STOP).ride)


func test_stamp_picks_the_door_and_the_stop_becomes_the_room() -> void:
	var s := _open(["swarm", "shop"])
	var before := _kinds()
	var shop := -1
	for o: Dictionary in _options():
		if o["kind"] == "shop":
			shop = int(o["index"])
	s.forms()[shop].chosen.emit()
	assert_eq(s.state, ChoiceFullscreen.St.PICK)
	assert_eq(Run.phase.phase, PhaseSystem.CHOICE, "decyzja dopiero po zgaszeniu ekranu")
	s._process(SCREEN.PORTALS.value("rest_s"))
	assert_eq(Run.phase.phase, PhaseSystem.SHOP)
	assert_eq(_kinds(), before, "na pasku dalej drzwi")
	assert_eq(Run.phase.route_nodes()[1]["room"], "shop")
	_flow.sync(Run.snapshot())
	assert_false(s.visible)


func test_menu_hides_and_brings_back() -> void:
	var s := _open(["swarm", "elite"])
	assert_true(Flow.act(&"open_menu"))
	_flow.sync(Run.snapshot())
	assert_false(s.visible)
	assert_true(Flow.act(&"resume"))
	_flow.sync(Run.snapshot())
	assert_true(s.visible)
	assert_eq(s.forms().size(), 2)


func test_every_room_has_its_sign_and_fits_in_both_languages() -> void:
	var pool: Dictionary = DB.balance.get_value(PATH + "pool")
	for loc: String in ["en", "pl"]:
		TranslationServer.set_locale(loc)
		for id: String in pool:
			for firm: String in ["nimbus", "sulphur"] if pool[id]["kind"] == "event" else [""]:
				var o: Dictionary = (pool[id] as Dictionary).merged({"index": 0, "id": id, "firm": firm,
					"count": 88 if pool[id]["kind"] == "battle" else 0})
				_check_sheet(ChoiceOffers.room(o), "%s %s %s" % [loc, id, firm])


## Portal „?”: znak zapytania i podpowiedź, bez pokoju, liczby stworów i nagrody.
func test_mystery_door_shows_the_sign_and_hides_the_room() -> void:
	for loc: String in ["en", "pl"]:
		TranslationServer.set_locale(loc)
		var s := _open(["swarm", "elite"], {PATH + "mystery.chance": 1.0})
		var o: Dictionary = _options().filter(func(d: Dictionary) -> bool: return d["kind"] == "mystery")[0]
		var form := s.forms()[int(o["index"])]
		var t := _texts(form)
		assert_string_contains(t, tr("UI_CHOICE_MYSTERY").to_upper())
		assert_string_contains(t, tr("UI_CHOICE_MYSTERY_DESC"))
		assert_string_contains(t, tr("UI_CHOICE_COUNT_FMT").format({"n": "?"}).to_upper())
		assert_false(t.contains(tr("UI_CHOICE_NO_CREATURES").to_upper()), "nie obiecuje pustego pokoju")
		var offer := ChoiceOffers.room(o)
		assert_string_starts_with(str(offer["sign"]), "route_mystery_current", "sam znak zapytania")
		_check_sheet(offer, "%s mystery" % loc)


func _check_sheet(offer: Dictionary, what: String) -> void:
	var sheet: ChoiceSheet = SCREEN.SLIP.new()
	add_child_autofree(sheet)
	sheet.setup(offer, 1)
	assert_ne(str(offer["kind"]), "", what)
	assert_true(UiAssets.has_file(offer["sign"]), "%s: znak z manifestu" % what)
	for l: Label in sheet.find_children("*", "Label", true, false):
		if l.name != &"Desc":
			var f := l.get_theme_font(&"font")
			assert_lte(f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size(&"font_size")).x,
				l.size.x, "%s: „%s” w polu" % [what, l.text])
	var d := sheet.find_child("Desc", true, false) as Label
	assert_true(ChoiceSheet.fits(d.get_theme_font(&"font"), d.text, d.get_theme_font_size(&"font_size"), d.size),
		"%s: opis w polu" % what)
