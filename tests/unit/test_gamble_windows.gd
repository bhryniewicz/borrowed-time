# M7 (uwaga Recenzenta nr 1): wspolna bramka okien decyzji GambleSystem.any_decision_window_open.
# Kazde okno (Budowa, Proba, Ruletka, Koperta, wybor klasy, okno GambleSystem) blokuje przyjecie oferty
# Gry z Demonem i otwarcie Ostatniej Szansy; oferta wisi dalej.
extends GutTest

const M7 := preload("res://tests/fixtures/m7_world.gd")

const WINDOWS := [&"build", &"trial", &"roulette", &"envelope", &"class_choice"]

var gs: Node
var _pair: Array


func before_each() -> void:
	M7.reset()
	_pair = M7.gamble()
	gs = _pair[0]


func after_each() -> void:
	_close_window(&"build")
	_close_window(&"trial")
	_close_window(&"roulette")
	_close_window(&"envelope")
	_close_window(&"class_choice")
	M7.free_gamble(_pair)
	M7.restore()


func _open_window(w: StringName) -> void:
	match w:
		&"build":
			assert_true(TrapSystem.open_build(0), "Budowa otwarta")
		&"trial":
			ResolveSystem.trial_nest = 0
		&"roulette":
			ResolveSystem.roulette_nest = 0
		&"envelope":
			assert_true(EnvelopeSystem.open(M7.WAX), "Koperta otwarta")
		&"class_choice":
			ConversionSystem.choice_survivor = &"test_survivor"


func _close_window(w: StringName) -> void:
	match w:
		&"build":
			TrapSystem.close_build()
		&"trial":
			ResolveSystem.trial_nest = -1
		&"roulette":
			ResolveSystem.roulette_nest = -1
		&"envelope":
			EnvelopeSystem.reset()
		&"class_choice":
			ConversionSystem.choice_survivor = &""


func _alarm() -> void:
	Hourglass._set_sand(Run.stat(&"alarm_threshold") - 5.0, &"test")
	assert_true(Hourglass.is_alarm())


func test_no_window_by_default() -> void:
	assert_false(gs.any_decision_window_open())
	gs.offer_left = 5.0
	assert_eq(gs.demon_offer_block_reason(), GambleMath.BLOCK_OK)
	_alarm()
	assert_eq(gs.last_chance_block_reason(), GambleMath.BLOCK_OK)


func test_each_window_blocks_demon_offer_but_offer_stays() -> void:
	for w: StringName in WINDOWS:
		gs.offer_left = 5.0
		_open_window(w)
		assert_true(gs.any_decision_window_open(), "%s: bramka" % w)
		assert_eq(gs.demon_offer_block_reason(), gs.BLOCK_WINDOW_OPEN, "%s: powod" % w)
		assert_false(gs.can_open_demon_game(), w)
		assert_false(gs.open_demon_game(), "%s: nie da sie przyjac" % w)
		assert_true(gs.has_offer(), "%s: oferta wisi dalej" % w)
		assert_false(gs.is_open(), w)
		_close_window(w)
		assert_false(gs.any_decision_window_open(), "%s: zamkniete" % w)
		assert_eq(gs.demon_offer_block_reason(), GambleMath.BLOCK_OK, "%s: po zamknieciu" % w)
		assert_true(gs.open_demon_game(), "%s: po zamknieciu da sie przyjac" % w)
		gs.reset()


func test_each_window_blocks_last_chance() -> void:
	for w: StringName in WINDOWS:
		Run.last_chance = {}
		_alarm()
		_open_window(w)
		assert_eq(gs.last_chance_block_reason(), gs.BLOCK_WINDOW_OPEN, "%s: powod" % w)
		assert_false(gs.can_last_chance(), w)
		assert_false(gs.open_last_chance(), "%s: nie da sie otworzyc" % w)
		assert_true(Run.last_chance.is_empty(), "%s: nie zuzyta" % w)
		_close_window(w)
		assert_eq(gs.last_chance_block_reason(), GambleMath.BLOCK_OK, "%s: po zamknieciu" % w)
		assert_true(gs.open_last_chance(), w)
		gs.reset()


func test_gamble_window_blocks_both() -> void:
	_alarm()
	assert_true(gs.open_last_chance())
	assert_true(gs.any_decision_window_open())
	assert_false(gs.other_window_open())
	gs.offer_left = 5.0
	assert_eq(gs.demon_offer_block_reason(), gs.BLOCK_OPEN)
	assert_false(gs.open_demon_game())
	assert_true(gs.has_offer())
	gs.reset()
	gs.offer_left = 5.0
	assert_true(gs.open_demon_game())
	_alarm()
	assert_eq(gs.last_chance_block_reason(), gs.BLOCK_OPEN)
	assert_false(gs.open_last_chance())


func test_window_signals_refresh_last_chance_available() -> void:
	_alarm()
	gs._refresh_last_chance()
	assert_true(gs.can_last_chance())
	watch_signals(Events)
	assert_true(TrapSystem.open_build(0))
	assert_signal_emitted_with_parameters(Events, "last_chance_available", [false])
	TrapSystem.close_build()
	assert_signal_emitted_with_parameters(Events, "last_chance_available", [true])

