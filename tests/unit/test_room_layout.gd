# RoomLayout: dane sal (data/rooms.json), lamane drog i pozycje na nich.
extends GutTest

const RoomLayout := preload("res://scripts/systems/room_layout.gd")
const Rules := preload("res://scripts/systems/room_layout_rules.gd")
const HubRooms := preload("res://scripts/ui/transitions/_hub.gd")


func after_each() -> void:
	DB.reset_overrides()


func test_data_is_valid() -> void:
	assert_eq(Rules.validate(), [] as Array[String])
	assert_eq(DB.rooms["by_floor_name"], HubRooms.ROOMS, "te same sale co plansze pieter")


func test_validate_catches_broken_data() -> void:
	DB.rooms = DB.rooms.duplicate(true)
	var pool: Array = DB.rooms["layouts"]
	pool[0]["entries"]["n"]["join"] = 5
	pool[0]["nests"][1]["id"] = "n0"
	pool[0]["nests"][2]["x"] = 5000
	DB.balance.override("phase.paths.speed_px_s", 0)
	assert_eq(Rules.validate().size(), 4)
	pool[1]["nests"][0] = {"id": "n0", "x": 700, "y": 640}  # na skrzyzowaniu osemki
	assert_eq(Rules.validate().size(), 5)
	pool[2]["nests"].pop_back()
	pool[3]["entries"].erase("e")
	pool[4]["id"] = "ring"
	assert_eq(Rules.validate().size(), 8)
	DB.rooms["layouts"] = pool.slice(0, 1)
	DB.balance.override("phase.paths.layout", "nie_ma")
	assert_eq(Rules.validate().size(), 6, "za mala pula i nieznany wymuszony uklad")


func test_point_at_walks_entry_then_loops() -> void:
	for l: Dictionary in RoomLayout.layouts():
		DB.rooms = DB.rooms.merged({"layouts": [l]}, true)  # bez zycia obowiazuje pierwszy z puli
		_walk(l)


func _walk(l: Dictionary) -> void:
	for id: String in l["entries"]:
		var e: Dictionary = l["entries"][id]
		var first: Array = e["points"][0]
		var join: Array = l["loop"][int(e["join"])]
		var entry := RoomLayout.entry_len(id)
		assert_eq(RoomLayout.point_at(id, -50.0), Vector2(first[0], first[1]), id)
		assert_eq(RoomLayout.point_at(id, 0.0), Vector2(first[0], first[1]), id)
		assert_almost_eq(RoomLayout.point_at(id, entry), Vector2(join[0], join[1]), Vector2(0.1, 0.1), id)
		assert_almost_eq(RoomLayout.point_at(id, entry + RoomLayout.loop_len()), Vector2(join[0], join[1]),
			Vector2(0.1, 0.1), id)
		var before := RoomLayout.point_at(id, 0.0)
		for d in range(5, 6000, 5):  # bez skokow przez cale okrazenia
			var now := RoomLayout.point_at(id, d)
			assert_true(before.distance_to(now) <= 5.01, "%s: skok na %d px" % [id, d])
			before = now


## Trasa jest rysowana kanciasto: każdy odcinek poziomy, pionowy albo pod 45° (prośba autora 02.01.2027).
func test_roads_are_level_plumb_or_diagonal() -> void:
	for l: Dictionary in RoomLayout.layouts():
		var roads := {"loop": (l["loop"] as Array) + [l["loop"][0]]}
		for id: String in l["entries"]:
			roads[id] = l["entries"][id]["points"]
		for id: String in roads:
			var line: Array = roads[id]
			for i in range(1, line.size()):
				var d := Vector2(line[i][0], line[i][1]) - Vector2(line[i - 1][0], line[i - 1][1])
				assert_ne(d, Vector2.ZERO, "%s %s: punkt powtórzony" % [l["id"], id])
				assert_true(d.x == 0.0 or d.y == 0.0 or absf(d.x) == absf(d.y), "%s %s: krzywy odcinek %d" % [l["id"], id, i])


func test_lap_and_progress() -> void:
	var entry := RoomLayout.entry_len(&"n")
	var loop := RoomLayout.loop_len()
	assert_eq(RoomLayout.progress(&"n", -10.0), 0.0)
	assert_almost_eq(RoomLayout.progress(&"n", entry + loop * 0.5), (entry + loop * 0.5) / (entry + loop), 0.001)
	assert_eq(RoomLayout.lap(&"n", entry + loop * 0.5), 0)
	assert_eq(RoomLayout.lap(&"n", entry + loop + 1.0), 1)
	assert_almost_eq(RoomLayout.progress(&"n", entry + loop + 1.0), (entry + 1.0) / (entry + loop), 0.001)


func test_switched_off() -> void:
	DB.balance.override("phase.paths.enabled", false)
	assert_false(RoomLayout.on())
	assert_eq(RoomLayout.to_json(1), {})
