# J4Box (Piwnica v3 J4, pakiet J4-F): płaska ramka UI z kilku pierścieni (np. `ink` 3 + `panel` 2), wypełnienie
# i twardy cień `ink` (bez rozmycia – StyleBoxFlat rozmywa cień, więc rysujemy prostokąty). Kontener jak
# PanelContainer: marginesy treści = suma pierścieni + `pad`. Kolory tylko z Pal (wołający podaje).
class_name J4Box
extends PanelContainer

## Pierścienie od zewnątrz: [[Color, szerokość px], …].
var rings: Array = []
var fill: Color = Pal.VOID_2
var shadow := 0  # przesunięcie twardego cienia (px, w prawo i w dół); 0 = bez cienia
var pad := Vector4(12, 8, 12, 8)  # lewo, góra, prawo, dół – wnętrze od pierścieni


static func make(p_rings: Array, p_fill: Color, p_shadow := 0, p_pad := Vector4(12, 8, 12, 8)) -> J4Box:
	var b := J4Box.new()
	b.rings = p_rings
	b.fill = p_fill
	b.shadow = p_shadow
	b.pad = p_pad
	return b


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	restyle()


## Po zmianie `rings`/`fill`/`shadow`/`pad` (np. stan alarmu).
func restyle() -> void:
	var w := 0
	for r: Array in rings:
		w += int(r[1])
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = w + pad.x
	sb.content_margin_top = w + pad.y
	sb.content_margin_right = w + pad.z
	sb.content_margin_bottom = w + pad.w
	add_theme_stylebox_override(&"panel", sb)
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if shadow > 0:
		draw_rect(Rect2(r.position + Vector2(shadow, shadow), r.size), Pal.INK)
	for ring: Array in rings:
		draw_rect(r, ring[0] as Color)
		var w := float(ring[1])
		r = r.grow(-w)
	draw_rect(r, fill)
