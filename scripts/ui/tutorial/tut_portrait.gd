# Portret pani z Kadr w oknie rozmowy: mina i mówienie. Taśma mówienia ma twarz spokojną, więc przy minach `impatient`
# i `scared` zamiast ust porusza się cały kadr (o 1–2 px). „Ogranicz ruch”: sama mina.
extends Control

const ART := preload("res://scripts/ui/tutorial/tut_art.gd")
const MASK := preload("res://shaders/tutorial_mask.gdshader")
const FPS := 9.0
const ORDER: Array[int] = [0, 1, 2, 1, 3, 1, 2, 3]
const TALKERS: Array[String] = ["neutral", "smile"]
const BOB: Array[float] = [0.0, -1.0, -2.0, -1.0]

var mood := "neutral":
	set(v):
		mood = v
		queue_redraw()
var talking := false:
	set(v):
		if v != talking:
			talking = v
			_t = 0.0
			queue_redraw()
var head := false  # tylko twarz (kwadratowe pole)
var _t := 0.0


## `mask` – kształt okienka (alfa grafiki), "" = prostokąt pod ramą.
func _init(r := Rect2(0, 0, 640, 480), only_head := false, mask := &"") -> void:
	name = "Portrait"
	position = r.position
	size = r.size
	head = only_head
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
	var px := Vector2i(size)
	var move := talking and not Settings.reduce_motion
	var i := int(_t * FPS)
	if move and mood in TALKERS:
		draw_texture(ART.face(mood, px, ORDER[i % ORDER.size()], head), Vector2.ZERO)
		return
	var dy := BOB[i % BOB.size()] if move else 0.0
	var tex := ART.face(mood, px, -1, head)
	draw_texture_rect(tex, Rect2(0, dy, size.x, size.y + 2.0), false)
