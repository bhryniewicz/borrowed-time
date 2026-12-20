# Sonda zakładki ALEMBIK (Grafik, 17.12.2026): prawdziwa gra (main.tscn), klik myszą w trzecią zakładkę → wybór
# Ocalonego → klik w pustą komorę (alembic_insert) → OTWÓRZ drugą komorę (alembic_buy_cauldron) → drugi Ocalony →
# warzenie przyspieszone (GameAPI.advance, tylko sonda) → ZBIERZ ×2 → Esc. Ocaleni na Progu podstawieni przez
# SurvivorSystem (tylko sonda, bez zapisu). Użycie: godot --path . res://tests/scenes/alembic_tab_probe.tscn \
#   --write-movie <out>.avi --fixed-fps 30 [-- --motion=reduced] [--locale=pl]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const WEIGHTS: Array[StringName] = [&"medium", &"light", &"heavy", &"light", &"medium"]

var _t := 0.0
var _steps: Array = []
var _panel: SidePanelJ4
var _ff := false


func _ready() -> void:
	(load("res://scripts/systems/tutorial_system.gd") as GDScript).set(&"modal_enabled", false)
	for a in OS.get_cmdline_user_args():
		if a == "--motion=reduced":
			Settings.reduce_motion = true
		elif a.begins_with("--locale="):
			TranslationServer.set_locale(a.get_slice("=", 1))
	Save.enabled = false
	Settings.persist = false
	Meta.tutorial_flags = {}
	add_child(MAIN.instantiate())
	_setup.call_deferred()
	_steps = [
		[1.0, "hover_tab"], [1.6, "click_tab"],
		[3.6, "click", "Cand_2"], [4.8, "click", "Chamber_0"],
		[6.2, "click", "Unlock_1"], [7.4, "click", "Cand_0"], [8.4, "click", "Chamber_1"],
		[9.8, "ff_on"], [13.8, "ff_off"],
		[14.8, "click", "Collect_0"], [16.4, "click", "Collect_1"],
		[18.8, "esc"], [20.0, "quit"],
	]


func _setup() -> void:
	GameAPI.start_life({"seed": 1})
	Run.sand_ticks = DB.balance.s_to_ticks(3600.0)
	Run.souls = 900
	var sv := Run.survivors
	for i in WEIGHTS.size():
		var s := sv.spawn_external(15 + 5 * i)
		s.weight = WEIGHTS[i]
		if i == 3:
			s.kind = SurvivorSystem.KIND_INNOCENT
		sv.cards.erase(s)
		s.state = SurvivorSystem.AT_THRESHOLD
		sv.threshold.append(s)


func _process(delta: float) -> void:
	_t += delta
	if _ff and Run.is_alive:
		GameAPI.advance(DB.balance.s_to_ticks(6.0))
	while not _steps.is_empty() and _t >= float(_steps[0][0]):
		_run(_steps.pop_front())


func _run(s: Array) -> void:
	if _panel == null:
		_panel = _find(get_tree().root)
	match str(s[1]):
		"hover_tab":
			_move(_tab_center())
		"click_tab":
			_move(_tab_center())
			_click(_tab_center())
		"click":
			var n := get_tree().root.find_child(str(s[2]), true, false) as Control
			if n != null:
				var at := n.get_global_rect().get_center()
				_move(at)
				_click(at)
			else:
				push_warning("alembic_tab_probe: brak %s" % s[2])
		"ff_on":
			_ff = true
		"ff_off":
			_ff = false
		"esc":
			var k := InputEventAction.new()
			k.action = &"ui_cancel"
			k.pressed = true
			Input.parse_input_event(k)
		"quit":
			get_tree().quit()


func _tab_center() -> Vector2:
	if _panel == null or _panel.tabs() == null or _panel.tabs().button(&"alembic") == null:
		return Vector2.ZERO
	var b := _panel.tabs().button(&"alembic")
	return b.get_global_transform_with_canvas() * (b.arch.get_center() + Vector2(0, 40))


func _move(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	Input.parse_input_event(m)


func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		Input.parse_input_event(e)


func _find(n: Node) -> SidePanelJ4:
	if n is SidePanelJ4:
		return n
	for c in n.get_children():
		var r := _find(c)
		if r != null:
			return r
	return null
