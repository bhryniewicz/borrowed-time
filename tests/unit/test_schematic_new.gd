extends GutTest
# SchematicSystem – stan „nowy” (nieobejrzany) schematu: zdobycie dowolna droga (poza Maszyna startowa) -> new,
# akcja schematics_mark_seen (wszystkie / wybrane ids) -> obejrzany + schematics_seen; zapis zycia w toku i stary
# zapis bez pola new_ids (= wszystko obejrzane).

const Recorder := preload("res://tests/fixtures/event_recorder.gd")


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 51})


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _sch() -> SchematicSystem:
	return Run.schematics


## Dwa schematy do zdobycia (nie kupione, nie legendarne).
func _ids(n: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for d in SchematicSystem.all_defs():
		if not d.legendary and not _sch().is_bought(d.id) and out.size() < n:
			out.append(d.id)
	return out


func _node(id: StringName) -> Dictionary:
	for n: Variant in GameAPI.snapshot()["run"]["schematics"]["nodes"]:
		if str(n["id"]) == String(id):
			return n
	return {}


func _mark_action() -> Dictionary:
	for a in GameAPI.available_actions():
		if a["id"] == SchematicSystem.ACTION_MARK_SEEN:
			return a
	return {}


func test_start_machine_not_new() -> void:
	assert_eq(_sch().new_ids.size(), 0, "Maszyna startowa nie jest nowa")
	assert_eq(int(GameAPI.snapshot()["run"]["schematics"]["new_count"]), 0)
	var a := _mark_action()
	assert_false(a.is_empty(), "akcja zawsze na liscie w zyciu")
	assert_false(bool(a["enabled"]))
	assert_eq(a["why_disabled"], SchematicSystem.WHY_NONE_NEW)
	assert_false(bool(GameAPI.decide({"id": "schematics_mark_seen", "params": {}})["ok"]), "nic nowego -> not_available")


func test_grant_makes_new_and_counts() -> void:
	var ids := _ids(2)
	var rec: RefCounted = Recorder.new([&"schematic_bought"])
	_sch().grant(ids[0], SchematicSystem.SOURCE_OFFER)
	_sch().grant(ids[1], &"reel_win")
	var evs: Array = rec.call(&"of", "schematic_bought")
	rec.call(&"stop")
	assert_true(bool(_node(ids[0])["new"]))
	assert_true(bool(_node(ids[1])["new"]))
	var snap: Dictionary = GameAPI.snapshot()["run"]["schematics"]
	assert_eq(int(snap["new_count"]), 2)
	assert_eq(snap["new_ids"], [String(ids[0]), String(ids[1])])
	assert_eq(evs.size(), 2)
	assert_true(bool(evs[1]["new"]))
	assert_eq(int(evs[1]["new_count"]), 2)
	assert_true(bool(_mark_action()["enabled"]))


func test_mark_seen_some_then_all() -> void:
	var ids := _ids(2)
	for id in ids:
		_sch().grant(id, SchematicSystem.SOURCE_DEBUG)
	var rec: RefCounted = Recorder.new([&"schematics_seen"])
	var r := GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": [String(ids[0])]}})
	assert_true(bool(r["ok"]))
	assert_eq(r["result"]["ids"], [String(ids[0])])
	assert_false(bool(_node(ids[0])["new"]))
	assert_true(bool(_node(ids[1])["new"]))
	assert_eq(int(GameAPI.snapshot()["run"]["schematics"]["new_count"]), 1)
	r = GameAPI.decide({"id": "schematics_mark_seen", "params": {}})
	assert_true(bool(r["ok"]))
	assert_false(bool(_node(ids[1])["new"]))
	assert_eq(int(r["result"]["new_count"]), 0)
	var evs: Array = rec.call(&"of", "schematics_seen")
	rec.call(&"stop")
	assert_eq(evs.size(), 2)
	assert_eq(int(evs[0]["new_count"]), 1)
	assert_eq(int(evs[1]["new_count"]), 0)
	assert_false(bool(_mark_action()["enabled"]))


func test_new_life_clears() -> void:
	_sch().grant(_ids(1)[0], SchematicSystem.SOURCE_DEBUG)
	GameAPI.end_life(&"test")
	GameAPI.start_life({"seed": 52})
	assert_eq(_sch().new_ids.size(), 0)


func test_save_round_trip() -> void:
	var ids := _ids(2)
	for id in ids:
		_sch().grant(id, SchematicSystem.SOURCE_DEBUG)
	_sch().mark_seen([String(ids[1])])
	var d := Save.run_to_dict()
	assert_eq(Save.apply_run_dict(d), "")
	assert_true(bool(_node(ids[0])["new"]))
	assert_false(bool(_node(ids[1])["new"]))
	assert_eq(int(GameAPI.snapshot()["run"]["schematics"]["new_count"]), 1)


func test_old_save_without_field_all_seen() -> void:
	var ids := _ids(1)
	_sch().grant(ids[0], SchematicSystem.SOURCE_DEBUG)
	var d := Save.run_to_dict()
	var st: Dictionary = JSON.to_native(d["state"])
	var fields: Dictionary = st["systems"]["schematics"]
	fields.erase("new_ids")
	fields.erase(&"new_ids")
	d["state"] = JSON.from_native(st)
	assert_eq(Save.apply_run_dict(d), "")
	assert_true(_sch().is_bought(ids[0]), "schemat wrocil z zapisu")
	assert_false(bool(_node(ids[0])["new"]), "stary zapis: wszystko obejrzane")
	assert_eq(int(GameAPI.snapshot()["run"]["schematics"]["new_count"]), 0)
