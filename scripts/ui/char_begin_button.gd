# CharBeginButton – przycisk startu na wyborze postaci (próbki do wyboru autora, 22.12.2026). Zachowanie, dźwięki
# i napis jak PlaqueButton (zwykły `Button.text`), inny wygląd. `style` wybiera wariant: 0 – obecna żelazna tabliczka,
# 1 – karta zegarowa odbijana w czytniku (CharBeginButtonCard), 2 – identyfikator pracownika z klipsem
# (CharBeginButtonBadge), 3 – pieczęć lakowa z monogramem (CharBeginButtonSeal). Grafika: art/v3/gen_char_begin.py.
class_name CharBeginButton
extends PlaqueButton

const FONT_SIZES: Array[int] = [32, 24, 16]
const MOVE_PX_S := 220.0  # tempo wysuwania / wciskania
const NO_GLYPH := &""

static var style := 0

var glyph_id := NO_GLYPH  # glif wybranej postaci („zdjęcie” na identyfikatorze)
var _shift := 0.0  # px w dół od spoczynku (ujemne – w górę)


## Przycisk w wybranym stylu; `plaque_size` – rozmiar obecnej tabliczki (styl 0).
static func create(plaque_size: Vector2, variant := style) -> PlaqueButton:
	var b: CharBeginButton
	match variant:
		1:
			b = CharBeginButtonCard.new()
		2:
			b = CharBeginButtonBadge.new()
		3:
			b = CharBeginButtonSeal.new()
		_:
			return PlaqueButton.make("", plaque_size, true)
	b.custom_minimum_size = b.base_size()
	return b


## Rozmiar spoczynkowy przycisku na ekranie w stylu `style`.
static func rest_size(plaque_size: Vector2) -> Vector2:
	match style:
		1:
			return CharBeginButtonCard.SIZE
		2:
			return CharBeginButtonBadge.SIZE
		3:
			return CharBeginButtonSeal.SIZE
	return plaque_size


static func set_character(b: PlaqueButton, id: String) -> void:
	if b is CharBeginButton:
		(b as CharBeginButton).glyph_id = StringName(CharStoneRow.GLYPH_PREFIX + id)
		b.queue_redraw()


func base_size() -> Vector2:
	return Vector2.ZERO


## Przesunięcie (px) w stanie najechania i wciśnięcia.
func hover_shift() -> float:
	return -4.0


func press_shift() -> float:
	return 4.0


func needed_width() -> float:
	return base_size().x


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
