# BuildPermitStamp – odcisk „POZWOLENIE NA BUDOWĘ” / „BUILD PERMIT” na druku Maszyny (MachinePermit; autor 27.12.2026).
# Ramka i znak to grafika bez słów (`build_permit_plate_*`, art/v3/gen_machine_permits.py), słowa z tr() rysuje gra:
# maska w SubViewport (raz) + shader `stamp_ink_word` z farbą `build_permit_ink` (przetarcia, brzeg gumy) – jak
# BonusStampInk. Dwa odciski, `KIND` – ten w grze: „a” żuraw z kołem zębatym i słowa w dwóch wierszach, „b” młot na
# kole zębatym i słowa w jednym wierszu.
class_name BuildPermitStamp
extends Control

const KIND := "a"
const TEXT_KEY := "UI_BUILD_PERMIT"
const SHADER := preload("res://shaders/stamp_ink_word.gdshader")
const FONT := preload("res://assets/fonts/BlackOpsOne-Regular.ttf")  # krój wszystkich stempli gry
const PX := Vector2(480, 237)
const CAP_EM := 0.648  # wersalik Black Ops One w em
const LEAD := 0.34  # odstęp wierszy w wysokości wersalika
const TRACK := 3
const TALL := 1.45  # najwyższe rozciągnięcie liter w pionie
## pole słów (px pliku) i liczba wierszy
const WORDS := {"a": [Rect2(176, 36, 270, 128), 2], "b": [Rect2(36, 150, 408, 52), 1]}

static var kind := KIND  # inny odcisk tylko z sondy

var _plate: TextureRect
var _vp := SubViewport.new()
var _mask := Control.new()
var _word := Control.new()
var _rows := PackedStringArray()
var _kind := kind


## Odcisk wpisany w `box`, przekrzywiony o `deg` stopni.
func _init(box: Rect2, deg: float) -> void:
	name = "Stamp"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	size = (PX * minf(box.size.x / PX.x, box.size.y / PX.y)).round()
	position = (box.get_center() - size * 0.5).round()
	pivot_offset = size * 0.5
	rotation_degrees = deg
	_plate = LevelPaper.art(LevelPaper.scaled(StringName("build_permit_plate_" + _kind), Vector2i(size)),
		Rect2(Vector2.ZERO, size))
	add_child(_plate)
	_vp.size = Vector2i(PX)
	_vp.disable_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_mask.size = PX
	_mask.draw.connect(_draw_mask)
	_vp.add_child(_mask)
	add_child(_vp)
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter(&"size_px", PX * 2.0)  # brzeg gumy w skali odcisku 960×474
	m.set_shader_parameter(&"ink", UiAssets.texture(&"build_permit_ink"))
	_word.material = m
	_word.size = size
	_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_word.draw.connect(func() -> void: _word.draw_texture_rect(_vp.get_texture(), Rect2(Vector2.ZERO, size), false))
	add_child(_word)
	_rows = split(tr(TEXT_KEY).to_upper(), int(WORDS[_kind][1]))


## Krycie całego odcisku (blady ślad pod kursorem); shader słów nie czyta `modulate`.
func fade(a: float) -> void:
	_plate.modulate.a = a
	(_word.material as ShaderMaterial).set_shader_parameter(&"tint", Vector4(1, 1, 1, a))


## Słowa rozłożone na najwyżej `n` wierszy tak, żeby najdłuższy był najkrótszy.
static func split(text: String, n: int) -> PackedStringArray:
	var words := text.split(" ", false)
	if n < 2 or words.size() < 2:
		return PackedStringArray([text])
	var best := PackedStringArray()
	var best_w := INF
	for i in range(1, words.size()):
		var rows := PackedStringArray([" ".join(words.slice(0, i)), " ".join(words.slice(i))])
		var w := maxf(_w(rows[0], 64), _w(rows[1], 64))
		if w < best_w:
			best_w = w
			best = rows
	return best


static func _w(s: String, px: int) -> float:
	return FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + TRACK * (s.length() - 1)


func _draw_mask() -> void:
	_mask.draw_rect(Rect2(Vector2.ZERO, PX), Color.BLACK)
	var box: Rect2 = WORDS[_kind][0]
	var n := _rows.size()
	var cap := box.size.y / (n + LEAD * (n - 1))
	var px := int(cap / CAP_EM)
	for row in _rows:
		while px > 8 and _w(row, px) > box.size.x:
			px -= 1
	var tall := minf(cap / (px * CAP_EM), TALL)  # długie słowa: litery wyższe zamiast pustego pola
	cap = px * CAP_EM * tall
	var top := box.position.y + (box.size.y - cap * (n + LEAD * (n - 1))) * 0.5
	for i in n:
		var x := box.position.x + (box.size.x - _w(_rows[i], px)) * 0.5
		var base := top + cap * (1.0 + i * (1.0 + LEAD))
		_mask.draw_set_transform(Vector2(0, base), 0.0, Vector2(1.0, tall))
		for ch in _rows[i]:
			_mask.draw_string(FONT, Vector2(x, 0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color.WHITE)
			x += FONT.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + TRACK
