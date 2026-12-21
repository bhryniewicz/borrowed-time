# Sonda ekranu wyboru poziomu (Grafik, 21.12.2026 – makieta do decyzji autora: jedno piętro, 3 poziomy trudności,
# trzy układy wyboru). Ekran stawiany wprost, bez main.tscn i bez GameAPI (makieta niepodpięta).
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/level_select_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 8 -- \
#   [--layout=a|b|c] [--level=1|2|3] [--locked=2,3] [--hover=N] [--tour=1] [--hold=<s>] [--locale=pl] \
#   [--motion=reduced]
#   --layout – a: kamienie na dole, b: klik w bramy na ilustracji, c: winda po prawej (domyślnie a)
#   --level  – poziom wybrany na starcie (domyślnie 1)
#   --locked – zablokowane poziomy (numery po przecinku)
#   --hover  – kursor nad elementem poziomu N
#   --tour=1 – po kolei klik w poziomy 2, 3, 1 co --hold s (film przejść), na końcu wyjście
extends Node

const SCREEN := preload("res://scenes/screens/level_select/level_select.tscn")

var _hold := 1.4
var _tour := false
var _hover := 0
var _screen: LevelSelectScreen


func _ready() -> void:
	var cfg := {"layout": "a", "selected": 1, "locked": []}
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--locale="):
			TranslationServer.set_locale(v)
		elif a == "--motion=reduced":
			Settings.reduce_motion = true
		elif a.begins_with("--layout="):
			cfg["layout"] = v
		elif a.begins_with("--level="):
			cfg["selected"] = int(v)
		elif a.begins_with("--locked="):
			var arr: Array = []
			for s in v.split(",", false):
				arr.append(int(s))
			cfg["locked"] = arr
		elif a.begins_with("--hover="):
			_hover = int(v)
		elif a == "--tour=1":
			_tour = true
		elif a.begins_with("--hold="):
			_hold = float(v)
	Settings.persist = false
	Save.enabled = false
	_screen = SCREEN.instantiate() as LevelSelectScreen
	_screen.setup(cfg)
	add_child(_screen)
	_screen.chosen.connect(func(n: int) -> void: print("probe level_select: chosen %d" % n))
	_run.call_deferred()


func _run() -> void:
	await _wait(0.4)
	if _hover > 0:
		_move(_center(_hover))
	if not _tour:
		return
	await _wait(_hold)
	for n in [2, 3, 1]:
		var p := _center(n)
		_move(p)
		await _wait(0.25)
		_click(p)
		await _wait(_hold)
	print("probe level_select: tour done, level=%d" % _screen.level())
	get_tree().quit()


func _center(n: int) -> Vector2:
	var t := _screen.target(n)
	return t.get_global_rect().get_center() if t != null else Vector2(960, 540)


func _move(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	Input.parse_input_event(e)


func _click(p: Vector2) -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = p
		e.global_position = p
		e.pressed = pressed
		Input.parse_input_event(e)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
