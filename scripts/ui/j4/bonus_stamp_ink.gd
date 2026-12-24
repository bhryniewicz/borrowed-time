# BonusStampInk – odcisk wejścia w bonus z nazwą wbitą w stempel: podwójna linia, a na jej końcu nazwa – układ znaku
# firmowego „UNDEVIL ═══ INC.” (decyzja autora 24.12.2026).
# Ramka i bęben to grafika (bonus_stamp_plate), nazwę i linie rysuje gra: maska w SubViewport (raz na zmianę tekstu)
# + shader `stamp_ink_word` (brzeg gumy, ubytki, ton z bonus_stamp_ink). Tekst z tr() – zmiana nazwy albo języka nie
# wymaga malowania; długość linii liczona z szerokości napisu, za długi napis dostaje mniejszy krój.
# Układ w px pliku odcisku (960×474), środek węzła w (0, 0) – położenie, obrót i skalę daje BonusStampEntry.
class_name BonusStampInk
extends Control

const SHADER := preload("res://shaders/stamp_ink_word.gdshader")
const FONT := preload("res://assets/fonts/BlackOpsOne-Regular.ttf")  # krój wszystkich stempli gry
const PX := Vector2(960, 474)
const RES := 1.5  # gęstość maski
const CAP_EM := 0.648  # wersalik Black Ops One w em
const INNER := Vector2(68, 893)  # x pola wewnątrz ramki
const GAP := 22.0  # między linią a napisem
const WORD_Y := 369.0  # środek wersalików
const CAP := 74.0
const TRACK := 4.0
const MAX_W := 690.0  # reszta pasa to linia (najmniej 113 px)
const RULES := [[-7.0, 23.0], [14.0, 7.0]]  # linie: [przesunięcie od środka wersalików, grubość]

var _text := ""
var _vp := SubViewport.new()
var _mask := Control.new()
var _word := Control.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_vp.size = Vector2i(PX * RES)
	_vp.size_2d_override = Vector2i(PX)
	_vp.size_2d_override_stretch = true
	_vp.disable_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_mask.size = PX
	_mask.draw.connect(_draw_mask)
	_vp.add_child(_mask)
	add_child(_vp)
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter(&"size_px", PX)
	m.set_shader_parameter(&"hot_color", Pal.BONE)
	_word.material = m
	_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_word.draw.connect(func() -> void: _word.draw_texture_rect(_vp.get_texture(), Rect2(-PX * 0.5, PX), false))
	add_child(_word)


## Odcisk z nazwą `title`; maska rysuje się tylko, gdy nazwa się zmieniła.
func setup(title: String) -> void:
	if title == _text:
		return
	_text = title
	(_word.material as ShaderMaterial).set_shader_parameter(&"ink", UiAssets.texture(&"bonus_stamp_ink"))
	_mask.queue_redraw()
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


## `glow` – mnożnik tuszu odcisku, `hot` – rozżarzenie nazwy 0…1 (akcent).
func paint(glow: Color, hot: float) -> void:
	self_modulate = glow
	var m := _word.material as ShaderMaterial
	m.set_shader_parameter(&"tint", Vector4(glow.r, glow.g, glow.b, glow.a))
	m.set_shader_parameter(&"hot", hot)


## Szerokość napisu (px pliku) po dopasowaniu do miejsca.
func text_width() -> float:
	return _fit().x


func _draw() -> void:
	draw_texture_rect(UiAssets.texture(&"bonus_stamp_plate"), Rect2(-PX * 0.5, PX), false)


## [szerokość, wysokość wersalika, odstęp liter] nazwy, która mieści się w MAX_W.
func _fit() -> Vector3:
	var w := _raw_width(_text, CAP) + TRACK * (_text.length() - 1)
	return Vector3(w, CAP, TRACK) * minf(1.0, MAX_W / maxf(w, 1.0))


func _raw_width(text: String, cap: float) -> float:
	var w := 0.0
	for ch in text:
		w += FONT.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x
	return w * cap / (CAP_EM * 100.0)


func _draw_mask() -> void:
	_mask.draw_rect(Rect2(Vector2.ZERO, PX), Color.BLACK)
	var f := _fit()
	var x := INNER.y - f.x
	for r: Array in RULES:
		_mask.draw_rect(Rect2(INNER.x, WORD_Y + float(r[0]) - float(r[1]) * 0.5, x - GAP - INNER.x, float(r[1])),
			Color.WHITE)
	var fs := int(f.y * RES / CAP_EM)  # krój w px maski, potem w dół – ostre brzegi
	var k := f.y / (CAP_EM * fs)
	for ch in _text:
		_mask.draw_set_transform(Vector2(x, WORD_Y + f.y * 0.5), 0.0, Vector2(k, k))
		_mask.draw_string(FONT, Vector2.ZERO, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
		x += FONT.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * k + f.z
	_mask.draw_set_transform(Vector2.ZERO)
