# Podświetlenie celu samouczka (M12; mechaniki/14 §10.2, API §3.m12 `tutorial_hint {flag, target, ttl_s}`).
# Kwestię samouczka mówi demon na dolnym pasku (DemonSpeech – literka po literce, blipy); ten węzeł tylko
# obrysowuje wskazany element ramką `bone` 3 px (2 klatki: ramka przy krawędzi / o 3 px dalej, co 0,4 s – wzór
# „hint_pulse”; Animator może podmienić na taśmę). reduce_motion → ramka statyczna. Znika po `ttl_s`, po kliknięciu
# w cel albo przy następnej podpowiedzi. Mapowanie id → węzeł: elementy UI zapisują się do grupy `hint_<id>`
# (TutorialHint.tag). Brak węzła (ekran zamknięty / element jeszcze bez tagu) = nic się nie dzieje.
# Cel przykryty otwartą nakładką/ekranem (np. podpowiedź `screen: any` z celem w Piwnicy, gdy otwarty Warsztat) –
# ramka się nie rysuje; podpowiedź czeka do zamknięcia nakładki (`screen_closed`) i wtedy pokazuje się z resztą ttl.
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
var _pending: Dictionary = {}  # podpowiedź odłożona, bo cel był przykryty nakładką
var _tab_open := false  # zakładka panelu (PanelTabs) nie emituje screen_opened – odczyt co klatkę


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
	EventBus.life_started.connect(func(_p: Dictionary) -> void:
		_pending = {}
		_clear())
	# Menu (pauza/główne) i każda zmiana ekranu routera zasłaniają cel – podświetlenie znika.
	EventBus.menu_opened.connect(func(_p: Dictionary) -> void: _clear())
	EventBus.screen_changed.connect(func(_p: Dictionary) -> void: _clear())
	# Nakładki pola gry (Lada, Warsztat, Zaplecze…): otwarta – ramka nad przykrytym celem znika (podpowiedź czeka);
	# zamknięta – odłożona podpowiedź wraca.
	EventBus.screen_opened.connect(func(_p: Dictionary) -> void: _recheck.call_deferred())
	EventBus.screen_closed.connect(func(_p: Dictionary) -> void: _retry_pending.call_deferred())


func _on_hint(p: Dictionary) -> void:
	_clear()
	_pending = {}
	var id := str(p.get("target", ""))
	if id == "" or GameAPI.state == GameAPI.STATE_MENU:
		return
	var covered: Node = null
	for n: Node in get_tree().get_nodes_in_group(StringName("hint_" + id)):
		if n is CanvasItem and (n as CanvasItem).is_visible_in_tree():
			if _is_covered(n):
				covered = n
				continue
			_target = n
			break
	if _target == null:
		if covered != null:  # cel jest, ale pod nakładką – odłóż do jej zamknięcia
			_pending = p.duplicate()
		return
	_left = float(p.get("ttl_s", 10.0))
	_t = 0.0
	_frame = 0
	if _target is Control:
		(_target as Control).gui_input.connect(_on_target_input)
	visible = true
	_place()


## Cel przykryty otwartym ekranem-nakładką: widoczny korzeń sceny z `scenes/screens/`, który nie jest przodkiem celu,
## a jego rysowany obszar (`_drawn_rect`) obejmuje środek celu. Tylko odczyt drzewa węzłów – nic nie liczy.
func _is_covered(n: Node) -> bool:
	if Run.screen() == &"" and GameAPI.overlay() == &"" and not PanelTabs.is_open():
		return false
	var c := _rect_of(n).get_center()
	for root: Control in _screen_roots(get_tree().root, []):
		if root.is_ancestor_of(n) or not root.is_visible_in_tree() or root.is_queued_for_deletion():
			continue
		if _drawn_rect(root).has_point(c):
			return true
	return false


## Obszar rysowany przez ekran: jego prostokąt i bezpośrednich dzieci, także z własnej CanvasLayer (np. Budowa ma
## korzeń 1532×968 pola gry, a treść pełnoekranową na warstwie 2).
static func _drawn_rect(root: Control) -> Rect2:
	var r := root.get_global_rect()
	var kids: Array[Node] = root.get_children()
	for ch: Node in root.get_children():
		if ch is CanvasLayer and (ch as CanvasLayer).visible:  # ekran na własnej warstwie (Budowa: layer 2)
			kids.append_array(ch.get_children())
	for ch: Node in kids:
		if ch is Control and (ch as Control).visible:
			var cr := (ch as Control).get_global_rect()
			if cr.has_area():
				r = r.merge(cr)
	return r


static func _screen_roots(n: Node, out: Array) -> Array:
	for ch: Node in n.get_children():
		if ch is Control and ch.scene_file_path.begins_with("res://scenes/screens/"):
			out.append(ch)
		else:
			_screen_roots(ch, out)
	return out


func _recheck() -> void:
	if _target == null or not is_instance_valid(_target) or not _is_covered(_target):
		return
	_pending = {"target": _target_id(), "ttl_s": _left, "flag": ""}
	_clear()


func _retry_pending() -> void:
	if _pending.is_empty():
		return
	_on_hint(_pending.duplicate())


func _target_id() -> String:
	for g: StringName in _target.get_groups():
		if String(g).begins_with("hint_"):
			return String(g).substr(5)
	return ""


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
	var tab := PanelTabs.is_open()
	if tab != _tab_open:  # zakładka SHOP/SOON otwarta → ramka chowa się (czeka); zamknięta → wraca
		_tab_open = tab
		if tab:
			_recheck()
		else:
			_retry_pending.call_deferred()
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
