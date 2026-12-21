# Sonda druków losu Ocalonego (Grafik, 21.12.2026): prawdziwa gra (main.tscn) w stanie do zrzutu / filmu.
# `--state=reel` – wybór z automatu (`survivor_pending` = 1), `card` – karta przy Maszynie, klik → druki,
# `cards` – same świstki przy Maszynach. `--hover=i` – najechany druk, `--pick=i` – klik druku po PICK_AT.
# `--lang=pl|en`, `--rm`, `--off` – brak wolnych komór (druk Alembiku niedostępny).
# Użycie: godot --path . res://tests/scenes/survivor_forms_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 14 -- --state=reel --lang=pl
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const OPEN_AT := 1.0
const PICK_AT := 2.6

var _state := "reel"
var _hover := -1
var _pick := -1
var _off := false
var _t := 0.0
var _done := 0


func _ready() -> void:
	var lang := "en"
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--state="):
			_state = v
		elif a.begins_with("--hover="):
			_hover = int(v)
		elif a.begins_with("--pick="):
			_pick = int(v)
		elif a.begins_with("--lang="):
			lang = v
		elif a == "--rm":
			Settings.reduce_motion = true
		elif a == "--off":
			_off = true
	(load("res://scripts/systems/tutorial_system.gd") as GDScript).set(&"modal_enabled", false)
	Save.enabled = false
	Settings.persist = false
	Meta.tutorial_flags = {}
	TranslationServer.set_locale(lang)
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 5, "overrides": {}})
	Run.souls = 400
	Run.blood = 900
	for def: StringName in [&"iron_maiden", &"key_chest"]:
		GameAPI.decide({"id": "build_machine", "params": {"machine": String(def)}})
	if _off:
		var s := Run.survivors.spawn_external(12)
		Run.survivors.decide(s.id, SurvivorSystem.CHOICE_ALEMBIC)
	if _state == "reel":
		Run.reels.survivor_pending = 1
		for c in find_children("ReelSurvivorChoice", "", true, false):
			(c as ReelSurvivorChoice)._refresh(true)
		return
	for i in mini(2, Run.machines.instances.size()):
		var m: MachineSystem.MachineInst = Run.machines.instances[i]
		var s := Run.survivors.spawn_external(12)
		s.weight = [&"light", &"heavy"][i % 2]
		s.machine = m.id
		s.state = SurvivorSystem.AT_CARD
		s.decide_total_ticks = DB.balance.s_to_ticks(30.0)
		s.decide_left_ticks = DB.balance.s_to_ticks(18.0 + 6.0 * i)


func _forms() -> SurvivorForms:
	for c in get_tree().root.find_children("*", "", true, false):
		if c is SurvivorForms and (c as SurvivorForms).state != SurvivorForms.St.HIDDEN:
			return c
	return null


func _process(delta: float) -> void:
	_t += delta
	for n in find_children("*", "Control", true, false):
		if n is TutorialHint:
			(n as CanvasItem).visible = false
	if _done == 0 and _t >= OPEN_AT:
		_done = 1
		if _state == "card":
			for c in get_tree().root.find_children("*", "", true, false):
				if c is SurvivorCard:
					_mouse((c as Control).get_global_transform_with_canvas() * Vector2(40, 40), true)
					break
	var f := _forms()
	if f == null or f.state != SurvivorForms.St.OPEN:
		return
	var at := _pick if _pick >= 0 and _t >= PICK_AT - 0.6 else _hover
	if at >= 0 and at < f.forms().size():
		var s := f.forms()[at]
		_mouse(s.get_global_transform_with_canvas() * (s.size * 0.5), false)
	if _pick >= 0 and _done == 1 and _t >= PICK_AT:
		_done = 2
		var s2 := f.forms()[_pick]
		_mouse(s2.get_global_transform_with_canvas() * (s2.size * 0.5), true)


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
