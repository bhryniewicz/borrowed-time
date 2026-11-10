# Rama pola gry Piwnicy v3 J4 (pakiet J4-F; wzór `assets/UI/field-frame.png`, zrzut `Screens/cellar-j4/cellar`):
# cienka rama bez rur i świec – tło `ink`, pierścień `ash-light` 2 px (od 4 px krawędzi), `ink` 2 px, wnętrze
# przezroczyste (pole gry pod spodem), 4 nity 6×6 `flesh-dark` w rogach wnętrza (3 px od krawędzi).
# Na ekranie 1920×1080: węzeł (0, 0) 1532×968 → wnętrze (8, 8) 1520×952; z prawej bez zewnętrznego `ink` – jasny
# brzeg kończy się na x 1532, dalej ciemny pas do panelu J4-P (1548), jak na wzorcu. W alarmie rama się nie zmienia
# (J4: na czerwono tylko klepsydra i timer – panel J4-P). Tylko rysuje.
class_name J4FieldFrame
extends Control

const OUTER := 4  # ink na zewnątrz pierścienia
const ASH := 2
const INNER := 2
const RIVET := 6
const RIVET_AT := 3  # od krawędzi wnętrza

## Wnętrze ramy w układzie węzła (tu stoi świat Piwnicy).
var inner_rect: Rect2:
	get:
		var e := OUTER + ASH + INNER
		return Rect2(Vector2(e, e), size - Vector2(e + ASH + INNER, 2 * e))


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var full := Rect2(Vector2.ZERO, size)
	draw_rect(Rect2(0, 0, size.x, OUTER), Pal.INK)  # zewnętrzny ink: góra, dół, lewa (prawej nie ma)
	draw_rect(Rect2(0, size.y - OUTER, size.x, OUTER), Pal.INK)
	draw_rect(Rect2(0, 0, OUTER, size.y), Pal.INK)
	var r := Rect2(full.position + Vector2(OUTER, OUTER), full.size - Vector2(OUTER, 2 * OUTER))
	_ring(r, ASH, Pal.ASH_LIGHT)
	_ring(r.grow(-ASH), INNER, Pal.INK)
	var ir := inner_rect
	var a := RIVET_AT
	for p: Vector2 in [ir.position + Vector2(a, a), Vector2(ir.end.x - a - RIVET, ir.position.y + a),
			Vector2(ir.position.x + a, ir.end.y - a - RIVET), ir.end - Vector2(a + RIVET, a + RIVET)]:
		draw_rect(Rect2(p, Vector2(RIVET, RIVET)), Pal.FLESH_DARK)


func _ring(r: Rect2, w: float, c: Color) -> void:
	draw_rect(Rect2(r.position, Vector2(r.size.x, w)), c)
	draw_rect(Rect2(Vector2(r.position.x, r.end.y - w), Vector2(r.size.x, w)), c)
	draw_rect(Rect2(r.position, Vector2(w, r.size.y)), c)
	draw_rect(Rect2(Vector2(r.end.x - w, r.position.y), Vector2(w, r.size.y)), c)
