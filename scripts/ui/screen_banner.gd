# Sztandar nazwy ekranu w lewym górnym rogu: malowana bordowa tkanina (BannerCloth; autor 24.12.2026 – ta sama na
# wszystkich ekranach) wychodzi od lewej krawędzi ekranu i kończy się postrzępionym końcem. Nieruchoma. Napis gotykiem
# Grenze Gotisch (OFL; wybór autora 22.12.2026 – wszystkie sztandary w grze), `Jak w Tytule`, przygaszony `flesh` z
# ciemnym obrysem `void-deep` i cieniem `ink`, wygładzony (BannerCloth.font). Rozmiar: FONT_SIZE, a gdy napis jest
# dłuższy niż pas tkaniny – zmniejszany, aż się zmieści. Wspólny krój tytułów poza sztandarami: `title_font()` /
# `title_case()`.
#
# API:  ScreenBanner.attach(parent, "SCREEN_TITLE_SHOP")  → dodaje się do parent, kotwica lewy górny róg
#       banner.set_title("SCREEN_TITLE_ALEMBIC")
class_name ScreenBanner
extends Control

const SCALE := 1.5                   # 1 px grafiki (BannerCloth) = 1,5 px ekranu
const TOP_Y := 16                    # górna krawędź tkaniny: środek sztandaru = środek paska trasy (RouteBar.mid_y)
const CONTENT_Y := 122.0             # tu zaczyna się treść pod sztandarem (druki, drzwi, arkusze)
const FONT_PATH := "res://assets/fonts/GrenzeGotisch-Variable.ttf"
const FONT_WEIGHT := 800
const FONT_SIZE := 46                # wielka litera z kreską i ogonek (Ż + ą) mieszczą się w tkaninie z zapasem 10 px
const FONT_MIN := 28
const CAP_MID := 0.305               # środek wersalików nad linią bazową (część rozmiaru; mierzone z kroju)
const SMALL_WORDS: Array[String] = ["of", "the", "and", "w", "z", "i", "do", "na", "dalej?"]  # w środku tytułu małą literą
const TEXT_PAD_L := 28               # px ekranu: odstęp napisu od lewej krawędzi ekranu
const TEXT_PAD_R := 18               # px ekranu: odstęp napisu od początku postrzępionego końca
const SHADOW := Vector2(0, 6)        # cień sztandaru na ścianie (px ekranu)
const SHADOW_A := 0.45
const SPARE := 2.0                   # zapas wysokości węzła pod tkaniną (px ekranu)

static var _font: Font

var title_key: String = ""
var _label: Label
var _mid_w := 0  # px grafiki: użyta długość pasa tkaniny (pod napis)


## Tworzy sztandar, dodaje do `parent` i kotwiczy w lewym górnym rogu pola rodzica.
static func attach(parent: Node, key: String) -> ScreenBanner:
	var b := ScreenBanner.new()
	b.name = "ScreenBanner"
	parent.add_child(b)
	b.set_title(key)
	return b


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	z_index = 20
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_override(&"font", BannerCloth.font())
	_label.add_theme_font_size_override(&"font_size", FONT_SIZE)
	_label.add_theme_color_override(&"font_color", Pal.FLESH)
	_label.add_theme_color_override(&"font_outline_color", Pal.VOID_DEEP)
	_label.add_theme_constant_override(&"outline_size", 6)
	_label.add_theme_color_override(&"font_shadow_color", Pal.INK)
	_label.add_theme_constant_override(&"shadow_offset_x", 0)
	_label.add_theme_constant_override(&"shadow_offset_y", 3)
	_label.add_theme_constant_override(&"shadow_outline_size", 6)
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_label)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2(0, TOP_Y)
	_relayout()


## Zmienia napis (klucz z locale/strings.csv) i dopasowuje długość tkaniny.
func set_title(key: String) -> void:
	title_key = key
	_label.text = _caption()
	_relayout()


## Krój tytułów: Grenze Gotisch, grubość FONT_WEIGHT.
static func title_font() -> Font:
	if _font == null:
		var fv := FontVariation.new()
		fv.base_font = load(FONT_PATH)
		fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): FONT_WEIGHT}
		_font = fv
	return _font


## `WIELKIE LITERY` → `Jak w Tytule`; liczby rzymskie zostają wielkie, SMALL_WORDS w środku – małe.
static func title_case(text: String) -> String:
	var words := PackedStringArray()
	for w in text.split(" ", false):
		var low := w.to_lower()
		if w == w.to_upper() and w.lstrip("IVX") == "" and (w != "I" or "·" in text):
			words.append(w)
		elif not words.is_empty() and SMALL_WORDS.has(low):
			words.append(low)
		else:
			words.append(low.left(1).to_upper() + low.substr(1))
	return " ".join(words)


func _caption() -> String:
	return title_case(tr(title_key))


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and title_key != "" and _label != null:
		_label.text = _caption()
		_relayout()


## Wysokość samej tkaniny (px ekranu) – oś sztandaru to `position.y` + połowa.
func cloth_height() -> float:
	return _cloth_h()


func _cloth_h() -> float:
	return BannerCloth.HEIGHT * SCALE


func _tail_w() -> float:
	return BannerCloth.TAIL * SCALE


## Linia bazowa napisu `px` na tkaninie wysokiej na `h`: środek wielkich liter w środku tkaniny (kreski i ogonki się
## nie liczą – mieszczą się w zapasie).
static func baseline(h: float, px: int) -> float:
	return roundf(h * 0.5 + CAP_MID * px)


func _relayout() -> void:
	if _label == null:
		return
	var room := BannerCloth.MID_MAX * SCALE - TEXT_PAD_L - TEXT_PAD_R
	var font := BannerCloth.font()
	var fs := FONT_SIZE
	while fs > FONT_MIN and font.get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		fs -= 1
	_label.add_theme_font_size_override(&"font_size", fs)
	var text_w := ceilf(font.get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var want := (text_w + TEXT_PAD_L + TEXT_PAD_R) / SCALE
	_mid_w = mini(ceili(want), BannerCloth.MID_MAX)
	var h := _cloth_h()
	var line_h := font.get_height(fs)
	_label.size = Vector2(text_w, line_h)
	_label.position = Vector2(TEXT_PAD_L, baseline(h, fs) - roundf(font.get_ascent(fs)))
	size = Vector2(ceilf(_mid_w * SCALE + _tail_w()), h + SHADOW.y + SPARE)
	custom_minimum_size = size
	queue_redraw()


func _draw() -> void:
	var n := _mid_w + BannerCloth.TAIL
	BannerCloth.draw(self, n, SCALE, SHADOW, Color(Pal.INK, SHADOW_A))
	BannerCloth.draw(self, n, SCALE, Vector2.ZERO, Color.WHITE)
