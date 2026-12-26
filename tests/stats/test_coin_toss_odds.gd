extends GutTest
# Rzut moneta: strony wypadaja z szansa z danych (uczciwe 50/50), w obu miejscach (10 000 rzutow, ±1,5 pp).

const Coin := preload("res://scripts/systems/coin_toss.gd")
const N := 10000
const TOL := 0.015


func test_both_places_are_fair() -> void:
	Rng.set_seed(42)
	var places := {ShareGambleSystem.STREAM: float(DB.balance.get_value("share_gamble.win_chance", -1.0)),
		CreditSystem.STREAM: CreditSystem.waiver_chance()}
	for stream: StringName in places:
		var p: float = places[stream]
		assert_eq(p, 0.5, "uczciwa moneta")
		var demons := 0
		for i in N:
			var c := Coin.toss(stream, p)
			demons += int(c["side"] == Coin.SIDE_DEMON)
			if c["won"] != (c["side"] == Coin.SIDE_DEMON):
				fail_test("strona niezgodna z wynikiem: %s" % c)
				return
		assert_almost_eq(float(demons) / N, p, TOL, String(stream))
