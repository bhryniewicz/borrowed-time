# Sonda projektu „zostaję czy schodzę” (StayScreen) nad prawdziwą grą, na danych przykładowych – bez logiki pięter.
# Gra ręczna: godot --path . res://tests/scenes/stay_or_descend_probe.tscn -- --state=open
# Opcje: [--state=open|horde|cleared] [--hover=0|1] – wskazany druk; [--pick=0|1] – stempel po chwili
#   [--film] – kursor ogląda oba druki i klika „Schodzę”; [--time=<s>] – ile zostało; [--lang=pl|en] [--rm]
# Bez --film i --hover: prawdziwa mysz i klawiatura, po decyzji ekran otwiera się od nowa.
extends Node

## DANE PRZYKŁADOWE (nie z gry) w kształcie PhaseOfferFlow.data().
const MOCK := {
	"floor_no": 1, "photo": "level_photo_1_1", "wave": 4, "waves": 7, "can_stay": true, "chance": 1, "chances": 2,
	"next_wave": {"kind": "wave", "count": 14},
	"next": {"no": 2, "photo": "level_photo_1_2", "time_min": 600.0, "time_max": 900.0},
}
const MAIN := preload("res://scenes/main/main.tscn")
const LAYER := 50
const REST := Vector2(960, 1020)
const CURSOR_K := 9.0
const START_S := 1.2
const PAUSE := &"stay_mock"

var _arg := {"state": "open", "hover": "-1", "pick": "-1", "lang": "pl", "time": "160"}
var _film := false
var _screen := StayScreen.new()
var _cursor: ProbeCursor
var _target := REST


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--rm":
			Settings.reduce_motion = true
		elif a == "--film":
			_film = true
		elif a.begins_with("--") and "=" in a:
			_arg[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	Save.enabled = false
	Settings.persist = false
	TranslationServer.set_locale(str(_arg["lang"]))
	if _film:
		_cursor = ProbeCursor.add_to(self, REST)
	add_child(MAIN.instantiate())
	var over := CanvasLayer.new()
	over.layer = LAYER
	add_child(over)
	over.add_child(_screen)
	_run.call_deferred()


func _run() -> void:
	GameAPI.start_life({"seed": 5})
	for l: Node in get_tree().root.find_children("*", "Label", true, false):
		if l.get_script() != null and str((l.get_script() as Script).resource_path).ends_with("debug_overlay.gd"):
			(l as Label).hide()
	(get_tree().root.find_children("*", "FloorSign", true, false)[0] as Control).hide()
	Run.sand_ticks = DB.balance.s_to_ticks(float(_arg["time"]) + START_S)
	await _wait(START_S)
	Hourglass.push_pause(PAUSE)
	while true:
		_screen.ask(_data())
		if _film:
			_play()
		elif int(_arg["pick"]) >= 0:
			await _wait(1.0)
			_screen.pick(int(_arg["pick"]))
		await _screen.closed
		if _film:
			await _wait(0.8)
			get_tree().quit()
			return
		await _wait(0.6)


func _data() -> Dictionary:
	var d := MOCK.duplicate(true)
	match str(_arg["state"]):
		"horde":
			d["next_wave"]["kind"] = PhaseSystem.KIND_HORDE
		"cleared":
			d.merge({"wave": d["waves"], "can_stay": false}, true)
	return d


func _play() -> void:
	await _wait(1.0)
	for i: int in [0, 1]:
		_target = _spot(i)
		await _wait(1.3)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = _cursor.at()
		e.global_position = e.position
		e.pressed = down
		Input.parse_input_event(e)


func _spot(i: int) -> Vector2:
	var f := _screen.forms()[i]
	return f.get_global_transform_with_canvas() * (f.size * Vector2(0.62, 0.9))


func _process(delta: float) -> void:
	var hover := int(_arg["hover"])
	if hover >= 0 and _screen.state == ChoiceFullscreen.St.OPEN:
		_target = _spot(hover)
	elif not _film:
		return
	var m := InputEventMouseMotion.new()
	m.position = _cursor.toward(_target, CURSOR_K, delta) if _film else _target
	m.global_position = m.position
	Input.parse_input_event(m)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
