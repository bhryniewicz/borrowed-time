# Wbicie wykutego pierścienia w ścianę Piwnicy (Z08, D207; zdarzenie `ring_forged {index}`) – PLACEHOLDER kodem do
# czasu taśmy Animatora `cellar_ring_forge_sparks` (wpis `missing` w data/assets.json, prośba Q-282): pierścień
# opada skokami (−18, −8, 0 px) i 8 iskier (`bone` / `flesh`, 4×4) rozlatuje się w 6 klatkach co 0,05 s. Ruch tylko
# klatkami, całe piksele; „Ogranicz ruch” – bez efektu (pierścień od razu na miejscu). Gdy taśma będzie w manifeście –
# gra ją zamiast iskier (UiAnim). Nic nie liczy.
class_name RingForgeFx
extends Control

const TAPE := &"cellar_ring_forge_sparks"
const STEP_S := 0.05
const FRAMES := 6
const DROP: Array[int] = [-18, -8, 0]
const SPARK := 4
const DIRS: Array[Vector2] = [Vector2(-1, -1), Vector2(0, -1.3), Vector2(1, -1), Vector2(1.3, 0),
	Vector2(1, 1), Vector2(0, 1.2), Vector2(-1, 1), Vector2(-1.3, 0)]

var ring: CanvasItem = null  # sprite pierścienia (opada skokami)
var _ring_y := 0.0
var _i := 0
var _t := 0.0


## Start w punkcie `at` (środek pierścienia, układ rodzica). Zwraca false przy „Ogranicz ruch”.
func start(at: Vector2, ring_node: CanvasItem) -> bool:
	if Settings.reduce_motion:
		queue_free()
		return false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = at.round()
	ring = ring_node
	if ring is Control:
		_ring_y = (ring as Control).position.y
		(ring as Control).position.y = _ring_y + DROP[0]
	if UiAssets.has(TAPE) and UiAssets.sprite_frames(TAPE) != null:
		var r := TextureRect.new()
		var anim := UiAnim.new(r)
		r.add_child(anim)
		add_child(r)
		if UiAssets.show_in(r, anim, TAPE, UiAssets.anim_box(TAPE, 1, 1.0)):
			r.position = (-r.size * 0.5).round()
	return true


func _process(delta: float) -> void:
	_t += delta
	if _t < STEP_S:
		return
	_t = 0.0
	_i += 1
	if ring != null and is_instance_valid(ring) and ring is Control:
		(ring as Control).position.y = _ring_y + DROP[mini(_i, DROP.size() - 1)]
	if _i >= FRAMES:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if get_child_count() > 0:
		return  # taśma Animatora zamiast iskier
	var r := 6.0 + _i * 7.0
	for k in DIRS.size():
		var p := (DIRS[k] * r).round() - Vector2(SPARK, SPARK) * 0.5
		draw_rect(Rect2(p, Vector2(SPARK, SPARK)), Pal.BONE if (k + _i) % 2 == 0 else Pal.FLESH)
