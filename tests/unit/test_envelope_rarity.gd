# AC M4: rozklad rzadkosci zgodny z wagami EnvelopeDef.rarity_weights (Rng, 10 000 losowan, ±1%).
extends GutTest

const M4 := preload("res://tests/fixtures/m4_cards.gd")
const EPS := 0.0001
const DRAWS := 10000
const WEIGHTS: Array[float] = [50.0, 25.0, 12.0, 6.0, 4.0, 2.0, 1.0]

var es: Node
var _meta: Dictionary


func before_each() -> void:
	es = M4.envelopes(self)
	_meta = M4.reset(es)


func after_each() -> void:
	M4.restore(es, _meta)


func _register_one_per_rarity(skip_rarity := 0) -> void:
	for r in range(1, 8):
		if r == skip_rarity:
			continue
		DB.register(&"cards", M4.card(StringName("c_r%d" % r), FateCardDef.Type.TIME, r, M4.add_sand(1.0)))
	DB.register(&"envelopes", M4.envelope(&"env", EnvelopeDef.PriceType.BLOOD, 8.0, 3, WEIGHTS))


func _counts(envelope_id: StringName) -> Array[int]:
	var counts: Array[int] = [0, 0, 0, 0, 0, 0, 0]
	for i in DRAWS:
		var card := DB.card(es.draw_card(envelope_id))
		counts[card.rarity - 1] += 1
	return counts


func test_rarity_distribution_matches_weights() -> void:
	_register_one_per_rarity()
	Rng.set_seed(42)
	var counts := _counts(&"env")
	var chances: Array[float] = es.rarity_chances(&"env")
	for i in 7:
		var expected := WEIGHTS[i] / 100.0
		assert_almost_eq(chances[i], expected, EPS, "szansa w UI = waga/suma (rzadkosc %d)" % (i + 1))
		assert_almost_eq(counts[i] / float(DRAWS), expected, 0.01, "rzadkosc %d" % (i + 1))


func test_chances_sum_to_one() -> void:
	_register_one_per_rarity()
	var total := 0.0
	for c: float in es.rarity_chances(&"env"):
		total += c
	assert_almost_eq(total, 1.0, EPS)


func test_empty_rarity_is_renormalized() -> void:
	_register_one_per_rarity(7)
	var chances: Array[float] = es.rarity_chances(&"env")
	assert_eq(chances[6], 0.0, "brak karty rzadkosci 7 -> szansa 0 (uczciwie w UI)")
	assert_almost_eq(chances[0], 50.0 / 99.0, EPS)
	Rng.set_seed(7)
	var counts := _counts(&"env")
	assert_eq(counts[6], 0)
	assert_almost_eq(counts[0] / float(DRAWS), 50.0 / 99.0, 0.01)


func test_cards_of_same_rarity_equally_likely() -> void:
	DB.register(&"cards", M4.card(&"a", FateCardDef.Type.TIME, 1, M4.add_sand(1.0)))
	DB.register(&"cards", M4.card(&"b", FateCardDef.Type.PARTS, 1, M4.add_sand(1.0)))
	DB.register(&"envelopes", M4.envelope(&"env", EnvelopeDef.PriceType.BLOOD, 8.0, 1, WEIGHTS))
	Rng.set_seed(42)
	var a := 0
	for i in DRAWS:
		if es.draw_card(&"env") == &"a":
			a += 1
	assert_almost_eq(a / float(DRAWS), 0.5, 0.015)


func test_allowed_types_filter_pool() -> void:
	DB.register(&"cards", M4.card(&"time", FateCardDef.Type.TIME, 1, M4.add_sand(1.0)))
	DB.register(&"cards", M4.card(&"curse", FateCardDef.Type.CURSE, 1, M4.speed(2.0, 20.0)))
	var allowed: Array[FateCardDef.Type] = [FateCardDef.Type.TIME]
	DB.register(&"envelopes", M4.envelope(&"env", EnvelopeDef.PriceType.BLOOD, 8.0, 1, WEIGHTS, allowed))
	assert_eq(es.card_pool(&"env").size(), 1)
	for i in 200:
		assert_eq(es.draw_card(&"env"), &"time")


func test_same_seed_same_draws() -> void:
	_register_one_per_rarity()
	Rng.set_seed(123)
	var first: Array[StringName] = []
	for i in 50:
		first.append(es.draw_card(&"env"))
	Rng.set_seed(123)
	for i in 50:
		assert_eq(es.draw_card(&"env"), first[i])


func test_empty_pool_draws_nothing() -> void:
	DB.register(&"envelopes", M4.envelope(&"env", EnvelopeDef.PriceType.BLOOD, 8.0, 3, WEIGHTS))
	assert_eq(es.draw_card(&"env"), &"")
	assert_eq(es.rarity_chances(&"env"), [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0] as Array[float])
	assert_eq(es.buy_block_reason(&"env"), &"empty")
