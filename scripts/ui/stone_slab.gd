# StoneSlab – kamienna płyta zakładek prawego panelu (arkusz `panel_tab_stones`) w dowolnym rozmiarze (autor
# 31.12.2026: „takie kamienie, gdzie są wszędzie – popatrz na taby na ekranie przygotowania”). Ta sama tekstura i te
# same wiersze stanów co PanelTabButton, piksele 1:1: rogi bez zmian, krawędzie i środek rozciągnięte. Rowek
# zakładki rysuje się osobno (`groove`) – w Sklepie leży w nim cena. Geometria: `_tab_stone` z side-panel-slots.json.
extends Control

const ROW_IDLE := PanelTabButton.ROW_IDLE
const ROW_HOVER := PanelTabButton.ROW_HOVER
const ROW_DOWN := PanelTabButton.ROW_DOWN
const ROW_OFF := PanelTabButton.ROW_OFF
const OUTLINE := 2.0  # obrys płyty poza `face`
const EDGE := 3.0  # róg płyty = ścięcie + tyle brzegu
const GROOVE_EDGE := 1.0
const SHADOW := Vector2(4, 4)

## stan w spoczynku (ROW_*); najechanie i wciśnięcie zmieniają tylko płytę dostępną
var row := ROW_IDLE:
	set(v):
		row = v
		queue_redraw()
var lit := false:
	set(v):
		lit = v
		queue_redraw()
var down := false:
	set(v):
		down = v
		queue_redraw()
## rowek (px płyty); pusty – bez rowka
var groove := Rect2():
	set(v):
		groove = v
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	resized.connect(queue_redraw)


## Płyta pod treścią przycisku: jaśnieje przy najechaniu i fokusie, zapada się pod palcem, ciemnieje po wyłączeniu.
static func dress(b: BaseButton, slab: Control) -> void:
	b.add_child(slab)
	b.move_child(slab, 0)
	slab.show_behind_parent = true
	slab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.draw.connect(func() -> void:
		slab.row = ROW_OFF if b.disabled else ROW_IDLE
		slab.lit = b.is_hovered() or b.has_focus()
		slab.down = b.button_pressed or b.get_draw_mode() == BaseButton.DRAW_PRESSED)


func shown_row() -> int:
	if row != ROW_IDLE:
		return row
	return ROW_DOWN if down else (ROW_HOVER if lit else ROW_IDLE)


func _draw() -> void:
	paint(self, Rect2(Vector2.ZERO, size), shown_row(), groove)


## Rysuje płytę `r` ze stanem `state` na dowolnym węźle.
static func paint(on: CanvasItem, r: Rect2, state: int, slot := Rect2()) -> void:
	var m := SidePanelSlots.meta("_tab_stone", {}) as Dictionary
	var tex := UiAssets.texture(PanelTabButton.STONES)
	if tex == null or m.is_empty():
		return
	var f: Array = m["face"]  # x, y, szer., wys., ścięcie rogu
	var b: Array = m["bar"]
	var at := Vector2(0, state * float(m["cell"][1]))
	var src := Rect2(at + Vector2(f[0], f[1]), Vector2(f[2], f[3])).grow(OUTLINE)
	var bar := Rect2(at + Vector2(b[0], b[1]), Vector2(b[2], b[3])).grow(GROOVE_EDGE)
	var k := float(f[4]) + OUTLINE + EDGE
	var cut := float(f[4]) + OUTLINE
	on.draw_colored_polygon(CharStoneRow._chamfer(Rect2(r.position + SHADOW, r.size), cut), Pal.INK)
	# dolny pas zaczyna się pod rowkiem, środek kończy się nad nim – rowka w płycie nie ma
	_nine(on, tex, r, src, [k, k, k, src.end.y - bar.end.y - GROOVE_EDGE], bar.position.y - GROOVE_EDGE)
	if slot.has_area():
		var g := GROOVE_EDGE
		_nine(on, tex, Rect2(r.position + slot.position, slot.size), bar, [g, g, g, g], bar.end.y - g)
		on.draw_texture_rect_region(tex, Rect2(r.position + Vector2(slot.position.x, slot.end.y), Vector2(slot.size.x, g)),
			Rect2(bar.position.x + g, bar.end.y, bar.size.x - g * 2.0, g))


## 9 pól; `w` – brzegi [lewy, górny, prawy, dolny], `mid` – y źródła, na którym kończy się środek.
static func _nine(on: CanvasItem, tex: Texture2D, r: Rect2, src: Rect2, w: Array, mid: float) -> void:
	var sx: Array[float] = [src.position.x, src.position.x + w[0], src.end.x - w[2], src.end.x]
	var dx: Array[float] = [r.position.x, r.position.x + w[0], r.end.x - w[2], r.end.x]
	var sy: Array[Vector2] = [Vector2(src.position.y, src.position.y + w[1]), Vector2(src.position.y + w[1], mid),
		Vector2(src.end.y - w[3], src.end.y)]
	var dy: Array[Vector2] = [Vector2(r.position.y, r.position.y + w[1]), Vector2(r.position.y + w[1], r.end.y - w[3]),
		Vector2(r.end.y - w[3], r.end.y)]
	for i in 3:
		for j in 3:
			on.draw_texture_rect_region(tex, Rect2(dx[i], dy[j].x, dx[i + 1] - dx[i], dy[j].y - dy[j].x),
				Rect2(sx[i], sy[j].x, sx[i + 1] - sx[i], sy[j].y - sy[j].x))
