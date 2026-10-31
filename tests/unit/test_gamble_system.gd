# M7 GambleSystem: Gra z Demonem (oferta, Kosc Demona – szanse +-1%, EV) i Ostatnia Szansa (alarm, raz na zycie,
# szansa +-1%, Blizny x2 / x0.5 przy rozliczeniu). Dziala z autoloadem albo z instancja skryptu (m7_world.gamble()).
extends GutTest

const M7 := preload("res://tests/fixtures/m7_world.gd")
const M5 := preload("res://tests/fixtures/m5_world.gd")
const EPS := 0.0001
const ROLLS := 10000
const STAKE := 10.0

var gs: Node
var _pair: Array


func before_each() -> void:
	M7.reset()
	_pair = M7.gamble()
	gs = _pair[0]


func after_each() -> void:
	M7.free_gamble(_pair)
	M7.restore()


func _offer() -> void:
	gs.offer_left = 5.0


# --- Gra z Demonem ---

func test_offer_appears_after_min_life_and_expires() -> void:
	watch_signals(Events)
	Run.add_modifier(&"t", &"demon_game_chance", 1.0)
	Hourglass.life_time = 0.0
	gs.tick(Run.stat(&"demon_game_interval_s") * 2.0)
	assert_false(gs.has_offer(), "przed demon_game_min_life_s brak ofert")
	Hourglass.life_time = Run.stat(&"demon_game_min_life_s")
	gs.tick(Run.stat(&"demon_game_interval_s"))
	assert_true(gs.has_offer())
	assert_signal_emitted(Events, "demon_game_offered")
	gs.tick(Run.stat(&"demon_game_offer_s") + 0.1)
	assert_false(gs.has_offer())
	assert_signal_emitted(Events, "demon_game_expired")
	Run.remove_source(&"t")


func test_offers_per_life_limit() -> void:
	Run.add_modifier(&"t", &"demon_game_chance", 1.0)
	Hourglass.life_time = 1000.0
	var limit := int(Run.stat(&"demon_game_per_life"))
	for i in limit + 3:
		gs.tick(Run.stat(&"demon_game_interval_s"))
		if gs.has_offer():
			gs.decline_demon_game()
	assert_eq(gs.offers_this_life, limit)
	Run.remove_source(&"t")


func test_demon_game_odds_from_table() -> void:
	var o: Dictionary = gs.demon_game_odds()
	assert_almost_eq(float(o.ev), 0.9, EPS, "uczciwe EV 1.0, marza 10%")
	assert_almost_eq(float(o.chance), 0.5, EPS)
	assert_lt(float(o.ev), 1.0)


func test_demon_game_pauses_and_distribution() -> void:
	var o: Dictionary = gs.demon_game_odds()
	var counts := {}
	var sum := 0.0
	for i in ROLLS:
		_offer()
		assert_true(gs.open_demon_game())
		assert_true(Hourglass.has_pause(&"gamble"))
		assert_true(gs.play_demon_game(STAKE))
		var id: StringName = gs.result.outcome
		counts[id] = int(counts.get(id, 0)) + 1
		sum += float(gs.result.mult)
		gs.reset()  # zamkniecie bez skutkow (tu liczymy tylko rozklad)
		assert_false(Hourglass.has_pause(&"gamble"))
	for out: Dictionary in o.outcomes:
		assert_almost_eq(int(counts.get(out.id, 0)) / float(ROLLS), float(out.chance), 0.01, "sciana %s" % out.id)
	assert_almost_eq(sum / ROLLS, float(o.ev), maxf(0.009, 3.0 * 0.9 / sqrt(ROLLS)), "EV")


func test_demon_game_settles_on_close() -> void:
	watch_signals(Events)
	var played := {}
	for i in 300:
		_offer()
		Hourglass._set_sand(1000.0, &"test")
		EnvelopeSystem.reset()
		gs.open_demon_game()
		gs.play_demon_game(STAKE)
		var r: Dictionary = gs.result.duplicate()
		var sand := Hourglass.sand
		gs.close()
		played[r.outcome] = true
		match StringName(r.outcome):
			&"win":
				assert_almost_eq(Hourglass.sand, sand + STAKE * 1.8 - STAKE, EPS)
			&"backfire":
				assert_almost_eq(Hourglass.sand, sand - STAKE, EPS)
			&"wax":
				assert_eq(EnvelopeSystem.current_envelope, &"wax", "Lakowa otwarta po zamknieciu")
			&"curse":
				assert_ne(StringName(r.curse_card), &"")
				assert_true(Meta.in_chronicle(StringName(r.curse_card)))
	assert_eq(played.size(), 4, "wszystkie sciany wypadly")
	EnvelopeSystem.reset()


func test_demon_game_requires_offer() -> void:
	assert_false(gs.open_demon_game())
	_offer()
	assert_true(gs.open_demon_game())
	assert_eq(gs.demon_game_block_reason(Hourglass.sand + 1.0), GambleMath.BLOCK_NO_SAND)


# --- Ostatnia Szansa ---

func _alarm() -> void:
	Hourglass._set_sand(Run.stat(&"alarm_threshold") - 5.0, &"test")
	assert_true(Hourglass.is_alarm())


func test_last_chance_only_in_alarm_once_per_life() -> void:
	assert_eq(gs.last_chance_block_reason(), gs.BLOCK_NO_ALARM)
	_alarm()
	assert_true(gs.open_last_chance())
	assert_true(Hourglass.has_pause(&"gamble"))
	assert_false(gs.play_last_chance(&"nope"))
	assert_true(gs.play_last_chance(&"scars"))
	assert_false(gs.play_last_chance(&"scars"), "jeden rzut")
	gs.close()
	assert_false(Hourglass.has_pause(&"gamble"))
	assert_eq(gs.last_chance_block_reason(), gs.BLOCK_USED)
	assert_true(bool(Run.last_chance.used))


func test_last_chance_distribution() -> void:
	var wins := 0
	for i in ROLLS:
		Run.last_chance = {}
		_alarm()
		gs.open_last_chance()
		gs.play_last_chance(&"scars")
		if bool(gs.result.won):
			wins += 1
		gs.reset()
	assert_almost_eq(wins / float(ROLLS), Run.stat(&"last_chance_win_chance"), 0.01)
	var o: Dictionary = gs.last_chance_odds()
	assert_almost_eq(float(o.ev), 0.95, EPS)
	assert_lt(float(o.ev), 1.0)


func test_last_chance_sand_reward_on_close() -> void:
	for i in 100:
		Run.last_chance = {}
		_alarm()
		gs.open_last_chance()
		gs.play_last_chance(&"sand")
		var won := bool(gs.result.won)
		var sand := Hourglass.sand
		gs.close()
		if won:
			assert_almost_eq(Hourglass.sand, sand + Run.stat(&"last_chance_win_sand"), EPS)
			assert_almost_eq(float(Run.last_chance.scar_mult), 1.0, EPS)
			return
		assert_almost_eq(float(Run.last_chance.scar_mult), Run.stat(&"last_chance_loss_scar_mult"), EPS)
	fail_test("brak wygranej w 100 rzutach")


func test_settlement_applies_scar_mult() -> void:
	M5.reset()
	Hourglass.life_time = 600.0  # 10 min -> Blizny z czasu
	var base := LifeSystem.preview_scars()
	assert_gt(base, 2)
	Run.last_chance = {"used": true, "won": true, "reward": &"scars", "scar_mult": 2.0}
	Hourglass._set_sand(0.0, &"test")
	var s := LifeSystem.last_settlement
	assert_eq(int(s.scars_before_last_chance), base)
	assert_eq(int(s.scars_gained), base * 2)
	assert_true(bool(s.last_chance_used))
	LifeSystem.start_new_life()
	Hourglass.life_time = 600.0
	Run.last_chance = {"used": true, "won": false, "reward": &"scars", "scar_mult": 0.5}
	Hourglass._set_sand(0.0, &"test")
	assert_eq(int(LifeSystem.last_settlement.scars_gained), floori(base * 0.5))
	LifeSystem.start_new_life()
	Hourglass.life_time = 600.0
	Hourglass._set_sand(0.0, &"test")
	assert_false(bool(LifeSystem.last_settlement.last_chance_used))
	assert_eq(int(LifeSystem.last_settlement.scars_gained), base)
	M5.restore()
