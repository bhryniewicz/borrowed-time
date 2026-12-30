extends GutTest
# Czekanie na PLAY (autor 27.12.2026): przed kazda fala, horda i bossem gra czeka bez limitu, az gracz kliknie start.
# Zegar pietra wtedy leci (phase.clock.runs_in_prep = true, domyslnie od 29.12.2026) albo stoi (false) – licznik jest
# jeden (autor 28.12.2026).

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
	Flow.start({"phase.clock.runs_in_prep": false, "phase.route.shop_every_floors": 0}.merged(more, true), plans)


func _play() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]["play"]


func _clock() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]["clock"]


func _next(kind: String, entry: String, wave: int, waves: int) -> Dictionary:
	return {"kind": kind, "entry": entry, "wave": wave, "waves": waves, "count": 1}


## Gra stoi w fazie dluzej niz jakakolwiek przerwa; potem PLAY.
func _waits(phase: StringName, action: String, next: Dictionary) -> void:
	assert_eq(Run.phase.phase, phase)
	assert_eq(_play(), {"waiting": true, "action": action, "next": next})
	assert_eq(Hourglass.pause_reasons(), [Hourglass.PAUSE_WAVE_READY] as Array[StringName])
	assert_true(Run.phase.is_untimed())
	assert_eq(_clock(), {"left_s": Hourglass.sand_s(), "running": false, "runs_in_prep": false})
	var sand := Run.sand_ticks
	GameAPI.advance(DB.balance.s_to_ticks(LONG_WAIT_S))
	assert_eq([Run.phase.phase, Run.sand_ticks], [phase, sand], "zegar stoi, nic samo nie rusza")
	assert_true(Flow.act(StringName(action)))
	assert_false(Hourglass.is_paused(), "PLAY puszcza zegar")
	sand = Run.sand_ticks  # boss glowny ustawia wlasny czas
	assert_eq(_play(), {"waiting": false, "action": "", "next": {}})
	GameAPI.advance(1)
	assert_eq(Run.sand_ticks, sand - 1)


## Do nastepnego PLAY; z oproznionej sali od razu dalej (czekanie w niej: test_advance_room).
func _to_next_wait() -> void:
	for i in DB.balance.s_to_ticks(400.0):
		if not Run.phase.is_fighting():
			Flow.go_on()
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


func test_break_events_have_no_length() -> void:
	_start()
	Flow.act(&"start_wave")
	_to_next_wait()
	assert_eq(rec.call(&"of", "break_started"), [{"depth": 1, "wave": 2, "waves": 3}])
	Flow.act(&"start_wave")
	assert_eq(rec.call(&"of", "break_ended"), [{"depth": 1, "wave": 2}])


## Jeden czas: snapshot podaje reszte zegara pietra w kazdej fazie, takze na nagrodzie i ofercie zejscia.
func test_one_clock_in_every_phase() -> void:
	for runs: bool in [false, true]:
		var seen := {}
		_start({"phase.clock.runs_in_prep": runs})
		for i in DB.balance.s_to_ticks(400.0):
			var what := String(Run.phase.phase)
			if not seen.has(what):
				seen[what] = true
				var stands := Run.phase.phase == PhaseSystem.REWARD or Run.phase.phase == PhaseSystem.OFFER \
					or (Run.phase.play.held and not runs)
				assert_eq(_clock(), {"left_s": Hourglass.sand_s(), "running": not stands, "runs_in_prep": runs}, what)
			if Run.phase.phase == PhaseSystem.OFFER:
				break
			if Run.phase.play.held:
				Flow.act(StringName(str(_play()["action"])))
			if Run.phase.phase == PhaseSystem.REWARD and seen.has("reward"):
				Flow.take_reward()
			GameAPI.advance(1)
		assert_eq(seen.keys(), ["prep_start", "wave", "cleared", "break", "horde_ready", "horde", "reward",
			"offer"])
		Flow.stop()


## Drugie ustawienie: gra dalej czeka na PLAY, ale czas pietra ucieka; zero w przygotowaniu konczy zycie.
func test_clock_can_run_in_prep() -> void:
	_start({"phase.clock.runs_in_prep": true})
	assert_true(bool(_play()["waiting"]))
	assert_false(Hourglass.is_paused())
	var sand := Run.sand_ticks
	GameAPI.advance(DB.balance.s_to_ticks(LONG_WAIT_S))
	assert_eq(sand - Run.sand_ticks, DB.balance.s_to_ticks(LONG_WAIT_S))
	assert_eq(Run.phase.phase, PhaseSystem.PREP_START)
	GameAPI.advance(Run.sand_ticks)
	assert_false(Run.is_alive)
	assert_eq(Run.end_reason, &"sand_out")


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


## Zapis z lecacym zegarem wczytany przy stojacym (i odwrotnie): pauza wedlug danych.
func test_save_follows_the_switch() -> void:
	for runs: bool in [true, false]:
		_start({"phase.clock.runs_in_prep": runs})
		Flow.act(&"start_wave")
		_to_next_wait()
		assert_eq(Run.phase.phase, PhaseSystem.BREAK)
		var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
		DB.balance.override("phase.clock.runs_in_prep", not runs)
		assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
		assert_true(bool(_play()["waiting"]))
		assert_eq(Hourglass.is_paused_by(Hourglass.PAUSE_WAVE_READY), runs)
		assert_true(Flow.act(&"start_wave"))
		assert_false(Hourglass.is_paused())
		Flow.stop()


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
	return bot


func test_switch_default_and_validation() -> void:
	assert_eq(DB.balance.get_value("phase.clock.runs_in_prep"), true, "czas leci zawsze (decyzja autora 29.12.2026)")
	DB.balance.override("phase.clock.runs_in_prep", "nie")
	assert_true(PhaseSystem.Checks.validate().any(func(e: String) -> bool: return e.contains("runs_in_prep")))
