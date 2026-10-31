# EnvelopeSystem: kupno (Krew / piasek / EVENT), pauza &"envelope", odkrywanie, zapowiedz rzadkiej,
# reka (limit, przepadanie, uzycie, odrzucenie), Kronika, koniec zycia w trakcie, reset.
extends GutTest

const M4 := preload("res://tests/fixtures/m4_cards.gd")
const EPS := 0.0001
const ONLY_R1: Array[float] = [1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
const ONLY_R5: Array[float] = [0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0]

var es: Node
var _meta: Dictionary


func before_each() -> void:
	es = M4.envelopes(self)
	_meta = M4.reset(es)
	watch_signals(Events)


func after_each() -> void:
	M4.restore(es, _meta)


func _time_card(id := &"t1", rarity := 1, amount := 10.0) -> void:
	DB.register(&"cards", M4.card(id, FateCardDef.Type.TIME, rarity, M4.add_sand(amount)))


func _victim_card(id := &"v1") -> void:
	DB.register(&"cards", M4.card(id, FateCardDef.Type.VICTIM, 1, M4.summon()))


func _env(id: StringName, price_type: EnvelopeDef.PriceType, price: float, count: int,
		weights: Array[float] = ONLY_R1) -> void:
	DB.register(&"envelopes", M4.envelope(id, price_type, price, count, weights))


func test_buy_with_blood_pays_opens_and_pauses() -> void:
	_time_card()
	_env(&"grey", EnvelopeDef.PriceType.BLOOD, 8.0, 3)
	Run.blood = 7
	assert_eq(es.buy_block_reason(&"grey"), &"no_blood")
	assert_false(es.buy(&"grey"))
	Run.blood = 10
	assert_true(es.buy(&"grey"))
	assert_eq(Run.blood, 2)
	assert_true(es.is_open())
	assert_eq(es.current_envelope, &"grey")
	assert_true(Hourglass.has_pause(&"envelope"))
	assert_eq(es.pending_count(), 3)
	assert_signal_emitted_with_parameters(Events, "envelope_opened", [&"grey", 3])
	assert_eq(es.buy_block_reason(&"grey"), &"open", "jedna Koperta naraz")


func test_buy_with_sand_cannot_end_life() -> void:
	_time_card()
	_env(&"black", EnvelopeDef.PriceType.SAND, 100.0, 1)
	Hourglass.add_sand(100.0 - Hourglass.sand, &"test")
	assert_eq(es.buy_block_reason(&"black"), &"no_sand", "sand == cena -> blokada")
	Hourglass.add_sand(50.0, &"test")
	assert_true(es.buy(&"black"))
	assert_almost_eq(Hourglass.sand, 50.0, EPS)


func test_price_uses_cost_mult_and_rounds_blood_up() -> void:
	_time_card()
	_env(&"grey", EnvelopeDef.PriceType.BLOOD, 8.0, 3)
	_env(&"black", EnvelopeDef.PriceType.SAND, 100.0, 1)
	assert_almost_eq(es.price(&"grey"), 8.0, EPS)
	Run.add_modifier(&"perk", &"envelope_cost_mult", 0.0, 1.3)
	assert_almost_eq(es.price(&"grey"), 11.0, EPS, "8 x 1.3 = 10.4 -> 11 Krwi")
	assert_almost_eq(es.price(&"black"), 130.0, EPS)
	assert_eq(es.price(&"nope"), -1.0)


func test_event_envelope_only_opens_free() -> void:
	_time_card()
	_env(&"wax", EnvelopeDef.PriceType.EVENT, 0.0, 5)
	assert_eq(es.buy_block_reason(&"wax"), &"event_only")
	assert_true(es.available_envelopes().is_empty(), "EVENT poza oferta")
	assert_true(es.open(&"wax"))
	assert_eq(es.pending_count(), 5)


func test_available_envelopes_sorted_blood_then_sand() -> void:
	_time_card()
	_env(&"red", EnvelopeDef.PriceType.BLOOD, 30.0, 3)
	_env(&"black", EnvelopeDef.PriceType.SAND, 180.0, 1)
	_env(&"grey", EnvelopeDef.PriceType.BLOOD, 8.0, 3)
	var ids: Array[StringName] = []
	for e: EnvelopeDef in es.available_envelopes():
		ids.append(e.id)
	assert_eq(ids, [&"grey", &"red", &"black"] as Array[StringName])


func test_reveal_in_order_records_chronicle() -> void:
	_time_card(&"t1", 1, 10.0)
	_env(&"grey", EnvelopeDef.PriceType.EVENT, 0.0, 2)
	var sand := Hourglass.sand
	es.open(&"grey")
	assert_eq(es.reveal_next(), &"t1")
	assert_signal_emitted_with_parameters(Events, "card_drawn", [&"t1", 0])
	assert_signal_emitted_with_parameters(Events, "chronicle_changed", [&"t1"])
	assert_almost_eq(Hourglass.sand, sand + 10.0, EPS, "INSTANT od razu")
	assert_eq(es.reveal_next(), &"t1")
	assert_signal_emitted_with_parameters(Events, "card_drawn", [&"t1", 1])
	assert_signal_emit_count(Events, "chronicle_changed", 1, "Kronika bez powtorzen")
	assert_eq(Meta.chronicle, [&"t1"] as Array[StringName])
	assert_eq(es.reveal_next(), &"", "brak kart")
	assert_true(es.is_open(), "okno zostaje do close()")


func test_rare_announcement_from_threshold() -> void:
	_time_card(&"common", 1)
	_time_card(&"rare", 5)
	_env(&"a", EnvelopeDef.PriceType.EVENT, 0.0, 1, ONLY_R1)
	_env(&"b", EnvelopeDef.PriceType.EVENT, 0.0, 1, ONLY_R5)
	es.open(&"a")
	assert_eq(es.next_rarity(), 1)
	assert_false(es.is_next_rare())
	es.close()
	es.open(&"b")
	assert_eq(es.next_rarity(), 5)
	assert_true(es.is_next_rare(), "5 >= card_rare_threshold 4")
	es.close()
	assert_eq(es.next_rarity(), 0)


func test_close_reveals_rest_and_unpauses() -> void:
	_time_card(&"t1", 1, 1.0)
	_env(&"grey", EnvelopeDef.PriceType.EVENT, 0.0, 3)
	var sand := Hourglass.sand
	es.open(&"grey")
	es.reveal_next()
	es.close()
	assert_false(es.is_open())
	assert_false(Hourglass.has_pause(&"envelope"))
	assert_almost_eq(Hourglass.sand, sand + 3.0, EPS, "reszta kart odkryta przy zamknieciu")
	assert_eq(es.revealed.size(), 3)
	assert_signal_emitted_with_parameters(Events, "envelope_closed", [&"grey"])


func test_hand_cards_go_to_hand_and_overflow_is_lost() -> void:
	_victim_card()
	_env(&"grey", EnvelopeDef.PriceType.EVENT, 0.0, 4)
	es.open(&"grey")
	es.close()
	assert_eq(Run.hand.size(), es.hand_capacity())
	assert_eq(es.hand_capacity(), 3)
	assert_signal_emit_count(Events, "card_lost", 1)
	assert_true(Meta.in_chronicle(&"v1"))


func test_use_card_summons_and_blocks_on_full_queue() -> void:
	_victim_card()
	_env(&"grey", EnvelopeDef.PriceType.EVENT, 0.0, 2)
	es.open(&"grey")
	es.close()
	assert_eq(Run.queue.size(), 0)
	assert_true(es.can_use_card(0))
	assert_true(es.use_card(0))
	assert_eq(Run.queue.size(), 1)
	assert_eq(Run.hand.size(), 1)
	assert_signal_emitted_with_parameters(Events, "card_used", [&"v1", 0])
	assert_eq(es.use_block_reason(0), &"queue_full", "queue_size 1")
	assert_false(es.use_card(0))
	assert_eq(Run.hand.size(), 1, "nieudana karta zostaje na rece")
	assert_eq(es.use_block_reason(5), &"empty_slot")


func test_discard_card_frees_slot() -> void:
	_victim_card()
	_env(&"grey", EnvelopeDef.PriceType.EVENT, 0.0, 1)
	es.open(&"grey")
	es.close()
	assert_true(es.discard_card(0))
	assert_eq(Run.hand.size(), 0)
	assert_signal_emitted_with_parameters(Events, "card_discarded", [&"v1", 0])
	assert_false(es.discard_card(0))


func test_life_ending_card_closes_envelope() -> void:
	_time_card(&"doom", 1, -10000.0)
	_env(&"black", EnvelopeDef.PriceType.EVENT, 0.0, 3)
	es.open(&"black")
	es.reveal_next()
	assert_true(Hourglass.is_life_over())
	assert_false(es.is_open())
	assert_false(Hourglass.has_pause(&"envelope"))
	assert_eq(es.pending_count(), 0, "zakryte karty przepadaja")
	assert_eq(es.buy_block_reason(&"black"), &"life_over")


func test_reset_closes_and_clears_pauses() -> void:
	_time_card()
	_env(&"grey", EnvelopeDef.PriceType.EVENT, 0.0, 3)
	es.open(&"grey")
	Hourglass.push_pause(&"envelope")
	es.reset()
	assert_false(es.is_open())
	assert_false(Hourglass.has_pause(&"envelope"))
	assert_eq(Meta.chronicle.size(), 0, "reset nie odkrywa kart")


func test_new_life_clears_hand_keeps_chronicle() -> void:
	_victim_card()
	_env(&"grey", EnvelopeDef.PriceType.EVENT, 0.0, 1)
	es.open(&"grey")
	es.close()
	LifeSystem.start_new_life()
	assert_eq(Run.hand.size(), 0)
	assert_true(Meta.in_chronicle(&"v1"))


func test_permanent_card_not_twice_in_one_envelope() -> void:
	var s := M4.locked_schematic(&"test_locked")
	DB.register(&"cards", M4.card(&"schem", FateCardDef.Type.SCHEMATIC, 1, M4.unlock_schematic(s)))
	_time_card(&"t1", 1, 1.0)
	_env(&"grey", EnvelopeDef.PriceType.EVENT, 0.0, 3)
	for i in 30:
		Rng.set_seed(i)
		es.open(&"grey")
		var n := 0
		while es.pending_count() > 0:
			if es.reveal_next() == &"schem":
				n += 1
		es.close()
		assert_lte(n, 1)
		Meta.reset()
