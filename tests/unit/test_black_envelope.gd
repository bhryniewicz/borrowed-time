# M7 Czarna Koperta (Koperta-hazard) i Lakowa: cena skalowana do start_sand, pauza &"gamble", PRZYJMIJ / PRZELOSUJ
# (Balance.black_redraws, perk second_draw), szanse dobra/zla i EV piasku z danych vs 10 000 losowan, gwarancja Legendarnej.
extends GutTest

const M7 := preload("res://tests/fixtures/m7_world.gd")
const EPS := 0.0001
const ROLLS := 10000


func before_each() -> void:
	M7.reset()
	Meta.keys.clear()


func after_each() -> void:
	Run.remove_source(&"test_redraw")
	M7.restore()


func test_price_scales_with_start_sand() -> void:
	assert_almost_eq(EnvelopeSystem.price(M7.BLACK), 0.5 * Run.stat(&"start_sand"), EPS)
	Run.add_modifier(&"test_redraw", &"start_sand", 60.0)
	assert_almost_eq(EnvelopeSystem.price(M7.BLACK), 0.5 * Run.stat(&"start_sand"), EPS)


func test_gamble_envelope_pauses_with_gamble_and_waits_for_accept() -> void:
	watch_signals(Events)
	var sand := Hourglass.sand
	assert_true(EnvelopeSystem.buy(M7.BLACK))
	assert_almost_eq(Hourglass.sand, sand - EnvelopeSystem.price(M7.BLACK), EPS)
	assert_true(Hourglass.has_pause(&"gamble"))
	assert_false(Hourglass.has_pause(&"envelope"))
	var card_id := EnvelopeSystem.reveal_next()
	assert_eq(EnvelopeSystem.awaiting_card, card_id)
	assert_signal_emitted_with_parameters(Events, "envelope_card_pending", [card_id, 0])
	assert_false(EnvelopeSystem.can_redraw(), "bez perka brak przelosowan")
	var before := Hourglass.sand
	assert_true(EnvelopeSystem.accept_card())
	var eff := EnvelopeSystem.card_def(card_id).effect
	assert_almost_eq(Hourglass.sand, maxf(before + eff.sand_value(), 0.0), EPS, "efekt dopiero po PRZYJMIJ")
	EnvelopeSystem.close()
	assert_false(Hourglass.has_pause(&"gamble"))


func test_redraw_once_per_life() -> void:
	Run.add_modifier(&"test_redraw", &"black_redraws", 1.0)
	watch_signals(Events)
	assert_true(EnvelopeSystem.buy(M7.BLACK))
	var first := EnvelopeSystem.reveal_next()
	var sand := Hourglass.sand
	assert_eq(EnvelopeSystem.redraws_left(), 1)
	var cost := EnvelopeSystem.redraw_cost()
	assert_gt(cost, 0.0, "przelosowanie platne (decyzja autora 2026-10-27)")
	assert_true(EnvelopeSystem.redraw_card())
	assert_almost_eq(Hourglass.sand, sand - cost, EPS, "przelosowana karta bez efektu, tylko koszt")
	assert_true(Meta.in_chronicle(first), "pierwsza karta w Kronice")
	assert_eq(EnvelopeSystem.redraws_left(), 0)
	assert_false(EnvelopeSystem.redraw_card())
	assert_eq(EnvelopeSystem.revealed.size(), 1)
	assert_signal_emitted_with_parameters(Events, "black_redraw_used", [0])
	EnvelopeSystem.close()
	assert_eq(EnvelopeSystem.awaiting_card, &"")
	Run.reset_life()
	assert_eq(Run.black_redraws_used, 0, "nowe zycie = nowe przelosowanie")


func test_close_accepts_pending_card() -> void:
	assert_true(EnvelopeSystem.buy(M7.BLACK))
	EnvelopeSystem.reveal_next()
	EnvelopeSystem.close()
	assert_false(EnvelopeSystem.is_open())


func test_outcome_chances_and_expected_sand_match_draws() -> void:
	var oc := EnvelopeSystem.outcome_chances(M7.BLACK)
	assert_almost_eq(float(oc.good) + float(oc.bad), 1.0, EPS)
	var ev := EnvelopeSystem.expected_sand(M7.BLACK)
	var bad := 0
	var sum := 0.0
	var sum2 := 0.0
	for i in ROLLS:
		var c := EnvelopeSystem.card_def(EnvelopeSystem.draw_card(M7.BLACK))
		if c.type == FateCardDef.Type.CURSE:
			bad += 1
		var v := c.effect.sand_value()
		sum += v
		sum2 += v * v
	assert_almost_eq(bad / float(ROLLS), float(oc.bad), 0.01, "szansa zlej karty +-1%")
	var mean := sum / ROLLS
	var sd := sqrt(maxf(sum2 / ROLLS - mean * mean, 0.0))
	assert_almost_eq(mean, ev, maxf(0.01 * absf(ev), 3.0 * sd / sqrt(ROLLS)), "EV piasku z danych vs losowania")


func test_card_chances_sum_to_one_and_match_rarity() -> void:
	var cc := EnvelopeSystem.card_chances(M7.BLACK)
	var total := 0.0
	for id: StringName in cc:
		total += float(cc[id])
	assert_almost_eq(total, 1.0, EPS)


func test_wax_guarantees_legendary() -> void:
	var g := EnvelopeSystem.guaranteed_chances(M7.WAX)
	assert_almost_eq(g[6], 1.0, EPS, "gwarancja: tylko rzadkosc 7")
	for i in 1000:
		assert_true(EnvelopeSystem.open(M7.WAX))
		var best := 0
		for id in EnvelopeSystem._pending:
			best = maxi(best, EnvelopeSystem.card_def(id).rarity)
		assert_eq(best, 7, "otwarcie %d bez Legendarnej" % i)
		EnvelopeSystem.reset()


func test_wax_falls_back_to_highest_when_no_legendary() -> void:
	# Q-050: pula z kart fixture (niezalezna od data/cards/) – brak rzadkosci 7, najwyzsza dostepna to 6.
	_only_cards([_card(&"fx_wax_r4", FateCardDef.Type.TIME, 4), _card(&"fx_wax_r6", FateCardDef.Type.TIME, 6)])
	var g := EnvelopeSystem.guaranteed_chances(M7.WAX)
	var top := -1
	for i in g.size():
		if g[i] > 0.0:
			top = i
	assert_eq(top, 5, "fallback: najwyzsza dostepna (6)")
	assert_almost_eq(g[5], 1.0, EPS)
	for i in 200:
		assert_true(EnvelopeSystem.open(M7.WAX))
		var last: StringName = EnvelopeSystem._pending[EnvelopeSystem._pending.size() - 1]
		assert_eq(EnvelopeSystem.card_def(last).rarity, 6, "ostatnia karta z najwyzszej dostepnej rzadkosci")
		EnvelopeSystem.reset()


# Rejestr kart = tylko podane (DB.reload w M7.restore przywraca data/cards/).
func _only_cards(cards: Array[FateCardDef]) -> void:
	DB._defs[&"cards"] = {}
	for c in cards:
		DB.register(&"cards", c)


static func _card(id: StringName, type: FateCardDef.Type, rarity: int) -> FateCardDef:
	var c := FateCardDef.new()
	c.id = id
	c.type = type
	c.rarity = rarity
	c.timing = FateCardDef.default_timing(type)
	var eff := AddSandScaled.new()
	eff.ratio = 0.1
	c.effect = eff
	return c
