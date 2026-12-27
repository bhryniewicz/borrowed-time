# Tabliczki zapowiedzi fali (scripts/ui/roads/wave_sign.gd): w każdej sali i każdym układzie gniazd, przy każdej
# liczbie rodzajów, przed falą i w walce mieszczą się w polu, nie leżą na gniazdach ani na sobie.
extends GutTest

const SIGN := preload("res://scripts/ui/roads/wave_sign.gd")
const ROOM := preload("res://scripts/systems/room_layout.gd")
const FIELD := Vector2(1401, 1080)
const BODY := Vector2(110, 138)  # bryła Maszyny nad podstawą
const KINDS: Array[String] = ["light", "medium", "heavy", "contrite", "hardened", "timebomb"]
const ROUTE_BOTTOM := 40.0
const SLACK := 12.0


func test_every_entry_has_a_spot_and_icons() -> void:
	for id: String in ROOM.layouts()[0]["entries"]:
		assert_true(SIGN.SPOTS.has(id), id)
	for k: String in KINDS + (["miniboss", "boss"] as Array[String]):
		for s: String in ["next", "now"]:
			assert_true(UiAssets.has(StringName("icons_waves_%s_%s" % [k, s])), k)


func test_signs_fit_and_do_not_overlap() -> void:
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
					var b := SIGN.new()
					host.add_child(b)
					b.setup(id, Vector2.ZERO, 1.0)
					var kinds := KINDS.slice(0, n).map(func(k: String) -> Dictionary: return {"weight": k, "count": 9})
					b.sync({"kinds": kinds}, "main" if n < 5 else "", now)
					var r := b.rect()
					var what := "%s/%s ×%d %s %s" % [room, id, n, now, r]
					assert_true(Rect2(Vector2(0, ROUTE_BOTTOM), FIELD).encloses(r), "w polu " + what)
					for o in bodies + rects:
						assert_false(o.intersects(r), "nakłada się na %s: %s" % [o, what])
					rects.append(r)
					b.free()
