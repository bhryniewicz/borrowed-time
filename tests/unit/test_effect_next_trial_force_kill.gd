# Pakt: nastepna Proba konczy sie smiercia; trial_chance = 0 (UI = rzut), licznik zuzyty.
extends GutTest

const M4 := preload("res://tests/fixtures/m4_cards.gd")
const World := preload("res://tests/fixtures/m2_world.gd")
const EPS := 0.0001

var es: Node
var _meta: Dictionary


func before_each() -> void:
	es = M4.envelopes(self)
	_meta = M4.reset(es)
	watch_signals(Events)


func after_each() -> void:
	M4.restore(es, _meta)


# Waga z pewnym przezyciem (base 1, max 1).
func _scale_sure_survive() -> void:
	assert_true(TrapSystem.request_build(0, World.SCALE))
	World.admit_with_sin(0, &"sloth")
	var n := Run.nest(0)
	var sch := n.schematic.duplicate() as SchematicDef
	var t := sch.trap.duplicate() as TrapDef
	t.base_survival = 1.0
	sch.trap = t
	n.schematic = sch
	Run.add_modifier(&"force", &"trial_chance_max", 1.0)


func test_pact_forces_death_and_is_consumed() -> void:
	_scale_sure_survive()
	assert_almost_eq(ResolveSystem.trial_chance(0), 1.0, EPS)
	var e := NextTrialForceKill.new()
	assert_true(e.apply(Run, &"card:pact"))
	assert_eq(Run.forced_trial_kills, 1)
	assert_signal_emitted_with_parameters(Events, "pact_changed", [1])
	assert_almost_eq(ResolveSystem.trial_chance(0), 0.0, EPS, "UI pokazuje 0%")
	assert_false(ResolveSystem.can_trial_help(0), "HELP nic nie da")
	assert_true(ResolveSystem.pull_lever(0))
	assert_eq(Run.survivors.size(), 0)
	assert_signal_emitted(Events, "victim_died")
	assert_eq(Run.forced_trial_kills, 0)
	assert_signal_emitted_with_parameters(Events, "pact_changed", [0])


func test_new_life_clears_pact() -> void:
	NextTrialForceKill.new().apply(Run, &"card:pact")
	Run.reset_life()
	assert_eq(Run.forced_trial_kills, 0)


func test_validation() -> void:
	assert_eq(NextTrialForceKill.new()._validate().size(), 0)
