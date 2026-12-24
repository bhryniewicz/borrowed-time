# ScreenBannerBig – duży sztandar z imieniem postaci (wybór i odblokowanie postaci; decyzje autora 23.12.2026): ta
# sama tkanina co ScreenBanner w powiększeniu ×3 Nearest (celowo rozpikselowana), pas tkaniny dopasowany długością do
# imienia (najmniej MIN_CLOTH), wielki napis Grenze Gotisch rysowany literami w natywnej rozdzielczości (ostry). Inne
# ekrany używają zwykłego ScreenBanner.
# Wejście `play_in()`: wjeżdża z lewej z przeciągnięciem i falą materiału, napis litera po literze; zejście
# `play_out()`: wyjeżdża w lewo. Zmiana imienia na wiszącym sztandarze – `swap_title(key, dir)`: stare litery
# zdmuchuje w stronę ruchu, nowe wpadają z drugiej strony, tkanina naciąga się do nowej długości.
# Bez animacji długość ustawia `set_title()`, gdy stary sztandar jest już za krawędzią.
# „Ogranicz ruch” – przenikanie (`play_out` / `play_in`).
# Ruch dzieje się w środku węzła (`position` należy do ScreenFit).
#
# API:  ScreenBannerBig.attach_big(parent, "CHAR_BUTCHER_NAME") → banner.play_out() → set_title() → play_in()
class_name ScreenBannerBig
extends ScreenBanner

enum Mode { IDLE, IN, OUT, HIDDEN, SWAP }

const SC := 3.0  # całkowita krotność grafiki (pełny sztandar; mniejszy – pole `sc`)
const BIG_TOP := 34  # góra pliku; tkanina zaczyna się 15 px niżej
const BIG_FONT := 100
const BIG_FONT_MIN := 72
const BIG_PAD_L := 40
const BIG_PAD_R := 18  # postrzępiony koniec daje resztę odstępu
const MIN_CLOTH := 330.0  # najkrótszy pas tkaniny (px ekranu, bez końca)
const OUTLINE := 16
const TEXT_SHADOW := Vector2(0, 8)
const CLOTH_SHADOW := Vector2(0, 12)
const STRIP := 4  # szerokość paska tkaniny (px grafiki)
const SEAM := 20  # tyle kolumn pasa przechodzi płynnie w koniec sztandaru (px grafiki)
const OUT_S := 0.14
const FADE_S := 0.12
const IN_S := 0.44
const SLIDE_S := 0.2
const STRETCH := 42.0  # przeciągnięcie czubka
const RIPPLE := 13.0
const RIPPLE_FPS := 20.0
const TYPE_AT := 0.1  # pierwsza litera
const TYPE_STEP := 0.022
const SWAP_S := 0.56
const CLOTH_AT := 0.05  # tkanina zaczyna zmieniać długość
const CLOTH_S := 0.36
const BLOW_S := 0.15  # odlot litery
const BLOW_STEP := 0.011
const BLOW_DX := 70.0
const DROP_AT := 0.14  # pierwsza nowa litera
const DROP_S := 0.19
const DROP_STEP := 0.02
const DROP_DX := 64.0
const SWAP_RIPPLE := 10.0

## Krotność grafiki tego sztandaru (całkowita); napis, odstępy i cienie idą za nią. Ustawiać przed `set_title`.
var sc := SC
var _mode := Mode.IDLE
var _at := 0.0
var _from := 1.0  # ile tkaniny było widać, gdy ruszyło zejście (przerwane wejście)
var _chars: PackedStringArray = []
var _char_x: PackedFloat32Array = []  # lewa krawędź liter (px ekranu)
var _char_w: PackedFloat32Array = []
var _old_chars: PackedStringArray = []  # litery poprzedniego imienia (w trakcie `swap_title`)
var _old_x: PackedFloat32Array = []
var _old_cloth := 0
var _dir := 1
var _fs := BIG_FONT
var _base_y := 0.0


## Duży sztandar w lewym górnym rogu.
static func attach_big(parent: Node, key: String) -> ScreenBannerBig:
	var b := ScreenBannerBig.new()
	b.name = "ScreenBanner"
	parent.add_child(b)
	b.set_title(key)
	return b


func _ready() -> void:
	super()
	position = Vector2(0, BIG_TOP)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_label.visible = false


func play_in() -> void:
	_mode = Mode.IN
	_at = 0.0
	_step(0.0)


## Szybkie zejście starego tytułu; już schowany albo schodzi – bez zmian.
func play_out() -> void:
	if _mode == Mode.OUT or _mode == Mode.HIDDEN:
		return
	_from = _shown()
	_mode = Mode.OUT
	_at = 0.0


## Nowe imię na wiszącym sztandarze (przerwana zmiana – poprzednie imię od razu całe, więc zawsze da się je czytać);
## `dir` 1 – litery lecą w lewo (następna postać), -1 – w prawo.
func swap_title(key: String, dir: int) -> void:
	if _mode == Mode.HIDDEN or _mode == Mode.OUT:
		set_title(key)
		play_in()
		return
	var cloth := _cloth_w()
	_old_chars = _chars.duplicate()
	_old_x = _char_x.duplicate()
	set_title(key)
	_old_cloth = cloth
	_dir = dir
	_mode = Mode.SWAP
	_at = 0.0
	_step(0.0)


func busy() -> bool:
	return _mode == Mode.IN or _mode == Mode.OUT or _mode == Mode.SWAP


func _process(delta: float) -> void:
	super(delta)
	if busy():
		_step(delta)


func _step(delta: float) -> void:
	_at += delta
	var fade := Settings.reduce_motion
	var dur: float = {Mode.OUT: OUT_S, Mode.SWAP: SWAP_S}.get(_mode, IN_S)
	if fade:
		dur = FADE_S
		var k := clampf(_at / dur, 0.0, 1.0)
		modulate.a = k if _mode == Mode.IN else _from * (1.0 - k)
	else:
		modulate.a = 1.0
	if _at >= dur:
		_mode = Mode.HIDDEN if _mode == Mode.OUT else Mode.IDLE
	queue_redraw()


func _relayout() -> void:
	if _label == null:
		return
	var font := title_font()
	var text := _label.text
	var room := (_mid.get_width() * sc if _mid != null else INF) - (BIG_PAD_L + BIG_PAD_R) * _k()
	_fs = roundi(BIG_FONT * _k())
	while _fs > BIG_FONT_MIN * _k() and _width(font, text) > room:
		_fs -= 2
	_chars.clear()
	_char_x.clear()
	_char_w.clear()
	for i in text.length():
		var w := _width(font, text[i])
		_chars.append(text[i])
		_char_w.append(w)
		_char_x.append(BIG_PAD_L * _k() + _width(font, text.left(i + 1)) - w)  # z kerningiem
	_mid_w = ceili(maxf(MIN_CLOTH * _k(), _width(font, text) + (BIG_PAD_L + BIG_PAD_R) * _k()) / sc)
	if _mid != null:
		_mid_w = mini(_mid_w, _mid.get_width())
	_base_y = roundf((_big_h() + CAP_H * _fs) * 0.5)
	size = Vector2(_len() * sc, _big_h() + CLOTH_SHADOW.y * _k())
	custom_minimum_size = size
	queue_redraw()


## Skala względem pełnego sztandaru.
func _k() -> float:
	return sc / SC


func _width(font: Font, t: String) -> float:
	return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs).x


func _big_h() -> float:
	return (_mid.get_height() if _mid != null else 57) * sc


## Długość całego sztandaru (px grafiki).
func _len() -> int:
	return _cloth_w() + (_tail.get_width() if _tail != null else 62)


## Bieżąca długość pasa tkaniny (px grafiki) – w trakcie zmiany imienia naciąga się z lekkim przerzutem.
func _cloth_w() -> int:
	if _mode != Mode.SWAP:
		return _mid_w
	var k := _ease_back((_at - CLOTH_AT) / CLOTH_S)
	var w := roundi(lerpf(_old_cloth, _mid_w, k))
	return mini(w, _mid.get_width()) if _mid != null else w


# --- ruch ---

static func _ease_out(k: float) -> float:
	return 1.0 - pow(1.0 - clampf(k, 0.0, 1.0), 3.0)


static func _ease_back(k: float) -> float:
	var u := clampf(k, 0.0, 1.0) - 1.0
	return 1.0 + 2.4 * u * u * u + 1.4 * u * u


## Widoczna część sztandaru 0…1.
func _shown() -> float:
	match _mode:
		Mode.IDLE, Mode.SWAP:
			return 1.0
		Mode.HIDDEN:
			return 0.0
		Mode.OUT:
			return _from * (1.0 - pow(clampf(_at / OUT_S, 0.0, 1.0), 2.0))
	if Settings.reduce_motion:
		return clampf(_at / FADE_S, 0.0, 1.0)
	return _ease_out(_at / SLIDE_S)


## Przesunięcie (px ekranu, w pionie skokami piksela grafiki) kolumny `gx` (px grafiki).
func _shift(gx: float) -> Vector2:
	if Settings.reduce_motion:
		return Vector2.ZERO
	var out := Vector2.ZERO
	var cloth := _cloth_w()
	if gx > cloth:  # spoczynek: czubek lekko wiewa
		var tip := (gx - cloth) / float(_len() - cloth)
		out.y = sin(float(_phase) * 0.9 - (gx - cloth) * 0.12) * sc * 1.3 * tip * tip
	if busy():
		out += _drag(clampf(gx / float(_len()), 0.0, 1.0))
	return Vector2(roundf(out.x), roundf(out.y / sc) * sc)


## Wjazd / wyjazd kolumny na `k` (0 – lewa krawędź, 1 – czubek): przeciągnięcie i gasnąca fala materiału.
func _drag(k: float) -> Vector2:
	var out := Vector2(-(1.0 - _shown()) * (_len() * sc + 20.0), 0.0)
	if _mode == Mode.IN:
		var left := 1.0 - _at / IN_S
		out.x += STRETCH * k * sin(PI * clampf((_at - SLIDE_S * 0.6) / 0.24, 0.0, 1.0))
		out.y = sin(k * 8.0 - floorf(_at * RIPPLE_FPS) * 1.7) * RIPPLE * left * (0.25 + 0.75 * k)
	elif _mode == Mode.SWAP:  # fala biegnie w stronę ruchu
		var fade := sin(PI * sqrt(clampf(_at / SWAP_S, 0.0, 1.0)))
		out.y = sin(k * 7.0 + _dir * floorf(_at * RIPPLE_FPS) * 1.7) * SWAP_RIPPLE * fade * (0.15 + 0.85 * k)
	return out


## Widoczność litery `i`: przy wejściu wypisują się jedna po drugiej, przy zmianie imienia wpadają kolejno.
func _letter_alpha(i: int) -> float:
	if Settings.reduce_motion:
		return 1.0
	if _mode == Mode.IN:
		return 1.0 if _at >= TYPE_AT + i * minf(TYPE_STEP, (IN_S - TYPE_AT) / float(_chars.size() + 1)) else 0.0
	return clampf(_drop_k(i) * 1.6, 0.0, 1.0) if _mode == Mode.SWAP else 1.0


## Postęp wpadania nowej litery `i` 0…1 – pierwsza ta, od której idzie ruch.
func _drop_k(i: int) -> float:
	var n := _chars.size()
	var order := i if _dir > 0 else n - 1 - i
	var step := minf(DROP_STEP, (SWAP_S - DROP_AT - DROP_S) / float(maxi(1, n)))
	return clampf((_at - DROP_AT - order * step) / DROP_S, 0.0, 1.0)


## Postęp odlotu starej litery `i` 0…1.
func _blow_k(i: int) -> float:
	var order := i if _dir > 0 else _old_chars.size() - 1 - i
	return clampf((_at - order * BLOW_STEP) / BLOW_S, 0.0, 1.0)


# --- rysunek ---

func _draw() -> void:
	if _mode == Mode.HIDDEN:
		return
	for pass_i in 2:  # 0 – cień na ścianie, 1 – tkanina
		var off := CLOTH_SHADOW * _k() if pass_i == 0 else Vector2.ZERO
		var col := Color(Pal.INK, SHADOW_A) if pass_i == 0 else Color.WHITE
		_strips(_mid, 0, _cloth_w(), off, col)
		_strips(_tail, _cloth_w(), _len(), off, col)
	_seam()
	_draw_text()


## Pas urywa się w dowolnym miejscu tkaniny – lustrzany początek końcówki narasta przed łączeniem i kryje szew.
func _seam() -> void:
	if _tail == null:
		return
	for j in SEAM:
		var x := _cloth_w() - 1 - j
		var s0 := _shift(x)
		var dst := Rect2(Vector2(x * sc, 0) + s0, Vector2(sc + _shift(x + 1).x - s0.x, _big_h()))
		draw_texture_rect_region(_tail, dst, Rect2(j, 0, 1, _tail.get_height()),
			Color(Color.WHITE, 1.0 - float(j) / SEAM))


## Paski tkaniny `tex` od `a` do `b` (px grafiki).
func _strips(tex: Texture2D, a: int, b: int, off: Vector2, col: Color) -> void:
	for x in range(a, b, STRIP):
		var w := mini(STRIP, b - x)
		var s0 := _shift(x)
		var dst := Rect2(Vector2(x * sc, 0) + s0 + off, Vector2(w * sc + _shift(x + w).x - s0.x, _big_h()))
		if tex != null:
			draw_texture_rect_region(tex, dst, Rect2(x - a, 0, w, tex.get_height()), col)
		else:
			draw_rect(dst.grow_individual(0, -15, 0, -15), Pal.SCAB * col)


func _draw_text() -> void:
	if _mode == Mode.SWAP:
		var gone := PackedVector2Array()
		var fade := PackedFloat32Array()
		for i in _old_chars.size():
			var k := _blow_k(i)
			gone.append(Vector2(_old_x[i] - _dir * BLOW_DX * k * k, _base_y) + _shift(_old_x[i] / sc))
			fade.append(1.0 - k)
		_draw_letters(_old_chars, gone, fade)
	var at := PackedVector2Array()
	var alpha := PackedFloat32Array()
	for i in _chars.size():
		var p := Vector2(_char_x[i], _base_y) + _shift((_char_x[i] + _char_w[i] * 0.5) / sc)
		if _mode == Mode.SWAP:
			p.x += _dir * DROP_DX * (1.0 - _ease_back(_drop_k(i)))
		at.append(p)
		alpha.append(_letter_alpha(i))
	_draw_letters(_chars, at, alpha)


## Litery warstwami (cień, obrys, litera), żeby obrys nie wchodził na sąsiada.
func _draw_letters(chars: PackedStringArray, at: PackedVector2Array, alpha: PackedFloat32Array) -> void:
	var font := title_font()
	for pass_i in 3:
		for i in chars.size():
			var a := alpha[i]
			if a <= 0.0:
				continue
			match pass_i:
				0:
					draw_string_outline(font, at[i] + TEXT_SHADOW * _k(), chars[i], HORIZONTAL_ALIGNMENT_LEFT, -1, _fs,
						roundi(OUTLINE * _k()), Color(Pal.INK, a))
				1:
					draw_string_outline(font, at[i], chars[i], HORIZONTAL_ALIGNMENT_LEFT, -1, _fs, roundi(OUTLINE * _k()),
						Color(Pal.VOID_DEEP, a))
				2:
					draw_string(font, at[i], chars[i], HORIZONTAL_ALIGNMENT_LEFT, -1, _fs, Color(Pal.FLESH, a))
