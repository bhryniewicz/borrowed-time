# Sonda makiet „Godziny na kredyt” (Grafik, 21.12.2026 – 3 koncepcje do decyzji autora). Bez zapisu Meta.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/credit_hour_mock_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 10 -- \
#   --concept=a|b|c [--hover=i] [--take=i] [--paint=1] [--button=idle|hover|debt] [--locale=pl] [--motion=reduced]
#   --hover – kursor nad ofertą; --take – wzięcie oferty (efekt); --paint – film z malowaniem (bez: od razu gotowy);
#   --button – zamiast ekranu Piwnica z propozycją przycisku wejścia w danym stanie
extends Node

const SCREEN := preload("res://scenes/screens/credit_hour_mock/credit_hour_mock.tscn")
const MAIN := preload("res://scenes/main/main.tscn")
const BUTTON_CX := 900.0  # wnęka tylnej ściany między sztandarami
const BUTTON_Y := 36.0

var _opt: Dictionary = {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		_opt[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	Save.enabled = false
	Meta.tutorial_flags = {}
	Settings.persist = false
	if _opt.has("locale"):
		Settings.set_value(&"locale", str(_opt["locale"]))
	Settings.set_value(&"tutorial_skip", true)
	Settings.reduce_motion = str(_opt.get("motion", "")) == "reduced"
	if _opt.has("button"):
		add_child(MAIN.instantiate())
		_cellar.call_deferred()
		return
	GameAPI.start_life({"seed": 3})
	var s := SCREEN.instantiate() as CreditHourMockScreen
	s.setup({"concept": str(_opt.get("concept", "a"))})
	add_child(s)
	_run.call_deferred(s)


func _cellar() -> void:
	GameAPI.start_life({"seed": 3})
	Run.earn(&"blood", 900, &"probe")
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	var b := CreditHourMockButton.make(str(_opt.get("concept", "a")), str(_opt["button"]))
	layer.add_child(b)
	b.position = Vector2(roundf(BUTTON_CX - b.size.x * 0.5), BUTTON_Y)


func _run(s: CreditHourMockScreen) -> void:
	if not _opt.has("paint"):
		await _wait(0.2)
		s.view.skip()
	else:
		await _wait(3.0)
	if _opt.has("hover"):
		var e := InputEventMouseMotion.new()
		e.position = s.view.spot(int(_opt["hover"]))
		e.global_position = e.position
		get_viewport().push_input(e)
	if _opt.has("take"):
		await _wait(0.5)
		s.view.pick(int(_opt["take"]))
		s.view.take(int(_opt["take"]))


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
