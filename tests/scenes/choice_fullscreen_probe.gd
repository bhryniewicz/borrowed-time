# Sonda MAKIETY wspólnego wyboru na cały ekran (ChoiceFullscreen, 24.12.2026) nad prawdziwą grą; oferty przykładowe
# (tests/fixtures/choice_samples.gd). Pauzę piasku na czas wyboru zakłada sonda – jak zrobi to ten, kto otworzy ekran.
# Użycie: godot --path . res://tests/scenes/choice_fullscreen_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 16 -- [--kind=perk|ocalony|rozporzadzenie|pietro] [--banner] [--lang=pl|en] [--count=1..3]
#   [--hover=0..2] [--pick=0..2] [--rm] [--cursor]
#   --banner – wariant B (sztandar), bez niej wariant A (napis i linia opisu); --cursor – kursor na filmie
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const SAMPLES := preload("res://tests/fixtures/choice_samples.gd")
const OPEN_AT := 1.0
const POINT_AT := 2.2
const PICK_AT := 4.2
const LAYER := 50
const REST := Vector2(1400, 1070)  # obok pasa perków – żadna chmurka nie zostaje pod nakładką
const CURSOR_K := 9.0
const PAUSE := &"choice_probe"

var _arg := {"kind": "perk", "lang": "pl", "count": "3", "hover": "-1", "pick": "-1"}
var _banner := false
var _t := 0.0
var _screen: ChoiceFullscreen
var _clicked := false
var _cursor: ProbeCursor


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--rm":
			Settings.reduce_motion = true
		elif a == "--banner":
			_banner = true
		elif a == "--cursor":
			_cursor = ProbeCursor.add_to(self, REST)
		elif a.begins_with("--") and "=" in a:
			_arg[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	Save.enabled = false
	Settings.persist = false
	TranslationServer.set_locale(str(_arg["lang"]))
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 5, "overrides": {}})
	Run.souls = 400
	Run.blood = 900
	for def: StringName in [&"iron_maiden", &"key_chest"]:
		GameAPI.decide({"id": "build_machine", "params": {"machine": String(def)}})
	for l: Node in get_tree().root.find_children("*", "Label", true, false):
		if l.get_script() != null and str((l.get_script() as Script).resource_path).ends_with("debug_overlay.gd"):
			(l as Label).hide()


func _open() -> void:
	var layer := CanvasLayer.new()
	layer.layer = LAYER
	add_child(layer)
	_screen = ChoiceFullscreen.new()
	layer.add_child(_screen)
	Hourglass.push_pause(PAUSE)
	_screen.closed.connect(func() -> void: Hourglass.pop_pause(PAUSE))
	var kind := str(_arg["kind"])
	_screen.open(SAMPLES.head(kind, _banner), SAMPLES.offers(kind).slice(0, int(_arg["count"])))


func _process(delta: float) -> void:
	_t += delta
	if _screen == null and _t >= OPEN_AT:
		_open()
	var pick := int(_arg["pick"])
	var at := pick if pick >= 0 and _t >= PICK_AT - 0.9 else (int(_arg["hover"]) if _t >= POINT_AT else -1)
	var p := REST
	if _screen != null and _screen.visible and at >= 0 and at < _screen.forms().size():
		var f := _screen.forms()[at]
		p = f.get_global_transform_with_canvas() * (f.size * Vector2(0.5, 0.6))
	if _cursor != null:
		p = _cursor.toward(p, CURSOR_K, delta)
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	Input.parse_input_event(m)
	if _clicked or pick < 0 or _t < PICK_AT:
		return
	_clicked = true
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = p
		e.global_position = p
		e.pressed = down
		Input.parse_input_event(e)
