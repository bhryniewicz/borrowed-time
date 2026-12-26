# Taśma efektu umiejętności pułapki: jeden węzeł = jedno odtworzenie poziomej taśmy PNG (wpis `tapes.<nazwa>` z
# data/trap_ability_fx/<trap_id>.json). Tworzy ją kontekst (_ctx.gd). Pozycje w całych pikselach.
# Sygnały: `hit` – klatka hit_frame, `arrived` – koniec lotu, `finished` – koniec (węzeł znika sam).
# „Ogranicz ruch”: stoi na klatce `still` (pojedyncza przez STILL_S, pętla tyle co zwykle), lot od razu u celu.
extends Control

signal hit
signal arrived
signal finished

const STILL_S := 0.5
const SNAP := 2.0  # piksel grafik świata (pułapki i taśmy mają klocki 2×2)

var texture: Texture2D
var frame_size := Vector2.ONE
var frames := 1
var fps := 12.0
var anchor := Vector2.ZERO
var hit_frame := 0
var still_frame := 0
var stretch := Vector2.ONE  # x ≠ y tylko w span()
var delay := 0.0
var loop := false
var loop_s := INF  # długość pętli
var hold := false  # po ostatniej klatce stoi, aż ktoś ją zdejmie
var backward := false
var fly_from := Vector2.ZERO
var fly_to := Vector2.ZERO
var fly_mid := Vector2.ZERO
var fly_s := 0.0  # > 0 – lot od–do, taśma w pętli
var still := false

var _t := 0.0
var _hit_done := false
var _over := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_t = -delay
	visible = false


## Długość bez opóźnienia (s).
func length_s() -> float:
	if fly_s > 0.0:
		return 0.0 if still else fly_s
	if hold:
		return INF
	if loop:
		return loop_s
	return STILL_S if still else frames / maxf(fps, 1.0)


func frame() -> int:
	if still:
		return clampi(still_frame, 0, frames - 1)
	var f := int(maxf(_t, 0.0) * fps)
	f = f % frames if loop or fly_s > 0.0 else mini(f, frames - 1)
	return frames - 1 - f if backward else f


func _process(delta: float) -> void:
	if _over:
		return
	_t += delta
	if _t < 0.0:
		return
	visible = texture != null
	if fly_s > 0.0:
		var u := 1.0 if still else clampf(_t / fly_s, 0.0, 1.0)
		position = fly_from.lerp(fly_mid, u).lerp(fly_mid.lerp(fly_to, u), u).snapped(Vector2.ONE * SNAP)
	queue_redraw()
	if not _hit_done and (still or _t * fps >= hit_frame):
		_hit_done = true
		hit.emit()
	if _t >= length_s():
		_over = true
		if fly_s > 0.0:
			arrived.emit()
		finished.emit()
		queue_free()


func _draw() -> void:
	if texture != null:
		draw_texture_rect_region(texture, Rect2(-anchor * stretch, frame_size * stretch),
			Rect2(Vector2(frame() * frame_size.x, 0), frame_size))
