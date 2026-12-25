# Zamknieta rodzina pulapek (25.12.2026): Pieczecie otwiera towar Sklepu seal_kit; stan w Run i w zapisie zycia.
extends GutTest

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const SEAL: StringName = &"seal"
const ITEM: StringName = &"seal_kit"


func before_each() -> void:
	Flow.start()


func after_each() -> void:
	Flow.stop()


func _builds() -> Dictionary:
	var out := {}
	for a in GameAPI.available_actions():
		if a["id"] == &"build_machine":
			out[str(a["params"]["machine"])] = a
	return out


func _family(id: String) -> Dictionary:
	for f: Dictionary in Run.snapshot()["families"]:
		if f["id"] == id:
			return f
	return {}


func _buy() -> Dictionary:
	if not Run.counter.shelf.has(ITEM):
		Run.counter.shelf.append(ITEM)
	Run.blood = 1000
	return GameAPI.decide({"id": "buy_counter", "params": {"item": String(ITEM)}})


func test_locked_at_start() -> void:
	assert_true(_family("seal")["locked"])
	assert_eq((_family("seal")["machines"] as Array).size(), 4)
	assert_false(_family("mech")["locked"])
	var builds := _builds()
	for d: MachineDef in DB.machines_by_family(SEAL):
		assert_false(builds[String(d.id)]["enabled"])
		assert_eq(String(builds[String(d.id)]["why_disabled"]), "family_locked")
	assert_false(bool(GameAPI.decide({"id": "build_machine", "params": {"machine": "seal_generator"}})["ok"]))


func test_shop_item_unlocks_whole_family() -> void:
	var rec := Recorder.new([&"family_unlocked"])
	assert_true(bool(_buy()["ok"]))
	rec.stop()
	assert_eq(Run.blood, 1000 - int(DB.balance.get_value("counter.seal_kit_cost")))
	assert_eq(rec.of("family_unlocked")[0]["family"], "seal")
	assert_false(_family("seal")["locked"])
	assert_true(bool(_builds()["seal_generator"]["enabled"]))
	for d: MachineDef in DB.machines_by_family(SEAL):
		assert_true(Run.machines.is_unlocked(d))
	assert_eq(String(Run.counter.can_buy(ITEM)["why"]), "limit", "drugi raz sie nie da")


func test_bonus_skips_locked_family() -> void:
	Meta.scars = 1000
	assert_gt(ReelSystem.schematic_candidates().size(), 0)
	for id in ReelSystem.schematic_candidates():
		assert_ne(SchematicSystem.def_of(id).family, SEAL)


func test_unlock_survives_save_and_resets_with_life() -> void:
	_buy()
	var d := Save.run_to_dict()
	assert_eq(Save.apply_run_dict(JSON.parse_string(JSON.stringify(d))), "")
	assert_false(Run.is_family_locked(SEAL))
	assert_true(Run.schematics.is_bought(&"sin_archive"))
	Flow.stop()
	Flow.start()
	assert_true(Run.is_family_locked(SEAL))
