# Prowadząca z Kadr w oknie rozmowy: malowana postać w kapturze (art/v3/tut_hr3), taśma 4 klatek – mówienie to
# przechył kaptura. Ten sam obraz w kafelku dzwonka i w kamerce w rogu (`tut_hr_cam`), większy w oknie rozmowy
# (`tut_hr_call`). „Ogranicz ruch”: klatka 0.
extends Control

const ART := preload("res://scripts/ui/tutorial/tut_art.gd")
const MASK := preload("res://shaders/tutorial_mask.gdshader")
const CAM := &"tut_hr_cam"
const FPS := 7.0
const ORDER: Array[int] = [0, 1, 3, 1, 0, 2, 0, 1, 2]

var talking := false:
	set(v):
		if v != talking:
			talking = v
			_t = 0.0
			queue_redraw()
var _tape := CAM
var _t := 0.0


## `mask` – kształt okienka (alfa grafiki), "" = prostokąt pod ramą.
func _init(r: Rect2, tape := CAM, mask := &"") -> void:
	name = "Portrait"
	position = r.position
	size = r.size
	_tape = tape
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if mask != &"":
		var m := ShaderMaterial.new()
		m.shader = MASK
		m.set_shader_parameter(&"mask", UiAssets.texture(mask))
		material = m


func _process(delta: float) -> void:
	if talking and not Settings.reduce_motion:
		var was := int(_t * FPS)
		_t += delta
		if int(_t * FPS) != was:
			queue_redraw()


func _draw() -> void:
	var move := talking and not Settings.reduce_motion
	var i := ORDER[int(_t * FPS) % ORDER.size()] if move else 0
	draw_texture_rect(ART.shot(_tape, i, Vector2i(size), material != null), Rect2(Vector2.ZERO, size), false)
