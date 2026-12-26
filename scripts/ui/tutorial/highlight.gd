# Wskazanie elementów gry: przyciemnienie reszty ekranu z wycięciami (shaders/tutorial_dim.gdshader), rogi ramki wokół
# każdego elementu i strzałka przy pierwszym. Nie łapie myszy – klik trafia w prawdziwy przycisk.
# „Ogranicz ruch”: ramka i strzałka stoją.
extends Control

const SHADER := preload("res://shaders/tutorial_dim.gdshader")
const MAX := 16  # MAX_HOLES shadera
const DIM_STOP := 0.6  # zegar stoi – reszta ekranu mocno przygaszona
const DIM_RUN := 0.26  # gra idzie dalej – ma być widoczna
const FADE_S := 0.2
const CORNER := 26.0
const PULSE_S := 0.9
const PULSE_PX := 5.0
const ARROW := Vector2(58, 52)  # długość, szerokość
const ARROW_GAP := 14.0
const SIDES: Array[Vector2] = [Vector2.LEFT, Vector2.DOWN, Vector2.UP, Vector2.RIGHT]

var rects: Array[Rect2] = []
var _dim: ColorRect
var _mat := ShaderMaterial.new()
var _marks: Control
var _a := 0.0
var _goal := 0.0
var _t := 0.0
var _side := Vector2.ZERO


func _init() -> void:
	name = "Highlight"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mat.shader = SHADER
	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.color = Color(Pal.VOID_DEEP, 0.0)
	_dim.material = _mat
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	_marks = Control.new()
	_marks.name = "Marks"
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_marks.draw.connect(_draw_marks)
	add_child(_marks)


## `block` – okno rozmowy; strzałka omija je i wskazane elementy.
func show_on(list: Array[Rect2], stops: bool, block: Array[Rect2]) -> void:
	var was := rects
	rects = list.slice(0, MAX)
	if rects.is_empty():
		clear()
		return
	if not visible or was.size() != rects.size():
		_t = 0.0
	visible = true
	_goal = DIM_STOP if stops else DIM_RUN
	var holes := PackedVector4Array()
	for r in rects:
		holes.append(Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
	holes.resize(MAX)
	_mat.set_shader_parameter(&"holes", holes)
	_mat.set_shader_parameter(&"hole_count", rects.size())
	_mat.set_shader_parameter(&"rect_size", size)
	_side = _free_side(block)


func clear() -> void:
	rects = []
	_goal = 0.0
	if Settings.reduce_motion:
		_a = 0.0
		visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_a = _goal if Settings.reduce_motion else move_toward(_a, _goal, delta / FADE_S * DIM_STOP)
	_dim.color.a = _a
	if _a <= 0.0 and _goal <= 0.0:
		visible = false
	_marks.queue_redraw()


## Z której strony pierwszego elementu jest miejsce na strzałkę.
func _free_side(block: Array[Rect2]) -> Vector2:
	for s in SIDES:
		var r := _arrow_box(rects[0], s)
		if Rect2(Vector2.ZERO, size).encloses(r) and not block.any(func(b: Rect2) -> bool: return b.intersects(r)) \
				and not rects.any(func(b: Rect2) -> bool: return b.intersects(r)):
			return s
	return Vector2.ZERO


static func _arrow_box(r: Rect2, side: Vector2) -> Rect2:
	var c := r.get_center() + side * (r.size * 0.5 + Vector2.ONE * (ARROW_GAP + ARROW.x * 0.5))
	var sz := ARROW if side.y == 0.0 else Vector2(ARROW.y, ARROW.x)
	return Rect2(c - sz * 0.5, sz)


func _draw_marks() -> void:
	if rects.is_empty():
		return
	var pulse := 0.0 if Settings.reduce_motion else roundf(PULSE_PX * (0.5 - 0.5 * cos(_t / PULSE_S * TAU)))
	for r in rects:
		_corners(r.grow(2.0 + pulse * 0.6))
	if _side != Vector2.ZERO:
		var box := _arrow_box(rects[0], _side)
		_arrow(box.get_center() + _side * pulse, -_side)


func _corners(r: Rect2) -> void:
	var n := minf(CORNER, minf(r.size.x, r.size.y) * 0.4)
	for it: Array in [[Pal.VOID_DEEP, 8.0, 2.0], [Pal.BONE, 4.0, 0.0]]:
		var w: float = it[1]
		var o: float = it[2]
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			var p := r.position + r.size * c
			var d := Vector2.ONE - c * 2.0
			var h := Rect2(p - d * 2.0 - Vector2(0, w * 0.5), Vector2.ZERO).expand(p + Vector2(d.x * (n + o), w * 0.5))
			var v := Rect2(p - d * 2.0 - Vector2(w * 0.5, 0), Vector2.ZERO).expand(p + Vector2(w * 0.5, d.y * (n + o)))
			_marks.draw_rect(h, it[0])
			_marks.draw_rect(v, it[0])


## Strzałka zwrócona w `dir`: dwa odcienie, ciemny obrys.
func _arrow(at: Vector2, dir: Vector2) -> void:
	var side := dir.orthogonal()
	var l := ARROW.x * 0.5
	var w := ARROW.y * 0.5
	var tip := at + dir * l
	var neck := at + dir * (l - w)
	var tail := at - dir * l
	var half := w * 0.38
	var shape := PackedVector2Array([tip, neck + side * w, neck + side * half, tail + side * half,
		tail - side * half, neck - side * half, neck - side * w])
	var line := shape.duplicate()
	line.append(tip)
	_marks.draw_polyline(line, Pal.VOID_DEEP, 9.0)
	_marks.draw_circle(tip, 4.0, Pal.VOID_DEEP)
	_marks.draw_colored_polygon(shape, Pal.BONE)
	var k := -1.0 if side.y < 0.0 or side.x < 0.0 else 1.0  # cień od dołu / z prawej
	_marks.draw_colored_polygon(PackedVector2Array([tip, neck + side * w * k, neck + side * half * k,
		tail + side * half * k, tail]), Pal.FLESH)
