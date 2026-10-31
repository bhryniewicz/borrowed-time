# M7 Zaklad o Probe: kurs z koncowego trial_chance, EV < 1 po obu stronach, 10 000 rzutow (+-1%),
# pulapki uczciwosci (HELP/HINDER po zakladzie, Pakt, stawka > piasek), rozliczenie przy zamknieciu okna.
extends GutTest

const World := preload("res://tests/fixtures/m2_world.gd")
const EPS := 0.0001
const ROLLS := 10000
const STAKE := 10.0


func before_each() -> void:
	World.reset_world()
	Hourglass._set_sand(1000.0, &"test")


func after_each() -> void:
	World.restore_world()


func _open_scale() -> void:
	assert_true(TrapSystem.request_build(0, World.SCALE))
	World.admit_with_sin(0, &"sloth")
	assert_true(ResolveSystem.open_trial(0))


func test_odds_from_final_chance() -> void:
	_open_scale()
	var p := ResolveSystem.trial_chance(0)
	var edge := Run.stat(&"trial_bet_edge")
	var s := ResolveSystem.trial_bet_odds(0, &"survives")
	var d := ResolveSystem.trial_bet_odds(0, &"dies")
	assert_almost_eq(float(s.chance), p, EPS)
	assert_almost_eq(float(d.chance), 1.0 - p, EPS)
	assert_almost_eq(float(s.mult), GambleMath.floor2((1.0 - edge) / p), EPS)
	assert_almost_eq(float(d.mult), GambleMath.floor2((1.0 - edge) / (1.0 - p)), EPS)
	assert_lte(float(s.ev), 1.0 - edge + EPS)
	assert_lte(float(d.ev), 1.0 - edge + EPS)
	# STYL 08: 40% -> x2.37 / x1.58 przy marzy 5%
	assert_almost_eq(p, 0.4, EPS)
	assert_almost_eq(float(s.mult), 2.37, EPS)
	assert_almost_eq(float(d.mult), 1.58, EPS)
	assert_true(ResolveSystem.trial_bet_odds(0, &"maybe").is_empty())


func test_help_changes_odds_before_bet() -> void:
	_open_scale()
	assert_true(ResolveSystem.trial_help(0))
	var p := ResolveSystem.trial_chance(0)
	assert_almost_eq(float(ResolveSystem.trial_bet_odds(0, &"survives").chance), p, EPS)


func test_bet_locks_help_and_hinder() -> void:
	_open_scale()
	Run.blood = 100
	assert_true(ResolveSystem.can_trial_help(0))
	assert_true(ResolveSystem.place_trial_bet(0, &"survives", STAKE))
	assert_false(ResolveSystem.can_trial_help(0), "pewniak: HELP po zakladzie")
	assert_false(ResolveSystem.can_trial_hinder(0), "pewniak: HINDER po zakladzie")
	assert_false(ResolveSystem.trial_help(0))
	assert_eq(ResolveSystem.trial_bet_block_reason(0, &"dies", STAKE), ResolveSystem.BLOCK_BET_PLACED)
	assert_true(ResolveSystem.cancel_trial_bet())
	assert_true(ResolveSystem.can_trial_help(0), "wycofany zaklad odblokowuje")


func test_pact_blocks_bet_and_bet_blocks_pact() -> void:
	_open_scale()
	Run.forced_trial_kills = 1
	assert_eq(ResolveSystem.trial_bet_block_reason(0, &"dies", STAKE), ResolveSystem.BLOCK_PACT)
	Run.forced_trial_kills = 0
	assert_true(ResolveSystem.place_trial_bet(0, &"dies", STAKE))
	var pact := NextTrialForceKill.new()
	assert_eq(pact.block_reason(), &"bet_placed", "Pakt po zakladzie = pewniak")


func test_stake_cannot_exceed_sand() -> void:
	_open_scale()
	Hourglass._set_sand(30.0, &"test")
	assert_eq(ResolveSystem.trial_bet_block_reason(0, &"survives", 31.0), GambleMath.BLOCK_NO_SAND)
	assert_eq(ResolveSystem.trial_bet_block_reason(0, &"survives", 30.0), GambleMath.BLOCK_OK)


func test_settled_on_close_and_cancel_on_close_without_pull() -> void:
	_open_scale()
	watch_signals(Events)
	var sand := Hourglass.sand
	assert_true(ResolveSystem.place_trial_bet(0, &"survives", 20.0))
	ResolveSystem.close_trial()
	assert_almost_eq(Hourglass.sand, sand, EPS, "bez rzutu: zaklad wycofany")
	ResolveSystem.open_trial(0)
	var mult := float(ResolveSystem.trial_bet_odds(0, &"survives").mult)
	ResolveSystem.place_trial_bet(0, &"survives", 20.0)
	assert_true(ResolveSystem.pull_lever(0))
	assert_almost_eq(Hourglass.sand, sand, EPS, "piasek dopiero przy zamknieciu")
	var won := bool(ResolveSystem.trial_bet.won)
	assert_eq(won, Run.survivors.size() == 1)
	ResolveSystem.close_trial()
	assert_almost_eq(Hourglass.sand, sand + (20.0 * mult - 20.0 if won else -20.0), EPS)
	assert_signal_emitted(Events, "bet_resolved")


func test_confessor_trial_bet_pauses() -> void:
	_open_scale()
	ResolveSystem.close_trial()
	Run.nest(0).led_by = &"helper_1"
	assert_true(ResolveSystem.open_trial(0))
	assert_false(Hourglass.is_paused(), "D-051: Proba Spowiednika bez pauzy")
	var p_led := ResolveSystem.trial_chance(0)
	assert_almost_eq(float(ResolveSystem.trial_bet_odds(0, &"survives").chance), p_led, EPS, "premia Spowiednika w kursie")
	assert_true(ResolveSystem.place_trial_bet(0, &"survives", STAKE))
	assert_true(Hourglass.has_pause(&"gamble"), "D-066: hazard pauzuje")
	ResolveSystem.close_trial()
	assert_false(Hourglass.is_paused())


func test_distribution_and_ev_both_sides() -> void:
	assert_true(TrapSystem.request_build(0, World.SCALE))
	var n := Run.nest(0)
	for side in [&"survives", &"dies"]:
		var wins := 0
		var sum := 0.0
		var odds := {}
		for i in ROLLS:
			n.victim = VictimSystem.make_victim(StringName("bet_%d" % i))
			n.victim["sin"] = &"sloth"
			n.durability = n.max_durability
			n.cooldown = 0.0
			Hourglass._set_sand(1000.0, &"test")
			ResolveSystem.open_trial(0)
			odds = ResolveSystem.trial_bet_odds(0, side)
			ResolveSystem.place_trial_bet(0, side, STAKE)
			ResolveSystem.pull_lever(0)
			if bool(ResolveSystem.trial_bet.won):
				wins += 1
				sum += float(odds.mult)
			ResolveSystem.close_trial()
		assert_almost_eq(wins / float(ROLLS), float(odds.chance), 0.01, "czestosc %s" % side)
		var sd := float(odds.mult) * sqrt(float(odds.chance) * (1.0 - float(odds.chance)))
		var tol := maxf(0.01 * float(odds.ev), 3.0 * sd / sqrt(ROLLS))
		assert_almost_eq(sum / ROLLS, float(odds.ev), tol, "EV %s" % side)
