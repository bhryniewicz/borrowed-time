extends GutTest
# Karta bossa pietra (BossCard, pole PhaseSystem.card): kolejnosc karta -> sala -> przygotowanie -> walka, pauza piasku,
# akcja, samo zaliczanie, zapis, przelaczniki w danych.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const ON := {"phase.boss_card.enabled": true}
const NAMES := ["boss_card", "boss_card_ended", "room_transition", "horde_ready", "prep_started", "wave_started",
	"boss_spawned"]
const DONE := &"boss_card_done"

var rec: RefCounted


func before_each() -> void:
	Flow.start(ON)
	rec = Recorder.new(NAMES)


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _of(n: String) -> Array:
	return rec.call(&"of", n)


func _snap() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]


## Do karty; po drodze zostaje na pietrze (karta jest dopiero przed ostatnia sala).
func _to_card() -> bool:
	for i in 4:
		if not Flow.until(PhaseSystem.OFFER) or not Flow.act(&"stay_floor"):
			return false
		if Flow.until(PhaseSystem.BOSS_CARD):
			return true
	return false


func test_order_card_room_prep_fight() -> void:
	assert_true(_to_card())
	assert_eq(_of("boss_card").size(), 1, "horda w srodku pietra bez karty")
	var p: Dictionary = _of("boss_card")[0]
	assert_eq([p["boss"], p["depth"], p["wave"], p["waves"], p["pool"]], ["mini", 1, 4, 4, "random"])
	assert_eq([p["name"], p["id"]], [_snap()["floor_boss"]["name_key"], _snap()["floor_boss"]["id"]])
	assert_ne(tr(str(p["name"])), str(p["name"]))
	rec.call(&"clear")
	assert_true(Flow.act(DONE))
	assert_eq(Run.phase.phase, PhaseSystem.HORDE_READY)
	assert_true(Run.phase.is_untimed())
	GameAPI.advance(DB.balance.s_to_ticks(20.0))
	assert_eq(Run.phase.phase, PhaseSystem.HORDE_READY, "przygotowanie czeka na gracza")
	assert_true(Flow.act(&"start_horde"))
	var names: Array = (rec.get(&"events") as Array).map(func(e: Dictionary) -> String: return String(e["e"]))
	assert_eq(names, ["boss_card_ended", "room_transition", "horde_ready", "prep_started", "wave_started",
		"boss_spawned"])
	assert_true(bool(_of("boss_card_ended")[0]["skipped"]))


func test_card_holds_sand_and_blocks_actions() -> void:
	assert_true(_to_card())
	assert_eq(GameAPI.overlay(), Hourglass.PAUSE_BOSS_CARD)
	assert_true(Hourglass.is_paused_by(Hourglass.PAUSE_BOSS_CARD))
	var card: Dictionary = _snap()["boss_card"]
	assert_eq([card["active"], card["boss"], card["name"]], [true, "mini", _snap()["floor_boss"]["name_key"]])
	assert_false(Flow.act(&"start_horde"))
	var sand := Run.sand_ticks
	GameAPI.advance(10)
	assert_eq(Run.sand_ticks, sand)
	assert_true(Flow.act(DONE))
	assert_false(Hourglass.is_paused())
	assert_false(bool(_snap()["boss_card"]["active"]))
	assert_false(Flow.act(DONE), "poza karta akcji nie ma")
	GameAPI.advance(1)
	assert_lt(Run.sand_ticks, sand, "w przygotowaniu zegar pietra leci")


func test_card_ends_alone_after_seconds() -> void:
	assert_true(_to_card())
	GameAPI.advance(Run.phase.card.left_ticks - 1)
	assert_eq(Run.phase.phase, PhaseSystem.BOSS_CARD)
	GameAPI.advance(1)
	assert_eq(Run.phase.phase, PhaseSystem.HORDE_READY)
	assert_eq(_of("boss_card_ended")[0], {"boss": "mini", "id": Run.phase.bosses.floor_id, "depth": 1,
		"skipped": false, "left_s": 0.0})


func test_main_boss_on_last_floor() -> void:
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_true(Flow.act(&"descend_floor"))
	assert_true(Flow.until(PhaseSystem.BOSS_CARD))
	var p: Dictionary = _of("boss_card")[-1]
	assert_eq([p["boss"], p["id"], p["depth"]], ["main", "main", 2])


func test_switches() -> void:
	for o: Dictionary in [{"phase.boss_card.enabled": false},
			{"phase.boss_card.enabled": true, "phase.boss_card.bosses": ["main"]}]:
		Flow.stop()
		Flow.start(o)
		rec.call(&"clear")
		assert_true(Flow.until(PhaseSystem.OFFER))
		assert_true(Flow.act(&"stay_floor"))
		assert_true(Flow.until(PhaseSystem.OFFER))
		assert_eq(_of("boss_card").size(), 0, str(o))


func test_menu_holds_countdown_and_life_end_clears() -> void:
	assert_true(_to_card())
	var left := Run.phase.card.left_ticks
	assert_true(Flow.act(&"open_menu"))
	GameAPI.advance(left * 2)
	assert_eq(Run.phase.card.left_ticks, left)
	assert_true(Flow.act(&"abandon_run"))
	assert_false(Hourglass.is_paused())


func test_empty_clock_still_ends_life() -> void:
	assert_true(_to_card())
	Hourglass.set_sand(0, &"test")
	assert_false(Run.phase.holds_clock())
	assert_true(Flow.act(DONE))
	GameAPI.advance(1)
	assert_false(Run.is_alive, "karta nie ratuje przed koncem czasu")
	assert_false(Hourglass.is_paused())


func test_save_mid_card() -> void:
	assert_true(_to_card())
	GameAPI.advance(5)
	assert_eq(GameAPI.run_save_block(), &"")
	var before := JSON.stringify(Run.snapshot())
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	assert_eq(JSON.stringify(Run.snapshot()), before)
	GameAPI.advance(Run.phase.card.left_ticks)
	assert_eq(Run.phase.phase, PhaseSystem.HORDE_READY)
	assert_false(Hourglass.is_paused())


## Karta nie zmienia biegu: waluty, czas i losy identyczne.
func test_no_effect_on_run() -> void:
	var got: Array = []
	for on: bool in [true, false]:
		Flow.stop()
		Flow.start({"phase.boss_card.enabled": on})
		assert_true(Flow.until(PhaseSystem.OFFER))
		assert_true(Flow.act(&"stay_floor"))
		assert_true(Flow.until(PhaseSystem.OFFER))
		got.append([Run.sand_ticks, Run.life_time_ticks, Run.blood, Run.souls, Run.scrap, Rng.state()])
	assert_eq(got[0], got[1])
