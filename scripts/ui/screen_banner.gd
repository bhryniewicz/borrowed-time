# Sztandar nazwy ekranu w lewym górnym rogu (v2 – uwagi autora 20.12.2026): dosłownie bordowy sztandar z prawego
# panelu (piksele lewego dolnego sztandaru ramy, bez krzyża) obrócony o 90° – wychodzi poziomo od lewej krawędzi
# ekranu w prawo i kończy się postrzępionym, zwężającym się końcem. Bez drzewca i okuć. Napis gotykiem Grenze Gotisch
# (OFL; wybór autora 22.12.2026 – wszystkie sztandary w grze), `Jak w Tytule`, przygaszony `flesh` (barwa krzyży na
# sztandarach panelu – nie biały) z ciemnym obrysem `void-deep` i cieniem `ink`. Rozmiar: FONT_SIZE, a gdy napis jest
# dłuższy niż pas tkaniny – zmniejszany, aż się zmieści. Wspólny krój tytułów: `title_font()` / `title_case()`.
# Koniec „wiewa” subtelnie: przesunięcie pionowe pasków kolumn końca o 1–2 px ekranu, skokowo (WAVE_FPS); przy
# Settings.reduce_motion nieruchomy. Grafika: 2 części z assets/ui/banner/ (gen: art/v3/gen_screen_banner.py) – pas
# tkaniny pod napis (przycinany do długości napisu) i postrzępiony koniec; ilustracja z ramy panelu – filtr liniowy,
# skala SCALE. Brak plików → prostokąt zastępczy w kolorach Pal.
#
# API:  ScreenBanner.attach(parent, "SCREEN_TITLE_SHOP")  → dodaje się do parent, kotwica lewy górny róg
#       banner.set_title("SCREEN_TITLE_ALEMBIC")
class_name ScreenBanner
extends Control

const SCALE := 1.5                   # 1 px grafiki (= 1 px ramy panelu) = 1,5 px ekranu
const TOP_Y := 34                    # górna krawędź tkaniny na ekranie
const FONT_PATH := "res://assets/fonts/GrenzeGotisch-Variable.ttf"
const FONT_WEIGHT := 800
const FONT_SIZE := 46                # wielka litera z kreską i ogonek (Ż + ą) mieszczą się w tkaninie z zapasem 10 px
const FONT_MIN := 28
const CAP_H := 0.62                  # wysokość wielkiej litery (część rozmiaru) – na niej stoi środek napisu
const SMALL_WORDS: Array[String] = ["of", "the", "and", "w", "z", "i", "do"]  # w środku tytułu małą literą
const TEXT_PAD_L := 28               # px ekranu: odstęp napisu od lewej krawędzi ekranu
const TEXT_PAD_R := 18               # px ekranu: odstęp napisu od początku postrzępionego końca
const TEXT_DY := -1                  # korekta pionowa napisu (px ekranu)
const SHADOW := Vector2(0, 6)        # cień sztandaru na ścianie (px ekranu)
const SHADOW_A := 0.45
const WAVE_FPS := 6.0                # skok fali (klatki/s) – ruch podmianą „klatek”
const WAVE_STRIP := 4                # szerokość paska kolumn końca (px grafiki)
const WAVE_AMP := 2.0                # maks. wychylenie samego końca (px ekranu) – subtelnie

const ID_MID := &"ui_screen_banner_mid"
const ID_TAIL := &"ui_screen_banner_tail"

static var _font: Font

var title_key: String = ""
var _label: Label
var _mid: Texture2D
var _tail: Texture2D
var _t := 0.0
var _phase := -1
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
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # tkanina = piksele ilustracji ramy panelu
	z_index = 20
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_label.add_theme_font_override(&"font", title_font())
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
	if UiAssets.has(ID_MID):
		_mid = UiAssets.texture(ID_MID)
	if UiAssets.has(ID_TAIL):
		_tail = UiAssets.texture(ID_TAIL)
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
	return float(_mid.get_height()) * SCALE if _mid != null else 86.0


func _tail_w() -> float:
	return float(_tail.get_width()) * SCALE if _tail != null else 90.0


func _relayout() -> void:
	if _label == null:
		return
	var room := (_mid.get_width() * SCALE if _mid != null else INF) - TEXT_PAD_L - TEXT_PAD_R
	var font := title_font()
	var fs := FONT_SIZE
	while fs > FONT_MIN and font.get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		fs -= 1
	_label.add_theme_font_size_override(&"font_size", fs)
	var text_w := ceilf(font.get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var want := (text_w + TEXT_PAD_L + TEXT_PAD_R) / SCALE
	_mid_w = int(ceil(want))
	if _mid != null:
		_mid_w = mini(_mid_w, _mid.get_width())
	var h := _cloth_h()
	var line_h := font.get_height(fs)
	_label.size = Vector2(text_w, line_h)
	# linia bazowa tak, by środek wielkich liter wypadł w środku tkaniny (kreski i ogonki – w zapasie)
	_label.position = Vector2(TEXT_PAD_L, TEXT_DY + (h + CAP_H * fs) * 0.5 - font.get_ascent(fs)).round()
	size = Vector2(ceilf(_mid_w * SCALE + _tail_w()), h + SHADOW.y + WAVE_AMP)
	custom_minimum_size = size
	queue_redraw()


func _process(delta: float) -> void:
	if Settings.reduce_motion:
		if _phase != 0:
			_phase = 0
			queue_redraw()
		return
	_t += delta
	var p := int(floor(_t * WAVE_FPS))
	if p != _phase:
		_phase = p
		queue_redraw()


## Przesunięcie pionowe (px ekranu) paska końca od kolumny `tx` (px grafiki końca) – rośnie ku czubkowi.
func _wave_dy(tx: int, tw: int) -> float:
	if Settings.reduce_motion:
		return 0.0
	var k := clampf(float(tx) / maxf(1.0, float(tw)), 0.0, 1.0)
	return roundf(sin(float(_phase) * 0.9 - float(tx) * 0.12) * WAVE_AMP * k * k)


func _draw() -> void:
	for pass_i in 2:  # 0 – cień na ścianie, 1 – sztandar
		var off := SHADOW if pass_i == 0 else Vector2.ZERO
		var mod := Color(Pal.INK, SHADOW_A) if pass_i == 0 else Color.WHITE
		var mw := _mid_w * SCALE
		var h := _cloth_h()
		if _mid != null:
			draw_texture_rect_region(_mid, Rect2(off, Vector2(mw, h)), Rect2(0, 0, _mid_w, _mid.get_height()), mod)
		else:
			draw_rect(Rect2(off, Vector2(mw, h)), Pal.SCAB if pass_i == 1 else mod)
		if _tail != null:
			var tw := _tail.get_width()
			var th := _tail.get_height()
			var tx := 0
			while tx < tw:
				var w := mini(WAVE_STRIP, tw - tx)
				var dy := _wave_dy(tx, tw)
				draw_texture_rect_region(_tail, Rect2(off + Vector2(mw + tx * SCALE, dy), Vector2(w * SCALE, h)),
					Rect2(tx, 0, w, th), mod)
				tx += w
		else:
			var pts := PackedVector2Array([off + Vector2(mw, 0), off + Vector2(mw + _tail_w(), h * 0.5),
				off + Vector2(mw, h)])
			draw_colored_polygon(pts, Pal.SCAB if pass_i == 1 else mod)
