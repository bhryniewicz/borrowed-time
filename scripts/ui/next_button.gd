# NextButton – wspólny przycisk „dalej” ze strzałką dla wszystkich ekranów (autor 22.12.2026; trzy próbki do wyboru).
# Zachowanie i dźwięki jak PlaqueButton, inny wygląd. `style` wybiera wariant: 1 – odcinek druku odrywany wzdłuż
# perforacji (NextButtonTicket), 2 – emaliowana tabliczka-drogowskaz (NextButtonSign), 3 – sama strzałka w ramce
# tuszowej (NextButtonFrame). Stany: spoczynek, najechanie, wciśnięcie; „Ogranicz ruch” – bez przesunięć.
# Grafika: art/v3/gen_summary_art.py next.
class_name NextButton
extends PlaqueButton

const MOVE_PX_S := 160.0
const FONT_SIZE := 32
const FIRM_SIZE := 16

static var style := 1

## Przycisk „wróć”: ta sama grafika w odbiciu lustrzanym (strzałka i ruch w lewo), napisy normalnie.
var back := false:
	set(v):
		back = v
		queue_redraw()
var _shift := 0.0  # przesunięcie (px) – kierunek ustala wariant


static func create(variant := style) -> NextButton:
	var b: NextButton
	match variant:
		2:
			b = NextButtonSign.new()
		3:
			b = NextButtonFrame.new()
		_:
			b = NextButtonTicket.new()
	b.name = "Next"
	b.text = b.tr("UI_NEXT_STEP")
	b.custom_minimum_size = b.base_size()
	b.size = b.base_size()
	return b


## Wersja „wstecz” z napisem WRÓĆ.
static func create_back(variant := style) -> NextButton:
	var b := create(variant)
	b.name = "Back"
	b.back = true
	b.text = b.tr("UI_BACK")
	return b


## Wybór z klawiatury / pada (`ui_accept` na ekranie bez fokusu).
func activate() -> void:
	AudioHub.play("ui_lock")
	pressed.emit()


func base_size() -> Vector2:
	return Vector2.ZERO


## Przesunięcie (px) po najechaniu i po wciśnięciu.
func hover_shift() -> float:
	return 6.0


func press_shift() -> float:
	return 14.0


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
	if Settings.reduce_motion:
		return 0.0
	return press_shift() if _sunk() else (hover_shift() if _hovered() else 0.0)


func _process(delta: float) -> void:
	_press = maxf(0.0, _press - delta)
	var to := _target()
	if not is_equal_approx(_shift, to):
		_shift = move_toward(_shift, to, MOVE_PX_S * delta)
		queue_redraw()


func _lit() -> bool:
	return _hovered() or _sunk()


## Odbicie całej grafiki (wołać na początku `_draw`); cień zostaje po prawej u dołu.
func _begin() -> Vector2:
	_mirror(back)
	return Vector2(-SHADOW if back else SHADOW, SHADOW)


func _mirror(on: bool) -> void:
	draw_set_transform(Vector2(base_size().x - SHADOW if on else 0.0, 0), 0.0, Vector2(-1.0 if on else 1.0, 1.0))


func _tex(id: String, at: Vector2, with_hover := true) -> void:
	draw_texture(UiAssets.texture(StringName(id + ("_hover" if with_hover and _lit() else ""))), at.round())


## Napis Silkscreen od lewej w polu `area`, wyśrodkowany w pionie; `shadow` – cień 2 px `ink`.
func _print(t: String, area: Rect2, px: int, col: Color, shadow := false) -> void:
	if back:
		_mirror(false)
		area.position.x = base_size().x - SHADOW - area.end.x
	var f := _font(&"LabelPlaque", LETTER_SPACING if px == FONT_SIZE else 1)
	var up := f.get_ascent(px)
	var at := (area.position + Vector2(0, (area.size.y - up - f.get_descent(px)) * 0.5 + up)).round()
	if shadow:
		draw_string(f, at + Vector2(TEXT_SHADOW, TEXT_SHADOW), t.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, px, Pal.INK)
	draw_string(f, at, t.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
	_mirror(back)
