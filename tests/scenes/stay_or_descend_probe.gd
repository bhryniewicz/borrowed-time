# Sonda projektu „zostaję czy schodzę” (StayScreen) nad prawdziwą grą, na danych przykładowych – bez logiki pięter.
# Gra ręczna: godot --path . res://tests/scenes/stay_or_descend_probe.tscn -- --variant=a
# Opcje: [--variant=a|b] [--state=open|last|cleared] [--hover=0|1] – wskazany druk; [--pick=0|1] – stempel po chwili
#   [--film] – kursor ogląda oba druki i klika „Schodzę”; [--time=<s>] – ile zostało; [--lang=pl|en] [--rm]
# Bez --film i --hover: prawdziwa mysz i klawiatura, po decyzji ekran otwiera się od nowa.
extends Node

## DANE PRZYKŁADOWE (nie z gry).
const MOCK := {
	"floor_no": 1, "floor_name": "UI_FLOOR_ABYSS_NAME", "floor_photo": "level_photo_8_2", "wave": 4, "waves": 7,
	"time_left": 160.0, "time_total": 360.0,
	"next_wave": {"count": 14, "blood": 120, "soul": 45, "scrap": 30, "crystal": 25},
	"have": {"blood": 340, "soul": 85, "scrap": 120, "crystal": 3},
	"next": {"no": 2, "name": "UI_FLOOR_CRYPT_NAME", "photo": "level_photo_6_2", "rule": "UI_FLOOR_CRYPT_RULE",
		"time_min": 240.0, "time_max": 420.0},
}
const MAIN := preload("res://scenes/main/main.tscn")
const LAYER := 50
const REST := Vector2(960, 1020)
const CURSOR_K := 9.0
const START_S := 1.2
const PAUSE := &"stay_mock"

var _arg := {"variant": str(StayScreen.VARIANT), "state": "open", "hover": "-1", "pick": "-1", "lang": "pl"}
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
	_screen.variant = StringName(str(_arg["variant"]))
	over.add_child(_screen)
	_run.call_deferred()


func _run() -> void:
	GameAPI.start_life({"seed": 5})
	for l: Node in get_tree().root.find_children("*", "Label", true, false):
		if l.get_script() != null and str((l.get_script() as Script).resource_path).ends_with("debug_overlay.gd"):
			(l as Label).hide()
	(get_tree().root.find_children("*", "FloorSign", true, false)[0] as Control).hide()
	for c: String in ["blood", "soul", "scrap"]:
		Run.earn(StringName({"soul": "souls"}.get(c, c)), int(MOCK["have"][c]), &"probe")
	Run.sand_ticks = DB.balance.s_to_ticks(float(_data()["time_left"]) + START_S)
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
	d["chance"] = StringName(str(_arg["state"]))
	if d["chance"] == &"cleared":
		d["wave"] = d["waves"]
	d["floor_name"] = tr(d["floor_name"])
	for k: String in ["name", "rule"]:
		d["next"][k] = tr(d["next"][k])
	if _arg.has("time"):
		d["time_left"] = float(_arg["time"])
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
