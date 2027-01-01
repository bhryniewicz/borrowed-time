# Portale na „Co dalej?” (RoomChoiceScreen): każda opcja następnego pokoju to jeden portal ilustracji autora. Warstwa
# nad tłem FullField – pola klikalne nad łukami i obraz tła z shaderem room_portals (mgła, poświata, wskazanie, wejście
# w portal). Który portal ma która opcja, mówi SLOTS; portale bez opcji są zgaszone. Barwa portalu nic nie znaczy.
# Liczby: `ui.room_portals`. „Ogranicz ruch”: mgła stoi, wskazanie od razu, bez wejścia w portal.
extends Control

signal pointed(option: int)  # −1: kursor zszedł z portalu
signal pressed(option: int)

const SHADER := preload("res://shaders/room_portals.gdshader")
const PATH := "ui.room_portals."
const ART := Vector2(1672, 941)
const SLOTS := {1: [1], 2: [0, 1], 3: [0, 1, 2]}
## Łuk z ościeżem (pole klikalne) i środek progu, w pikselach ilustracji.
const ARCH: Array[Rect2] = [Rect2(50, 90, 330, 530), Rect2(472, 212, 270, 458), Rect2(800, 292, 200, 398)]
const BASE: Array[Vector2] = [Vector2(215, 612), Vector2(607, 656), Vector2(912, 680)]
const HEART: Array[Vector2] = [Vector2(250, 560), Vector2(610, 620), Vector2(922, 650)]
const LOOK_Y := 0.62  # środek wejścia w portal: część wysokości łuku
const FLOOD_FROM := 0.35  # od tej części wejścia kadr zalewa barwa portalu

var _bg: TextureRect
var _mat := ShaderMaterial.new()
var _slots: Array = []
var _lit := Vector3.ZERO
var _dim := Vector3.ZERO
var _cursor := -1
var _t := 0.0


static func value(key: String) -> float:
	return float(DB.balance.get_value(PATH + key, 0.0))


func _init(bg: TextureRect) -> void:
	name = "Portals"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg = bg
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"mask", UiAssets.texture(&"room_choice_portals_mask"))
	_mat.set_shader_parameter(&"near_map", UiAssets.texture(&"room_choice_portals_near"))
	_mat.set_shader_parameter(&"art_px", ART)
	_mat.set_shader_parameter(&"heart", PackedVector2Array(HEART.map(func(p: Vector2) -> Vector2: return p / ART)))
	_bg.material = _mat


func open(options: int) -> void:
	_slots = SLOTS[clampi(options, 1, SLOTS.size())]
	_cursor = -1
	_lit = Vector3.ZERO
	_dim = Vector3.ZERO
	for g in get_children():
		g.queue_free()
	for i in _slots.size():
		add_child(_gate(i))
	var off := Vector3.ONE * value("off")
	for s: int in _slots:
		off[s] = 0.0
	_mat.set_shader_parameter(&"off", off)
	enter(-1, 0.0)
	place()
	advance(0.0)


func _gate(i: int) -> Control:
	var g := Control.new()
	g.name = "Gate_%d" % i
	g.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	g.mouse_entered.connect(func() -> void: pointed.emit(i))
	g.mouse_exited.connect(func() -> void:
		if _cursor == i:
			pointed.emit(-1))
	g.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			g.accept_event()
			pressed.emit(i))
	return g


func gates() -> Array:
	return get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())


## Portal opcji `i` (0 – lewy).
func slot(i: int) -> int:
	return _slots[i]


## Próg portalu opcji `i` na ekranie.
func base_of(i: int) -> Vector2:
	return _bg.position + BASE[_slots[i]] * _k()


func point(i: int) -> void:
	_cursor = i


## Pola klikalne nad łukami; tło może być szersze niż ekran.
func place() -> void:
	var list := gates()
	for i in list.size():
		var r := ARCH[_slots[i]]
		list[i].position = (_bg.position + r.position * _k()).round()
		list[i].size = (r.size * _k()).round()


func _k() -> float:
	return _bg.size.x / ART.x


func advance(delta: float) -> void:
	var still := Settings.reduce_motion
	_t += 0.0 if still else delta
	var step := 1.0 if still else 1.0 - exp(-delta * 3.0 / maxf(0.01, value("hover_s")))
	var beat := Vector3.ZERO
	for s in ARCH.size():
		var mine: bool = _cursor >= 0 and _slots[_cursor] == s
		_lit[s] = lerpf(_lit[s], float(mine), step)
		_dim[s] = lerpf(_dim[s], value("dim") if _cursor >= 0 and not mine else 0.0, step)
		if not still:  # wskazany pulsuje szybciej i mocniej
			beat[s] = value("pulse") * (sin(_t * TAU / value("pulse_s") + s * 2.1)
				+ _lit[s] * sin(_t * TAU / value("pulse_lit_s")))
	_mat.set_shader_parameter(&"clock", _t)
	_mat.set_shader_parameter(&"mist", value("mist"))
	_mat.set_shader_parameter(&"lit", _lit)
	_mat.set_shader_parameter(&"dim", _dim)
	_mat.set_shader_parameter(&"pulse", beat)


## Wejście w portal opcji `i`, `u` 0…1: przybliżenie i zalanie barwą portalu.
func enter(i: int, u: float) -> void:
	var pick := Vector3.ZERO
	if i >= 0:
		var r := ARCH[_slots[i]]
		pick[_slots[i]] = 1.0
		_mat.set_shader_parameter(&"focus", (r.position + r.size * Vector2(0.5, LOOK_Y)) / ART)
	_mat.set_shader_parameter(&"chosen", pick)
	_mat.set_shader_parameter(&"zoom", pow(maxf(1.0, value("zoom")), u * u))
	_mat.set_shader_parameter(&"flood", smoothstep(FLOOD_FROM, 1.0, u))
