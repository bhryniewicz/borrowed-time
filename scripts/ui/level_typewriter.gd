# LevelTypewriter – wypisuje gotowe etykiety jak stara maszyna do pisania: znak po znaku, nierównym rytmem, z
# przerwą po kropce i na powrót karetki między etykietami. Świeży znak przez HIT_S stoi 1 px niżej i jest uderzony
# dwa razy (ciemniejszy), potem wsiąka. Układ tekstu jest od początku końcowy (zawijanie nie skacze).
# Węzeł musi być rodzeństwem etykiet. `skip()` – od razu pełny tekst. Tylko wygląd.
class_name LevelTypewriter
extends Control

signal finished

const BIG_PX := 32  # od tego rozmiaru – tytuł, wolniej
const BIG_S := 0.105
const SMALL_S := 0.042
const MAX_LABEL_S := 2.3  # długi opis przyspiesza
const SPACE_K := 1.5
const STOP_S := 0.16  # po kropce i przecinku
const RETURN_S := 0.26
const HIT_S := 0.06
const SOUND := "ui_click"  # zastępczo – własnego dźwięku czcionki nie ma w audio.json
const SOUND_DB := -7.0

var _labels: Array[Label] = []
var _at := 0  # etykieta
var _char := 0  # następny znak
var _t := 0.0
var _next := 0.0
var _hit_t := -1.0  # kiedy uderzył świeży znak


## Chowa tekst etykiet przed pisaniem.
static func blank(labels: Array[Label]) -> void:
	for l in labels:
		l.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		l.visible_characters = 0


func _init(labels: Array[Label]) -> void:
	name = "Typewriter"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_labels = labels


func skip() -> void:
	for l in _labels:
		l.visible_characters = -1
	_at = _labels.size()
	set_process(false)
	queue_redraw()
	finished.emit()


func _process(delta: float) -> void:
	_t += delta
	if _hit_t >= 0.0 and _t - _hit_t >= HIT_S:
		_settle()
	while _at < _labels.size() and _t >= _next:
		_strike()
	if _at >= _labels.size() and _hit_t < 0.0:
		skip()


func _strike() -> void:
	_settle()
	var l := _labels[_at]
	var ch := l.text[_char]
	l.visible_characters = _char
	_char += 1
	_hit_t = _t
	_next += _gap(l, ch)
	if ch != " ":
		AudioHub.play(SOUND, {"volume_db": SOUND_DB, "pitch": 0.72 + 0.16 * _noise(_char)})
	queue_redraw()


## Świeży znak wsiąka w papier; po ostatnim – powrót karetki do następnej etykiety.
func _settle() -> void:
	if _hit_t < 0.0:
		return
	_hit_t = -1.0
	var l := _labels[_at]
	l.visible_characters = _char
	if _char >= l.text.length():
		l.visible_characters = -1
		_at += 1
		_char = 0
	queue_redraw()


func _gap(l: Label, ch: String) -> float:
	var big := l.get_theme_font_size(&"font_size") >= BIG_PX
	var base := minf(BIG_S if big else SMALL_S, MAX_LABEL_S / maxf(1.0, l.text.length()))
	var n := _noise(_char + _at * 31)
	var s := base * (0.55 + 0.9 * n) * (SPACE_K if ch == " " else 1.0)
	if n > 0.88:
		s += base * 1.4  # palec szuka klawisza
	if ch in ".,":
		s += STOP_S
	return s + (RETURN_S if _char >= l.text.length() else 0.0)


## Stały „przypadek” rytmu 0…1 (wygląd, poza strumieniami Rng).
static func _noise(i: int) -> float:
	return fposmod(sin(float(i) * 12.9898) * 43758.5453, 1.0)


func _draw() -> void:
	if _hit_t < 0.0 or _at >= _labels.size():
		return
	var l := _labels[_at]
	var i := _char - 1
	var ch := l.text[i].to_upper() if l.uppercase else l.text[i]
	var f := l.get_theme_font(&"font")
	var px := l.get_theme_font_size(&"font_size")
	var at := l.position + l.get_character_bounds(i).position + Vector2(0, f.get_ascent(px) + 1.0)
	for dx: float in [0.0, 1.0]:
		draw_string(f, at + Vector2(dx, 0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Pal.INK)
