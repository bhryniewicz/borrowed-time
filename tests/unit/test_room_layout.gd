# RoomLayout: dane sal (data/rooms.json), lamane drog i pozycje na nich.
extends GutTest

const RoomLayout := preload("res://scripts/systems/room_layout.gd")
const HubRooms := preload("res://scripts/ui/transitions/_hub.gd")


func after_each() -> void:
	DB.reset_overrides()


func test_data_is_valid() -> void:
	assert_eq(RoomLayout.validate(), [] as Array[String])
	assert_eq(DB.rooms["by_floor_name"], HubRooms.ROOMS, "te same sale co plansze pieter")


func test_validate_catches_broken_data() -> void:
	DB.rooms = DB.rooms.duplicate(true)
	DB.rooms["entries"]["n"]["join"] = 5
	DB.rooms["nests"][1]["id"] = "n0"
	DB.rooms["nests"][2]["x"] = 5000
	DB.balance.override("phase.paths.speed_px_s", 0)
	assert_eq(RoomLayout.validate().size(), 4)


func test_point_at_walks_entry_then_loops() -> void:
	for id: String in DB.rooms["entries"]:
		var e: Dictionary = DB.rooms["entries"][id]
		var first: Array = e["points"][0]
		var join: Array = DB.rooms["loop"][int(e["join"])]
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
