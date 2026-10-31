# Nawrocenie Ocalalych i wybor klasy (ConversionSystem, M3).
extends GutTest

const World := preload("res://tests/fixtures/m2_world.gd")
const EPS := 0.0001

var cs: Node


func before_each() -> void:
	World.reset_world()
	var c := World.conversion()
	cs = c[0]
	if c[1]:
		autofree(cs)
	watch_signals(Events)


func after_each() -> void:
	World.restore_world()


func _survivor(sin: StringName) -> StringName:
	var v := VictimSystem.make_victim(StringName("s_%d" % Run.survivors.size()))
	v["sin"] = sin
	return Run.add_survivor(v)


func _convert_fully(id: StringName) -> void:
	for i in cs.required_steps(id):
		assert_true(cs.convert_step(id))


func test_required_steps_from_balance() -> void:
	var id := _survivor(&"wrath")
	assert_eq(cs.required_steps(id), int(Run.stat(&"conversion_steps")))
	assert_eq(cs.progress(id), 0)
	assert_eq(cs.required_steps(&"nope"), 0)


func test_convert_step_spends_sand_and_progresses() -> void:
	var id := _survivor(&"wrath")
	var sand := Hourglass.sand
	assert_true(cs.convert_step(id))
	assert_almost_eq(Hourglass.sand, sand - Run.stat(&"conversion_step_cost_s"), EPS)
	assert_eq(cs.progress(id), 1)
	assert_signal_emitted_with_parameters(Events, "conversion_progressed", [id, 1, cs.required_steps(id)])


func test_full_bar_ready_and_no_more_steps() -> void:
	var id := _survivor(&"wrath")
	assert_false(cs.is_ready(id))
	_convert_fully(id)
	assert_true(cs.is_ready(id))
	assert_false(cs.can_convert_step(id))


func test_step_cannot_end_life() -> void:
	var id := _survivor(&"wrath")
	Hourglass.add_sand(-(Hourglass.sand - cs.step_cost()), &"test")
	assert_false(cs.can_convert_step(id))


func test_suggested_class_from_sin() -> void:
	assert_eq(cs.suggested_class(_survivor(&"wrath")), &"executioner")
	assert_eq(cs.suggested_class(_survivor(&"sloth")), &"confessor")
	assert_eq(cs.suggested_class(&"nope"), &"")


func test_choose_class_needs_full_bar() -> void:
	var id := _survivor(&"wrath")
	assert_false(cs.choose_class(id, &"executioner"))
	_convert_fully(id)
	assert_false(cs.choose_class(id, &"mechanic"), "nieznana klasa")
	assert_true(cs.choose_class(id, &"confessor"), "gracz moze wybrac inna klase niz podpowiedz")
	assert_eq(Run.survivors.size(), 0)
	assert_eq(Run.helpers.size(), 1)
	assert_eq(Run.helpers[0].helper, &"confessor")
	assert_eq(Run.helpers[0].sin, &"wrath")
	assert_signal_emitted_with_parameters(Events, "helper_joined", [id, &"confessor"])
	assert_signal_emitted(Events, "demon_spoke")


func test_helper_slots_limit() -> void:
	assert_eq(cs.helper_capacity(), int(Run.stat(&"helper_slots")))
	var ids: Array[StringName] = []
	for i in cs.helper_capacity() + 1:
		var id := _survivor(&"wrath")
		Hourglass.add_sand(100.0, &"test")
		_convert_fully(id)
		ids.append(id)
	for i in cs.helper_capacity():
		assert_true(cs.choose_class(ids[i], &"executioner"))
	assert_false(cs.has_free_helper_slot())
	assert_false(cs.choose_class(ids[-1], &"executioner"))


func test_reset_life_clears_survivors_and_helpers() -> void:
	_survivor(&"wrath")
	Run.helpers.append({"id": &"x", "helper": &"executioner"})
	Run.reset_life()
	assert_eq(Run.survivors.size(), 0)
	assert_eq(Run.helpers.size(), 0)


# --- Q-022: required_steps_for i pauza okna wyboru ---

func test_required_steps_for_matches_required_steps() -> void:
	for kind in [&"bag", &"mask", &"face", &""]:
		var v := VictimSystem.make_victim(StringName("p_%s" % kind))
		v["def"] = kind
		var preview: int = cs.required_steps_for(v)
		var id := Run.add_survivor(v)
		assert_eq(cs.required_steps(id), preview, "podglad = Ocalaly (%s)" % kind)
		var vdef := VictimSystem.victim_def(v)
		var extra := vdef.convert_extra_steps if vdef != null else 0
		assert_eq(preview, maxi(int(Run.stat(&"conversion_steps")) + extra, 1))


func test_open_choice_needs_full_bar_and_pauses() -> void:
	var id := _survivor(&"wrath")
	assert_false(cs.open_choice(id), "niepelny pasek")
	assert_false(Hourglass.has_pause(&"convert"))
	_convert_fully(id)
	assert_true(cs.open_choice(id))
	assert_true(Hourglass.has_pause(&"convert"))
	assert_true(cs.is_choice_open())
	assert_signal_emitted_with_parameters(Events, "class_choice_opened", [id])
	assert_false(cs.open_choice(id), "drugie okno nie otwiera sie")
	var sand := Hourglass.sand
	Hourglass._process(5.0)
	assert_eq(Hourglass.sand, sand, "piasek stoi przy decyzji")
	cs.close_choice()
	assert_false(Hourglass.has_pause(&"convert"))
	assert_false(cs.is_choice_open())
	assert_signal_emitted(Events, "class_choice_closed")


func test_choose_class_closes_choice() -> void:
	var id := _survivor(&"wrath")
	_convert_fully(id)
	assert_true(cs.open_choice(id))
	assert_true(cs.choose_class(id, &"executioner"))
	assert_false(Hourglass.has_pause(&"convert"))
	assert_false(cs.is_choice_open())
	assert_signal_emitted(Events, "class_choice_closed")


func test_close_choice_without_window_is_noop() -> void:
	cs.close_choice()
	assert_signal_not_emitted(Events, "class_choice_closed")
	assert_false(Hourglass.has_pause(&"convert"))


func test_life_end_and_reset_drop_pause() -> void:
	var id := _survivor(&"wrath")
	_convert_fully(id)
	assert_true(cs.open_choice(id))
	cs._on_life_ended()
	assert_false(Hourglass.has_pause(&"convert"))
	assert_false(cs.is_choice_open())
	Hourglass.push_pause(&"convert")
	cs.reset()
	assert_false(Hourglass.has_pause(&"convert"))
