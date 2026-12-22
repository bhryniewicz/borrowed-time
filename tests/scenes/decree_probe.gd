# Sonda ekranu ROZPORZĄDZEŃ (wybór Kajdan, 23.12.2026): prawdziwa gra (main.tscn) z ofertą do zrzutu / filmu.
# `--hover=i` – najechany druk, `--pick=i` – klik druku po PICK_AT, `--cards=n` – liczba druków (0 = z danych Kręgu),
# `--picks=n` – wybory z rzędu, `--stage=n`, `--lang=pl|en`, `--rm`, `--cursor` – kursor na filmie, jedzie płynnie.
# Użycie: godot --path . res://tests/scenes/decree_probe.tscn --write-movie <out>.avi --fixed-fps 30 \
#   --quit-after 200 -- --lang=pl --hover=0 --pick=1
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const OPEN_AT := 1.0
const HOVER_AT := 2.4
const PICK_AT := 4.2
const REST := Vector2(1240, 640)
const CURSOR_K := 9.0

var _arg := {"hover": "-1", "pick": "-1", "cards": "0", "picks": "1", "stage": "1", "lang": "en"}
var _t := 0.0
var _opened := false
var _clicked := false
var _cursor: Node2D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--rm":
			Settings.reduce_motion = true
		elif a == "--cursor":
			_add_cursor()
		elif a.begins_with("--") and "=" in a:
			_arg[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	Save.enabled = false
	Settings.persist = false
	TranslationServer.set_locale(str(_arg["lang"]))
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _add_cursor() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	_cursor = Node2D.new()
	_cursor.position = REST
	_cursor.draw.connect(func() -> void:
		var pts := PackedVector2Array([Vector2(0, 0), Vector2(0, 30), Vector2(8, 23), Vector2(13, 34), Vector2(18, 32),
			Vector2(13, 21), Vector2(23, 21)])
		_cursor.draw_colored_polygon(Geometry2D.offset_polygon(pts, 3.0)[0], Pal.INK)
		_cursor.draw_colored_polygon(pts, Pal.BONE))
	layer.add_child(_cursor)


func _setup() -> void:
	GameAPI.start_life({"seed": 5, "overrides": {}})
	Run.souls = 400
	Run.blood = 900
	for def: StringName in [&"iron_maiden", &"key_chest"]:
		GameAPI.decide({"id": "build_machine", "params": {"machine": String(def)}})


func _offer() -> void:
	if int(_arg["cards"]) > 0:
		Run.years_sys.circle = Run.years_sys.circle.merged({"shackle_choices": int(_arg["cards"])}, true)
	var of := int(_arg["picks"])
	for i in of:
		Run.years_sys.pending.append({"stage": int(_arg["stage"]), "n": i + 1, "of": of})
	Run.years_sys._maybe_open()


func _process(delta: float) -> void:
	_t += delta
	if not _opened and _t >= OPEN_AT:
		_opened = true
		_offer()
	var list := get_tree().root.find_children("ShacklePickScreen", "", true, false)
	if list.is_empty() or (list[0] as ShacklePickScreen).state != SurvivorForms.St.OPEN:
		return
	var forms := (list[0] as ShacklePickScreen).forms()
	var pick := int(_arg["pick"])
	var at := pick if pick >= 0 and _t >= PICK_AT - 0.8 else (int(_arg["hover"]) if _t >= HOVER_AT else -1)
	if at < 0 or at >= forms.size():
		return
	var p := forms[at].get_global_transform_with_canvas() * (forms[at].size * 0.5)
	if _cursor != null:
		_cursor.position = _cursor.position.lerp(p, 1.0 - exp(-CURSOR_K * delta))
		p = _cursor.position
	var click := pick >= 0 and _t >= PICK_AT and not _clicked
	_clicked = _clicked or click
	_mouse(p, click)


func _mouse(at: Vector2, click: bool) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	Input.parse_input_event(m)
	if not click:
		return
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		Input.parse_input_event(e)
