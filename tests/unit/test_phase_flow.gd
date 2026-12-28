extends GutTest
# Przebieg pietra (autor 25.12.2026): przygotowania bez limitu przed pierwsza fala, mini-bossem i bossem, przerwa
# losowana z phase.break_seconds_min–max po zwyklej fali, zegar pietra leci w kazdej z tych faz; snapshot untimed /
# left_s / break_total_s / entries, zdarzenia i boty.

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


## Faza czeka dluzej niz przerwa, zegar pietra w tym czasie spada o tyle, ile minelo.
func _waits(what: StringName) -> void:
	assert_eq(Run.phase.phase, what)
	var p := _snap()
	assert_true(bool(p["untimed"]))
	assert_eq(float(p["left_s"]), 0.0)
	var sand := Run.sand_ticks
	var n := DB.balance.s_to_ticks(LONG_WAIT_S)
	GameAPI.advance(n)
	assert_eq(Run.phase.phase, what, "sama nie rusza")
	assert_eq(sand - Run.sand_ticks, n, "zegar pietra leci")


func test_first_wave_waits_for_player() -> void:
	Flow.start({}, PLANS)
	_waits(PhaseSystem.PREP_START)
	assert_true(Flow.act(&"start_wave"))
	assert_eq(Run.phase.phase, PhaseSystem.WAVE)
	assert_false(bool(_snap()["untimed"]))


func test_break_length_from_data_and_auto_start() -> void:
	for s: float in [15.0, 30.0]:
		Flow.start({"phase.break_seconds_min": s, "phase.break_seconds_max": s}, PLANS)
		assert_true(Flow.until(PhaseSystem.BREAK))
		var p := _snap()
		assert_false(bool(p["untimed"]))
		assert_almost_eq(float(p["left_s"]), s, 0.001)
		var n := DB.balance.s_to_ticks(s)
		var sand := Run.sand_ticks
		GameAPI.advance(n - 1)
		assert_eq(Run.phase.phase, PhaseSystem.BREAK)
		assert_almost_eq(float(_snap()["left_s"]), DB.balance.tick_seconds, 0.001)
		assert_almost_eq(float(_snap()["break_total_s"]), s, 0.001, "cala dlugosc stoi")
		GameAPI.advance(1)
		assert_eq(Run.phase.phase, PhaseSystem.WAVE, "nastepna fala rusza sama")
		assert_eq(float(_snap()["break_total_s"]), 0.0)
		assert_eq(sand - Run.sand_ticks, n, "przerwa odjeta od zegara pietra")
		Flow.stop()


## Dlugosci kolejnych przerw pietra z samych malych fal (total_s ze zdarzen).
func _break_lengths(life_seed: int) -> Array:
	var rows: Array = []
	for i in 7:
		rows.append({"kind": "wave", "count": 1})
	rows.append({"kind": "horde", "count": 1})
	rec.call(&"clear")
	Flow.start({}, [rows], life_seed)
	while Run.is_alive and Run.phase.phase != PhaseSystem.HORDE_READY:  # bez Flow.until: pyta o akcje co tick (wolne)
		if Run.phase.phase == PhaseSystem.WAVE:
			GameAPI.advance(1)
			continue
		if Run.phase.phase == PhaseSystem.SHOP:
			Flow.act(&"leave_shop")
			continue
		if Run.phase.phase == PhaseSystem.BREAK:
			var started: Dictionary = rec.call(&"of", "break_started").back()
			assert_eq(PhaseSystem.Readout.break_total_s(Run.phase), float(started["total_s"]))
		Flow.act(&"start_wave")
	var out: Array = rec.call(&"of", "break_started").map(func(p: Dictionary) -> float: return float(p["total_s"]))
	Flow.stop()
	return out


func test_break_rolled_in_range_and_repeatable() -> void:
	var lo := float(DB.balance.get_value("phase.break_seconds_min"))
	var hi := float(DB.balance.get_value("phase.break_seconds_max"))
	var a := _break_lengths(5)
	assert_eq(a.size(), 6)
	for s: float in a:
		assert_between(s, lo, hi)
	assert_gt(float(a.max()), float(a.min()), "losowana za kazdym razem")
	assert_eq(_break_lengths(5), a, "ten sam seed = te same przerwy")
	assert_ne(_break_lengths(6), a)


func test_break_can_be_cut_short() -> void:
	Flow.start({}, PLANS)
	assert_true(Flow.until(PhaseSystem.BREAK))
	GameAPI.advance(DB.balance.s_to_ticks(1.0))
	var left := float(_snap()["left_s"])
	assert_gt(left, 0.0)
	assert_true(bool(Flow.action(&"start_wave")["enabled"]), "pominiecie przerwy jest na liscie akcji")
	assert_true(Flow.act(&"start_wave"))
	assert_eq(Run.phase.phase, PhaseSystem.WAVE)
	var ended: Dictionary = (rec.call(&"of", "break_ended") as Array).back()
	assert_true(bool(ended["early"]))
	assert_almost_eq(float(ended["left_s"]), left, 0.001)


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
	assert_eq(_states(), ["done", "done", "done", "current", "next"])
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_true(Flow.act(&"descend_floor"))
	kinds = _snap()["entries"].map(func(e: Dictionary) -> String: return str(e["kind"]))
	assert_eq(kinds, ["wave", "main"], "ostatni wpis ostatniego pietra = boss")


func test_events_order() -> void:
	Flow.start({}, PLANS)
	assert_true(Flow.act(&"start_wave"))
	while Run.phase.phase != PhaseSystem.HORDE_READY and Run.is_alive:
		GameAPI.advance(1)
	assert_true(Flow.act(&"start_horde"))
	assert_eq(_names(), ["prep_started", "wave_started", "break_started", "break_ended", "wave_started",
		"prep_started", "wave_started"])
	assert_eq(rec.call(&"of", "prep_started")[0], {"depth": 1, "wave": 1, "waves": 5, "kind": "wave", "untimed": true})
	var total := DB.balance.ticks_to_s(Run.phase.break_total_ticks)
	assert_eq(rec.call(&"of", "break_started")[0], {"depth": 1, "wave": 2, "waves": 5, "left_s": total,
		"total_s": total})
	assert_eq(rec.call(&"of", "break_ended")[0], {"depth": 1, "wave": 2, "left_s": 0.0, "early": false})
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
		{"mode": "calm", "prev": "battle", "phase": "break", "depth": 1, "wave": 2}])
	modes.call(&"stop")


func test_save_mid_break() -> void:
	Flow.start({}, PLANS)
	assert_true(Flow.until(PhaseSystem.BREAK))
	GameAPI.advance(DB.balance.s_to_ticks(2.0))
	assert_gt(float(_snap()["break_total_s"]), float(_snap()["left_s"]))
	var before := JSON.stringify(_snap())
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	var next := Rng.randi_range(PhaseSystem.STREAM, 0, 1000000)
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_eq(JSON.stringify(_snap()), before)
	assert_eq(Rng.randi_range(PhaseSystem.STREAM, 0, 1000000), next, "nastepne losowania takie same po wczytaniu")


## Bot, ktory czeka przez przerwy, i tak konczy przygotowania bez limitu.
func test_waiting_bot_does_not_stall() -> void:
	Flow.start({}, PLANS)
	var bot := BotBase.new(3)
	bot.wait_phases = true
	bot.phase_step()
	assert_eq(Run.phase.phase, PhaseSystem.WAVE)
	while Run.phase.phase != PhaseSystem.BREAK and Run.is_alive:
		GameAPI.advance(1)
	bot.phase_step()
	assert_eq(Run.phase.phase, PhaseSystem.BREAK, "przerwy nie skraca")
	while Run.phase.phase != PhaseSystem.HORDE_READY and Run.is_alive:
		GameAPI.advance(1)
	bot.phase_step()
	assert_eq(Run.phase.phase, PhaseSystem.HORDE)


func test_break_seconds_validated() -> void:
	for bad: Array in [[0, 30], [30, 15]]:
		DB.balance.override("phase.break_seconds_min", bad[0])
		DB.balance.override("phase.break_seconds_max", bad[1])
		assert_true(PhaseSystem.Checks.validate().any(func(e: String) -> bool: return e.contains("break_seconds")))
