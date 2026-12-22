# ScreenBannerBig – duży sztandar z imieniem postaci (wybór i odblokowanie postaci; decyzje autora 23.12.2026): ta
# sama tkanina co ScreenBanner w powiększeniu ×3 Nearest (celowo rozpikselowana), pas tkaniny dopasowany długością do
# imienia (najmniej MIN_CLOTH), wielki napis Grenze Gotisch rysowany literami w natywnej rozdzielczości (ostry). Inne
# ekrany używają zwykłego ScreenBanner.
# Wejście `play_in()`: wjeżdża z lewej z przeciągnięciem i falą materiału, napis litera po literze; zejście
# `play_out()`: wyjeżdża w lewo. Nową długość ustawia `set_title()`, gdy stary sztandar jest już za krawędzią.
# „Ogranicz ruch” – przenikanie. Ruch dzieje się w środku węzła (`position` należy do ScreenFit).
#
# API:  ScreenBannerBig.attach_big(parent, "CHAR_BUTCHER_NAME") → banner.play_out() → set_title() → play_in()
class_name ScreenBannerBig
extends ScreenBanner

enum Mode { IDLE, IN, OUT, HIDDEN }

const SC := 3.0  # całkowita krotność grafiki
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

var _mode := Mode.IDLE
var _at := 0.0
var _from := 1.0  # ile tkaniny było widać, gdy ruszyło zejście (przerwane wejście)
var _chars: PackedStringArray = []
var _char_x: PackedFloat32Array = []  # lewa krawędź liter (px ekranu)
var _char_w: PackedFloat32Array = []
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


func busy() -> bool:
	return _mode == Mode.IN or _mode == Mode.OUT


func _process(delta: float) -> void:
	super(delta)
	if busy():
		_step(delta)


func _step(delta: float) -> void:
	_at += delta
	var fade := Settings.reduce_motion
	var dur: float = OUT_S if _mode == Mode.OUT else IN_S
	if fade:
		dur = FADE_S
		var k := clampf(_at / dur, 0.0, 1.0)
		modulate.a = k if _mode == Mode.IN else _from * (1.0 - k)
	else:
		modulate.a = 1.0
	if _at >= dur:
		_mode = Mode.IDLE if _mode == Mode.IN else Mode.HIDDEN
	queue_redraw()


func _relayout() -> void:
	if _label == null:
		return
	var font := title_font()
	var text := _label.text
	var room := (_mid.get_width() * SC if _mid != null else INF) - BIG_PAD_L - BIG_PAD_R
	_fs = BIG_FONT
	while _fs > BIG_FONT_MIN and _width(font, text) > room:
		_fs -= 2
	_chars.clear()
	_char_x.clear()
	_char_w.clear()
	for i in text.length():
		var w := _width(font, text[i])
		_chars.append(text[i])
		_char_w.append(w)
		_char_x.append(BIG_PAD_L + _width(font, text.left(i + 1)) - w)  # z kerningiem
	_mid_w = ceili(maxf(MIN_CLOTH, _width(font, text) + BIG_PAD_L + BIG_PAD_R) / SC)
	if _mid != null:
		_mid_w = mini(_mid_w, _mid.get_width())
	_base_y = roundf((_big_h() + CAP_H * _fs) * 0.5)
	size = Vector2(_len() * SC, _big_h() + CLOTH_SHADOW.y)
	custom_minimum_size = size
	queue_redraw()


func _width(font: Font, t: String) -> float:
	return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs).x


func _big_h() -> float:
	return (_mid.get_height() if _mid != null else 57) * SC


## Długość całego sztandaru (px grafiki).
func _len() -> int:
	return _mid_w + (_tail.get_width() if _tail != null else 62)


# --- ruch ---

static func _ease_out(k: float) -> float:
	return 1.0 - pow(1.0 - clampf(k, 0.0, 1.0), 3.0)


## Widoczna część sztandaru 0…1.
func _shown() -> float:
	match _mode:
		Mode.IDLE:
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
	if gx > _mid_w:  # spoczynek: czubek lekko wiewa
		var tip := (gx - _mid_w) / float(_len() - _mid_w)
		out.y = sin(float(_phase) * 0.9 - (gx - _mid_w) * 0.12) * SC * 1.3 * tip * tip
	if busy():
		out += _drag(clampf(gx / float(_len()), 0.0, 1.0))
	return Vector2(roundf(out.x), roundf(out.y / SC) * SC)


## Wjazd / wyjazd kolumny na `k` (0 – lewa krawędź, 1 – czubek): przeciągnięcie i gasnąca fala materiału.
func _drag(k: float) -> Vector2:
	var out := Vector2(-(1.0 - _shown()) * (_len() * SC + 20.0), 0.0)
	if _mode == Mode.IN:
		var left := 1.0 - _at / IN_S
		out.x += STRETCH * k * sin(PI * clampf((_at - SLIDE_S * 0.6) / 0.24, 0.0, 1.0))
		out.y = sin(k * 8.0 - floorf(_at * RIPPLE_FPS) * 1.7) * RIPPLE * left * (0.25 + 0.75 * k)
	return out


## Czy litera `i` jest już wypisana (wejście – jedna po drugiej).
func _letter_on(i: int) -> bool:
	if _mode != Mode.IN or Settings.reduce_motion:
		return true
	return _at >= TYPE_AT + i * minf(TYPE_STEP, (IN_S - TYPE_AT) / float(_chars.size() + 1))


# --- rysunek ---

func _draw() -> void:
	if _mode == Mode.HIDDEN:
		return
	for pass_i in 2:  # 0 – cień na ścianie, 1 – tkanina
		var off := CLOTH_SHADOW if pass_i == 0 else Vector2.ZERO
		var col := Color(Pal.INK, SHADOW_A) if pass_i == 0 else Color.WHITE
		_strips(_mid, 0, _mid_w, off, col)
		_strips(_tail, _mid_w, _len(), off, col)
	_seam()
	_draw_text()


## Pas urywa się w dowolnym miejscu tkaniny – lustrzany początek końcówki narasta przed łączeniem i kryje szew.
func _seam() -> void:
	if _tail == null:
		return
	for j in SEAM:
		var x := _mid_w - 1 - j
		var s0 := _shift(x)
		var dst := Rect2(Vector2(x * SC, 0) + s0, Vector2(SC + _shift(x + 1).x - s0.x, _big_h()))
		draw_texture_rect_region(_tail, dst, Rect2(j, 0, 1, _tail.get_height()),
			Color(Color.WHITE, 1.0 - float(j) / SEAM))


## Paski tkaniny `tex` od `a` do `b` (px grafiki).
func _strips(tex: Texture2D, a: int, b: int, off: Vector2, col: Color) -> void:
	for x in range(a, b, STRIP):
		var w := mini(STRIP, b - x)
		var s0 := _shift(x)
		var dst := Rect2(Vector2(x * SC, 0) + s0 + off, Vector2(w * SC + _shift(x + w).x - s0.x, _big_h()))
		if tex != null:
			draw_texture_rect_region(tex, dst, Rect2(x - a, 0, w, tex.get_height()), col)
		else:
			draw_rect(dst.grow_individual(0, -15, 0, -15), Pal.SCAB * col)


func _draw_text() -> void:
	var font := title_font()
	for pass_i in 3:  # cień, obrys, litera – warstwami, żeby obrys nie wchodził na sąsiada
		for i in _chars.size():
			if not _letter_on(i):
				continue
			var at := Vector2(_char_x[i], _base_y) + _shift((_char_x[i] + _char_w[i] * 0.5) / SC)
			match pass_i:
				0:
					draw_string_outline(font, at + TEXT_SHADOW, _chars[i], HORIZONTAL_ALIGNMENT_LEFT, -1, _fs, OUTLINE,
						Pal.INK)
				1:
					draw_string_outline(font, at, _chars[i], HORIZONTAL_ALIGNMENT_LEFT, -1, _fs, OUTLINE, Pal.VOID_DEEP)
				2:
					draw_string(font, at, _chars[i], HORIZONTAL_ALIGNMENT_LEFT, -1, _fs, Pal.FLESH)
