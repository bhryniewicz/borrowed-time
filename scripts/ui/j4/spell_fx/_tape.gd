# Taśma efektu zaklęcia (25.12.2026): jeden węzeł = jedno odtworzenie taśmy PNG wg wpisu `tapes.<faza>` z
# data/spell_fx/<id>.json. Tworzy ją tylko kontekst (_ctx.gd). Nearest, pozycje w całych pikselach, 1 px pliku = 1 px
# ekranu × scale. Sygnały: `hit` – klatka hit_frame, `arrived` – koniec lotu, `finished` – koniec (węzeł znika sam).
# „Ogranicz ruch”: stoi na klatce `still` przez STILL_S, lot od razu u celu; sygnały przychodzą jak zwykle.
extends Control

signal hit
signal arrived
signal finished

const STILL_S := 0.5
const SNAP := 2.0  # piksel grafik świata (taśmy mają klocki 2×2)

var texture: Texture2D
var frame_size := Vector2.ONE
var frames := 1
var cols := 0  # klatek w rzędzie (0 – wszystkie w jednym)
var fps := 12.0
var anchor := Vector2.ZERO
var hit_frame := 0
var still_frame := 0
var stretch := Vector2.ONE  # skala × (1 przy zwykłej taśmie; x ≠ 1 tylko łuk od–do)
var delay := 0.0
var loop_s := 0.0  # > 0 – pętla przez tyle sekund
var fly_from := Vector2.ZERO
var fly_to := Vector2.ZERO
var fly_mid := Vector2.ZERO
var fly_path: Curve2D  # tor z kilku łuków zamiast fly_mid (_lane.gd)
var fly_s := 0.0  # > 0 – lot od–do, taśma w pętli
var still := false
var follow := Callable()  # -> Vector2 (INF = stoi): idzie za celem, który maszeruje drogą

var _t := 0.0
var _hit_done := false
var _over := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	_t = -delay
	visible = false


## Długość bez opóźnienia (s).
func length_s() -> float:
	if fly_s > 0.0:
		return 0.0 if still else fly_s
	if still:
		return STILL_S
	return loop_s if loop_s > 0.0 else frames / maxf(fps, 1.0)


func frame() -> int:
	if still:
		return clampi(still_frame, 0, frames - 1)
	var f := int(maxf(_t, 0.0) * fps)
	return f % frames if loop_s > 0.0 or fly_s > 0.0 else mini(f, frames - 1)


func _process(delta: float) -> void:
	if _over:
		return
	_t += delta
	if _t < 0.0:
		return
	visible = texture != null
	if fly_s > 0.0:
		var u := 1.0 if still else clampf(_t / fly_s, 0.0, 1.0)
		var at := fly_from.lerp(fly_mid, u).lerp(fly_mid.lerp(fly_to, u), u)
		if fly_path != null:
			at = fly_path.sample_baked(u * fly_path.get_baked_length())
		position = at.snapped(Vector2.ONE * SNAP)
	elif follow.is_valid():
		var to: Vector2 = follow.call()
		if to.is_finite():
			position = to.snapped(Vector2.ONE * SNAP)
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
	if texture == null:
		return
	var per_row := cols if cols > 0 else frames
	var f := frame()
	var src := Rect2(Vector2(f % per_row, f / per_row) * frame_size, frame_size)
	draw_texture_rect_region(texture, Rect2(-anchor * stretch, frame_size * stretch), src)
