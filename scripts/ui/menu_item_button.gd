# MenuItemButton – wspólna baza przycisków menu głównego (22.12.2026): PlaqueButton (napis, `sub`, `primary`, dźwięki,
# klawiatura) z własnym rysunkiem. Podklasy: MenuStoneButton (kamienna tabliczka, napis pikselowy albo gotyk),
# MenuTextButton (sam napis), MenuSlipButton (kwitek UNDEVIL). Świeci zawsze najwyżej jedna pozycja: ta pod kursorem,
# a po wejściu klawiaturą / padem – ta z fokusem (`by_keys`, przełącza `track_device` – menu główne i pauza). `_heat`
# 0…1 = siła stanu najechanego. „Ogranicz ruch” – stany od razu, bez pulsu i bez przesunięć.
class_name MenuItemButton
extends PlaqueButton

const FADE_S := 0.12
const PULSE_S := 2.2
const PULSE := 0.22
const SINK := 2.0  # px w dół przy wciśnięciu

## Ostatnie wejście z klawiatury / pada – widać fokus zamiast kursora.
static var by_keys := false

## Numer pozycji w kolumnie (wybór wariantu grafiki).
var index := 0
var _heat := 0.0
var _clock := 0.0


## Mysz pokazuje pozycję pod kursorem, klawiatura / pad – fokus. Pierwsza strzałka tylko go odsłania (`can_reveal`):
## wtedy `true` – ekran ma oznaczyć zdarzenie jako obsłużone. Woła `_input` ekranu z tymi przyciskami.
static func track_device(event: InputEvent, can_reveal: bool) -> bool:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		by_keys = false
	elif (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion) \
			and not by_keys and can_reveal:
		for a: StringName in [&"ui_up", &"ui_down", &"ui_focus_next", &"ui_focus_prev"]:
			if event.is_action_pressed(a):
				by_keys = true
				return true
	return false


func _ready() -> void:
	super()
	set_process(true)
	_heat = 1.0 if _hovered() else 0.0


## Szerokość i wysokość pozycji (px); `big` – z drugą linią.
func item_size(_big: bool) -> Vector2:
	return Vector2(460, 68)


func _fit() -> void:
	_fitted_text = text
	custom_minimum_size = item_size(sub != "")


func needed_width() -> float:
	return item_size(sub != "").x


func _process(delta: float) -> void:
	_clock += delta
	_press = maxf(0.0, _press - delta)
	var to := 1.0 if _hovered() or _sunk() else 0.0
	_heat = to if Settings.reduce_motion else move_toward(_heat, to, delta / FADE_S)
	queue_redraw()


func _hovered() -> bool:
	if disabled:
		return false
	return preview_state == &"hover" or (has_focus() if by_keys else _hover)


## Poświata pod całą kolumną (rysuje menu, żeby nie kładła się na sąsiednich pozycjach); `at` – róg przycisku.
func paint_glow(_on: CanvasItem, _at: Vector2, _alpha: float) -> void:
	pass


func _pulse() -> float:
	return 1.0 if Settings.reduce_motion else 1.0 - PULSE * (0.5 - 0.5 * cos(_clock * TAU / PULSE_S))


func _dy() -> float:
	return SINK if _sunk() and not Settings.reduce_motion else 0.0


## Kolor napisu: nieaktywny → wciśnięty → zwykły / wyróżniony → najechany.
func _ink_color() -> Color:
	if disabled:
		return Pal.FLESH_DARK.lerp(Pal.VOID, 0.35)
	if _sunk():
		return Pal.FLESH
	return (Pal.BONE if primary else Pal.BONE_SHADE).lerp(Pal.BONE, _heat)


## Linia tekstu wyśrodkowana w `r` wg wysokości wersalika `cap` (ułamek em); `outline` px obrysu `ink`.
func _line(f: Font, px: int, cap: float, s: String, r: Rect2, col: Color, outline := 0, shadow := 0) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := Vector2(r.position.x + (r.size.x - w) * 0.5, r.get_center().y + cap * px * 0.5).round()
	if shadow > 0:
		var sh := at + Vector2.ONE * shadow
		if outline > 0:
			draw_string_outline(f, sh, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, outline, Pal.INK)
		draw_string(f, sh, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Pal.INK)
	if outline > 0:
		draw_string_outline(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, outline, Pal.INK)
	draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
