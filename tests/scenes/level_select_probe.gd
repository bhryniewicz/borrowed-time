# Sonda ekranu wyboru poziomu (Grafik, 21.12.2026): teczki Kręgów → druki zleceń. Ekran stawiany wprost, bez main.tscn
# (dane przykładowe: tests/fixtures/levels_sample.gd).
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/level_select_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 8 -- \
#   [--step=1|2] [--circle=N] [--all-done=N] [--done=1,2] [--new=1] [--hover-style=1|2] \
#   [--resume=1] [--hover-case=N] [--hover=N] [--open=N] \
#   [--paint=N,M] [--tour=mouse|keys|cases] [--hold=<s>] [--locale=pl] [--motion=reduced]
#   --step, --circle – krok startowy i Krąg kroku 2; --new=1 – odblokowany druk jeszcze niewidziany (wypełnia się)
#   --hover-style – wariant wskazania druku (LevelOrderForm.STYLES)
#   --open   – po --hold s kursor najeżdża na teczkę N i klika (potem zostaje w druku)
#   --paint – film: po kolei teczki N, M…; wszystkie trzy druki każdej malują się od zera (jak świeżo odblokowane),
#              potem powrót do teczek; Kręgi odblokowuje --all-done
#   --all-done – Kręgi 1…N zrobione w całości (duża pieczątka)
#   --done   – zamknięte poziomy ostatniego otwartego Kręgu
#   --hover-case / --hover – kursor nad teczką / drukiem N
#   --tour   – mouse: teczka II i druk 3 (odmowy), teczka I, druki 1 i 2 (klik = start), Esc; keys: ta sama droga
#              strzałkami, Enter i Esc; co --hold s, na końcu wyjście; cases: kursor jedzie po teczkach 1, 2, 3 i 7
#              (na 7 klik – odmowa)
extends Node

const SCREEN := preload("res://scenes/screens/level_select/level_select.tscn")
const SAMPLE := preload("res://tests/fixtures/levels_sample.gd")

var _hold := 1.4
var _tour := ""
var _open := 0
var _paint: Array = []
var _hover := 0
var _hover_case := 0
var _screen: LevelSelectScreen


func _ready() -> void:
	var cfg := {}
	var done := 0
	var closed: Array = []
	var resume: Variant = null
	var unseen := false
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"--locale":
				TranslationServer.set_locale(v)
			"--motion":
				Settings.reduce_motion = v == "reduced"
			"--hover-style":
				LevelOrderForm.hover_style = int(v)
			"--open":
				_open = int(v)
			"--paint":
				_paint = _ints(v)
			"--new":
				unseen = v == "1"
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
	cfg["levels"] = SAMPLE.make(done, closed, resume, unseen)
	Settings.persist = false
	Save.enabled = false
	_screen = SCREEN.instantiate() as LevelSelectScreen
	_screen.setup(cfg)
	add_child(_screen)
	_screen.chosen.connect(func(n: int) -> void:
		print("probe level_select: chosen %d-%d" % [_screen.circle, n])
		_screen.release())
	_screen.back_pressed.connect(func() -> void: print("probe level_select: back"))
	_run.call_deferred()


func _run() -> void:
	await _wait(0.4)
	if _hover > 0:
		_move(_center(_screen.form(_hover)))
	if _hover_case > 0:
		_move(_center(_screen.case_card(_hover_case)))
	if _open > 0:
		await _wait(_hold)
		await _glide(_center(_screen.case_card(_open)), 0.5)
		await _wait(0.3)
		_click(_center(_screen.case_card(_open)))
		await _wait(0.5)
		await _glide(Vector2(60, 1000), 0.3)
	if not _paint.is_empty():
		await _tour_paint()
		get_tree().quit()
		return
	if _tour == "":
		return
	await _wait(_hold)
	if _tour == "keys":
		await _tour_keys()
	elif _tour == "cases":
		await _tour_cases()
	else:
		await _tour_mouse()
	print("probe level_select: tour done, circle=%d level=%d" % [_screen.circle, _screen.level])
	get_tree().quit()


func _tour_mouse() -> void:
	for c: Callable in [_screen.case_card.bind(2), _screen.case_card.bind(1), _screen.form.bind(3),
			_screen.form.bind(1), _screen.form.bind(2)]:
		var p := _center(c.call() as Control)
		_move(p)
		await _wait(0.45)
		_click(p)
		await _wait(_hold)
	_key(KEY_ESCAPE)
	await _wait(_hold)


func _tour_paint() -> void:
	await _wait(_hold)
	for n: int in _paint:
		var p := _center(_screen.case_card(n))
		await _glide(p, 0.5)
		await _wait(0.25)
		_click(p)
		while _screen.circle != n:
			await get_tree().process_frame
		for lv: int in [1, 2, 3]:
			_screen.form(lv).reveal(LevelSelectScreen.STEP_S * 1.6 + (lv - 1) * LevelSelectScreen.REVEAL_GAP_S, lv > 1)
		await _glide(Vector2(60, 1000), 0.3)
		while _screen.forms().any(func(f: LevelOrderForm) -> bool: return f.revealing()):
			await _wait(0.1)
		await _wait(_hold)
		_key(KEY_ESCAPE)
		await _wait(0.6)


func _tour_cases() -> void:
	for n: int in [1, 2, 3, 7]:
		await _glide(_center(_screen.case_card(n)), 0.45)
		await _wait(_hold)
	_click(_center(_screen.case_card(7)))
	await _wait(0.6)
	await _glide(Vector2(120, 1000), 0.5)
	await _wait(0.4)


func _tour_keys() -> void:
	for k: Key in [KEY_RIGHT, KEY_DOWN, KEY_LEFT, KEY_ENTER, KEY_UP, KEY_LEFT, KEY_ENTER, KEY_LEFT, KEY_RIGHT,
			KEY_RIGHT, KEY_RIGHT, KEY_LEFT, KEY_ENTER, KEY_ESCAPE, KEY_ESCAPE]:
		_key(k)
		await _wait(_hold)


func _key(k: Key) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = pressed
		Input.parse_input_event(e)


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


## Kursor jedzie do `p` przez `s` sekund (film).
func _glide(p: Vector2, s: float) -> void:
	var from := get_viewport().get_mouse_position()
	for i in range(1, 11):
		_move(from.lerp(p, i / 10.0))
		await _wait(s / 10.0)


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
