# AlembicTimer – czas warzenia wokół komory Alembiku (wybór autora 24.12.2026): gładka linia biegnie dookoła wnęki – od
# lewego dołu, po łuku, do prawego dołu – i zapala się zielenią wraz z postępem; dokładny czas w tabliczce w prawym
# dolnym rogu. Gotowe naczynie: cała linia świeci i spokojnie oddycha, tabliczka zostaje z boku, zalana płynem, bez
# napisu. Dostaje gotowe dane, nic nie liczy. Linia jest efektem świata (antyaliasing), kolory tylko z tokenów.
class_name AlembicTimer
extends Control

const G := 3.0
const RING := Rect2(8, 5, -16, -8)  # odsunięcie linii od pola komory: x, y, zmiana szerokości i wysokości
const ROUND := 30.0  # promień łuku wnęki
const ARC_STEPS := 12
const LINE := 5.0
const EDGE := 11.0  # ciemne podłoże linii – czytelna na jasnym kamieniu
const HALO := 13.0  # poświata zapalonej części
const HALO_A := Vector2(0.25, 0.65)  # gotowa: najsłabsza i najsilniejsza w oddechu
const TAG := Vector2(90, 39)
const TAG_OUT := Vector2(12, 15)  # tyle tabliczka wystaje poza prawy dolny róg komory

var _state := ""
var _progress := 0.0
var _pulse := 1.0
var _time: Label
var _path := PackedVector2Array()
var _len := 0.0


func setup(slot_size: Vector2) -> void:
	name = "Timer"
	size = slot_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_path = _arch(Rect2(RING.position, size + RING.size))
	for i in range(1, _path.size()):
		_len += _path[i].distance_to(_path[i - 1])
	_time = UiBits.label("", &"LabelTitle", Pal.BONE)
	_time.name = "Time"
	_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_time.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_time.position = _tag_rect().position
	_time.size = TAG
	add_child(_time)


func _tag_rect() -> Rect2:
	return Rect2((size - TAG + TAG_OUT).round(), TAG)


## Obrys wnęki: lewy bok od dołu, łuki rogów, prawy bok w dół.
static func _arch(r: Rect2) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(r.position.x, r.end.y)])
	for side in 2:
		var c := Vector2(r.position.x + ROUND if side == 0 else r.end.x - ROUND, r.position.y + ROUND)
		for i in ARC_STEPS + 1:
			out.append(c + Vector2.from_angle(PI + PI * 0.5 * (side + float(i) / ARC_STEPS)) * ROUND)
	out.append(r.end)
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


func sync(state: String, progress: float, text: String) -> void:
	_time.text = text if state == "brewing" else ""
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
	_draw_tag(ready_now)


func _draw_tag(full: bool) -> void:
	var t := _tag_rect()
	draw_rect(t, Pal.VOID)
	draw_rect(t.grow(-G), Pal.GRACE_DARK if full else Pal.PANEL)
	draw_rect(t.grow(-G * 2.0), Pal.VOID_DEEP)
	if full:
		draw_rect(t.grow(-G * 3.0), Pal.GRACE_DARK.lerp(Pal.GRACE, _pulse))
