# AlembicTimer – czas warzenia przy naczyniu Alembiku (linia: wybór autora 24.12.2026; od 02.01.2027, gdy nie ma już
# wnęk w ladzie, leży na kamieniu): gładki łuk wokół podstawy, od lewej przez przód do prawej, zapala się zielenią
# wraz z postępem. Gotowe naczynie: cała linia świeci i spokojnie oddycha. Czasu liczbą nie ma (autor 24.12.2026: linia
# i poziom płynu wystarczą). Dostaje gotowe dane, nic nie liczy. Linia jest efektem świata (antyaliasing), kolory tylko
# z tokenów.
class_name AlembicTimer
extends Control

const ARC := Vector2(114, 25)  # półosie łuku na kamieniu
const LIFT := 11.0  # środek łuku nad dolną krawędzią podstawy
const BACK := 0.07  # o tyle obrotu łuk zachodzi za naczynie z każdej strony
const ARC_STEPS := 48
const LINE := 7.0
const EDGE := 12.0  # ciemne podłoże linii – czytelna na kamieniu
const HALO := 17.0  # poświata zapalonej części
const HALO_A := Vector2(0.25, 0.65)  # gotowa: najsłabsza i najsilniejsza w oddechu

var _state := ""
var _progress := 0.0
var _pulse := 1.0
var _path := PackedVector2Array()
var _len := 0.0


## `foot` – środek podstawy naczynia w polu komory.
func setup(foot: Vector2) -> void:
	name = "Timer"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_path = _arc(foot - Vector2(0, LIFT))
	for i in range(1, _path.size()):
		_len += _path[i].distance_to(_path[i - 1])


## Przednia część elipsy wokół `c`: od lewej, przodem, do prawej.
static func _arc(c: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in ARC_STEPS + 1:
		out.append(c + Vector2.from_angle(lerpf(PI + TAU * BACK, -TAU * BACK, float(i) / ARC_STEPS)) * ARC)
	return out


## Początek obrysu długości `k` (0…1) całości.
func _part(k: float) -> PackedVector2Array:
	var left := _len * clampf(k, 0.0, 1.0)
	var out := PackedVector2Array([_path[0]])
	for i in range(1, _path.size()):
		var d := _path[i].distance_to(_path[i - 1])
		if d >= left:
			out.append(_path[i - 1].lerp(_path[i], left / d))
			break
		out.append(_path[i])
		left -= d
	return out


func sync(state: String, progress: float) -> void:
	if state == _state and is_equal_approx(progress, _progress):
		return
	_state = state
	_progress = progress
	queue_redraw()


## Oddech gotowej komory 0…1.
func pulse(k: float) -> void:
	if _state == "ready" and not is_equal_approx(k, _pulse):
		queue_redraw()
	_pulse = k


func _draw() -> void:
	var ready_now := _state == "ready"
	if not ready_now and _state != "brewing":
		return
	draw_polyline(_path, Pal.VOID, EDGE, true)
	draw_polyline(_path, Pal.PANEL, LINE, true)
	if ready_now or _progress * _len > 1.0:
		var lit := _path if ready_now else _part(_progress)
		draw_polyline(lit, Color(Pal.GRACE_DARK, lerpf(HALO_A.x, HALO_A.y, _pulse) if ready_now else HALO_A.x), HALO, true)
		draw_polyline(lit, Pal.GRACE_DARK.lerp(Pal.GRACE, 0.5 + 0.5 * _pulse) if ready_now else Pal.GRACE, LINE, true)
		if not ready_now:  # czoło linii
			draw_circle(lit[lit.size() - 1], LINE * 0.8, Pal.BONE, true, -1.0, true)
