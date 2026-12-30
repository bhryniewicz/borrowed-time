extends GutTest
# Gotowe pola raportu zlecenia (summary_digest.gd): cleared_total z bossami, machines_total ze startowa,
# unlocked_items – krotka lista odblokowan (postac, pietra, Maszyny), takze po decyzji o premii.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Between := preload("res://tests/fixtures/flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const PLAN := [{"kind": "wave", "count": 3}, {"kind": "horde", "count": 1}]
const BASE := 2
const DEEP := 4
const FOUND := 10
const TRACK := {"levels": [{"at": 15, "unlocks": [{"kind": "machine", "id": "ecto_still"},
	{"kind": "person", "id": "butcher"}]}]}
const BUTCHER := {"kind": "person", "id": "butcher", "name_key": "CHAR_BUTCHER_NAME", "args": {}}

var _floors: Dictionary


func before_each() -> void:
	_floors = DB.floors
	Between.reset_between()


func after_each() -> void:
	Flow.stop()
	Between.reset_between()
	DB.floors = _floors
	DB.reload()
	Meta.reset()


func _start(extra: Dictionary = {}) -> void:
	Flow.start({"phase.floors.base": BASE, "phase.floors.deep": DEEP, "share_gamble.offer_chance_finished": 0.0,
		"share_gamble.offer_chance_lost": 0.0}.merged(extra, true), [PLAN, PLAN, PLAN, PLAN])


func _machine_item() -> Dictionary:
	return {"kind": "machine", "id": "ecto_still", "name_key": DB.machine(&"ecto_still").get(&"name_key"), "args": {}}


func _settle_offer(win: float) -> Dictionary:
	_start({"share_gamble.offer_chance_lost": 1.0, "share_gamble.win_chance": win, "life.first_bonuses": []})
	DB.share_track = TRACK.duplicate(true)
	Run.life.scars_found = FOUND
	return GameAPI.end_life(&"test")


func test_cleared_total_counts_creatures_mini_and_main_boss() -> void:
	_start()
	var rec := Recorder.new(["enemy_killed", "life_settled"])
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_true(Flow.act(PhaseSystem.ACTION_DESCEND))
	Flow.until(PhaseSystem.OFFER)
	rec.stop()
	var killed: Array = rec.of("enemy_killed")
	var bosses := killed.map(func(e: Dictionary) -> String: return e["boss"])
	assert_true(bosses.has("mini") and bosses.has("main") and bosses.has(""), "male, mini i glowny: %s" % [bosses])
	var s: Dictionary = rec.of("life_settled")[0]
	assert_true(bool(s["won"]))
	assert_eq(s["cleared_total"], killed.size(), "kazdy raz")
	assert_eq(s["unlocked_items"][0], {"kind": "floors", "id": "floors", "name_key": "UI_SUMMARY_FLOORS_FMT",
		"args": {"from": BASE + 1, "to": DEEP}})


func test_machines_total_has_starter() -> void:
	_start()
	var had := Run.machines.instances.size()
	Run.blood = 9999
	Run.souls = 9999
	Run.scrap = 9999
	var m := Run.machines.build(&"exorcism_bell")
	assert_not_null(m)
	Run.machines.dismantle(m.id, &"test")
	var s := GameAPI.end_life(&"test")
	assert_eq([s["machines_built"], s["machines_total"]], [1, had + 1], "rozebrana tez sie liczy")


func test_nothing_new_is_empty() -> void:
	_start()
	var s := GameAPI.end_life(&"test")
	assert_eq([s["cleared_total"], s["unlocked_items"]], [0, []])


func test_unlocks_wait_for_bonus_decision() -> void:
	assert_eq(_settle_offer(1.0)["unlocked_items"], [], "premia jeszcze poza kursem")
	GameAPI.decide({"id": "gamble_shares", "params": {"accept": true}})
	assert_eq(GameAPI.snapshot()["summary"]["unlocked_items"], [BUTCHER, _machine_item()], "postac raz")


func test_lost_bonus_unlocks_nothing() -> void:
	_settle_offer(0.0)
	GameAPI.decide({"id": "gamble_shares", "params": {"accept": true}})
	assert_eq(GameAPI.last_summary["unlocked_items"], [])
