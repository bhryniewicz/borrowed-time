extends GutTest
# M9 §12: Kregi (data/circles.json) – dziedziczenie, Krag II progi 20/45/70/85, Krag V 2 karty, Krag VII 2 Ostatnie,
# odblokowanie nastepnego po wygranej, Krag automatycznie z Meta.circle_unlocked (Q-166 p. 14), --override.

const Fx := preload("res://tests/fixtures/shackle_fixtures.gd")


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	Fx.install()


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _life(circle: int) -> YearsSystem:
	GameAPI.start_life({"seed": 101, "circle": circle})
	Run.tutorial.skip_all()
	Hourglass.add_sand(DB.balance.s_to_ticks(3000.0), &"debug")
	return Run.years_sys


func test_seven_circles() -> void:
	assert_eq(DB.circle_count(), 7)
	var th: Array = []
	for n in range(1, 8):
		th.append(int(DB.circle(n)["threshold"]))
	assert_eq(th, [100, 125, 150, 175, 200, 225, 250])


func test_inherit() -> void:
	var c4 := DB.circle(4)
	assert_almost_eq(float(c4["scene_pct"]), 0.15, 0.0001)
	assert_eq(c4["stage_pcts"], [0.15, 0.35, 0.5, 0.65, 0.75, 0.85], "z Kregu II (6 etapow – feedback 14.11)")
	assert_true(bool(c4["drafting_no_pause"]), "z Kregu III")
	assert_eq(int(DB.circle(7)["shackle_choices"]), 2, "z Kregu V")
	assert_almost_eq(float(DB.circle(7)["marked_mult"]), 0.75, 0.0001, "z Kregu VI")


func test_circle2_pcts() -> void:
	var ys := _life(2)
	assert_eq(ys.threshold, 125.0)
	assert_almost_eq(ys.stage_years(0), 18.75, 0.0001, "15% z 125 (feedback 14.11)")
	ys.add_years(18.0, &"test")
	assert_eq(ys.overlay(), &"")
	ys.add_years(1.0, &"test")
	assert_eq(ys.overlay(), YearsSystem.OVERLAY_PICK)


func test_circle3_drafting_no_pause() -> void:
	_life(3)
	GameAPI.decide({"id": "open_drafting"})
	assert_false(Hourglass.is_paused(), "Krag III – Stol bez pauzy (C2)")
	GameAPI.decide({"id": "close_screen"})
	GameAPI.end_life(&"test")
	_life(1)
	GameAPI.decide({"id": "open_drafting"})
	assert_true(Hourglass.is_paused())
	GameAPI.decide({"id": "close_screen"})
	assert_false(Hourglass.is_paused())


func test_circle5_two_choices() -> void:
	var ys := _life(5)
	ys.add_years(ys.stage_years(0), &"test")
	assert_eq((ys.offer["cards"] as Array).size(), 2)


func test_circle7_two_finals() -> void:
	var ys := _life(7)
	EventBus.emit(&"victim_died", {"trial": false})
	EventBus.emit(&"victim_spared", {"trial": false})
	EventBus.emit(&"victim_died", {"trial": false})
	assert_eq(ys.pick_finals(int(ys.circle["final_shackles"])), [&"slaughterhouse_shut", &"deaf_sinners"])


func test_unlock_next_on_win() -> void:
	var ys := _life(1)
	for i in ys.stages_done.size():
		ys.stages_done[i] = true
	ys.add_years(100.0, &"test")
	for i in 3:
		GameAPI.decide({"id": "continue_scene"})
	ys.add_years(10.0, &"test")
	assert_true(ys.won)
	assert_eq(Meta.circle_unlocked, 2)
	GameAPI.decide({"id": "continue_end"})
	preload("res://tests/fixtures/flow.gd").skip_unlocks()
	GameAPI.decide({"id": "begin_life", "params": {"seed": 3}})
	assert_eq(Run.circle, 2, "nowe zycie automatycznie na Kregu II")
	assert_eq(Run.years_sys.threshold, 125.0)


func test_circle_override() -> void:
	DB.balance.override("circles.2.threshold", 130)
	assert_eq(int(DB.circle(2)["threshold"]), 130)
	assert_eq(int(DB.circle(3)["threshold"]), 150, "nadpisanie tylko Kregu 2")


func test_marked_mult_circle6() -> void:
	_life(1)
	var p1 := Run.victims.marked_chance()
	GameAPI.end_life(&"test")
	_life(6)
	assert_almost_eq(Run.victims.marked_chance(), p1 * 0.75, 0.0001)
