extends GutTest
# Czekanie na PLAY (autor 27.12.2026): przed kazda fala, horda i bossem zegar pietra stoi, az gracz kliknie start.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const PLANS := [
	[{"kind": "wave", "count": 1}, {"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}],
	[{"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}],
]
const LONG_WAIT_S := 120.0

var rec: RefCounted = null


func before_each() -> void:
	rec = Recorder.new(["play_wait_changed", "break_started", "break_ended"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _start(more: Dictionary = {}, plans: Array = PLANS) -> void:
	Flow.start({"phase.wait_for_play": true, "phase.route.shop_every_floors": 0}.merged(more, true), plans)


func _play() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]["play"]


func _next(kind: String, entry: String, wave: int, waves: int) -> Dictionary:
	return {"kind": kind, "entry": entry, "wave": wave, "waves": waves, "count": 1}


## Gra stoi w fazie dluzej niz jakakolwiek przerwa; potem PLAY.
func _waits(phase: StringName, action: String, next: Dictionary) -> void:
	assert_eq(Run.phase.phase, phase)
	assert_eq(_play(), {"waiting": true, "action": action, "next": next})
	assert_eq(Hourglass.pause_reasons(), [Hourglass.PAUSE_WAVE_READY] as Array[StringName])
	assert_true(Run.phase.is_untimed())
	var sand := Run.sand_ticks
	GameAPI.advance(DB.balance.s_to_ticks(LONG_WAIT_S))
	assert_eq([Run.phase.phase, Run.sand_ticks], [phase, sand], "zegar stoi, nic samo nie rusza")
	assert_true(Flow.act(StringName(action)))
	assert_false(Hourglass.is_paused(), "PLAY puszcza zegar")
	sand = Run.sand_ticks  # boss glowny ustawia wlasny czas
	assert_eq(_play(), {"waiting": false, "action": "", "next": {}})
	GameAPI.advance(1)
	assert_eq(Run.sand_ticks, sand - 1)


func _to_next_wait() -> void:
	for i in DB.balance.s_to_ticks(400.0):
		if not Run.phase.is_fighting():
			return
		GameAPI.advance(1)


func test_every_wave_waits() -> void:
	_start()
	_waits(PhaseSystem.PREP_START, "start_wave", _next("wave", "wave", 1, 3))
	_to_next_wait()
	_waits(PhaseSystem.BREAK, "start_wave", _next("wave", "wave", 2, 3))
	_to_next_wait()
	_waits(PhaseSystem.HORDE_READY, "start_horde", _next("horde", "mini", 3, 3))
	_to_next_wait()
	assert_true(Flow.take_reward())
	assert_eq(_play(), {"waiting": false, "action": "", "next": {}}, "oferta to nie czekanie na PLAY")
	assert_true(Flow.act(&"descend_floor"))
	_waits(PhaseSystem.PREP_START, "start_wave", _next("wave", "wave", 1, 2))
	_to_next_wait()
	_waits(PhaseSystem.HORDE_READY, "start_horde", _next("boss", "main", 2, 2))


func test_break_has_no_limit() -> void:
	_start()
	Flow.act(&"start_wave")
	_to_next_wait()
	var started: Dictionary = rec.call(&"of", "break_started")[0]
	assert_eq([started["left_s"], started["total_s"]], [0.0, 0.0])
	assert_eq([Run.phase.break_left_s(), PhaseSystem.Readout.break_total_s(Run.phase)], [0.0, 0.0])
	Flow.act(&"start_wave")
	assert_true(bool(rec.call(&"of", "break_ended")[0]["early"]))


func test_player_can_act_while_waiting() -> void:
	_start()
	Flow.act(&"start_wave")
	_to_next_wait()
	Run.blood = 5000
	Run.souls = 5000
	Run.scrap = 500
	var n := Run.machines.instances.size()
	var build := GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
		return a["id"] == &"build_machine" and bool(a["enabled"]))
	assert_false(build.is_empty())
	assert_true(bool(GameAPI.decide({"id": "build_machine", "params": build[0]["params"]})["ok"]))
	assert_eq(Run.machines.instances.size(), n + 1)
	var sand := Run.sand_ticks
	assert_true(Flow.act(&"pull_lever"), "automat dziala")
	assert_lt(Run.sand_ticks, sand, "wajcha dalej kosztuje czas")
	for a in GameAPI.available_actions():
		assert_ne(a["why_disabled"], PhaseSystem.WHY_BETWEEN_WAVES, str(a["id"]))


func test_traps_rest_while_waiting() -> void:
	_start()
	Flow.act(&"start_wave")
	GameAPI.advance(1)
	var m := Run.machines.instances[0]
	assert_eq(m.state, MachineSystem.ACTIVE)
	_to_next_wait()
	GameAPI.advance(1)
	assert_eq(m.state, MachineSystem.IDLE)


func test_zero_time_ends_life_while_waiting() -> void:
	_start()
	Hourglass.remove_sand(Run.sand_ticks, &"test")
	GameAPI.advance(1)
	assert_false(Run.is_alive)
	assert_eq(Run.end_reason, &"sand_out")
	assert_false(Hourglass.is_paused())


func test_controller_visit_not_blocked() -> void:
	_start()
	assert_false(Hourglass.is_blocked())
	Hourglass.push_pause(&"debug")
	assert_true(Hourglass.is_blocked())
	Hourglass.pop_pause(&"debug")


func test_shop_waits_with_leave_shop() -> void:
	_start({"phase.route.shop_every_floors": 1, "phase.route.shop_before": ["last"]})
	Flow.act(&"start_wave")
	_to_next_wait()
	Flow.act(&"start_wave")
	_to_next_wait()
	assert_eq(Run.phase.phase, PhaseSystem.SHOP)
	assert_eq(_play(), {"waiting": true, "action": "leave_shop", "next": _next("room", "mini", 3, 3)})
	assert_true(Flow.act(&"leave_shop"))
	assert_eq(_play()["action"], "start_horde")
	assert_eq(Hourglass.pause_reasons(), [Hourglass.PAUSE_WAVE_READY] as Array[StringName], "jedna pauza")


func test_event_payload() -> void:
	_start()
	Flow.act(&"start_wave")
	var got: Array = rec.call(&"of", "play_wait_changed")
	assert_eq(got, [
		{"waiting": true, "action": "start_wave", "next": _next("wave", "wave", 1, 3), "phase": "prep_start", "depth": 1},
		{"waiting": false, "action": "", "next": {}, "phase": "wave", "depth": 1}])


func test_save_while_waiting() -> void:
	_start()
	Flow.act(&"start_wave")
	_to_next_wait()
	assert_eq(GameAPI.run_save_block(), &"", "w czekaniu wolno zapisac")
	var before := JSON.stringify(_play())
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_eq(JSON.stringify(_play()), before)
	assert_eq(Hourglass.pause_reasons(), [Hourglass.PAUSE_WAVE_READY] as Array[StringName])
	assert_true(Flow.act(&"start_wave"))
	assert_false(Hourglass.is_paused())


## Zapis sprzed tej zmiany: przerwa w trakcie odliczania, bez pauzy.
func test_old_save_starts_waiting() -> void:
	Flow.start({}, PLANS)
	assert_true(Flow.until(PhaseSystem.BREAK))
	assert_gt(Run.phase.break_left_s(), 0.0)
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	DB.balance.override("phase.wait_for_play", true)
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_true(bool(_play()["waiting"]))
	assert_eq(Run.phase.break_left_s(), 0.0)
	assert_true(Hourglass.is_paused_by(Hourglass.PAUSE_WAVE_READY))


func test_switch_off_restores_timed_break() -> void:
	Flow.start({}, PLANS)
	assert_false(Hourglass.is_paused())
	assert_eq(_play(), {"waiting": false, "action": "start_wave", "next": _next("wave", "wave", 1, 3)})
	assert_true(Flow.until(PhaseSystem.BREAK))
	assert_gt(Run.phase.break_left_s(), 0.0)


func test_bots_press_play() -> void:
	for bot: BotBase in [BotRandom.new(3), _floor_bot()]:
		_start()
		for i in 4000:
			if not Run.is_alive:
				break
			GameAPI.advance(DB.balance.s_to_ticks(1.0))
			bot.years_step()
			bot.phase_step()
			if Run.is_alive and bot.bot_name != &"random":
				bot.step()
		assert_false(Run.is_alive, "bieg sie konczy: %s" % bot.bot_name)
		Flow.stop()


func _floor_bot() -> BotBase:
	var bot: BotBase = load("res://scripts/sim/bots/bot_floor.gd").new(3)
	assert_true(bot.call(&"load_profile", "zrownowazony"))
	bot.get(&"params")["wait_breaks"] = true
	return bot


func test_wait_phases_validated() -> void:
	assert_true(bool(DB.balance.get_value("phase.wait_for_play")), "domyslnie wlaczone")
	DB.balance.override("phase.wait_phases", ["wave"])
	assert_true(PhaseSystem.Checks.validate().any(func(e: String) -> bool: return e.contains("wait_phases")))
