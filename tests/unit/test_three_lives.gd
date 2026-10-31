extends GutTest
# AC M5 #1: trzy zycia z rzedu – rozliczenie Blizn/Lat po kazdym, licznik Meta.lives.

const M5 := preload("res://tests/fixtures/m5_world.gd")


func before_each() -> void:
	M5.reset()
	watch_signals(Events)


func after_each() -> void:
	M5.restore()


func test_three_lives_in_a_row() -> void:
	var scars := 0
	var years := 0
	for i in range(1, 4):
		assert_eq(Meta.current_life(), i)
		M5.drain_to_death()
		var t := Hourglass.life_time
		assert_gt(t, 0.0)
		assert_true(LifeSystem.is_settled())
		assert_signal_emit_count(Events, "life_settled", i)
		assert_eq(Meta.lives, i, "Meta.lives po zyciu %d" % i)
		var s := LifeSystem.last_settlement
		assert_eq(s.scars_gained, M5.expected_scars(t))
		assert_eq(s.years_gained, M5.expected_years(t))
		assert_eq(s.scars_before, scars)
		scars += int(s.scars_gained)
		years += int(s.years_gained)
		assert_eq(Meta.scars, scars)
		assert_eq(Meta.years, years)
		assert_eq(s.scars_after, Meta.scars)
		assert_eq(s.years_after, Meta.years)
		LifeSystem.start_new_life()
		assert_false(LifeSystem.is_settled())
		assert_false(Hourglass.is_life_over())
	assert_eq(Meta.lives, 3)
	assert_gt(Meta.scars, 0)


func test_paused_time_does_not_count() -> void:
	Hourglass.push_pause(&"test")
	Hourglass._process(500.0)
	assert_eq(Hourglass.life_time, 0.0)
	Hourglass.pop_pause(&"test")
	Hourglass._process(30.0)
	assert_almost_eq(Hourglass.life_time, 30.0, 0.0001)


func test_settles_once_per_life() -> void:
	M5.drain_to_death()
	var first := LifeSystem.last_settlement.duplicate(true)
	Events.life_ended.emit()
	LifeSystem.settle_life()
	assert_signal_emit_count(Events, "life_settled", 1)
	assert_eq(Meta.lives, 1)
	assert_eq_deep(LifeSystem.last_settlement, first)


func test_minimum_scars_for_instant_death() -> void:
	assert_true(Hourglass.spend_sand(Hourglass.sand, &"test"))
	var s := LifeSystem.last_settlement
	assert_eq(s.scars_gained, int(Run.stat(&"scars_min_per_life")))
	assert_true(s.min_applied)
	assert_eq(s.years_gained, int(Run.stat(&"years_per_life")))


func test_first_convert_and_flawless_bonuses() -> void:
	Events.victim_died.emit(&"victim_1", 0)
	Events.helper_joined.emit(&"victim_2", &"executioner")
	M5.drain_to_death()
	var s := LifeSystem.last_settlement
	var ids := []
	for b: Dictionary in s.bonuses:
		ids.append(b.id)
	assert_eq(ids, [LifeSystem.BONUS_FIRST_CONVERT, LifeSystem.BONUS_FLAWLESS])
	var bonus := int(Run.stat(&"scar_bonus_first_convert")) + int(Run.stat(&"scar_bonus_flawless"))
	assert_eq(s.scars_gained, M5.expected_scars(Hourglass.life_time, bonus))
	assert_eq(s.kills, 1)


func test_broken_trap_cancels_flawless() -> void:
	Events.victim_died.emit(&"victim_1", 0)
	Events.trap_broken.emit(0)
	M5.drain_to_death()
	assert_eq(LifeSystem.last_settlement.bonuses.size(), 0)


func test_no_victims_no_flawless() -> void:
	M5.drain_to_death()
	assert_eq(LifeSystem.last_settlement.bonuses.size(), 0)


func test_counts_reset_on_new_life() -> void:
	Events.victim_died.emit(&"victim_1", 0)
	LifeSystem.start_new_life()
	assert_eq(LifeSystem.life_counts.kills, 0)


func test_years_can_exceed_goal() -> void:
	Meta.years = int(Run.stat(&"years_goal")) - 1
	assert_false(Meta.is_mission_complete())
	M5.drain_to_death()
	assert_gt(Meta.years, int(Run.stat(&"years_goal")) - 1)
	assert_true(Meta.is_mission_complete())
	assert_signal_emitted(Events, "years_changed")


func test_revive_f1_then_second_death_resettles_without_double_count() -> void:
	M5.drain_to_death()
	assert_signal_emit_count(Events, "life_settled", 1)
	var first := LifeSystem.last_settlement.duplicate(true)
	var scars := Meta.scars
	var years := Meta.years
	Meta.scars += 100  # stac na perk – sprawdzamy, ze blokuje stan zycia, nie cena
	Hourglass.debug_add(Run.stat(&"debug_sand_step"))
	assert_false(Hourglass.is_life_over())
	assert_false(LifeSystem.is_settled(), "po ozywieniu F1 nie jestesmy miedzy zyciami")
	assert_false(LifeSystem.can_buy_perk(&"test_sand_1"), "po ozywieniu nie kupujemy")
	assert_false(LifeSystem.buy_perk(&"test_sand_1"))
	M5.drain_to_death()
	assert_true(Hourglass.is_life_over())
	assert_signal_emit_count(Events, "life_settled", 2, "druga smierc pokazuje ekran 09")
	assert_true(LifeSystem.is_settled())
	assert_true(LifeSystem.can_buy_perk(&"test_sand_1"))
	assert_eq(Meta.lives, 1, "Meta.lives bez dublowania")
	assert_eq(Meta.scars, scars + 100, "Blizny bez dublowania")
	assert_eq(Meta.years, years, "Lata bez dublowania")
	assert_eq_deep(LifeSystem.last_settlement, first)
	assert_signal_emit_count(Events, "life_settled", 2)
	LifeSystem.start_new_life()
	assert_false(LifeSystem.is_settled())
	M5.drain_to_death()
	assert_eq(Meta.lives, 2, "nowe zycie rozlicza sie normalnie")
	assert_signal_emit_count(Events, "life_settled", 3)
