# M7 (decyzja autora 2026-10-27, D-065): platne przelosowanie Czarnej Koperty. Koszt = max(black_redraw_cost_ratio x
# cena, podloga uczciwosci); EV Czarnej przy optymalnej strategii <= (1 - black_redraw_edge) x cena (albo EV jednego
# losowania, gdy to juz wiecej) – analitycznie w wielu stanach i symulacja 10 000 pelnym przeplywem.
extends GutTest

const M7 := preload("res://tests/fixtures/m7_world.gd")
const BLACK := &"black"
const SRC := &"test_redraw_cost"
const EPS := 0.0001
const ROLLS := 10000


func before_each() -> void:
	M7.reset()
	Meta.keys.clear()
	Run.add_modifier(SRC, &"black_redraws", 1.0)


func after_each() -> void:
	Run.remove_source(SRC)
	Meta.keys.clear()
	M7.restore()


func _open_and_reveal() -> StringName:
	assert_true(EnvelopeSystem.open(BLACK))
	return EnvelopeSystem.reveal_next()


func _bound() -> float:
	var p := EnvelopeSystem.price(BLACK)
	return maxf((1.0 - Run.stat(&"black_redraw_edge")) * p, EnvelopeSystem.expected_sand(BLACK))


func test_cost_formula() -> void:
	var p := EnvelopeSystem.price(BLACK)
	var cost := EnvelopeSystem.redraw_cost_for(BLACK)
	assert_gte(cost, Run.stat(&"black_redraw_cost_ratio") * p - EPS, "co najmniej ratio x cena")
	assert_almost_eq(cost, ceilf(cost), EPS, "pelne sekundy")
	assert_eq(EnvelopeSystem.redraw_cost(), 0.0, "bez otwartej Koperty")
	_open_and_reveal()
	assert_almost_eq(EnvelopeSystem.redraw_cost(), cost, EPS)
	EnvelopeSystem.close()


func test_redraw_pays_cost_with_reason() -> void:
	_open_and_reveal()
	var cost := EnvelopeSystem.redraw_cost()
	var sand := Hourglass.sand
	assert_true(EnvelopeSystem.redraw_card())
	assert_almost_eq(Hourglass.sand, sand - cost, EPS)
	assert_eq(Hourglass.last_change_reason, EnvelopeSystem.REDRAW_SAND_REASON)
	assert_eq(EnvelopeSystem.redraw_block_reason(), EnvelopeSystem.BLOCK_NO_REDRAW)
	EnvelopeSystem.close()


func test_redraw_blocked_when_sand_not_above_cost() -> void:
	_open_and_reveal()
	var cost := EnvelopeSystem.redraw_cost()
	Hourglass._set_sand(cost, &"test")
	assert_eq(EnvelopeSystem.redraw_block_reason(), EnvelopeSystem.BLOCK_NO_SAND)
	assert_false(EnvelopeSystem.can_redraw())
	assert_false(EnvelopeSystem.redraw_card())
	assert_almost_eq(Hourglass.sand, cost, EPS, "nic nie pobrane")
	assert_eq(EnvelopeSystem.redraws_left(), 1, "przelosowanie nie zuzyte")
	Hourglass._set_sand(cost + 1.0, &"test")
	assert_eq(EnvelopeSystem.redraw_block_reason(), EnvelopeSystem.BLOCK_OK)
	assert_true(EnvelopeSystem.redraw_card())
	assert_almost_eq(Hourglass.sand, 1.0, EPS)
	EnvelopeSystem.close()


func test_block_reasons_order() -> void:
	assert_eq(EnvelopeSystem.redraw_block_reason(), EnvelopeSystem.BLOCK_NO_CARD)
	Run.remove_source(SRC)
	_open_and_reveal()
	assert_eq(EnvelopeSystem.redraw_block_reason(), EnvelopeSystem.BLOCK_NO_REDRAW)
	EnvelopeSystem.close()


func test_outcome_and_expected_sand_unchanged_by_redraw() -> void:
	var oc := EnvelopeSystem.outcome_chances(BLACK)
	var ev := EnvelopeSystem.expected_sand(BLACK)
	Run.add_modifier(SRC, &"black_redraws", 1.0)
	assert_eq(EnvelopeSystem.outcome_chances(BLACK), oc)
	assert_almost_eq(EnvelopeSystem.expected_sand(BLACK), ev, EPS)
	assert_gte(EnvelopeSystem.expected_sand_with_redraw(BLACK), ev - EPS, "opcja nie obniza EV")


# Stany najkorzystniejsze dla gracza: perki (start_sand, tansze Koperty, mniej Przeklenstw), klucze posiadane
# (karta klucza wypada z puli), 1-3 przelosowan, minimalne ratio. Zawsze EV <= granica.
func test_ev_with_optimal_redraw_within_bound_in_all_states() -> void:
	var mods := [
		[], [[&"start_sand", 30.0, 1.0]], [[&"envelope_cost_mult", 0.0, 0.85]], [[&"curse_weight_mult", 0.0, 0.6]],
		[[&"start_sand", 300.0, 1.0], [&"envelope_cost_mult", 0.0, 0.5], [&"curse_weight_mult", 0.0, 0.6]],
		[[&"black_redraw_cost_ratio", -10.0, 1.0], [&"black_redraw_edge", -1.0, 1.0]],
	]
	for keys: bool in [false, true]:
		Meta.keys.clear()
		if keys:
			Meta.keys.append(&"archive")
			Meta.keys.append(&"workshop")
		for set: Array in mods:
			for extra in 3:
				Run.remove_source(&"t_state")
				Run.add_modifier(&"t_state", &"black_redraws", float(extra))
				for m: Array in set:
					Run.add_modifier(&"t_state", m[0], m[1], m[2])
				var p := EnvelopeSystem.price(BLACK)
				var with_redraw := EnvelopeSystem.expected_sand_with_redraw(BLACK)
				assert_lte(with_redraw, _bound() + 0.01, "klucze=%s mody=%s k=%d: %.2f > granica %.2f (cena %.1f)"
					% [keys, set, int(Run.stat(&"black_redraws")), with_redraw, _bound(), p])
	Run.remove_source(&"t_state")


func test_free_redraw_would_break_bound() -> void:
	# Sanity: bez kosztu opcja daje EV > ceny (problem z hazard_m7.md), wiec podloga ma sens.
	var values := EnvelopeSystem._card_values(BLACK)
	assert_gt(EnvelopeSystem.redraw_value(values, 0.0, 1), EnvelopeSystem.price(BLACK))
	assert_gt(EnvelopeSystem.redraw_cost_for(BLACK), 0.0)


func test_simulation_optimal_strategy_ev_le_one() -> void:
	var p := EnvelopeSystem.price(BLACK)
	var expected := EnvelopeSystem.expected_sand_with_redraw(BLACK)
	var threshold := EnvelopeSystem.redraw_threshold(BLACK, 1)
	var sum := 0.0
	var sum2 := 0.0
	var redraws := 0
	for i in ROLLS:
		Run.black_redraws_used = 0
		Meta.keys.clear()
		Hourglass._set_sand(100000.0, &"test")
		var before := Hourglass.sand
		var card_id := _open_and_reveal()
		if EnvelopeSystem.card_def(card_id).effect.sand_value() < threshold and EnvelopeSystem.can_redraw():
			assert_true(EnvelopeSystem.redraw_card())
			redraws += 1
		EnvelopeSystem.accept_card()
		EnvelopeSystem.close()
		var d := Hourglass.sand - before
		sum += d
		sum2 += d * d
	var mean := sum / ROLLS
	var se := sqrt(maxf(sum2 / ROLLS - mean * mean, 0.0) / ROLLS)
	assert_gt(redraws, 0, "strategia przelosowuje")
	assert_almost_eq(mean, expected, maxf(0.01 * absf(expected), 3.0 * se), "symulacja = EV z przelosowaniem")
	assert_lte(mean, p * (1.0 - Run.stat(&"black_redraw_edge")) + 3.0 * se, "EV Czarnej z przelosowaniem < 1")
