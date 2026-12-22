# LevelOrderBlank – niewypełnione pola druku zlecenia (LevelOrderForm): puste miejsce na zdjęcie albo wykropkowane
# linie do wpisania. Zablokowany druk nie zdradza nic z treści poziomu – widać tylko formularz. Tylko wygląd.
class_name LevelOrderBlank
extends Control

const DOT := 2.0
const STEP := 8.0
const CORNER := 30.0
const INSET := 26.0
const FILL_A := 0.05

var _rows: Array[Rect2] = []  # linie: położenie i długość; pusto = zdjęcie na całym polu


## Puste miejsce na zdjęcie w polu `r`.
static func photo(r: Rect2) -> LevelOrderBlank:
	var b := LevelOrderBlank.new()
	b.name = "BlankPhoto"
	b.position = r.position
	b.size = r.size
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


## Wykropkowane linie `rows` (x, y, długość) we współrzędnych druku.
static func lines(rows: Array[Rect2]) -> LevelOrderBlank:
	var b := LevelOrderBlank.new()
	b.name = "BlankLines"
	b._rows = rows
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _draw() -> void:
	for r in _rows:
		for i in int(r.size.x / STEP):
			draw_rect(Rect2(r.position + Vector2(i * STEP, 0), Vector2(DOT, DOT)), Pal.SCAB)
	if not _rows.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(Pal.VOID, FILL_A))
	var r := Rect2(Vector2.ZERO, size).grow(-INSET)
	for k in 4:  # narożniki, w które wkłada się zdjęcie
		var c := Vector2(r.end.x if k % 2 == 1 else r.position.x, r.end.y if k > 1 else r.position.y)
		var dx := Vector2(-CORNER if k % 2 == 1 else CORNER, 0)
		var dy := Vector2(0, -CORNER if k > 1 else CORNER)
		draw_polyline(PackedVector2Array([c + dx, c, c + dy]), Pal.FLESH_DARK, 2.0)
