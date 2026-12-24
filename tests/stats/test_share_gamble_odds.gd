extends GutTest
# „Postaw premie”: czestosc ofert i wygranych = liczby z balance.json (10 000 prob, ±1,5 pp).

const Flow := preload("res://tests/fixtures/flow.gd")
const N := 10000
const TOL := 0.015
const STAKE := 7


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	Flow.reset_between()
	Meta.reset()
	Rng.set_seed(42)


func after_each() -> void:
	Meta.reset()


func _value(key: String) -> float:
	return float(DB.balance.get_value("share_gamble." + key, -1.0))


func test_offer_rate() -> void:
	assert_gt(_value("offer_chance_finished"), _value("offer_chance_lost"), "po ukonczonym czesciej")
	for finished: bool in [true, false]:
		var hits := 0
		for i in N:
			var s := {}
			ShareGambleSystem.settle(s, STAKE, finished)
			hits += int(not (s["gamble"] as Dictionary).is_empty())
			Meta.shares_pending = 0
		var p := _value("offer_chance_finished" if finished else "offer_chance_lost")
		assert_almost_eq(float(hits) / N, p, TOL)


func test_win_rate_and_amounts() -> void:
	var wins := 0
	for i in N:
		Meta.shares_pending = STAKE
		var r := ShareGambleSystem.resolve(true)
		var won := str(r["state"]) == ShareGambleSystem.STATE_WON
		wins += int(won)
		if int(r["gained"]) != (roundi(STAKE * _value("win_mult")) if won else 0):
			fail_test("zla kwota: %s" % r)
			return
	assert_almost_eq(float(wins) / N, _value("win_chance"), TOL)
