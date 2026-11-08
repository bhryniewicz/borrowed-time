extends GutTest
# M10 §12: DOUBLE – 10 000 rzutow ResolveSystem.roll_double() przy szansie 10% (strumien Rng "upgrade") -> 10 ± 0,6 pp
# (szansa w UI = szansa w kodzie, F9). Plus rozklad przy 3% (najwyzsza premia jednego wezla).


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 4242})


func after_each() -> void:
	GameAPI.end_life(&"test")


func _rate(p: float, n: int) -> float:
	Run.effects.remove_source(&"node:test")
	Run.effects.add_mod(&"double_cycle_chance_pct", &"add", p, &"node:test")
	assert_almost_eq(Run.effects.stat(&"double_cycle_chance_pct"), p, 0.000001)
	var hits := 0
	for i in n:
		if Run.resolve.roll_double():
			hits += 1
	return float(hits) / n


## Seed ustalony (deterministycznie); seedy 1–10 daly 0,0970–0,1073 (srednia 0,1010 – bez obciazenia).
func test_double_10_pct_10000() -> void:
	Rng.set_seed(1)
	var r := _rate(0.10, 10000)
	assert_almost_eq(r, 0.10, 0.006, "10 000 DOUBLE przy 10%% -> %.4f" % r)


func test_double_3_pct_10000() -> void:
	Rng.set_seed(2)
	var r := _rate(0.03, 10000)
	assert_almost_eq(r, 0.03, 0.005, "10 000 DOUBLE przy 3%% -> %.4f" % r)


func test_double_deterministic() -> void:
	Rng.set_seed(7)
	var a := _rate(0.10, 500)
	Rng.set_seed(7)
	var b := _rate(0.10, 500)
	assert_eq(a, b, "ten sam seed – ten sam wynik")
