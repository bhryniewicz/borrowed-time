extends GutTest
# AC M9 #3: kazdy samouczek dokladnie raz, flaga w Meta przezywa zapis, „pomin samouczki" wylacza wszystkie.

const M5 := preload("res://tests/fixtures/m5_world.gd")
const M9 := preload("res://tests/fixtures/m9.gd")
const IDS: Array[StringName] = [&"first_build", &"first_victim", &"first_trial", &"first_soul", &"alarm",
	&"first_death", &"first_envelope", &"first_survivor", &"first_gamble"]

var ts: Node


func before_each() -> void:
	M5.reset()
	ts = M9.tutorials(self)
	ts.clear()
	ts.enabled = true
	watch_signals(Events)


func after_each() -> void:
	ts.clear()
	ts.enabled = false
	Run.queue.clear()
	M5.restore()


## Wyzwala sygnal danego kroku (z warunkiem spelnionym).
func _fire(id: StringName) -> void:
	match id:
		&"first_build":
			Events.build_opened.emit(0)
		&"first_victim":
			Run.queue.append({"id": &"t"})
			Events.queue_changed.emit()
		&"first_trial":
			Events.trial_opened.emit(0)
		&"first_soul":
			Run.souls = 1
		&"alarm":
			Events.alarm_started.emit()
		&"first_death":
			Events.life_settled.emit({})
		&"first_envelope":
			Events.envelope_opened.emit(&"test", 1)
		&"first_survivor":
			Events.survivor_added.emit(&"s")
		&"first_gamble":
			Events.gamble_opened.emit(&"test", {})


func test_defs_complete_and_valid() -> void:
	var have: Array[StringName] = []
	for d: TutorialDef in ts.defs():
		have.append(d.id)
		assert_eq(d._validate().size(), 0, "%s: %s" % [d.id, d._validate()])
		assert_ne(tr(d.text_key), d.text_key, "tekst %s" % d.text_key)
	for id in IDS:
		assert_has(have, id)


func test_each_shown_exactly_once() -> void:
	for id in IDS:
		_fire(id)
		assert_eq(ts.current, id, "pokazany %s" % id)
		ts.dismiss()
		assert_true(Meta.has_seen_tutorial(id))
		_fire(id)
		assert_eq(ts.current, &"", "drugi raz %s" % id)
	assert_signal_emit_count(Events, "tutorial_shown", IDS.size())
	assert_signal_emit_count(Events, "tutorial_closed", IDS.size())


func test_condition_blocks_until_met() -> void:
	Run.queue.clear()
	Events.queue_changed.emit()
	Run.souls = 0
	assert_eq(ts.current, &"")
	_fire(&"first_victim")
	assert_eq(ts.current, &"first_victim")


func test_seen_flag_survives_save() -> void:
	_fire(&"first_build")
	ts.dismiss()
	assert_true(Save.save_game())
	Meta.reset()
	assert_false(Meta.has_seen_tutorial(&"first_build"))
	assert_true(Save.load_game())
	assert_true(Meta.has_seen_tutorial(&"first_build"))
	ts.enabled = true
	_fire(&"first_build")
	assert_eq(ts.current, &"")


func test_skip_all_disables_everything() -> void:
	_fire(&"first_build")
	ts.skip_all()
	assert_eq(ts.current, &"")
	assert_false(Hourglass.has_pause(&"tutorial"))
	for id in IDS:
		_fire(id)
	assert_signal_emit_count(Events, "tutorial_shown", 1)
	var d := Meta.to_dict()
	Meta.reset()
	Meta.from_dict(d)
	assert_true(Meta.tutorials_skipped)


func test_bubble_pauses_sand() -> void:
	_fire(&"first_build")
	assert_true(Hourglass.has_pause(&"tutorial"))
	var s := Hourglass.sand
	Hourglass._process(5.0)
	assert_eq(Hourglass.sand, s)
	ts.dismiss()
	assert_false(Hourglass.has_pause(&"tutorial"))
	Hourglass._process(1.0)
	assert_lt(Hourglass.sand, s)


func test_queue_by_priority() -> void:
	_fire(&"first_build")
	_fire(&"first_envelope")
	_fire(&"alarm")
	assert_eq(ts.current, &"first_build")
	ts.dismiss()
	assert_eq(ts.current, &"alarm", "alarm ma nizszy priority")
	assert_true(Hourglass.has_pause(&"tutorial"))
	ts.dismiss()
	assert_eq(ts.current, &"first_envelope")
	ts.dismiss()
	assert_false(Hourglass.has_pause(&"tutorial"))


func test_first_death_without_pause() -> void:
	for id in IDS:
		if id != &"first_death":
			Meta.mark_tutorial_seen(id)
	M5.drain_to_death()
	assert_true(Hourglass.is_life_over())
	assert_eq(ts.current, &"first_death")
	assert_false(Hourglass.has_pause(&"tutorial"))


func test_abandon_closes_without_marking() -> void:
	_fire(&"first_trial")
	assert_true(LifeSystem.abandon_life())
	assert_eq(ts.current, &"")
	assert_false(Hourglass.has_pause(&"tutorial"))
	assert_false(Meta.has_seen_tutorial(&"first_trial"))


func test_disabled_ignores_signals() -> void:
	ts.enabled = false
	_fire(&"first_build")
	assert_eq(ts.current, &"")
