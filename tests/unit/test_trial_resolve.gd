# Proba: okno i pauza &"trial", smierc / przezycie, zuzycie, nastroj, koniec zycia w oknie.
extends GutTest

const World := preload("res://tests/fixtures/m2_world.gd")
const EPS := 0.0001


func before_each() -> void:
	World.reset_world()
	watch_signals(Events)


func after_each() -> void:
	World.restore_world()


func _build_scale(sin: StringName = &"sloth") -> void:
	assert_true(TrapSystem.request_build(0, World.SCALE))
	World.admit_with_sin(0, sin)


# Wymusza wynik: kopia Wagi z base_survival 0 / 1 i granice szansy 0 / 1 (modyfikatory statow).
func _force(survive: bool) -> void:
	var n := Run.nest(0)
	var sch := n.schematic.duplicate() as SchematicDef
	var t := sch.trap.duplicate() as TrapDef
	t.base_survival = 1.0 if survive else 0.0
	sch.trap = t
	n.schematic = sch
	if survive:
		Run.add_modifier(&"force", &"trial_chance_max", 1.0)
	else:
		Run.add_modifier(&"force", &"trial_chance_min", 0.0, 0.0)


func test_open_trial_pauses_and_close_resumes() -> void:
	assert_false(ResolveSystem.open_trial(0), "brak Proby")
	_build_scale()
	assert_true(ResolveSystem.can_open_trial(0))
	assert_true(ResolveSystem.open_trial(0))
	assert_true(Hourglass.has_pause(&"trial"))
	assert_eq(ResolveSystem.trial_nest, 0)
	assert_false(ResolveSystem.open_trial(0), "jedno okno")
	assert_signal_emitted_with_parameters(Events, "trial_opened", [0])
	ResolveSystem.close_trial()
	assert_false(Hourglass.has_pause(&"trial"))
	assert_false(ResolveSystem.is_trial_open())
	assert_signal_emitted_with_parameters(Events, "trial_closed", [0])


func test_trial_death_gives_soul_and_blood() -> void:
	_build_scale()
	_force(false)
	var t := DB.trap(&"scale")
	var vid := Run.nest(0).victim_id()
	assert_almost_eq(ResolveSystem.trial_chance(0), 0.0, EPS)
	assert_true(ResolveSystem.pull_lever(0))
	assert_eq(Run.souls, t.soul_yield)
	assert_eq(Run.blood, t.blood_yield)
	assert_eq(Run.survivors.size(), 0)
	assert_eq(Run.nest(0).durability, t.base_durability - 1)
	assert_false(Run.nest(0).has_victim())
	assert_signal_emitted_with_parameters(Events, "victim_died", [vid, 0])
	assert_signal_emitted_with_parameters(Events, "trial_resolved", [0, vid, false, 0.0])
	assert_lt(Run.demon_mood, 0.0, "zabicie -> HUNGRY")


func test_trial_survival_adds_survivor() -> void:
	_build_scale()
	_force(true)
	var vid := Run.nest(0).victim_id()
	assert_true(ResolveSystem.pull_lever(0))
	assert_eq(Run.souls, 0)
	assert_eq(Run.blood, 0)
	assert_eq(Run.survivors.size(), 1)
	assert_eq(Run.survivors[0].id, vid)
	assert_eq(int(Run.survivors[0].progress), 0)
	assert_eq(Run.survivors[0].sin, &"sloth")
	assert_eq(Run.nest(0).durability, DB.trap(&"scale").base_durability - 1, "kazdy PULL zuzywa (Q7)")
	assert_signal_emitted_with_parameters(Events, "survivor_added", [vid])
	assert_signal_emitted_with_parameters(Events, "victim_survived", [vid, 0])
	assert_signal_emitted_with_parameters(Events, "trial_resolved", [0, vid, true, 1.0])
	assert_almost_eq(Run.demon_mood, Run.stat(&"mood_step"), EPS, "ocalenie -> INTRIGUED")
	assert_signal_emitted(Events, "demon_spoke")


func test_pull_resets_help_and_hinder() -> void:
	_build_scale()
	Run.blood = 20
	ResolveSystem.trial_help(0)
	ResolveSystem.trial_hinder(0)
	ResolveSystem.pull_lever(0)
	assert_eq(Run.nest(0).trial_help, 0)
	assert_eq(Run.nest(0).trial_hinder, 0)


func test_trial_needs_cooldown_and_victim() -> void:
	assert_true(TrapSystem.request_build(0, World.SCALE))
	assert_false(ResolveSystem.pull_lever(0), "bez ofiary")
	World.admit_with_sin(0, &"sloth")
	Run.nest(0).cooldown = 1.0
	assert_false(ResolveSystem.can_pull_trial(0))
	assert_false(ResolveSystem.pull_lever(0))


func test_trial_window_stays_open_after_pull() -> void:
	_build_scale()
	ResolveSystem.open_trial(0)
	ResolveSystem.pull_lever(0)
	assert_true(ResolveSystem.is_trial_open(), "wynik widoczny do close_trial")
	ResolveSystem.close_trial()
	assert_false(Hourglass.is_paused())


func test_life_end_closes_trial() -> void:
	_build_scale()
	ResolveSystem.open_trial(0)
	Hourglass.add_sand(-Hourglass.sand, &"test")
	assert_true(Hourglass.is_life_over())
	assert_false(ResolveSystem.is_trial_open())
	assert_false(Hourglass.has_pause(&"trial"))


func test_reset_clears_trial_pauses() -> void:
	_build_scale()
	ResolveSystem.open_trial(0)
	Hourglass.push_pause(&"trial")
	ResolveSystem.reset()
	assert_false(Hourglass.has_pause(&"trial"))
	assert_eq(ResolveSystem.trial_nest, -1)


func test_verdict_kill_shifts_mood_hungry() -> void:
	TrapSystem.request_build(0, World.PENDULUM)
	World.admit_with_sin(0, &"sloth")
	ResolveSystem.pull_lever(0)
	assert_almost_eq(Run.demon_mood, -Run.stat(&"mood_step"), EPS)
	assert_signal_emitted_with_parameters(Events, "demon_mood_changed", [-Run.stat(&"mood_step")])
