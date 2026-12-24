# MenuPlateScreen – wspólna podstawa prostych ekranów w stylu menu głównego (23.12.2026): ostrzeżenie 18+, twórcy,
# pytanie TAK / NIE. Tło biura (`office`) albo to, co jest pod spodem, przyciemnione; na nim płyta 1920×1080 na środku
# ekranu, bez okna i tabliczek. Wejście jak w Ustawieniach: zanik + zjazd; „Ogranicz ruch” – sam zanik.
# Klawiatura / pad odsłania fokus, mysz go chowa (MenuItemButton.track_device); fokus krąży tylko po `ring()`.
# Podklasa dokłada treść w `_build()` do `_plate`; po zmianie języka treść buduje się od nowa.
class_name MenuPlateScreen
extends Control

const DESIGN := ScreenFit.DESIGN

var office := false
var _dim: ColorRect
var _dim_a := MenuBits.DIM_ALPHA
var _plate: Control
var _stops: Array[Control] = []
var _t := 0.0  # wejście 0…1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if office:
		add_child(MenuBackdrop.new())
	_dim = MenuBits.dim(self)
	_plate = Control.new()
	_plate.name = "Plate"
	_plate.size = DESIGN
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plate)
	_build()
	resized.connect(_place)
	_place()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_rebuild.call_deferred()


func _rebuild() -> void:
	if is_inside_tree():
		UiBits.clear(_plate)
		_build()


## Treść ekranu – dzieci `_plate` w układzie 1920×1080.
func _build() -> void:
	pass


## Fokus chodzi w kółko po `stops` (wszystkie strzałki i Tab), startuje na `first`.
func ring(stops: Array[Control], first: Control) -> void:
	_stops = stops
	for i in stops.size():
		var s := stops[i]
		var prev := s.get_path_to(stops[posmod(i - 1, stops.size())])
		var next := s.get_path_to(stops[(i + 1) % stops.size()])
		s.focus_neighbor_left = prev
		s.focus_neighbor_top = prev
		s.focus_previous = prev
		s.focus_neighbor_right = next
		s.focus_neighbor_bottom = next
		s.focus_next = next
	first.grab_focus.call_deferred()


## Etykieta na środku płyty, od `y`, szeroka na `w`.
func _center(l: Control, y: float, w: float) -> void:
	l.position = Vector2(roundf((DESIGN.x - w) * 0.5), y)
	l.size.x = w
	_plate.add_child(l)


func _banner(key: String, y: float, scale_px := ScreenBannerCenter.SC) -> void:
	var b := ScreenBannerCenter.attach_center(_plate, key, scale_px)
	b.position = Vector2(roundf((DESIGN.x - b.size.x) * 0.5), y)


func _input(event: InputEvent) -> void:
	for a: StringName in [&"ui_left", &"ui_right"]:
		if event.is_action_pressed(a):
			MenuItemButton.by_keys = true
	if MenuItemButton.track_device(event, true):
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _t < 1.0:
		_t = minf(1.0, _t + delta / SettingsScreen.IN_S)
		_place()


func _place() -> void:
	var e := 1.0 - pow(1.0 - _t, 3.0)
	var drop := 0.0 if Settings.reduce_motion else roundf(MainMenuScreen.BTN_DROP * (1.0 - e))
	_dim.color.a = _dim_a * e
	_plate.position = ((size - DESIGN) * 0.5).floor() - Vector2(0, drop)
	_plate.modulate.a = e
