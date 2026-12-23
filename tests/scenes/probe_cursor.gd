# Kursor do filmów sond (--write-movie nie nagrywa systemowego): strzałka nad wszystkim, stoi w miejscu myszy z
# wysyłanych zdarzeń.
class_name ProbeCursor
extends CanvasLayer

const LAYER := 120
const PTS: Array[Vector2] = [Vector2(0, 0), Vector2(0, 30), Vector2(8, 23), Vector2(13, 34), Vector2(18, 32),
	Vector2(13, 21), Vector2(23, 21)]

var _arrow := Node2D.new()


static func add_to(parent: Node, at: Vector2) -> ProbeCursor:
	var c := ProbeCursor.new()
	c.layer = LAYER
	c._arrow.position = at
	c._arrow.draw.connect(c._draw_arrow)
	c.add_child(c._arrow)
	parent.add_child(c)
	return c


func at() -> Vector2:
	return _arrow.position


func _draw_arrow() -> void:
	var pts := PackedVector2Array(PTS)
	_arrow.draw_colored_polygon(Geometry2D.offset_polygon(pts, 3.0)[0], Pal.INK)
	_arrow.draw_colored_polygon(pts, Pal.BONE)


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_arrow.position = (e as InputEventMouseMotion).position


## Punkt w stronę `target` – płynna jazda.
func toward(target: Vector2, k: float, delta: float) -> Vector2:
	return _arrow.position.lerp(target, 1.0 - exp(-k * delta))
