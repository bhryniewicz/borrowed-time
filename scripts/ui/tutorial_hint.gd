# Podświetlenie celu samouczka (M12; mechaniki/14 §10.2, API §3.m12 `tutorial_hint {flag, target, ttl_s}`).
# Kwestię samouczka mówi demon na dolnym pasku (DemonSpeech – literka po literce, blipy); ten węzeł tylko
# obrysowuje wskazany element ramką `bone` 3 px (2 klatki: ramka przy krawędzi / o 3 px dalej, co 0,4 s – wzór
# „hint_pulse”; Animator może podmienić na taśmę). reduce_motion → ramka statyczna. Znika po `ttl_s`, po kliknięciu
# w cel albo przy następnej podpowiedzi. Mapowanie id → węzeł: elementy UI zapisują się do grupy `hint_<id>`
# (TutorialHint.tag). Brak węzła (ekran zamknięty / element jeszcze bez tagu) = nic się nie dzieje.
class_name TutorialHint
extends Control

const PULSE_S := 0.4
const PAD := 6
const W := 3

var _target: Node = null
var _left := 0.0
var _t := 0.0
var _frame := 0
var _bars: Array[ColorRect] = []


## Zapisuje węzeł jako cel podpowiedzi o id z tutorial.json (`hint_target`).
static func tag(n: Node, id: String) -> void:
	n.add_to_group(StringName("hint_" + id))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 4:
		var r := ColorRect.new()
		r.color = Pal.BONE
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		_bars.append(r)
	visible = false
	EventBus.tutorial_hint.connect(_on_hint)
	EventBus.life_started.connect(func(_p: Dictionary) -> void: _clear())
	# Menu (pauza/główne) i każda zmiana ekranu routera zasłaniają cel – podświetlenie znika.
	EventBus.menu_opened.connect(func(_p: Dictionary) -> void: _clear())
	EventBus.screen_changed.connect(func(_p: Dictionary) -> void: _clear())


func _on_hint(p: Dictionary) -> void:
	_clear()
	var id := str(p.get("target", ""))
	if id == "" or GameAPI.state == GameAPI.STATE_MENU:
		return
	for n: Node in get_tree().get_nodes_in_group(StringName("hint_" + id)):
		if n is CanvasItem and (n as CanvasItem).is_visible_in_tree():
			_target = n
			break
	if _target == null:
		return
	_left = float(p.get("ttl_s", 10.0))
	_t = 0.0
	_frame = 0
	if _target is Control:
		(_target as Control).gui_input.connect(_on_target_input)
	visible = true
	_place()


func _on_target_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed:
		_clear()


func _clear() -> void:
	if _target != null and is_instance_valid(_target) and _target is Control \
			and (_target as Control).gui_input.is_connected(_on_target_input):
		(_target as Control).gui_input.disconnect(_on_target_input)
	_target = null
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	if _target == null or not is_instance_valid(_target) or not (_target as CanvasItem).is_visible_in_tree():
		_clear()
		return
	_left -= delta
	if _left <= 0.0:
		_clear()
		return
	if Settings.reduce_motion:
		_frame = 0
	else:
		_t += delta
		if _t >= PULSE_S:
			_t -= PULSE_S
			_frame = 1 - _frame
	_place()


func _place() -> void:
	var r := _rect_of(_target)
	var pad := PAD + _frame * W
	r = r.grow(pad)
	r.position = r.position.floor()
	r.size = r.size.floor()
	_bars[0].position = r.position
	_bars[0].size = Vector2(r.size.x, W)
	_bars[1].position = Vector2(r.position.x, r.end.y - W)
	_bars[1].size = Vector2(r.size.x, W)
	_bars[2].position = r.position
	_bars[2].size = Vector2(W, r.size.y)
	_bars[3].position = Vector2(r.end.x - W, r.position.y)
	_bars[3].size = Vector2(W, r.size.y)


static func _rect_of(n: Node) -> Rect2:
	if n is Control:
		return (n as Control).get_global_rect()
	if n is Node2D:
		return Rect2((n as Node2D).global_position - Vector2(24, 24), Vector2(48, 48))
	return Rect2()
