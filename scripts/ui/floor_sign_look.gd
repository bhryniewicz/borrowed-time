# FloorSignLook – wspólna podstawa wyglądów podpisu lokacji (FloorSign): treść, miejsce i ruch wejścia / wyjścia.
# Po `setup` węzeł ma `size` i leży w stanie spoczynku; `pose(into, out)` ustawia ruch (0…1 każde).
class_name FloorSignLook
extends Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `no` – numer piętra ze znakiem („−2”), `title` – nazwa lokacji.
func setup(_no: String, _title: String) -> void:
	pass


func pose(_into: float, _out: float) -> void:
	pass


## Odstęp od górnej krawędzi pola gry.
func top() -> float:
	return 0.0


func in_s() -> float:
	return 0.45


func out_s() -> float:
	return 0.4


## Dźwięk wejścia (data/audio.json); "" – cisza.
func sound() -> String:
	return ""


static func ease_out(k: float) -> float:
	return 1.0 - pow(1.0 - k, 3.0)


## Dojście z lekkim przerzutem.
static func ease_back(k: float) -> float:
	var u := k - 1.0
	return 1.0 + 2.4 * u * u * u + 1.4 * u * u


## Największy rozmiar pisma ≤ `px` (≥ `min_px`), przy którym `s` mieści się w `w`.
static func fit_px(f: Font, s: String, px: int, min_px: int, w: float) -> int:
	while px > min_px and f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > w:
		px -= 2
	return px
