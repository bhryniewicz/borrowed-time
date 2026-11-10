# Tablica stanu Piwnicy v3 J4 (pakiet J4-F; wzór `assets/UI/plaque.png` 852×96 @2×): węższa niż v4 – 424×48,
# obrys `ink` 4, krawędź `blood` 3, tło `scab`, cień 6, `+ HUNGRY · BLOOD +` Silkscreen 24 `bone`. Wyśrodkowana nad
# polem (środek x = środek wnętrza ramy, 768). Logika napisu bez zmian – dziecko `Plaque` ma skrypt `plaque.gd`
# (nastrój / alarm / ekran). Ten węzeł tylko rysuje obrys i cień i trzyma środek przy zmianie szerokości.
class_name J4Plaque
extends Control

const CENTER_X := 768.0
const TOP := 16.0
const OUTLINE := 4
const SHADOW := 6
const MIN_W := 416.0  # wnętrze bez obrysu (424 z obrysem)

@onready var _plaque: PanelContainer = $Plaque


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := SchemBits.flat(Pal.SCAB, 3, Vector4(16, 4, 16, 4), Pal.BLOOD)
	_plaque.add_theme_stylebox_override(&"panel", sb)
	_plaque.custom_minimum_size = Vector2(MIN_W, 40)
	_plaque.position = Vector2(OUTLINE, OUTLINE)
	_plaque.resized.connect(_place)
	_place.call_deferred()


func _place() -> void:
	_plaque.reset_size()
	size = _plaque.size + Vector2(2 * OUTLINE, 2 * OUTLINE)
	position = Vector2(roundf(CENTER_X - size.x * 0.5), TOP)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2(SHADOW, SHADOW), size), Pal.INK)
	draw_rect(Rect2(Vector2.ZERO, size), Pal.INK)
