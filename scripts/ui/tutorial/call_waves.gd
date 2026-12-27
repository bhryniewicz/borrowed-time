# Fale dzwonka rozchodzące się od portretu dzwoniącej (samouczek, 27.12.2026). `pose(k)` – faza 0..1 jednego dzwonka,
# < 0 = „Ogranicz ruch”: jeden stały okrąg. Tylko wygląd.
extends Control

const COUNT := 3
const GAP := 0.16  # odstęp fal w fazie
const LIFE := 0.55
const REACH := 84.0
const WIDTH := 6.0
const STILL := 14.0
const SEGMENTS := 96

var _at := Vector2.ZERO
var _r := 0.0
var _k := 1.0


func _init(center: Vector2, radius: float) -> void:
	name = "Waves"
	_at = center
	_r = radius - 14.0  # start pod kamiennym okręgiem
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func pose(k: float) -> void:
	if k != _k:
		_k = k
		queue_redraw()


func _draw() -> void:
	if _k < 0.0:
		draw_arc(_at, _r + STILL, 0.0, TAU, SEGMENTS, Color(Pal.BONE, 0.5), WIDTH * 0.5, true)
		return
	for i in COUNT:
		var p := (_k - GAP * i) / LIFE
		if p <= 0.0 or p >= 1.0:
			continue
		var e := 1.0 - (1.0 - p) * (1.0 - p)
		draw_arc(_at, _r + REACH * e, 0.0, TAU, SEGMENTS, Color(Pal.BONE, 0.55 * (1.0 - p)), WIDTH * (1.0 - 0.6 * p), true)
