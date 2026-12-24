extends GutTest
# Aneks „Umorzenie kary”: czestosc wygranych = szansa pokazana graczowi (10 000 prob, ±1,5 pp).

const Flow := preload("res://tests/fixtures/flow.gd")
const N := 10000
const TOL := 0.015


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	Flow.reset_between()
	Meta.reset()
	GameAPI.start_life({"seed": 42})


func after_each() -> void:
	GameAPI.end_life(&"test")
	Meta.reset()


func test_win_rate_matches_shown_chance() -> void:
	var wins := 0
	var t := Run.credit.term("blood")
	for i in N:
		wins += int(bool(Run.credit._bet_waiver(t)["won"]))
	assert_almost_eq(float(wins) / N, float(Run.snapshot()["credit"]["waiver"]["chance"]), TOL)
