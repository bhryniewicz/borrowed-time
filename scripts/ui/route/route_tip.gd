# RouteTip – dymek przystanku na pasku trasy (autor 28.12.2026: mały, sama nazwa na środku, kawałek papirusu zamiast
# druku firmy). Pokazują go węzły (RouteBar) i pole klikania na bieżącym węźle (PhasePlaque). Miejsce ustawia UiTip.
extends MarginContainer

const FONT_PX := 14  # zwykłe dymki mają 20
const PAD := {&"left": 12, &"right": 12, &"top": 6, &"bottom": 4}  # krój ma więcej miejsca pod pismem niż nad nim
const PAPER := &"share_slip_1"
const CLEAN := Rect2(10, 12, 148, 160)  # czysty kawałek kartki: bez brzegu i czerwonej linii (px pliku)
const RAG := 2.0  # głębokość strzępów brzegu
const RAG_STEP := 7.0
const AGED_W := 5.0
const AGED_A := 0.4
const SHADOW := Vector2(2, 3)
const SHADOW_A := 0.45


func _init(text := "") -> void:
	name = "RouteTip"
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for side: StringName in PAD:
		add_theme_constant_override("margin_" + side, PAD[side])
	var l := UiTip.text(text)
	l.add_theme_font_size_override(&"font_size", FONT_PX)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(l)


## Bez karteczki z Theme: tło rysuje sam dymek.
func _enter_tree() -> void:
	var popup := get_parent() as PopupPanel
	if popup != null:
		popup.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())


func _draw() -> void:
	var sheet := _outline()
	draw_colored_polygon(Transform2D(0.0, SHADOW) * sheet, Color(Pal.VOID_DEEP, SHADOW_A))
	var tex := UiAssets.texture(PAPER)
	var part := CLEAN.size.min(size)
	var uv := PackedVector2Array()
	for p in sheet:
		uv.append((CLEAN.position + p / size * part) / tex.get_size())
	draw_colored_polygon(sheet, Color.WHITE, uv, tex)
	sheet.append(sheet[0])
	draw_polyline(sheet, Color(Pal.FLESH_DARK, AGED_A), AGED_W)  # przyżółkły brzeg
	draw_polyline(sheet, Pal.VOID, 1.0)


## Obrys: góra i dół lekko faliste, boki postrzępione.
func _outline() -> PackedVector2Array:
	var out := PackedVector2Array()
	var nx := maxi(2, int(size.x / RAG_STEP))
	var ny := maxi(2, int(size.y / (RAG_STEP * 0.6)))
	for i in nx:
		out.append(Vector2(size.x * i / nx, RAG * 0.5 * _rag(i)))
	for i in ny:
		out.append(Vector2(size.x - RAG * 1.6 * _rag(i + 3), size.y * i / ny))
	for i in nx:
		out.append(Vector2(size.x * (nx - i) / nx, size.y - RAG * 0.5 * _rag(i + 7)))
	for i in ny:
		out.append(Vector2(RAG * 1.6 * _rag(i + 11), size.y * (ny - i) / ny))
	return out


## Stały wzór strzępów 0…1 (bez losowania).
static func _rag(i: int) -> float:
	return absf(sin(float(i) * 2.4 + 0.7))
