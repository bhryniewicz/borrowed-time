# Drzwi dróg (road_door.gd) i okienka zapowiedzi fali (scripts/ui/roads/wave_sign.gd): w każdej sali i każdym układzie
# gniazd, przy każdej liczbie rodzajów, przed falą i w walce mieszczą się w polu, nie leżą na gniazdach, drzwiach ani
# na sobie.
extends GutTest

const SIGN := preload("res://scripts/ui/roads/wave_sign.gd")
const DOOR := preload("res://scripts/ui/roads/road_door.gd")
const EMERGE := preload("res://scripts/ui/roads/portal_emerge.gd")
const ROOM := preload("res://scripts/systems/room_layout.gd")
const FIELD := Vector2(1401, 1080)
const BODY := Vector2(110, 138)  # bryła Maszyny nad podstawą
const KINDS: Array[String] = ["light", "medium", "heavy", "contrite", "hardened", "timebomb"]
const ROUTE_BOTTOM := 40.0
const SLACK := 12.0
const CORNER := 18.0  # Maszyna stoi przed drzwiami i może zasłonić tylko ich róg


var _default := DOOR.portals()


func after_each() -> void:
	_style(DOOR.PORTALS)


func _style(style: String) -> void:
	DB.balance.override(DOOR.CONFIG + ".style", style)


func test_every_entry_has_a_spot_and_icons() -> void:
	for style: String in ["gates", DOOR.PORTALS]:
		_style(style)
		for id: String in ROOM.layouts()[0]["entries"]:
			assert_true(SIGN.SPOTS.has(id), id)
			assert_true(UiAssets.has_file(DOOR.art_of(id)), "%s %s" % [style, id])
	for k: String in KINDS:
		assert_true(UiAssets.has(StringName("wave_window_%s" % k)), k)
	for k: String in ["miniboss", "boss"]:
		assert_true(UiAssets.has(StringName("icons_waves_%s_next" % k)), k)


## Same grafiki: żadnej liczby ani tekstu, najwyżej pięć okienek i wielokropek; liczba sztuk niczego nie zmienia.
func test_windows_show_pictures_only() -> void:
	var host := Control.new()
	host.size = FIELD
	add_child_autofree(host)
	var b := SIGN.new()
	host.add_child(b)
	b.setup("n", Rect2(), 1.0)
	b.sync({"kinds": KINDS.map(func(k: String) -> Dictionary: return {"weight": k, "count": 9})}, "main", false)
	assert_eq(b.find_children("*", "Label", true, false).size(), 0)
	assert_eq(b.find_children("*", "TextureRect", true, false).size(), SIGN.MAX)
	for c: Control in b.find_children("*", "PanelContainer", true, false):
		assert_false(c.tooltip_text.contains("9"), c.tooltip_text)


func test_door_opens_and_closes() -> void:
	_style("gates")
	var d := DOOR.new()
	add_child_autofree(d)
	d.setup("nw", Vector2(100, 100))
	d.sync(false, 5.0)
	assert_false(d.is_open())
	d.sync(true, 5.0)
	assert_true(d.is_open())
	d.sync(false, 5.0)
	assert_false(d.is_open())


## Portale są domyślne (decyzja autora 02.01.2027): zapowiedź jaśniejsza niż uśpiony,
## po wyjściu wszystkich w fali gaśnie.
func test_portal_states() -> void:
	assert_true(_default)
	_style(DOOR.PORTALS)
	var d := DOOR.create() as DOOR
	add_child_autofree(d)
	d.setup("nw", Vector2(100, 100))
	var asleep: float = d.get(&"_power")
	d.sync(false, 5.0, true)
	assert_gt(d.get(&"_power"), asleep)
	assert_false(d.is_open())
	d.sync(true, 5.0, false, true)
	assert_true(d.is_open())
	d.sync(false, 5.0, false, true)
	assert_lt(d.get(&"_power"), asleep)
	d.sync(false, 5.0)
	assert_almost_eq(d.get(&"_power"), asleep, 0.001)


## Stwór rusza z otworu portalu, a po `way_px` drogi stoi dokładnie na swoim miejscu, pełny i w swoich barwach.
func test_creature_comes_out_of_the_portal() -> void:
	for id: String in ROOM.layouts()[0]["entries"]:
		var host := Control.new()
		add_child_autofree(host)
		var fig := Control.new()
		host.add_child(fig)
		var p: Array = ROOM.layout()["entries"][id]["points"][0]
		var start := Vector2(p[0], p[1])
		var mat := ShaderMaterial.new()
		var e := EMERGE.new()
		e.begin(fig, mat, id, 3)
		assert_lt(fig.scale.x, 1.0, id)
		assert_eq(float(mat.get_shader_parameter(&"gate")), 1.0, id)
		var at := start + e.shift(start, 0.0)
		assert_true(DOOR.rect_of(id, start).grow(70.0).has_point(at), "%s %s" % [id, at])
		e._process(5.0)
		assert_eq(e.shift(start, 500.0), Vector2.ZERO, id)
		assert_eq(fig.scale, Vector2.ONE, id)
		assert_eq(float(mat.get_shader_parameter(&"gate")), 0.0, id)
		assert_eq(float(mat.get_shader_parameter(&"fog")), 0.0, id)


## „Ogranicz ruch”: samo przenikanie, bez zmiany wielkości, przycinania i barwy mgły.
func test_calm_exit_only_fades() -> void:
	var before := Settings.reduce_motion
	Settings.reduce_motion = true
	var host := Control.new()
	add_child_autofree(host)
	var fig := Control.new()
	host.add_child(fig)
	var mat := ShaderMaterial.new()
	var e := EMERGE.new()
	e.begin(fig, mat, "nw", 3)
	Settings.reduce_motion = before
	assert_eq(fig.scale, Vector2.ONE)
	assert_eq(fig.modulate.a, 0.0)
	assert_null(mat.get_shader_parameter(&"gate"))
	e._process(0.2)
	assert_eq(fig.modulate.a, 1.0)


## Stwór, który już idzie (wczytana gra), nie wychodzi drugi raz; przy drzwiach – po dawnemu.
func test_who_comes_out_of_the_portal() -> void:
	assert_true(EMERGE.wanted({"dist": 2.0, "lap": 0}))
	assert_false(EMERGE.wanted({"dist": 400.0, "lap": 0}))
	assert_false(EMERGE.wanted({"dist": 2.0, "lap": 1}))
	_style("gates")
	assert_false(EMERGE.wanted({"dist": 2.0, "lap": 0}))


## Drzwi nie wchodzą na Maszyny w żadnym układzie i całe mieszczą się w polu; portale tak samo.
func test_doors_stay_off_nests() -> void:
	for style: String in ["gates", DOOR.PORTALS]:
		_style(style)
		_doors_off_nests()


func _doors_off_nests() -> void:
	for l: Dictionary in ROOM.layouts():
		for id: String in l["entries"]:
			var p: Array = l["entries"][id]["points"][0]
			var r := DOOR.rect_of(id, Vector2(p[0], p[1]))
			r = Rect2(r.position * 0.9937 + Vector2(6, -56), r.size)
			assert_true(Rect2(Vector2.ZERO, FIELD).encloses(r), "w polu %s %s" % [id, r])
			for n: Dictionary in l["nests"]:
				var foot := Vector2(n["x"], n["y"]) * 0.9937 + Vector2(6, -56)
				var body := Rect2(foot - Vector2(BODY.x * 0.5, BODY.y), BODY).grow(-SLACK)
				var common := body.intersection(r).size
				assert_lt(minf(common.x, common.y), CORNER, "%s: %s na %s" % [l["id"], id, n["id"]])


func test_signs_fit_and_do_not_overlap() -> void:
	for style: String in ["gates", DOOR.PORTALS]:
		_style(style)
		_signs_fit()


func _signs_fit() -> void:
	var host := Control.new()
	host.size = FIELD
	add_child_autofree(host)
	var bodies: Array[Rect2] = []
	for l: Dictionary in ROOM.layouts():
		for n: Dictionary in l["nests"]:
			var foot := Vector2(n["x"], n["y"]) * 0.9937 + Vector2(6, -56)
			bodies.append(Rect2(foot - Vector2(BODY.x * 0.5, BODY.y), BODY).grow(-SLACK))
	for room: String in DB.rooms["rooms"]:
		for n in range(1, KINDS.size() + 1):
			for now: bool in [false, true]:
				var rects: Array[Rect2] = []
				for id: String in DB.rooms["rooms"][room]["paths"]:
					var p: Array = ROOM.layouts()[0]["entries"][id]["points"][0]
					var door := DOOR.rect_of(id, Vector2(p[0], p[1]))
					rects.append(Rect2(door.position * 0.9937 + Vector2(6, -56), door.size))
				for id: String in DB.rooms["rooms"][room]["paths"]:
					var b := SIGN.new()
					host.add_child(b)
					b.setup(id, Rect2(), 1.0)
					var kinds := KINDS.slice(0, n).map(func(k: String) -> Dictionary: return {"weight": k, "count": 9})
					b.sync({"kinds": kinds}, "main" if n < 5 else "", now)
					var r := b.rect()
					var what := "%s/%s ×%d %s %s" % [room, id, n, now, r]
					assert_true(Rect2(Vector2(0, ROUTE_BOTTOM), FIELD).encloses(r), "w polu " + what)
					for o in bodies + rects:
						assert_false(o.intersects(r), "nakłada się na %s: %s" % [o, what])
					rects.append(r)
					b.free()
