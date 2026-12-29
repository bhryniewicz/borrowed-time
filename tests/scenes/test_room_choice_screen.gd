# „Co dalej?” na wspólnym ekranie druków (ChoiceFullscreen + ChoiceOffers.room): tyle druków, ile drzwi daje logika,
# nazwa, opis i liczba stworów, malowane drzwi w zdjęciu, pieczątka → `choice_pick`, menu pauzy, teksty EN i PL.
extends GutTest

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const DEAL_DOORS := preload("res://scripts/ui/side_deal/side_deal_doors.gd")
const HALL := &"level_photo_1_1"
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


func test_one_sheet_per_door_and_no_route_bar() -> void:
	for ids: Array in [["swarm", "elite"], ["swarm", "elite", "shop"]]:
		var s := _open(ids)
		assert_eq(s.state, ChoiceFullscreen.St.OPEN)
		assert_string_contains(_texts(s), tr("UI_ROUTE_CHOICE"))
		assert_eq(s.forms().size(), ids.size())
		for i in ids.size():
			var o: Dictionary = _options()[i]
			var t := _texts(s.forms()[i])
			assert_string_contains(t, tr(str(o["name_key"])).to_upper())
			assert_string_contains(t, tr(str(o["desc_key"])))
			var count := tr("UI_CHOICE_COUNT_FMT").format({"n": o["count"]}).to_upper()
			assert_eq(t.contains(count), int(o["count"]) > 0)
			assert_false("{" in t)
		assert_eq(s.find_children("*Route*", "", true, false), [], "bez paska trasy")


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
	s._process(ChoiceFullscreen.REST_S)
	s._process(ChoiceFullscreen.OUT_S)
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


func test_every_room_has_its_picture_and_fits_in_both_languages() -> void:
	var pool: Dictionary = DB.balance.get_value(PATH + "pool")
	for loc: String in ["en", "pl"]:
		TranslationServer.set_locale(loc)
		for id: String in pool:
			for firm: String in ["nimbus", "sulphur"] if pool[id]["kind"] == "event" else [""]:
				var o: Dictionary = (pool[id] as Dictionary).merged({"index": 0, "id": id, "firm": firm,
					"count": 88 if pool[id]["kind"] == "battle" else 0})
				_check_sheet(ChoiceOffers.room(o, HALL), "%s %s %s" % [loc, id, firm])


## Drzwi „?”: znak na zamkniętym skrzydle i podpowiedź, bez pokoju za drzwiami, liczby stworów i nagrody.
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
		var offer := ChoiceOffers.room(o, HALL)
		var files: Array = offer["layers"].map(func(l: Array) -> String:
			var a := l[0] as AtlasTexture
			return ((l[0] if a == null else a.atlas) as Texture2D).resource_path.get_file())
		assert_eq(files, ["choice_mystery_door_leaf.png", "choice_mystery_door_frame.png"], "nic za drzwiami")
		_check_sheet(offer, "%s mystery" % loc)


func _check_sheet(offer: Dictionary, what: String) -> void:
	var sheet := ChoiceSheet.new()
	add_child_autofree(sheet)
	sheet.setup(offer, 1)
	assert_ne(str(offer["kind"]), "", what)
	for l: Array in offer["layers"]:
		var tex := l[0] as AtlasTexture
		assert_true(UiAssets.has(StringName(((l[0] if tex == null else tex.atlas) as Texture2D).resource_path
			.get_file().get_basename().replace("-", "_"))), "%s: grafika z manifestu" % what)
	assert_eq((offer["layers"].back() as Array)[1], Rect2(Vector2.ZERO, DEAL_DOORS.DOOR_ART), "futryna na wierzchu")
	var d := sheet.find_child("Desc", true, false) as Label
	assert_true(ChoiceSheet.fits(d.get_theme_font(&"font"), d.text, d.get_theme_font_size(&"font_size"), d.size),
		"%s: opis w polu" % what)
