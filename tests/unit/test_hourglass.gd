extends GutTest

const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const NAMES := [
	"sand_changed", "sand_rate_changed", "sand_added", "sand_removed", "sand_out", "sand_stopped", "sand_resumed",
	"pause_changed", "alarm_started", "alarm_ended", "kill_bonus_capped", "life_ended",
]

var rec: Recorder
var tps: int


func before_each() -> void:
	DB.balance.override("levels.waves.1.1", 0)  # poziom bez konca: bez Kajdan od fal i bez wygranej
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 7})
	tps = DB.balance.ticks_per_second()
	rec = Recorder.new(NAMES)


func after_each() -> void:
	rec.stop()
	GameAPI.end_life(&"test")
	DB.reload()
	Meta.reset()


func _set_sand_s(s: float) -> void:
	var diff := DB.balance.s_to_ticks(s) - Hourglass.sand_ticks
	if diff > 0:
		Hourglass.add_sand(diff, &"test")
	elif diff < 0:
		Hourglass.remove_sand(-diff, &"test")


func test_start_sand_from_stat() -> void:
	assert_eq(Hourglass.sand_ticks, 600 * tps, "D238: start 10:00")
	assert_eq(Run.sand_ticks, Hourglass.sand_ticks)
	assert_almost_eq(Hourglass.rate(), 1.0, 0.000001)


func test_sand_decreases_one_per_second() -> void:
	var s := Hourglass.sand_ticks
	GameAPI.advance(tps)
	assert_eq(Hourglass.sand_ticks, s - tps)
	assert_almost_eq(Hourglass.sand_s(), 599.0, 0.0001)
	assert_eq(Run.life_time_ticks, tps)


func test_sand_changed_every_quarter_second() -> void:
	GameAPI.advance(tps * 2)
	var ev := rec.events.filter(func(e: Dictionary) -> bool: return e["e"] == &"sand_changed")
	assert_eq(ev.size(), 8, "4 Hz przez 2 s")
	for i in ev.size():
		assert_eq(int(ev[i]["t"]), (i + 1) * DB.balance.s_to_ticks(0.25))


func test_rate_mult_stack() -> void:
	Hourglass.push_rate_mult(&"okup", 0.95)
	Hourglass.push_rate_mult(&"curse_haste", 2.0)
	assert_almost_eq(Hourglass.rate(), 1.9, 0.000001)
	Hourglass.pop_rate_mult(&"curse_haste")
	assert_almost_eq(Hourglass.rate(), 0.95, 0.000001)
	assert_gt(rec.count("sand_rate_changed"), 1)


func test_fractional_rate_accumulates() -> void:
	Hourglass.push_rate_mult(&"okup", 0.95)
	_set_sand_s(170.0)
	var s := Hourglass.sand_ticks
	GameAPI.advance(100 * tps)
	assert_almost_eq(float(s - Hourglass.sand_ticks), 95.0 * tps, 1.0, "100 s przy 0.95 = 95 s ± 1 tick")


func test_pause_stack_two_reasons() -> void:
	Hourglass.push_pause(&"shackles")
	Hourglass.push_pause(&"debug")
	Hourglass.pop_pause(&"shackles")
	assert_true(Hourglass.is_paused(), "pop jednego powodu nie odpauzowuje")
	Hourglass.pop_pause(&"debug")
	assert_false(Hourglass.is_paused())
	assert_eq(rec.count("pause_changed"), 2, "tylko zmiany stanu")


func test_pause_same_reason_counts() -> void:
	Hourglass.push_pause(&"menu")
	Hourglass.push_pause(&"menu")
	Hourglass.pop_pause(&"menu")
	assert_true(Hourglass.is_paused())
	Hourglass.pop_pause(&"menu")
	assert_false(Hourglass.is_paused())


func test_pause_stops_sand() -> void:
	var s := Hourglass.sand_ticks
	Hourglass.push_pause(&"menu")
	GameAPI.advance(100)
	assert_eq(Hourglass.sand_ticks, s)
	assert_eq(Run.life_time_ticks, 0)
	assert_eq(Run.tick_count, 100, "licznik ticku plynie zawsze")
	Hourglass.pop_pause(&"menu")
	GameAPI.advance(20)
	assert_eq(Hourglass.sand_ticks, s - 20)


func test_stop_for_ticks_not_pause() -> void:
	var s := Hourglass.sand_ticks
	Hourglass.stop_for_ticks(40)
	assert_false(Hourglass.is_paused())
	assert_false(Hourglass.years_flowing(), "D54: Lata stoja przy Zatrzymanej Klepsydrze")
	GameAPI.advance(40)
	assert_eq(Hourglass.sand_ticks, s)
	assert_eq(Run.life_time_ticks, 40, "czas zycia plynie (Maszyny, fale)")
	assert_eq(rec.count("sand_resumed"), 1)
	GameAPI.advance(10)
	assert_eq(Hourglass.sand_ticks, s - 10)
	assert_true(Hourglass.years_flowing())


func test_stop_counter_frozen_in_pause() -> void:
	Hourglass.stop_for_ticks(10)
	Hourglass.push_pause(&"debug")
	GameAPI.advance(50)
	assert_eq(Hourglass.stopped_ticks(), 10)
	Hourglass.pop_pause(&"debug")


func test_alarm_threshold_and_hysteresis() -> void:
	_set_sand_s(30.0)
	assert_false(Hourglass.alarm, "30 s to jeszcze nie alarm (< 30)")
	GameAPI.advance(1)
	assert_true(Hourglass.alarm)
	assert_eq(rec.count("alarm_started"), 1)
	Hourglass.add_sand(DB.balance.s_to_ticks(1.0), &"test")
	assert_true(Hourglass.alarm, "30.95 s – histereza trzyma alarm")
	Hourglass.add_sand(DB.balance.s_to_ticks(0.1), &"test")
	assert_false(Hourglass.alarm, "> 31 s – alarm gasnie")
	assert_eq(rec.count("alarm_ended"), 1)


func test_alarm_once_per_life_without_actions() -> void:
	GameAPI.advance(int(Hourglass.sand_s() + 20.0) * tps)
	assert_false(Run.is_alive)
	assert_eq(rec.count("alarm_started"), 1)
	assert_eq(rec.count("alarm_ended"), 0)


func test_sand_out_emits_once() -> void:
	_set_sand_s(0.5)
	GameAPI.advance(100)
	assert_eq(rec.count("sand_out"), 1)
	assert_eq(Hourglass.sand_ticks, 0)
	assert_false(Run.is_alive)
	assert_eq(rec.of("life_ended")[0]["reason"], "sand_out")


func test_zero_in_pause_waits_for_unpause() -> void:
	Hourglass.push_pause(&"debug")
	Hourglass.remove_sand(Hourglass.sand_ticks + 100, &"debug")
	assert_eq(Hourglass.sand_ticks, 0, "nie ujemne")
	GameAPI.advance(10)
	assert_true(Run.is_alive, "smierc czeka na koniec pauzy (mechaniki/01 §2.7)")
	Hourglass.pop_pause(&"debug")
	GameAPI.advance(1)
	assert_false(Run.is_alive)
	assert_eq(rec.count("sand_out"), 1)


func test_kill_bonus_cap_15_per_min() -> void:
	var total := 0.0
	for i in 60:
		total += Hourglass.kill_bonus()
		GameAPI.advance(1)
	assert_almost_eq(total, 15.0, 0.0001)
	assert_eq(rec.count("kill_bonus_capped"), 45)
	var added := rec.of("sand_added").filter(func(p: Dictionary) -> bool: return p["source"] == "kill")
	assert_eq(added.size(), 15)


## P-059 A / P-063 B: limit C3 to stat modyfikowalny – Suche Zyly ×0.5 (15 → 7,5 s/min), perk/wezel +add do max.
func test_kill_bonus_cap_stat_mult_and_max() -> void:
	Run.effects.add_mod(&"kill_bonus_cap_s_per_min", &"mult", 0.5, &"shackle:dry_veins")
	assert_almost_eq(Hourglass.kill_cap_s(), 7.5, 0.0001)
	var total := 0.0
	for i in 20:
		total += Hourglass.kill_bonus()
	assert_almost_eq(total, 7.5, 0.0001, "7 × 1 s + reszta 0,5 s, potem limit")
	Run.effects.remove_source(&"shackle:dry_veins")
	Run.effects.add_mod(&"kill_bonus_cap_s_per_min", &"add", 100.0, &"node:test")
	var mx := 0.0
	for st: Dictionary in DB.stats:
		if st["id"] == "kill_bonus_cap_s_per_min":
			mx = float(st["max"])
	assert_almost_eq(Hourglass.kill_cap_s(), mx, 0.0001, "max ze stats.json")
	assert_true(DB._validate_effect({"type": "stat_mod", "stat": "kill_bonus_cap_s_per_min", "op": "mult",
		"value": 0.5}, {"stat_mod": "implemented"}, {"kill_bonus_cap_s_per_min": "add"}).is_empty())


func test_kill_bonus_window_slides() -> void:
	for i in 15:
		Hourglass.kill_bonus()
	assert_eq(Hourglass.kill_bonus(), 0.0)
	GameAPI.advance(60 * tps - 1)
	assert_eq(Hourglass.kill_bonus(), 0.0, "59.95 s – okno jeszcze pelne")
	GameAPI.advance(1)
	assert_almost_eq(Hourglass.kill_bonus(), 1.0, 0.0001, "po 60 s okno sie zwalnia")


# P-050 A (F9): reszta limitu C3 i podglad bez skutkow; okno wygasa bez wolania add_kill_sand.
func test_kill_cap_left_and_preview() -> void:
	var cap := Hourglass.kill_cap_s()
	assert_almost_eq(Hourglass.kill_cap_left_s(), cap, 0.0001)
	Hourglass.add_kill_sand(cap - 5.0, &"test")
	assert_almost_eq(Hourglass.kill_cap_left_s(), 5.0, 0.0001)
	assert_almost_eq(Hourglass.kill_sand_preview(20.0), 5.0, 0.0001)
	assert_almost_eq(Hourglass.kill_cap_left_s(), 5.0, 0.0001, "podglad nic nie zmienia")
	assert_almost_eq(float(Hourglass.snapshot()["kill_cap_left_s"]), 5.0, 0.0001)
	GameAPI.advance(60 * tps)
	assert_almost_eq(Hourglass.kill_bonus_given_s(), 0.0, 0.0001, "okno wygaslo bez add_kill_sand")
	assert_almost_eq(Hourglass.kill_cap_left_s(), cap, 0.0001)


func test_kill_bonus_window_ignores_pause() -> void:
	for i in 15:
		Hourglass.kill_bonus()
	Hourglass.push_pause(&"debug")
	GameAPI.advance(120 * tps)
	assert_eq(Hourglass.kill_bonus(), 0.0, "okno liczy czas zycia bez pauz")
	Hourglass.pop_pause(&"debug")


func test_curse_floor_5s() -> void:
	_set_sand_s(20.0)
	var taken := Hourglass.remove_sand(DB.balance.s_to_ticks(60.0), Hourglass.SOURCE_CURSE)
	assert_almost_eq(Hourglass.sand_s(), 5.0, 0.0001)
	assert_eq(taken, DB.balance.s_to_ticks(15.0))
	_set_sand_s(3.0)
	assert_eq(Hourglass.remove_sand(DB.balance.s_to_ticks(10.0), Hourglass.SOURCE_CURSE), 0,
		"ponizej progu przeklenstwo nic nie zabiera (i nie dodaje)")
	assert_almost_eq(Hourglass.sand_s(), 3.0, 0.0001)
	Hourglass.remove_sand(DB.balance.s_to_ticks(10.0), &"jar_backfire")
	assert_eq(Hourglass.sand_ticks, 0, "inne zrodla moga zabic")


func test_add_sand_logged_with_source() -> void:
	Hourglass.add_sand(DB.balance.s_to_ticks(20.0), &"trophy_burn")
	var p: Dictionary = rec.of("sand_added")[0]
	assert_eq(p["source"], "trophy_burn")
	assert_almost_eq(float(p["amount_s"]), 20.0, 0.0001)
	assert_eq(int(p["ticks"]), 20 * tps)
	assert_almost_eq(float(p["sand_s"]), Run.effects.stat(&"start_sand") + 20.0, 0.0001)
	assert_eq(rec.of("sand_changed").back()["reason"], "trophy_burn")


func test_format_mmss() -> void:
	assert_eq(Hourglass.format_mmss(180 * tps), "3:00")
	assert_eq(Hourglass.format_mmss(180 * tps - 1), "3:00", "sekundy w gore")
	assert_eq(Hourglass.format_mmss(179 * tps), "2:59")
	assert_eq(Hourglass.format_mmss(65 * tps), "1:05")
	assert_eq(Hourglass.format_mmss(1), "0:01")
	assert_eq(Hourglass.format_mmss(0), "0:00")
	assert_eq(Hourglass.format_mmss(-5), "0:00")
	assert_eq(Hourglass.format_seconds(600), "10:00")


func test_start_sand_clamped_to_stat_min() -> void:
	GameAPI.start_life({"seed": 1, "overrides": {"hourglass.start_sand": 20}})
	assert_eq(Hourglass.sand_ticks, 60 * tps, "start_sand min 60 (stats.json)")


func test_override_start_sand() -> void:
	GameAPI.start_life({"seed": 1, "overrides": {"hourglass.start_sand": 120}})
	assert_eq(Hourglass.sand_ticks, 120 * tps)


func test_start_below_threshold_starts_alarm() -> void:
	rec.clear()
	GameAPI.start_life({"seed": 1, "overrides": {"hourglass.alarm_threshold_s": 90, "hourglass.start_sand": 60}})
	assert_true(Hourglass.alarm)
	assert_eq(rec.count("alarm_started"), 1)


func test_snapshot_fields() -> void:
	Hourglass.push_pause(&"debug")
	var r: Dictionary = GameAPI.snapshot()["run"]
	for k in ["sand_s", "rate", "alarm", "paused", "pause_reasons", "stopped_s", "life_time_s", "blood", "speech"]:
		assert_true(r.has(k), "snapshot.run.%s" % k)
	assert_true(r["paused"])
	assert_eq(r["pause_reasons"], ["debug"])
	Hourglass.pop_pause(&"debug")
