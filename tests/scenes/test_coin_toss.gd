# Rzut monetą firmy (CoinTossView: Zakład, premia na raporcie): lot, strona zgodna z wynikiem, pominięcie.
extends GutTest

const CoinTossView := preload("res://scripts/ui/coin_toss_view.gd")


func after_each() -> void:
	Settings.set_value(&"reduce_motion", false)


func test_coin_flies_bounces_and_lands_on_the_given_side() -> void:
	Settings.set_value(&"reduce_motion", false)
	for won: bool in [true, false]:
		var c := CoinTossView.new()
		add_child_autofree(c)
		watch_signals(c)
		c.run(won)
		assert_false(c.landed(), "najpierw lot")
		await wait_until(func() -> bool: return c.landed(), 4.0)
		assert_eq(c.front_won(), won)
		assert_eq(c.face(), 0 if won else 8, "korona albo demon na wierzchu")
		assert_eq(c._coin.position, (c.get_viewport_rect().size * 0.5).round(), "środek ekranu")
		assert_eq(c.find_children("*", "Label", true, false), [], "bez napisów i liczb")
		await wait_for_signal(c.finished, 3.0)
		assert_signal_emitted(c, "finished")


func test_coin_flight_is_short() -> void:
	var v := CoinTossView
	assert_almost_eq(v.FLY_S + v.HOP_S + v.ROCK_S, 1.5, 0.01)


func test_coin_skip_and_reduced_motion_give_result_at_once() -> void:
	for reduced: bool in [false, true]:
		Settings.set_value(&"reduce_motion", reduced)
		var c := CoinTossView.new()
		add_child_autofree(c)
		c.run(false)
		assert_eq(c.landed(), reduced)
		assert_true(c.skip())
		assert_true(c.landed())
		assert_eq(c.face(), 8)
