extends GutTest
# Przebieg pietra: kazde przygotowanie bez limitu i bez wlasnego odliczania (autor 28.12.2026), tu z zegarem lecacym
# w przygotowaniu (phase.clock.runs_in_prep = true; stojacy: test_play_wait); snapshot untimed / clock / entries,
# zdarzenia i boty.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const PLANS := [
	[{"kind": "wave", "count": 1}, {"kind": "wave", "count": 1}, {"kind": "horde", "count": 1},
		{"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}],
	[{"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}],
]
const EVENTS := ["prep_started", "break_started", "break_ended", "wave_started"]
const LONG_WAIT_S := 120.0

var rec: RefCounted = null


func before_each() -> void:
	rec = Recorder.new(EVENTS)


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _snap() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]


func _states() -> Array:
	return _snap()["entries"].map(func(e: Dictionary) -> String: return str(e["state"]))


func _names() -> Array:
	return (rec.get(&"events") as Array).map(func(e: Dictionary) -> String: return String(e["e"]))


## Faza czeka na gracza, zegar pietra w tym czasie spada o tyle, ile minelo.
func _waits(what: StringName) -> void:
	assert_eq(Run.phase.phase, what)
	var p := _snap()
	assert_true(bool(p["untimed"]))
	assert_eq(p["clock"], {"left_s": Hourglass.sand_s(), "running": true, "runs_in_prep": true})
	var sand := Run.sand_ticks
	var n := DB.balance.s_to_ticks(LONG_WAIT_S)
	GameAPI.advance(n)
	assert_eq(Run.phase.phase, what, "sama nie rusza")
	assert_eq(sand - Run.sand_ticks, n, "zegar pietra leci")
	assert_eq(float(_snap()["clock"]["left_s"]), Hourglass.sand_s())


func test_first_wave_waits_for_player() -> void:
	Flow.start({}, PLANS)
	_waits(PhaseSystem.PREP_START)
	assert_true(Flow.act(&"start_wave"))
	assert_eq(Run.phase.phase, PhaseSystem.WAVE)
	assert_false(bool(_snap()["untimed"]))


func test_break_waits_for_player() -> void:
	Flow.start({}, PLANS)
	assert_true(Flow.until(PhaseSystem.BREAK))
	_waits(PhaseSystem.BREAK)
	assert_true(Flow.act(&"start_wave"))
	assert_eq(Run.phase.phase, PhaseSystem.WAVE)


func test_mini_boss_and_boss_wait_for_player() -> void:
	Flow.start({}, [PLANS[1], PLANS[1]])
	assert_true(Flow.until(PhaseSystem.HORDE_READY))
	_waits(PhaseSystem.HORDE_READY)
	assert_false(Flow.act(&"start_wave"))
	assert_true(Flow.act(&"start_horde"))
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_true(Flow.act(&"descend_floor"))
	_waits(PhaseSystem.PREP_START)
	assert_true(Flow.until(PhaseSystem.HORDE_READY))
	_waits(PhaseSystem.HORDE_READY)
	var kinds: Array = rec.call(&"of", "prep_started").map(func(p: Dictionary) -> String: return str(p["kind"]))
	assert_eq(kinds, ["wave", "mini", "wave", "main"])


func test_entries_follow_progress() -> void:
	Flow.start({}, PLANS)
	var kinds: Array = _snap()["entries"].map(func(e: Dictionary) -> String: return str(e["kind"]))
	assert_eq(kinds, ["wave", "wave", "mini", "wave", "mini"])
	assert_eq(_snap()["entries"][0], {"wave": 1, "kind": "wave", "state": "current", "count": 1})
	assert_eq(_states(), ["current", "next", "next", "next", "next"])
	assert_true(Flow.until(PhaseSystem.BREAK))
	assert_eq(_states(), ["done", "current", "next", "next", "next"])
	assert_true(Flow.until(PhaseSystem.HORDE))
	assert_eq(_states(), ["done", "done", "current", "next", "next"])
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_eq(_states(), ["done", "done", "done", "next", "next"])
	assert_true(Flow.act(&"stay_floor"))
	assert_eq(_states(), ["done", "done", "done", "next", "next"])
	assert_true(Flow.act(&"advance_room"))
	assert_eq(_states(), ["done", "done", "done", "current", "next"])
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_true(Flow.act(&"descend_floor"))
	kinds = _snap()["entries"].map(func(e: Dictionary) -> String: return str(e["kind"]))
	assert_eq(kinds, ["wave", "main"], "ostatni wpis ostatniego pietra = boss")


func test_events_order() -> void:
	Flow.start({}, PLANS)
	assert_true(Flow.act(&"start_wave"))
	while Run.phase.phase != PhaseSystem.HORDE_READY and Run.is_alive:
		Flow.go_on()
		if Run.phase.phase == PhaseSystem.BREAK:
			Flow.act(&"start_wave")
		GameAPI.advance(1)
	assert_true(Flow.act(&"start_horde"))
	assert_eq(_names(), ["prep_started", "wave_started", "break_started", "break_ended", "wave_started",
		"prep_started", "wave_started"])
	assert_eq(rec.call(&"of", "prep_started")[0], {"depth": 1, "wave": 1, "waves": 5, "kind": "wave", "untimed": true})
	assert_eq(rec.call(&"of", "break_started")[0], {"depth": 1, "wave": 2, "waves": 5})
	assert_eq(rec.call(&"of", "break_ended")[0], {"depth": 1, "wave": 2})
	assert_eq(rec.call(&"of", "wave_started")[2], {"depth": 1, "wave": 3, "kind": "horde", "boss": "mini",
		"count": 1, "template": ""})


## Tryb automatu i dostepnosc dzwigni w kolejnych fazach planu.
func _reel_modes(every_wave: bool) -> Dictionary:
	Flow.start({"phase.battle_reel_every_wave": every_wave}, PLANS)
	var out := {}
	for what: StringName in [PhaseSystem.PREP_START, PhaseSystem.WAVE, PhaseSystem.BREAK, PhaseSystem.HORDE_READY,
			PhaseSystem.HORDE]:
		assert_true(Flow.until(what))
		Run.blood = 1000
		var battle := str(_snap()["reel_mode"]) == "battle"
		assert_eq(bool(Flow.action(&"battle_pull")["enabled"]), battle, "battle_pull %s" % what)
		assert_eq(Flow.action(&"pull_lever")["why_disabled"] == BattleReelSystem.WHY_BATTLE_MODE, battle,
			"pull_lever %s" % what)
		out[String(what)] = str(_snap()["reel_mode"])
	return out


func test_battle_reel_in_every_wave() -> void:
	assert_true(bool(DB.balance.get_value("phase.battle_reel_every_wave")), "domyslnie wlaczone")
	assert_eq(_reel_modes(true), {"prep_start": "calm", "wave": "battle", "break": "calm", "horde_ready": "calm",
		"horde": "battle"})
	Flow.stop()
	assert_eq(_reel_modes(false), {"prep_start": "calm", "wave": "calm", "break": "calm", "horde_ready": "calm",
		"horde": "battle"})


func test_wave_reel_keeps_build_open() -> void:
	Flow.start({}, PLANS)
	assert_true(Flow.act(&"start_wave"))
	assert_eq(Run.phase.mode(), PhaseSystem.MODE_PREP)
	Run.blood = 5000
	Run.souls = 5000
	Run.scrap = 500
	assert_true(GameAPI.available_actions().any(func(a: Dictionary) -> bool:
		return a["id"] == &"build_machine" and bool(a["enabled"])))


func test_reel_mode_event() -> void:
	var modes: RefCounted = Recorder.new(["reel_mode_changed"])
	Flow.start({}, PLANS)
	assert_eq(modes.call(&"count", "reel_mode_changed"), 0, "start zycia: automat zwykly, bez zdarzenia")
	Flow.act(&"start_wave")
	assert_true(Flow.until(PhaseSystem.BREAK))
	GameAPI.advance(1)
	assert_eq(modes.call(&"of", "reel_mode_changed"), [
		{"mode": "battle", "prev": "calm", "phase": "wave", "depth": 1, "wave": 1},
		{"mode": "calm", "prev": "battle", "phase": "cleared", "depth": 1, "wave": 1}])
	modes.call(&"stop")


func test_save_mid_break() -> void:
	Flow.start({}, PLANS)
	assert_true(Flow.until(PhaseSystem.BREAK))
	GameAPI.advance(DB.balance.s_to_ticks(2.0))
	var before := JSON.stringify(_snap())
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	var next := Rng.randi_range(PhaseSystem.STREAM, 0, 1000000)
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_eq(JSON.stringify(_snap()), before)
	assert_eq(Rng.randi_range(PhaseSystem.STREAM, 0, 1000000), next, "nastepne losowania takie same po wczytaniu")
