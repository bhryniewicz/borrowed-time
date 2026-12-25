# Nieprawidłowości z progu fali (wybór Kajdan, ShacklePickScreen na wspólnym ekranie): tyle druków, ile kart
# w ofercie; pieczątka → `pick_shackle`; kilka wyborów z rzędu; klawiatura / pad.
extends GutTest

const SCENE := preload("res://scenes/screens/shackles/shackle_pick.tscn")


func before_each() -> void:
	EventBus.disable_log()
	Meta.reset()
	DB.balance.override("years.shackles_offered", true)  # ekran na dawnych Kajdanach (dzis poza pula)
	GameAPI.start_life({"seed": 5})


func after_each() -> void:
	Settings.reduce_motion = false
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _open(cards: int, picks := 1) -> ShacklePickScreen:
	Settings.reduce_motion = true
	Run.years_sys.circle = Run.years_sys.circle.merged({"shackle_choices": cards}, true)
	for i in picks:
		Run.years_sys.pending.append({"stage": 1, "n": i + 1, "of": picks})
	Run.years_sys._maybe_open()
	var s := SCENE.instantiate() as ShacklePickScreen
	add_child_autofree(s)
	return s


func _until_open(s: ShacklePickScreen) -> bool:
	return await wait_until(func() -> bool: return s.state == SurvivorForms.St.OPEN, 3.0)


func test_one_form_per_card() -> void:
	for n: int in [2, 3, 4]:
		Run.years_sys.offer = {}
		var s := _open(n)
		await _until_open(s)
		assert_eq(s.forms().size(), n, "%d kart" % n)
		var last := s.forms()[n - 1]
		var right: float = (last.get_global_transform() * Vector2(last.size.x, 0)).x
		assert_lt(right, 1920.0, "%d druków mieści się na ekranie" % n)
		for f in s.forms():
			assert_true(f.available())
			assert_ne(str(f.opt["desc"]), "", "skutek liczbami")


func test_stamp_then_pick() -> void:
	var s := _open(3)
	await _until_open(s)
	var id := str(s.forms()[1].opt["key"])
	s.forms()[1].chosen.emit()
	assert_true(Run.years_sys.shackles.is_empty(), "decyzja dopiero po pieczątce")
	await wait_until(func() -> bool: return not Run.years_sys.shackles.is_empty(), 3.0)
	assert_eq(Run.years_sys.shackles, [StringName(id)] as Array[StringName])
	assert_true(Run.years_sys.offer.is_empty())


func test_next_pick_reopens_and_keyboard() -> void:
	var s := _open(3, 2)
	await _until_open(s)
	for a: StringName in [&"ui_right", &"ui_right", &"ui_accept"]:
		var e := InputEventAction.new()
		e.action = a
		e.pressed = true
		s.view()._input(e)
	var id := str(s.forms()[1].opt["key"])
	await wait_until(func() -> bool: return Run.years_sys.shackles.size() == 1, 3.0)
	assert_eq(Run.years_sys.shackles[0], StringName(id), "strzałki + zatwierdzenie")
	await _until_open(s)
	assert_eq(s.forms().size(), 3, "kolejny wybór na nowych drukach")
	assert_false(s.forms().any(func(f: ChoiceSheet) -> bool: return str(f.opt["key"]) == id))
