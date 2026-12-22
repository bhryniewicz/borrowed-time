# Sonda ekranu wyboru poziomu (Grafik, 21.12.2026): teczki Kręgów → druki zleceń. Ekran stawiany wprost, bez main.tscn
# (dane przykładowe: tests/fixtures/levels_sample.gd).
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/level_select_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 8 -- \
#   [--step=1|2] [--circle=N] [--level=1|2|3] [--all-done=N] [--done=1,2] \
#   [--resume=1] [--hover-case=N] [--hover=N] [--tour=mouse|keys|new] [--hold=<s>] [--locale=pl] [--motion=reduced]
#   --step, --circle, --level – krok startowy, Krąg kroku 2 i wybrany poziom
#   --all-done – Kręgi 1…N zrobione w całości (duża pieczątka)
#   --done   – zamknięte poziomy ostatniego otwartego Kręgu
#   --hover-case / --hover – kursor nad teczką / drukiem N
#   --tour   – mouse: teczka II i druk 3 (odmowy), teczka I, druki 1 i 2, BEGIN, BACK; keys: ta sama droga strzałkami,
#              Enter i Esc; co --hold s, na końcu wyjście;
#              new: malowanie nowej teczki → wskazania teczek → druki (film)
extends Node

const SCREEN := preload("res://scenes/screens/level_select/level_select.tscn")
const SAMPLE := preload("res://tests/fixtures/levels_sample.gd")

var _hold := 1.4
var _cursor: Polygon2D
var _tour := ""
var _hover := 0
var _hover_case := 0
var _screen: LevelSelectScreen


func _ready() -> void:
	var cfg := {}
	var done := 0
	var closed: Array = []
	var resume: Variant = null
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"--locale":
				TranslationServer.set_locale(v)
			"--motion":
				Settings.reduce_motion = v == "reduced"
			"--level":
				cfg["level"] = int(v)
			"--done":
				closed = _ints(v)
			"--all-done":
				done = int(v)
			"--step":
				cfg["step"] = int(v)
			"--circle":
				cfg["circle"] = int(v)
			"--resume":
				resume = {"circle": 1, "level": 2} if v == "1" else null
			"--hover-case":
				_hover_case = int(v)
			"--hover":
				_hover = int(v)
			"--tour":
				_tour = v
			"--hold":
				_hold = float(v)
	cfg["levels"] = SAMPLE.make(done, closed, resume)
	Settings.persist = false
	Save.enabled = false
	_screen = SCREEN.instantiate() as LevelSelectScreen
	_screen.setup(cfg)
	add_child(_screen)
	_screen.chosen.connect(func(n: int) -> void:
		print("probe level_select: chosen %d-%d" % [_screen.circle, n])
		_screen.release())
	_screen.back_pressed.connect(func() -> void: print("probe level_select: back"))
	var top := CanvasLayer.new()
	top.layer = 128
	_cursor = Polygon2D.new()
	_cursor.polygon = PackedVector2Array([Vector2.ZERO, Vector2(0, 34), Vector2(9, 26), Vector2(24, 26)])
	_cursor.color = Pal.BONE
	_cursor.visible = _tour == "new"
	_cursor.position = Vector2(960, 1040)
	top.add_child(_cursor)
	add_child(top)
	_run.call_deferred()


func _run() -> void:
	await _wait(0.4)
	if _hover > 0:
		_move(_center(_screen.form(_hover)))
	if _hover_case > 0:
		_move(_center(_screen.case_card(_hover_case)))
	if _tour == "":
		return
	await _wait(_hold)
	if _tour == "keys":
		await _tour_keys()
	elif _tour == "new":
		await _tour_new()
	else:
		await _tour_mouse()
	print("probe level_select: tour done, circle=%d level=%d" % [_screen.circle, _screen.level])
	get_tree().quit()


func _tour_mouse() -> void:
	for c: Callable in [_screen.case_card.bind(2), _screen.case_card.bind(1), _screen.form.bind(3),
			_screen.form.bind(1), _screen.form.bind(2), _screen.find_child.bind("Begin", true, false),
			_screen.find_child.bind("Back", true, false)]:
		var p := _center(c.call() as Control)
		_move(p)
		await _wait(0.45)
		_click(p)
		await _wait(_hold)


## Film: nowa teczka maluje się po wejściu, kursor idzie po teczkach, otwiera ją i ogląda druki.
func _tour_new() -> void:
	await _wait(1.2)
	for n: int in [1, 2, 3, 2]:
		await _glide(_center(_screen.case_card(n)) + Vector2(40, 60))
		await _wait(0.8)
	_click(_cursor.position)
	await _wait(1.6)
	for n: int in [3, 1]:
		await _glide(_center(_screen.form(n)) + Vector2(60, -90))
		await _wait(1.0)


func _glide(to: Vector2) -> void:
	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(p: Vector2) -> void:
		_cursor.position = p
		_move(p), _cursor.position, to, 0.45)
	await tw.finished


func _tour_keys() -> void:
	for k: Key in [KEY_RIGHT, KEY_DOWN, KEY_LEFT, KEY_ENTER, KEY_UP, KEY_LEFT, KEY_ENTER, KEY_LEFT, KEY_RIGHT,
			KEY_RIGHT, KEY_RIGHT, KEY_LEFT, KEY_ENTER, KEY_ESCAPE, KEY_ESCAPE]:
		for pressed: bool in [true, false]:
			var e := InputEventKey.new()
			e.keycode = k
			e.physical_keycode = k
			e.pressed = pressed
			Input.parse_input_event(e)
		await _wait(_hold)


func _ints(csv: String) -> Array:
	var arr: Array = []
	for s in csv.split(",", false):
		arr.append(int(s))
	return arr


func _center(c: Control) -> Vector2:
	return c.get_global_rect().get_center() if c != null else Vector2(960, 540)


func _move(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	Input.parse_input_event(e)


func _click(p: Vector2) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = p
		e.global_position = p
		e.pressed = pressed
		Input.parse_input_event(e)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
