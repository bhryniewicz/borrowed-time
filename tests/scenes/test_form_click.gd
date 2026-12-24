# Druki „wybierz jeden” (los Ocalonego, perk, rozporządzenie; autor 23.12.2026): klik w DOWOLNE miejsce druku wybiera,
# strzałki + zatwierdzenie też, a po wyborze rusza się tylko stempel – żaden druk nie zmienia miejsca.
extends GutTest

const PERK := preload("res://scenes/screens/perk_pick/perk_pick.tscn")
const DECREE := preload("res://scenes/screens/shackles/shackle_pick.tscn")
const INSET := 24.0
const PICK := 1

var _frame: Control


func before_each() -> void:
	EventBus.disable_log()
	Meta.reset()
	GameAPI.start_life({"seed": 5})
	_frame = Control.new()
	_frame.size = Vector2(1920, 1080)
	add_child_autofree(_frame)


func after_each() -> void:
	Settings.reduce_motion = false
	GameAPI.end_life(&"test")
	Meta.reset()


## Rogi, środek, zdjęcie, opis i pole pieczątki.
func _points(size: Vector2) -> Array[Vector2]:
	return [Vector2(INSET, INSET), Vector2(size.x - INSET, INSET), Vector2(INSET, size.y - INSET),
		size - Vector2.ONE * INSET, size * 0.5, size * Vector2(0.5, 0.25), size * Vector2(0.5, 0.65),
		size * Vector2(0.5, 0.85)]


func _hover(form: Control, at: Vector2) -> Vector2:
	var p := form.get_global_transform_with_canvas() * at
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	get_viewport().push_input(m, true)
	return p


func _click(form: Control, at: Vector2) -> void:
	var p := _hover(form, at)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = p
		e.global_position = p
		e.pressed = down
		get_viewport().push_input(e, true)


func _action(s: Node, a: StringName) -> void:
	var e := InputEventAction.new()
	e.action = a
	e.pressed = true
	if s is SurvivorForms:
		(s as SurvivorForms).view()._input(e)
	else:
		s.call(&"_unhandled_input", e)


func _places(forms: Array) -> Array:
	return forms.map(func(f: Control) -> Array: return [f.position, f.rotation, f.scale, f.visible])


func _perks() -> PerkPickScreen:
	var s := PERK.instantiate() as PerkPickScreen
	_frame.add_child(s)
	return s


func _perk_offers() -> Array:
	var one := {"id": "sand_reserve", "icon_id": "", "name_key": "PERK_SAND_RESERVE_NAME", "desc": "x", "level": 0}
	return [one, one, one]


func _until(s: SurvivorForms, st: int) -> void:
	assert_true(await wait_until(func() -> bool: return s.state == st, 4.0), "stan ekranu %d" % st)


func test_survivor_click_anywhere() -> void:
	Settings.reduce_motion = true
	for at: Vector2 in _points(ChoiceSheet.SIZE):
		await _survivor(at, true)
	Settings.reduce_motion = false
	await _survivor(ChoiceSheet.SIZE * 0.5, false)


func _survivor(at: Vector2, calm: bool) -> void:
	GameAPI.end_life(&"test")
	GameAPI.start_life({"seed": 5})  # świeże życie – poprzednie wybory zajmują miejsca
	Run.reels.survivor_pending = 1
	var s := ReelSurvivorChoice.new()
	_frame.add_child(s)
	await _until(s, SurvivorForms.St.OPEN)
	var i := s.forms().find_custom(func(f: ChoiceSheet) -> bool: return f.available())
	assert_gte(i, 0, "jest dostępny druk")
	var f := s.forms()[i]
	assert_eq(f.mouse_default_cursor_shape, Control.CURSOR_POINTING_HAND)
	var before := _places(s.forms())
	_hover(f, at)
	await wait_process_frames(2)
	assert_true(f._field.visible, "wskazane pole pieczątki ma ramkę")
	assert_false(f._print.visible, "wskazanie nie pokazuje pieczątki")
	_click(f, at)
	assert_eq(s.state, SurvivorForms.St.PICK, "klik w %s" % at)
	if not calm:
		await _until(s, SurvivorForms.St.OUT)
	else:
		assert_true(f._print.visible, "ogranicz ruch: odcisk od razu")
		assert_false(f._tool.visible)
	assert_eq(_places(s.forms()), before, "druki leżą nieruchomo")
	for x in s.forms():
		assert_true(x.visible and x._sheet.position == Vector2.ZERO, "żaden druk nie odjeżdża")
	await _until(s, SurvivorForms.St.HIDDEN)
	assert_eq(int(Run.snapshot()["reels"]["survivor_pending"]), 0, "decyzja poszła")
	s.free()


func test_decree_click_anywhere() -> void:
	Settings.reduce_motion = true
	Run.years_sys.circle = Run.years_sys.circle.merged({"shackle_choices": 3}, true)
	Run.years_sys.pending.append({"stage": 1, "n": 1, "of": 1})
	Run.years_sys._maybe_open()
	for at: Vector2 in _points(ChoiceSheet.SIZE):
		var s := DECREE.instantiate() as ShacklePickScreen
		_frame.add_child(s)
		await _until(s, SurvivorForms.St.OPEN)
		_click(s.forms()[PICK], at)
		assert_eq(s._picked, str(s.forms()[PICK].opt["key"]), "klik w %s" % at)
		s.free()  # przed końcem pauzy – oferta zostaje dla następnego punktu


func test_perk_click_anywhere() -> void:
	Settings.reduce_motion = true
	var s := _perks()
	watch_signals(s)
	for at: Vector2 in _points(PerkPickForm.SIZE):
		s.open(_perk_offers())
		assert_eq(s.forms()[PICK].mouse_default_cursor_shape, Control.CURSOR_POINTING_HAND)
		var before := _places(s.forms())
		_click(s.forms()[PICK], at)
		assert_eq(s.state, PerkPickScreen.St.PICK, "klik w %s" % at)
		assert_signal_emitted_with_parameters(s, "picked", [PICK])
		assert_eq(_places(s.forms()), before, "druki leżą nieruchomo")
		await wait_for_signal(s.closed, 3.0)


func test_perk_only_stamp_moves() -> void:
	var s := _perks()
	s.open(_perk_offers())
	assert_true(await wait_until(func() -> bool: return s.state == PerkPickScreen.St.OPEN, 3.0))
	var before := _places(s.forms())
	_action(s, &"ui_right")
	_action(s, &"ui_right")
	_action(s, &"ui_accept")
	assert_eq(s.state, PerkPickScreen.St.PICK, "strzałki + zatwierdzenie")
	await wait_for_signal(s.picked, 2.0)
	assert_signal_emitted_with_parameters(s, "picked", [PICK])
	assert_true(await wait_until(func() -> bool: return s.state == PerkPickScreen.St.OUT, 3.0))
	assert_eq(_places(s.forms()), before, "druki leżą nieruchomo do wygaszenia")
	for f in s.forms():
		assert_eq(f._sheet.position, Vector2.ZERO)


func test_survivor_arrows_skip_disabled() -> void:
	Settings.reduce_motion = true
	Run.reels.survivor_pending = 1
	var s := ReelSurvivorChoice.new()
	_frame.add_child(s)
	await _until(s, SurvivorForms.St.OPEN)
	_action(s, &"ui_accept")
	assert_eq(s.state, SurvivorForms.St.OPEN, "bez wskazania zatwierdzenie nic nie wybiera")
	_action(s, &"ui_left")
	assert_true(s.forms()[s.view()._cursor].available(), "strzałka pomija niedostępne")
	_action(s, &"ui_accept")
	assert_eq(s.state, SurvivorForms.St.PICK)
	await _until(s, SurvivorForms.St.HIDDEN)
