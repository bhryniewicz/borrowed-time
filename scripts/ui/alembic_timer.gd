# AlembicTimer – czas warzenia wbudowany w komorę Alembiku (autor 23.12.2026: „timer wpasować w layout”; dwie
# propozycje, przełącznik `look`, sonda `--timer=a|b`):
#  - `a` – kamienny próg wnęki, na którym stoi naczynie, z okienkiem zegara jak zegar pod automatem w prawym panelu
#          (`still_sill`); próg jest zawsze, gotowe naczynie = okienko świeci zielenią bez napisu,
#  - `b` – tor z kostek wokół wnęki zapala się od lewego dołu po łuku do prawego dołu; dokładny czas mały, w rogu ramy.
# Gotowa komora nie ma żadnego napisu. Dostaje gotowe dane, nic nie liczy. Tokeny, siatka 3 px.
class_name AlembicTimer
extends Control

const LOOK := &"a"  # wariant w grze
const G := 3.0
# a – próg
const SILL := Vector2(240, 54)
const SILL_UP := 6.0  # tyle próg nachodzi na dół wnęki (naczynie stoi na blacie)
const WINDOW := Rect2(54, 6, 132, 45)  # okienko zegara w progu
const WINDOW_PAD := 9.0
const TIME_DY := -1.0
# b – tor
const RING := Rect2(5, 2, -10, -5)  # odsunięcie toru od pola komory: x, y, zmiana szerokości i wysokości
const BLOCK := Vector2(12, 6)  # długość i grubość kostki
const GAP := 3.0
const CORNER := 27.0  # ścięty róg łuku
const TAG := Vector2(66, 27)

static var look: StringName = LOOK

var _state := ""
var _progress := 0.0
var _pulse := 1.0
var _time: Label
var _blocks: Array[Rect2] = []


func setup(slot_size: Vector2) -> void:
	name = "Timer"
	size = slot_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_time = UiBits.label("", &"LabelTitle" if look == &"a" else &"LabelLabel", Pal.BONE)
	_time.name = "Time"
	_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_time.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_time)
	if look == &"a":
		var sill := UiAssets.sprite(&"alembic_still_sill")
		sill.position = _sill_at()
		sill.show_behind_parent = true
		add_child(sill)
		_time.position = _sill_at() + WINDOW.position + Vector2(0, TIME_DY)
		_time.size = WINDOW.size
	else:
		_blocks = _ring(Rect2(RING.position, size + RING.size))
		_time.position = _tag_rect().position
		_time.size = TAG


func _sill_at() -> Vector2:
	return Vector2(roundf((size.x - SILL.x) * 0.5), size.y - SILL_UP)


func _tag_rect() -> Rect2:
	return Rect2(Vector2(size.x - TAG.x + 6.0, size.y - TAG.y + 12.0).round(), TAG)


## Kostki toru: lewy bok od dołu, łuk, prawy bok w dół.
static func _ring(r: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var step := BLOCK.x + GAP
	var side := int((r.size.y - CORNER) / step)
	for i in side:
		out.append(Rect2(r.position.x, r.end.y - step * float(i + 1) + GAP, BLOCK.y, BLOCK.x))
	out.append(Rect2(r.position + Vector2(9, 15), Vector2(9, 9)))
	out.append(Rect2(r.position + Vector2(18, 6), Vector2(9, 9)))
	var top := int((r.size.x - CORNER * 2.0 - GAP) / step)
	var x0 := r.position.x + (r.size.x - float(top) * step + GAP) * 0.5
	for i in top:
		out.append(Rect2(roundf(x0 + step * i), r.position.y, BLOCK.x, BLOCK.y))
	out.append(Rect2(Vector2(r.end.x - 27, r.position.y + 6), Vector2(9, 9)))
	out.append(Rect2(Vector2(r.end.x - 18, r.position.y + 15), Vector2(9, 9)))
	for i in side:
		out.append(Rect2(r.end.x - BLOCK.y, r.end.y - step * float(side - i) + GAP, BLOCK.y, BLOCK.x))
	return out


func sync(state: String, progress: float, text: String) -> void:
	_time.text = text if state == "brewing" else ""
	if state == _state and is_equal_approx(progress, _progress):
		return
	_state = state
	_progress = progress
	queue_redraw()


## Oddech gotowej komory 0…1 (skokowo – klatka zmienia się tylko z poziomem).
func pulse(k: float) -> void:
	var s := snappedf(k, 0.25)
	if _state == "ready" and s != _pulse:
		queue_redraw()
	_pulse = s


func _draw() -> void:
	if look == &"a":
		_draw_window()
	else:
		_draw_ring()


## Okienko progu: warzy – jasny pasek dna rośnie z postępem; gotowe – całe świeci płynem (bez napisu).
func _draw_window() -> void:
	var r := WINDOW.grow(-WINDOW_PAD)
	r.position += _sill_at()
	if _state == "brewing":
		var w := snappedf(r.size.x * _progress, G)
		draw_rect(Rect2(r.position.x, r.end.y, r.size.x, G), Pal.PANEL)
		draw_rect(Rect2(r.position.x, r.end.y, w, G), Pal.GRACE)
	elif _state == "ready":
		draw_rect(r, Pal.GRACE_DARK)
		var h := G * (2.0 + roundf(_pulse * 4.0))
		draw_rect(Rect2(r.position.x, r.end.y - h, r.size.x, h), Pal.GRACE)
		draw_rect(Rect2(r.position.x, r.end.y - h, r.size.x, G), Pal.BONE if _pulse >= 0.75 else Pal.GRACE)


func _draw_ring() -> void:
	if _state != "brewing" and _state != "ready":
		return
	var lit := _blocks.size() if _state == "ready" else int(float(_blocks.size()) * _progress)
	for i in _blocks.size():
		var b := _blocks[i]
		draw_rect(b.grow(G), Pal.VOID)
	for i in _blocks.size():
		var b := _blocks[i]
		var on := i < lit
		draw_rect(b, Pal.GRACE_DARK if on else Pal.PANEL)
		var hot := (_state == "ready" and _pulse >= 0.5) or (on and i == lit - 1)
		if on and (hot or _state == "brewing"):
			draw_rect(Rect2(b.position, b.size - Vector2(G, 0) if b.size.x <= b.size.y else b.size - Vector2(0, G)),
				Pal.BONE if hot and _state == "brewing" else Pal.GRACE)
	if _state == "brewing":
		var t := _tag_rect()
		draw_rect(t, Pal.VOID)
		draw_rect(t.grow(-G), Pal.PANEL)
		draw_rect(t.grow(-G * 2.0), Pal.VOID_DEEP)
