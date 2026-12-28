extends GutTest
# Sloty zaklec automatu bitewnego (8, osmy zablokowany), efekt battle_slot_unlock i limit ladunkow komory jako stat.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Slots := preload("res://scripts/systems/battle_slots.gd")
const PLANS := [[{"kind": "horde", "count": 30}], [{"kind": "horde", "count": 1}]]
const TOTAL := 8
const LAST := TOTAL - 1
const EMPTY := {"index": LAST, "spell_id": null, "locked": false, "why": ""}
const LOCKED := {"index": LAST, "spell_id": null, "locked": true, "why": "spell_slot_locked"}

var rec: RefCounted = null


func before_each() -> void:
	rec = Recorder.new(["battle_slots_changed"])
	Flow.start({}, PLANS)
	GameAPI.advance(1)


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _slots() -> Array:
	return GameAPI.snapshot()["run"]["battle_reels"]["slots"]


func _unlock(source: StringName) -> void:
	assert_true(Run.effects.apply_effect({"type": "battle_slot_unlock"}, source))


func test_eight_slots_last_locked() -> void:
	var list := _slots()
	assert_eq(list.size(), TOTAL)
	var ids := BattleReelSystem.meter_ids()
	assert_eq(ids.size(), LAST)
	for i in LAST:
		assert_eq(list[i], {"index": i, "spell_id": ids[i], "locked": false, "why": ""})
	assert_eq(list[LAST], LOCKED)
	assert_ne(tr("WHY_SPELL_SLOT_LOCKED"), "WHY_SPELL_SLOT_LOCKED")
	assert_eq(rec.call(&"count", "battle_slots_changed"), 0)


func test_unlock_opens_empty_slot_until_source_is_gone() -> void:
	_unlock(&"counter:a")
	assert_eq(_slots()[LAST], EMPTY)
	assert_eq(BattleReelSystem.meter_ids().size(), LAST, "slot czeka na zaklecie")
	_unlock(&"perk:b")
	assert_eq(_slots().size(), TOTAL, "wiecej slotow nie ma")
	Run.effects.remove_source(&"counter:a")
	assert_eq(_slots()[LAST], EMPTY, "trzyma go drugie zrodlo")
	Run.effects.remove_source(&"perk:b")
	assert_eq(_slots()[LAST], LOCKED)
	assert_eq(rec.call(&"of", "battle_slots_changed"),
		[{"open": TOTAL, "prev": LAST, "total": TOTAL}, {"open": LAST, "prev": TOTAL, "total": TOTAL}])


func test_same_source_twice_opens_one_slot() -> void:
	DB.balance.override("battle_reels.slots.open", LAST - 1)
	_unlock(&"perk:b")
	_unlock(&"perk:b")
	assert_eq(Slots.open_count(), LAST)


func test_perk_block_closes_and_returns_slot() -> void:
	_unlock(&"perk:b")
	var stash := PerkBlock.block(&"b")
	assert_eq(_slots()[LAST], LOCKED)
	PerkBlock.restore(stash)
	GameAPI.advance(1)
	assert_eq(_slots()[LAST], EMPTY)
	assert_eq(rec.call(&"count", "battle_slots_changed"), 3)


func test_save_keeps_unlocked_slot() -> void:
	_unlock(&"counter:a")
	var before := JSON.stringify(Run.snapshot())
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_eq(JSON.stringify(Run.snapshot()), before)
	assert_eq(_slots()[LAST], EMPTY)


func test_new_run_starts_locked() -> void:
	_unlock(&"counter:a")
	Flow.start({}, PLANS)
	assert_eq(_slots()[LAST], LOCKED)


func test_lines_mode_has_no_slots() -> void:
	DB.balance.override("battle_reels.mode", "lines")
	assert_eq(_slots(), [])


func test_storage_limit_is_a_stat() -> void:
	assert_eq(BattleReelSystem.max_charges(), 1)
	assert_false(BattleReelSystem.keeps_overflow())
	assert_true(Run.effects.apply_effect(
		{"type": "stat_mod", "stat": "battle_spell_charges_max", "op": "add", "value": 1}, &"perk:x"))
	assert_eq(BattleReelSystem.max_charges(), 2)
	assert_eq(int(GameAPI.snapshot()["run"]["battle_reels"]["spell_charges_max"]), 2)
	assert_true(bool(BattleReelSystem.stake_def(3)["overload"]), "przeladowanie znow ma sens")


func test_validation() -> void:
	assert_eq(BattleReelSystem.validate(), [] as Array[String])
	DB.balance.override("battle_reels.slots", {"total": TOTAL, "open": LAST - 1})
	assert_eq(Slots.validate().size(), 1, "siedem zaklec w szesciu slotach")
	DB.balance.override("battle_reels.slots", {"total": 1, "open": LAST})
	assert_eq(Slots.validate().size(), 1)
	DB.balance.override("battle_reels.storage", {"max_charges": 0, "overflow": false})
	assert_eq(BattleReelSystem.validate().size(), 2)
