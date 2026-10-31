# AC M7: Ruletka (Beben, Trzy Fiolki, Kolo Demona) – szansa i wyplata z roulette_odds (ta sama liczba w UI i rzucie),
# 10 000 rzutow: czestosc wygranej +-1%, EV z danych = EV z symulacji (+-1% albo 3 bledy standardowe przy duzej
# wariancji). Plus przeplyw: pauza &"gamble", ofiara (smierc / wolna), rozliczenie piasku przy zamknieciu.
extends GutTest

const M7 := preload("res://tests/fixtures/m7_world.gd")
const EPS := 0.0001
const ROLLS := 10000
const STAKE := 10.0


func before_each() -> void:
	M7.reset()


func after_each() -> void:
	M7.restore()


# Jeden pelny rzut (okno -> stawka -> [Fiolki: wyplata po `option`] -> zamkniecie). Zwraca wyplacony mnoznik.
func _one(i: int, option: int) -> float:
	M7.refill(i)
	Hourglass._set_sand(1000.0, &"test")
	assert_true(ResolveSystem.open_roulette(0))
	assert_true(ResolveSystem.roulette_spin(option if Run.nest(0).trap().roulette_mode != TrapDef.RouletteMode.VIALS else Run.nest(0).trap().roulette_rounds[0], STAKE))
	while ResolveSystem.can_roulette_drink() and int(ResolveSystem.roulette.drunk) < option:
		ResolveSystem.roulette_drink()
	if ResolveSystem.can_roulette_cash_out():
		ResolveSystem.roulette_cash_out()
	var paid := float(ResolveSystem.roulette.paid_mult)
	var before := Hourglass.sand
	ResolveSystem.close_roulette()
	assert_almost_eq(Hourglass.sand - before, STAKE * paid - STAKE, EPS)
	return paid


# [czestosc wygranej, sredni zwrot na 1 s, odchylenie standardowe zwrotu]
func _simulate(option: int) -> Array:
	var wins := 0
	var sum := 0.0
	var sum2 := 0.0
	for i in ROLLS:
		var m := _one(i, option)
		if m > 0.0:
			wins += 1
		sum += m
		sum2 += m * m
	var mean := sum / ROLLS
	return [wins / float(ROLLS), mean, sqrt(maxf(sum2 / ROLLS - mean * mean, 0.0))]


func _check(option: int) -> void:
	var odds := ResolveSystem.roulette_odds(0, option)
	var r := _simulate(option)
	assert_almost_eq(float(r[0]), float(odds.chance), 0.01, "czestosc wygranej vs szansa w UI (opcja %d)" % option)
	var tol := maxf(0.01 * float(odds.ev), 3.0 * float(r[2]) / sqrt(ROLLS))
	assert_almost_eq(float(r[1]), float(odds.ev), tol, "EV symulacji vs EV z danych (opcja %d)" % option)
	assert_lt(float(odds.ev), 1.0, "marza demona: EV < 1 (D-065)")


func test_drum_odds_from_data() -> void:
	M7.build(M7.DRUM)
	assert_eq(ResolveSystem.roulette_options(0), [1, 3, 5] as Array[int])
	var edge := Run.stat(&"roulette_edge")
	for k in [1, 3, 5]:
		var o := ResolveSystem.roulette_odds(0, k)
		var c := float(6 - k) / 6.0
		assert_almost_eq(float(o.chance), c, EPS)
		assert_almost_eq(float(o.mult), GambleMath.floor2((1.0 - edge) / c), EPS)
		assert_lte(float(o.ev), 1.0 - edge + EPS)
	assert_almost_eq(float(ResolveSystem.roulette_odds(0, 1).mult), 1.14, EPS)
	assert_almost_eq(float(ResolveSystem.roulette_odds(0, 3).mult), 1.9, EPS)
	assert_almost_eq(float(ResolveSystem.roulette_odds(0, 5).mult), 5.7, EPS)
	assert_true(ResolveSystem.roulette_odds(0, 2).is_empty(), "opcja spoza danych")


func test_drum_distribution_1() -> void:
	M7.build(M7.DRUM)
	_check(1)


func test_drum_distribution_3() -> void:
	M7.build(M7.DRUM)
	_check(3)


func test_drum_distribution_5() -> void:
	M7.build(M7.DRUM)
	_check(5)


func test_vials_odds_and_distribution() -> void:
	M7.build(M7.VIALS)
	assert_almost_eq(float(ResolveSystem.roulette_odds(0, 1).chance), 2.0 / 3.0, EPS)
	assert_almost_eq(float(ResolveSystem.roulette_odds(0, 2).chance), 1.0 / 3.0, EPS)
	assert_almost_eq(float(ResolveSystem.roulette_odds(0, 1).mult), 1.42, EPS)
	assert_almost_eq(float(ResolveSystem.roulette_odds(0, 2).mult), 2.85, EPS)
	_check(1)
	_check(2)


func test_wheel_odds_and_distribution() -> void:
	M7.build(M7.WHEEL)
	var o := ResolveSystem.roulette_odds(0, 0)
	assert_eq((o.outcomes as Array).size(), 5)
	assert_almost_eq(float(o.ev), 0.95, EPS, "tabela 12 pol, uczciwe EV 1.0, marza 5%")
	assert_almost_eq(float(o.chance), 6.0 / 12.0, EPS)
	# czestosc kazdego pola +-1%
	var counts := {}
	for i in ROLLS:
		M7.refill(i)
		ResolveSystem.open_roulette(0)
		ResolveSystem.roulette_spin(0, STAKE)
		var id: StringName = ResolveSystem.roulette.outcome
		counts[id] = int(counts.get(id, 0)) + 1
		ResolveSystem.close_roulette()
		Hourglass._set_sand(1000.0, &"test")
	for out: Dictionary in o.outcomes:
		assert_almost_eq(int(counts.get(out.id, 0)) / float(ROLLS), float(out.chance), 0.01, "pole %s" % out.id)
	_check(0)


func test_open_pauses_and_close_settles() -> void:
	M7.build(M7.DRUM)
	watch_signals(Events)
	assert_false(ResolveSystem.pull_lever(0), "Ruletka nie ma zwyklej dzwigni")
	assert_true(ResolveSystem.open_roulette(0))
	assert_true(Hourglass.has_pause(&"gamble"))
	assert_false(ResolveSystem.open_roulette(0), "jedno okno")
	assert_signal_emitted_with_parameters(Events, "gamble_opened", [&"roulette", {"nest_id": 0}])
	var sand := Hourglass.sand
	assert_true(ResolveSystem.roulette_spin(3, 20.0))
	assert_almost_eq(Hourglass.sand, sand, EPS, "piasek dopiero przy zamknieciu")
	assert_false(ResolveSystem.roulette_spin(3, 20.0), "jeden rzut na okno")
	assert_false(Run.nest(0).has_victim(), "ofiara zginela albo odeszla")
	assert_eq(Run.nest(0).durability, Run.nest(0).max_durability - 1)
	var r := ResolveSystem.roulette
	ResolveSystem.close_roulette()
	assert_false(Hourglass.has_pause(&"gamble"))
	assert_almost_eq(Hourglass.sand, sand + 20.0 * float(r.paid_mult) - 20.0, EPS)
	assert_signal_emitted(Events, "bet_placed")
	assert_signal_emitted(Events, "bet_resolved")
	assert_signal_emitted_with_parameters(Events, "gamble_closed", [&"roulette"])
	if bool(r.won):
		assert_signal_emitted(Events, "victim_released")
		assert_eq(Run.survivors.size(), 0, "Ruletka nie daje Ocalalych")
	else:
		assert_signal_emitted(Events, "victim_died")
		assert_signal_emitted_with_parameters(Events, "backfire", [20.0])
		assert_gt(Run.souls + Run.blood, 0, "Dusza + Krew za smierc")


func test_drum_win_releases_and_loss_kills() -> void:
	M7.build(M7.DRUM)
	var seen_win := false
	var seen_loss := false
	for i in 200:
		M7.refill(i)
		ResolveSystem.open_roulette(0)
		ResolveSystem.roulette_spin(3, STAKE)
		var r := ResolveSystem.roulette
		if bool(r.won):
			seen_win = true
			assert_eq(r.victim, &"released")
			assert_almost_eq(float(r.paid_mult), 1.9, EPS)
		else:
			seen_loss = true
			assert_eq(r.victim, &"died")
			assert_eq(r.outcome, &"bullet")
		ResolveSystem.close_roulette()
		Hourglass._set_sand(1000.0, &"test")
	assert_true(seen_win and seen_loss)
	assert_eq(Run.survivors.size(), 0)


func test_stake_limits() -> void:
	M7.build(M7.DRUM)
	ResolveSystem.open_roulette(0)
	Hourglass._set_sand(100.0, &"test")
	assert_eq(ResolveSystem.roulette_block_reason(1, 5.0), GambleMath.BLOCK_STAKE_LOW)
	assert_eq(ResolveSystem.roulette_block_reason(1, 100.5), GambleMath.BLOCK_NO_SAND)
	assert_eq(ResolveSystem.roulette_block_reason(1, 100.0), GambleMath.BLOCK_OK, "caly piasek (D-065)")
	assert_eq(ResolveSystem.roulette_block_reason(2, 10.0), ResolveSystem.BLOCK_OPTION)
	Hourglass._set_sand(4.0, &"test")
	assert_eq(ResolveSystem.roulette_block_reason(1, 4.0), GambleMath.BLOCK_OK, "mniej niz minimum: caly piasek")


func test_all_in_loss_kills_after_close() -> void:
	M7.build(M7.DRUM)
	watch_signals(Events)
	for i in 200:
		M7.refill(i)
		Hourglass._set_sand(50.0, &"test")
		ResolveSystem.open_roulette(0)
		ResolveSystem.roulette_spin(5, 50.0)
		if not bool(ResolveSystem.roulette.won):
			assert_false(Hourglass.is_life_over(), "wynik widac, zycie trwa do zamkniecia")
			ResolveSystem.close_roulette()
			assert_true(Hourglass.is_life_over())
			assert_signal_emitted(Events, "life_ended")
			return
		ResolveSystem.close_roulette()
	fail_test("brak przegranej w 200 rzutach")


func test_vials_series_and_close_cashes_out() -> void:
	M7.build(M7.VIALS)
	for i in 100:
		M7.refill(i)
		Hourglass._set_sand(1000.0, &"test")
		ResolveSystem.open_roulette(0)
		ResolveSystem.roulette_spin(1, STAKE)
		if bool(ResolveSystem.roulette.done):
			assert_eq(ResolveSystem.roulette.outcome, &"poison")
			ResolveSystem.close_roulette()
			continue
		assert_eq(int(ResolveSystem.roulette.drunk), 1)
		assert_true(ResolveSystem.can_roulette_cash_out())
		assert_true(ResolveSystem.can_roulette_drink())
		var sand := Hourglass.sand
		ResolveSystem.close_roulette()
		assert_almost_eq(Hourglass.sand, sand + STAKE * 1.42 - STAKE, EPS, "zamkniecie = WYPLAC")
		assert_false(Run.nest(0).has_victim())
		return
	fail_test("ofiara nie przezyla ani jednej fiolki")


func test_vials_last_round_auto_cash_out() -> void:
	M7.build(M7.VIALS)
	for i in 200:
		M7.refill(i)
		ResolveSystem.open_roulette(0)
		ResolveSystem.roulette_spin(1, STAKE)
		if not bool(ResolveSystem.roulette.done):
			ResolveSystem.roulette_drink()
			if bool(ResolveSystem.roulette.won):
				assert_eq(int(ResolveSystem.roulette.drunk), 2)
				assert_almost_eq(float(ResolveSystem.roulette.paid_mult), 2.85, EPS)
				assert_false(ResolveSystem.can_roulette_drink(), "trzecia fiolka = pewna smierc")
				ResolveSystem.close_roulette()
				return
		ResolveSystem.close_roulette()
		Hourglass._set_sand(1000.0, &"test")
	fail_test("brak przezycia dwoch fiolek")


func test_vials_next_chance_matches_drink() -> void:
	# Q-053: liczba w UI (vials_next_chance) = szansa, z ktora rzuca roulette_drink; 10 000 serii +-1%.
	M7.build(M7.VIALS)
	assert_almost_eq(ResolveSystem.vials_next_chance(0), 0.0, EPS, "brak serii")
	var series := 0
	var survived := 0
	var expected := -1.0
	var i := 0
	while series < ROLLS:
		i += 1
		M7.refill(i)
		Hourglass._set_sand(1000.0, &"test")
		assert_true(ResolveSystem.open_roulette(0))
		ResolveSystem.roulette_spin(Run.nest(0).trap().roulette_rounds[0], STAKE)
		if ResolveSystem.can_roulette_drink():
			var p := ResolveSystem.vials_next_chance(0)
			var t := Run.nest(0).trap()
			var d := int(ResolveSystem.roulette.drunk)
			assert_almost_eq(p, ResolveSystem.vials_survive_chance(t, d + 1) / ResolveSystem.vials_survive_chance(t, d), EPS)
			assert_almost_eq(ResolveSystem.vials_next_mult(0), ResolveSystem.vials_mult(d + 1), EPS)
			assert_almost_eq(ResolveSystem.vials_next_chance(1), 0.0, EPS, "inne gniazdo")
			expected = p
			series += 1
			ResolveSystem.roulette_drink()
			if bool(ResolveSystem.roulette.won):
				survived += 1
		ResolveSystem.close_roulette()
	assert_gt(expected, 0.0)
	assert_almost_eq(survived / float(ROLLS), expected, 0.01, "szansa PIJ DALEJ +-1%")


func test_vials_next_chance_spans_to_next_payout_round() -> void:
	# Punkt wyplaty co dwie fiolki: roulette_drink pije 2 naraz, szansa = iloczyn obu.
	var t := TrapDef.new()
	t.roulette_mode = TrapDef.RouletteMode.VIALS
	t.roulette_slots = 6
	t.roulette_deadly = 2
	t.roulette_rounds = [1, 3] as Array[int]
	assert_eq(ResolveSystem.vials_next_round(t, 1), 3)
	assert_eq(ResolveSystem.vials_next_round(t, 3), 3)
	assert_almost_eq(ResolveSystem.vial_chance(t, 1), 3.0 / 5.0, EPS)
	assert_almost_eq(ResolveSystem.vials_chance_between(t, 1, 3), 3.0 / 5.0 * 2.0 / 4.0, EPS)
	assert_almost_eq(ResolveSystem.vials_survive_chance(t, 3), 4.0 / 6.0 * 3.0 / 5.0 * 2.0 / 4.0, EPS)
	assert_almost_eq(ResolveSystem.vial_chance(t, 6), 0.0, EPS)


func test_reset_and_life_end_close_without_settlement() -> void:
	M7.build(M7.DRUM)
	ResolveSystem.open_roulette(0)
	ResolveSystem.roulette_spin(1, STAKE)
	var sand := Hourglass.sand
	ResolveSystem.reset()
	assert_false(ResolveSystem.is_roulette_open())
	assert_false(Hourglass.has_pause(&"gamble"))
	assert_almost_eq(Hourglass.sand, sand, EPS)


func test_roulette_trap_data_valid() -> void:
	for id in [&"drum", &"vials", &"wheel"]:
		var t := DB.trap(id)
		assert_not_null(t)
		assert_eq(t.kind, TrapDef.Kind.ROULETTE)
		for e in t._validate():
			assert_true(String(e).begins_with("UWAGA"), "%s: %s" % [id, e])
	assert_almost_eq(DB.gamble_table(&"wheel").fair_ev(), 1.0, EPS)
	assert_almost_eq(DB.gamble_table(&"demon_game").fair_ev(), 1.0, EPS)
