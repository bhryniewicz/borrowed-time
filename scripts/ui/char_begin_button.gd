# CharBeginButton – przycisk startu na wyborze postaci (warianty do wyboru autora, 22.12.2026). Zachowanie, dźwięki
# i napis jak PlaqueButton (zwykły `Button.text`), inny wygląd: `style` 1 – żelazna kołatka (CharBeginButtonKnocker),
# 2 – szyld na łańcuchach (CharBeginButtonSign), 3 – rygiel wrót (CharBeginButtonBolt), 4 – identyfikator pracownika
# (CharBeginButtonBadge). Napis wariantów 1–3 gotykiem sztandarów. Grafika: art/v3/gen_char_begin.py.
class_name CharBeginButton
extends PlaqueButton

const FONT_SIZES: Array[int] = [32, 24, 16]
const TITLE_MAX := 58
const TITLE_MIN := 24
const TITLE_SHADOW := 3
const MOVE_PX_S := 260.0  # tempo unoszenia / wciskania
const NO_GLYPH := &""

static var style := 1

var glyph_id := NO_GLYPH  # glif wybranej postaci („zdjęcie” na identyfikatorze)
var _shift := 0.0  # px w dół od spoczynku (ujemne – w górę)


static func create(variant := style) -> CharBeginButton:
	var b: CharBeginButton
	match variant:
		2:
			b = CharBeginButtonSign.new()
		3:
			b = CharBeginButtonBolt.new()
		4:
			b = CharBeginButtonBadge.new()
		_:
			b = CharBeginButtonKnocker.new()
	b.custom_minimum_size = b.base_size()
	b.size = b.base_size()
	return b


func set_character(id: String) -> void:
	glyph_id = StringName(CharStoneRow.GLYPH_PREFIX + id)
	queue_redraw()


func base_size() -> Vector2:
	return Vector2.ZERO


## Przesunięcie (px) w stanie najechania i wciśnięcia.
func hover_shift() -> float:
	return -4.0


func press_shift() -> float:
	return 4.0


func _fit() -> void:
	_fitted_text = text
	custom_minimum_size = base_size()


func _ready() -> void:
	super()
	_shift = _target()
	set_process(true)


func _target() -> float:
	if disabled or Settings.reduce_motion:
		return 0.0
	return press_shift() if _sunk() else (hover_shift() if _hovered() else 0.0)


func _process(delta: float) -> void:
	_press = maxf(0.0, _press - delta)
	var to := _target()
	if not is_equal_approx(_shift, to):
		_shift = to if Settings.reduce_motion else move_toward(_shift, to, MOVE_PX_S * delta)
		queue_redraw()


func _state_id(prefix: String, has_hover := true) -> StringName:
	if disabled:
		return StringName(prefix + "_off")
	return StringName(prefix + ("_hover" if has_hover and (_hovered() or _sunk()) else ""))


func _tex(id: StringName, at: Vector2) -> void:
	draw_texture(UiAssets.texture(id), at.round())


## Napis w polu `area` największym rozmiarem z FONT_SIZES, który się mieści; `shadow` – cień 2 px `ink`.
func _caption(area: Rect2, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER, shadow := false) -> void:
	var cap := text.to_upper()
	var f := _font(&"LabelPlaque", LETTER_SPACING)
	var fs := FONT_SIZES[-1]
	for s in FONT_SIZES:
		if f.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x <= area.size.x:
			fs = s
			break
	_line(cap, area, f, fs, col, align, shadow)


## Napis gotykiem sztandarów, największy mieszczący się w `area`; środek wielkich liter w środku pola.
func _title(area: Rect2) -> void:
	var cap := ScreenBanner.title_case(text)
	var f := ScreenBanner.title_font()
	var fs := TITLE_MAX
	while fs > TITLE_MIN and f.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > area.size.x:
		fs -= 1
	var at := Vector2(area.position.x, area.get_center().y + ScreenBanner.CAP_H * fs * 0.5).round()
	var col := Pal.FLESH_DARK if disabled else (Pal.BONE if _hovered() or _sunk() else Pal.BONE_SHADE)
	draw_string(f, at + Vector2(0, TITLE_SHADOW), cap, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, fs, Pal.INK)
	draw_string(f, at, cap, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, fs, col)


func _line(t: String, area: Rect2, f: Font, fs: int, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER,
		shadow := false) -> void:
	var y := area.position.y + (area.size.y - f.get_ascent(fs) - f.get_descent(fs)) * 0.5 + f.get_ascent(fs)
	var at := Vector2(area.position.x, y).round()
	if shadow:
		draw_string(f, at + Vector2(TEXT_SHADOW, TEXT_SHADOW), t, align, area.size.x, fs, Pal.INK)
	draw_string(f, at, t, align, area.size.x, fs, col)


## Mały napis 16 (nazwa firmy, dopisek).
func _small(t: String, area: Rect2, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_line(t, area, _font(&"LabelLabel", 1), FONT_SIZES[-1], col, align)
