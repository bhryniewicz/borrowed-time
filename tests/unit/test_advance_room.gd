extends GutTest
# Przejscie dalej z oproznionej sali (autor 30.12.2026): po fali, nagrodzie i „zostaje” gra czeka w fazie cleared na
# advance_room. Snapshot run.phase.can_advance = czy przejscie jest teraz mozliwe (sala, Sklep, oferta firmy).

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const WAIT_S := 120.0
const ADVANCE_IDS: Array[StringName] = [&"advance_room", &"leave_shop", &"side_deal_decline"]
const WAVES := [
	[{"kind": "wave", "count": 1}, {"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}],
	[{"kind": "horde", "count": 1}],
]

var rec: RefCounted


func before_each() -> void:
	rec = Recorder.new(["room_advanced", "room_transition", "choice_offered", "room_mystery_revealed"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _start(more: Dictionary = {}, plans: Array = WAVES) -> void:
	Flow.start({"phase.route.shop_every_floors": 0}.merged(more, true), plans)


func _with_stops(stops: Array) -> Array:
	var plans := WAVES.duplicate(true)
	plans[0][1]["stops"] = stops
	return plans


func _phase() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]


func _states() -> Array:
	return _phase()["route"].map(func(n: Dictionary) -> String: return n["state"])


## Pole snapshotu mowi to samo, co lista akcji.
func _check_field(what: String) -> void:
	var p := _phase()
	var listed := GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
		return ADVANCE_IDS.has(a["id"]) and bool(a["enabled"]))
	assert_eq(p["can_advance"], not listed.is_empty(), what)
	if not listed.is_empty():
		assert_eq(p["advance_action"], String(listed[0]["id"]), what)


func test_cleared_room_waits_for_player() -> void:
	_start()
	assert_false(bool(_phase()["can_advance"]), "przed PLAY nie ma dokad isc")
	assert_false(Flow.act(&"advance_room"))
	Flow.act(&"start_wave")
	assert_eq([_phase()["can_advance"], _phase()["advance_action"]], [false, ""], "w walce")
	assert_true(Flow.until(PhaseSystem.CLEARED))
	GameAPI.advance(DB.balance.s_to_ticks(WAIT_S))
	var p := _phase()
	assert_eq([p["phase"], p["wave"], p["mode"], p["untimed"]], ["cleared", 1, "prep", true], "bez limitu")
	assert_eq([p["can_advance"], p["advance_action"]], [true, "advance_room"])
	assert_eq(_states(), ["done", "next", "locked"])
	assert_eq(p["play"], {"waiting": true, "action": "advance_room",
		"next": {"kind": "room", "entry": "wave", "wave": 2, "waves": 3, "count": 1}})
	assert_false(Flow.act(&"start_wave"), "PLAY dopiero w nastepnej sali")
	assert_eq(rec.call(&"of", "room_transition").size(), 0)
	assert_true(Flow.act(&"advance_room"))
	assert_eq(Run.phase.phase, PhaseSystem.BREAK)
	assert_eq(_states(), ["done", "current", "next"])
	assert_false(bool(_phase()["can_advance"]))
	assert_eq(rec.call(&"of", "room_advanced"),
		[{"depth": 1, "wave": 1, "waves": 3, "to": {"index": 1, "kind": "battle"}}])
	assert_eq(rec.call(&"of", "room_transition").size(), 1)


## Zegar w oproznionej sali robi to samo, co w przygotowaniu przed PLAY.
func test_clock_like_in_prep() -> void:
	for runs: bool in [true, false]:
		_start({"phase.clock.runs_in_prep": runs})
		assert_true(Flow.until(PhaseSystem.CLEARED))
		var ticks := DB.balance.s_to_ticks(1.0)
		var sand := Run.sand_ticks
		GameAPI.advance(ticks)
		assert_eq(sand - Run.sand_ticks, ticks if runs else 0)
		Flow.act(&"advance_room")
		sand = Run.sand_ticks
		GameAPI.advance(ticks)
		assert_eq(sand - Run.sand_ticks, ticks if runs else 0)
		Flow.stop()


func test_after_reward_and_stay() -> void:
	_start({}, Flow.PLANS)
	assert_true(Flow.until(PhaseSystem.REWARD))
	_check_field("nagroda")
	assert_true(Flow.take_reward())
	assert_eq(Run.phase.phase, PhaseSystem.OFFER, "oferta zejscia jak dotad")
	_check_field("oferta zejscia")
	assert_true(Flow.act(&"stay_floor"))
	assert_eq(Run.phase.phase, PhaseSystem.CLEARED)
	_check_field("po zostaje")
	assert_true(Flow.act(&"advance_room"))
	assert_eq(Run.phase.phase, PhaseSystem.BREAK)


func test_horde_without_offer_waits_too() -> void:
	_start({"phase.descend_offers_max": 0}, Flow.PLANS)
	assert_true(Flow.until(PhaseSystem.REWARD))
	assert_true(Flow.take_reward())
	assert_eq(Run.phase.phase, PhaseSystem.CLEARED)


func test_field_on_shop_and_event() -> void:
	_start({"phase.route.shop_every_floors": 1, "phase.route.event.enabled": true,
		"phase.route.firms.from_floor": 1, "side_deals.doors.enabled": false}, _with_stops(["event", "shop"]))
	for want: Array in [[PhaseSystem.CLEARED, "advance_room"], [PhaseSystem.EVENT, "side_deal_decline"],
			[PhaseSystem.SHOP, "leave_shop"]]:
		assert_true(Flow.until(want[0]), str(want[0]))
		var p := _phase()
		assert_eq([p["can_advance"], p["advance_action"]], [true, want[1]])
		_check_field(str(want[0]))
	assert_true(Flow.act(&"leave_shop"))
	assert_eq(Run.phase.phase, PhaseSystem.BREAK)


## Drzwi „Co dalej?” otwieraja sie dopiero po przejsciu, a pokoj „?” do tej chwili nie jest wylosowany.
func test_doors_and_mystery_open_after_advance() -> void:
	for kind: String in ["choice", "mystery"]:
		_start({}, _with_stops([kind]))
		assert_true(Flow.until(PhaseSystem.CLEARED))
		assert_eq(rec.call(&"of", "choice_offered").size() + rec.call(&"of", "room_mystery_revealed").size(), 0)
		var next: Dictionary = _phase()["play"]["next"]
		assert_eq([next["kind"], next["entry"], next["count"]], ["room", kind, 0], "nic nie zdradza")
		assert_eq(_phase()["route"][1]["state"], "next")
		assert_true(Flow.act(&"advance_room"))
		assert_eq(rec.call(&"of", "choice_offered" if kind == "choice" else "room_mystery_revealed").size(), 1)
		Flow.stop()
		rec.call(&"stop")
		before_each()


func test_overlays_hide_advance() -> void:
	_start()
	assert_true(Flow.until(PhaseSystem.CLEARED))
	assert_true(Flow.act(&"open_menu"))
	assert_false(bool(_phase()["can_advance"]))
	_check_field("menu")
	assert_true(Flow.act(&"resume"))
	assert_true(bool(_phase()["can_advance"]))


func test_player_can_repair_and_build() -> void:
	_start()
	assert_true(Flow.until(PhaseSystem.CLEARED))
	assert_true(MachineHealth.in_repair_phase())
	Run.blood = 5000
	Run.souls = 5000
	Run.scrap = 500
	assert_true(GameAPI.available_actions().any(func(a: Dictionary) -> bool:
		return a["id"] == &"build_machine" and bool(a["enabled"])))


func test_save_in_cleared_room() -> void:
	_start()
	assert_true(Flow.until(PhaseSystem.CLEARED))
	assert_eq(GameAPI.run_save_block(), &"")
	var before := JSON.stringify(Run.snapshot())
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	assert_eq(JSON.stringify(Run.snapshot()), before)
	assert_true(Flow.act(&"advance_room"))
	assert_eq(Run.phase.phase, PhaseSystem.BREAK)


func test_bot_and_debug_go_on() -> void:
	_start()
	assert_true(Flow.until(PhaseSystem.CLEARED))
	BotBase.new(1).phase_step()
	assert_eq(Run.phase.phase, PhaseSystem.WAVE, "bot idzie dalej i rusza fale")
	assert_true(Flow.until(PhaseSystem.CLEARED))
	assert_true(Flow.act(&"debug_skip_phase"))
	assert_eq(Run.phase.phase, PhaseSystem.HORDE_READY)
