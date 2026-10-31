# AC M4: klatwa „2x FALL” podwaja tempo piasku na 20 s czasu gry, potem powrot.
extends GutTest

const M4 := preload("res://tests/fixtures/m4_cards.gd")
const EPS := 0.0001
const ONLY_R1: Array[float] = [1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]

var es: Node
var _meta: Dictionary


func before_each() -> void:
	es = M4.envelopes(self)
	_meta = M4.reset(es)


func after_each() -> void:
	M4.restore(es, _meta)


func test_curse_2x_fall_doubles_rate_for_20s_via_envelope() -> void:
	DB.register(&"cards", M4.card(&"curse_fall", FateCardDef.Type.CURSE, 1, M4.speed(2.0, 20.0)))
	DB.register(&"envelopes", M4.envelope(&"grey", EnvelopeDef.PriceType.BLOOD, 8.0, 1, ONLY_R1))
	var rate := Run.stat(&"sand_rate")
	Run.blood = 8
	assert_true(es.buy(&"grey"))
	assert_eq(es.reveal_next(), &"curse_fall")
	var sand := Hourglass.sand
	Hourglass._process(5.0)
	assert_almost_eq(Hourglass.sand, sand, EPS, "pauza Koperty: klatwa nie biegnie")
	es.close()
	for i in 20:
		assert_almost_eq(Hourglass.effective_rate(), rate * 2.0, EPS, "sekunda %d" % i)
		Hourglass._process(1.0)
	assert_almost_eq(sand - Hourglass.sand, 40.0 * rate, EPS, "20 s x 2")
	assert_almost_eq(Hourglass.effective_rate(), rate, EPS, "po 20 s powrot")
	Hourglass._process(1.0)
	assert_almost_eq(sand - Hourglass.sand, 41.0 * rate, EPS)


func test_pause_does_not_consume_duration() -> void:
	M4.speed(2.0, 20.0).apply(Run, &"card:c")
	Hourglass._process(10.0)
	Hourglass.push_pause(&"test")
	Hourglass._process(100.0)
	Hourglass.pop_pause(&"test")
	assert_true(Hourglass.has_time_mult(&"card:c"))
	Hourglass._process(10.0)
	assert_false(Hourglass.has_time_mult(&"card:c"))


func test_same_card_refreshes_not_stacks() -> void:
	var e := M4.speed(2.0, 20.0)
	e.apply(Run, &"card:c")
	Hourglass._process(15.0)
	e.apply(Run, &"card:c")
	assert_almost_eq(Hourglass.time_mult(), 2.0, EPS)
	Hourglass._process(15.0)
	assert_true(Hourglass.has_time_mult(&"card:c"), "czas odnowiony do 20 s")


func test_validation() -> void:
	assert_eq(M4.speed(1.0, 20.0)._validate().size(), 1)
	var p := M4.speed(2.0, 0.0)._validate()
	assert_eq(p.size(), 1)
	assert_true(p[0].begins_with("UWAGA:"))
