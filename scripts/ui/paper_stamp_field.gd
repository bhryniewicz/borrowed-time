# Pole na pieczątkę na drukach firmy: kreskowany obrys, puste miejsce i odcisk, który w nim zostaje (`imprint`). Klik
# i klawisze jak w PaperChoice; najechanie / fokus – grubsze kreski i lekki tusz.
# Używają: druk K-1 (tutorial/stamp_field.gd – z napisem) i pola ze znakiem (paper_sign_field.gd).
extends PaperChoice

const DASH := Vector2(16, 10)  # kreska, przerwa
const LINE_W := 3.0
const LINE_LIT := 5.0
const TINT := 0.12
const TILT := -4.0

var imprint: TextureRect
var _spent_a := 1.0  # krycie kresek


## Miejsce na odcisk (w polu).
func stamp_room() -> Rect2:
	return Rect2(Vector2.ZERO, size)


## Odcisk, który spadnie na pole – zawsze jeden, nowy zastępuje poprzedni.
func set_imprint(t: TextureRect) -> void:
	if imprint != null:
		remove_child(imprint)
		imprint.queue_free()
	imprint = t
	imprint.name = "Stamp"
	imprint.visible = false
	add_child(imprint)


func lit() -> bool:
	return available() and (_hover or has_focus())


func tone() -> Color:
	if not enabled:
		return Color(Pal.FLESH_DARK, 0.7)
	return Pal.SCAB if _accent else Pal.VOID


func _draw() -> void:
	var on := lit()
	var col := Color(tone(), tone().a * _spent_a)
	if on:
		draw_rect(Rect2(Vector2.ZERO, size), Color(col, TINT))
	_outline(LINE_LIT if on else LINE_W, col)


func _outline(w: float, col: Color) -> void:
	_dashes(size.x, w, col, true)
	_dashes(size.y, w, col, false)


## Dwa równoległe boki; kreski rozłożone tak, że w każdym rogu schodzą się dwie.
func _dashes(length: float, w: float, col: Color, horiz: bool) -> void:
	var n := roundi((length + DASH.y) / (DASH.x + DASH.y))
	var step := (length - DASH.x) / (n - 1)
	var far := (size.y if horiz else size.x) - w
	for i in n:
		var p := roundf(i * step)
		for q: float in [0.0, far]:
			var at := Vector2(p, q) if horiz else Vector2(q, p)
			draw_rect(Rect2(at, Vector2(DASH.x, w) if horiz else Vector2(w, DASH.x)), col)
