# Sonda „Wizyty kontrolera” (24.12.2026): prawdziwa Piwnica z automatem i prawdziwy przebieg z gry (ControllerVisitFlow).
# Pociągnięcie wajchy → na siatce 3×3 jeden kontroler w meloniku → wejście → kartki rozporządzeń → klik w kartkę.
# Symbol jest rzadki, więc sonda podmienia siatkę w payloadzie `reels_spun` (bez wygranych), zanim zobaczy go UI,
# i zgłasza wizytę logice (`ControllerVisit.request`); dalej wszystko idzie jak w grze.
# `--variant=a|b` (sam stempel | stempel na druku), `--flares=1|0` (koguty), `--cards=2|3` (ile kart, brak – z danych),
# `--pick=0..2` (klik po chwili; brak – bez wyboru), `--cell=0…8`, `--locale=pl|en`, `--motion=reduced`.
# Na stdout `MARK <nazwa> <klatka>`. Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 \
#   --path . res://tests/scenes/controller_visit_probe.tscn --write-movie <out>.avi --fixed-fps 60 -- --variant=a
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const PULL_AT := 0.8
const PICK_AFTER := 1.9  # od `forms_due`
const END_S := 1.0
const GRID: Array[String] = ["key", "hourglass", "blood", "skull", "soul", "crown", "soul", "key", "skull"]
const REST := Vector2(1400, 1070)
const CURSOR_K := 9.0

var _arg := {"variant": "a", "flares": "1", "cards": "0", "pick": "-1", "cell": "5"}
var _t := 0.0
var _pulled := false
var _forms_at := -1.0
var _clicked := false
var _flow: ControllerVisitFlow
var _cursor: ProbeCursor


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--locale="):
			TranslationServer.set_locale(v)
		elif a == "--motion=reduced":
			Settings.reduce_motion = true
		elif a.begins_with("--") and "=" in a:
			_arg[a.get_slice("=", 0).trim_prefix("--")] = v
	Save.enabled = false
	Settings.persist = false
	EventBus.reels_spun.connect(_on_spun)  # przed main.tscn – sonda dostaje payload przed UI
	add_child(MAIN.instantiate())
	_cursor = ProbeCursor.add_to(self, REST)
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
	if int(_arg["cards"]) > 0:
		Run.years_sys.circle = Run.years_sys.circle.merged({"shackle_choices": int(_arg["cards"])}, true)
	_flow = get_tree().root.find_child("ControllerVisitFlow", true, false) as ControllerVisitFlow
	_flow.fx.variant = StringName(str(_arg["variant"]))
	_flow.fx.flares = str(_arg["flares"]) != "0"
	for s: StringName in [&"alarm", &"hit", &"forms_due", &"gone"]:
		_flow.fx.connect(s, _mark.bind(s))
	_flow.fx.forms_due.connect(func() -> void: _forms_at = _t)
	_flow.fx.gone.connect(func() -> void:
		await get_tree().create_timer(END_S).timeout
		get_tree().quit())


func _process(delta: float) -> void:
	_t += delta
	if not _pulled and _t >= PULL_AT:
		_pulled = true
		print("probe: pull %s" % GameAPI.decide({"id": "pull_lever", "params": {}}).get("ok"))
	_point(delta)


## Kursor na kartkę `--pick`, potem klik.
func _point(delta: float) -> void:
	var pick := int(_arg["pick"])
	var c := _flow.choice() if _flow != null else null
	if c == null or pick < 0 or pick >= c.forms().size() or _forms_at < 0.0:
		return
	var due := _t - _forms_at
	if due < PICK_AFTER - 0.8 or _clicked:
		return
	var f := c.forms()[pick]
	var p := _cursor.toward(f.get_global_transform_with_canvas() * (f.size * Vector2(0.5, 0.6)), CURSOR_K, delta)
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	Input.parse_input_event(m)
	if due < PICK_AFTER:
		return
	_clicked = true
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = p
		e.global_position = p
		e.pressed = down
		Input.parse_input_event(e)


func _on_spun(p: Dictionary) -> void:
	var cell := int(_arg["cell"])
	var g: Array = GRID.duplicate()
	g[cell] = "controller"
	p.merge({"grid": g, "wins": [], "lines": [], "tier": 0, "bonus_triggered": false, "near_miss": {}}, true)
	Run.years_sys.visit.request.call_deferred([cell] as Array[int], int(p.get("spin_n", 1)))


func _mark(n: StringName) -> void:
	print("MARK %s %d" % [n, Engine.get_frames_drawn()])
