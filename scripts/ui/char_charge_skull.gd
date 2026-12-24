# CharChargeSkull – ikona ładunków mocy na karcie postaci: ta sama czaszka co klikalny przycisk mocy nad bębnami
# (PanelCrest, wpieczona w ramę `side_panel_v6_top`), wycięta z niszy po obrysie i pomniejszona o połowę (życzenie
# autora 24.12.2026). Na jasnym papierze: rozjaśniona (LIGHT) i z obrysem `void`.
class_name CharChargeSkull
extends Control

const FROM := Vector2(213, 67)  # lewy górny róg czaszki na ramie
const K := 0.5
const SIZE := Vector2(47, 54)
const LIGHT := 1.75
const EDGE := 3.0
## Obrys czaszki na ramie (px obrazu).
const SHAPE: Array[Vector2] = [
	Vector2(258, 67.5), Vector2(270, 70), Vector2(282, 75), Vector2(293, 83), Vector2(299, 92), Vector2(302, 104),
	Vector2(301, 115), Vector2(301, 125), Vector2(306, 132), Vector2(306, 140), Vector2(301, 145), Vector2(290, 147),
	Vector2(281.5, 150), Vector2(281.5, 174), Vector2(238, 174), Vector2(237.5, 150), Vector2(231, 145),
	Vector2(219, 143), Vector2(213, 138), Vector2(213, 131), Vector2(219, 126), Vector2(219, 116), Vector2(216.5, 105),
	Vector2(218, 92), Vector2(226, 82), Vector2(236, 74), Vector2(247, 69),
]


func _init() -> void:
	name = "Charges"
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_PASS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _draw() -> void:
	var tex := UiAssets.texture(PanelCrest.FRAME_ID)
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for p in SHAPE:
		pts.append((p - FROM) * K)
		uvs.append(p / tex.get_size())
	draw_colored_polygon(pts, Color(LIGHT, LIGHT, LIGHT), uvs, tex)
	pts.append(pts[0])
	draw_polyline(pts, Pal.VOID, EDGE, true)
