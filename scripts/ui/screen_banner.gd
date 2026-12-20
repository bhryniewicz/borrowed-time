# Sztandar nazwy ekranu w lewym górnym rogu (prośba autora 20.12.2026): drzewiec wychodzi poziomo od lewej
# krawędzi ekranu, z niego ciągnie się w prawo sztandar z tkaniny (scab/blood jak sztandary z krzyżem w piwnicy
# i na panelu bocznym) z postrzępionym końcem; napis nazwy ekranu BTSilkscreenPL, WIELKIE LITERY, bone/bone-shade
# z obrysem void. Koniec tkaniny „wiewa”: przesunięcie pionowe pasków kolumn całymi pikselami grafiki (×SCALE),
# skokowo (bez rozmycia); przy Settings.reduce_motion nieruchomy.
# Grafika: 5 części z assets/ui/banner/ (gen: art/v3/gen_screen_banner.py) – mocowanie (okucie + początek drzewca),
# kafel drzewca, grot, kafel tkaniny pod napis, postrzępiony jaskółczy ogon.
# Brak plików → rysunek zastępczy w kolorach Pal.
#
# API:  ScreenBanner.attach(parent, "SCREEN_TITLE_SHOP")  → dodaje się do parent, kotwica lewy górny róg
#       banner.set_title("SCREEN_TITLE_ALEMBIC")
class_name ScreenBanner
extends Control

const SCALE := 3                     # 1 px grafiki = 3 px ekranu (pixel art UI, Nearest)
const TOP_Y := 34                    # górna krawędź drzewca na ekranie
const FONT_PATH := "res://assets/fonts/BTSilkscreenPL.ttf"
const FONT_SIZE := 40
const TEXT_PAD_L := 8                # px grafiki: odstęp napisu od mocowania
const TEXT_PAD_R := 6                # px grafiki: odstęp napisu od początku postrzępionego końca
const TEXT_DY := 0                   # korekta pionowa napisu (px ekranu)
const CLOTH_Y0 := 5                  # wiersze tkaniny w grafice (z obrysem) – zgodnie z gen_screen_banner.py
const CLOTH_Y1 := 30
const ROD_Y1 := 7                    # dolny obrys drzewca
const FINIAL_OVER := 2               # grot zaczyna się 2 px grafiki za początkiem ogona
const WAVE_FPS := 8.0                # skok fali (klatki/s) – ruch podmianą „klatek”
const WAVE_STRIP := 2                # szerokość paska kolumn (px grafiki)
const WAVE_AMP := 3                  # maks. wychylenie końca ogona (px grafiki)

const ID_MOUNT := &"ui_screen_banner_mount"
const ID_ROD := &"ui_screen_banner_rod"
const ID_FINIAL := &"ui_screen_banner_finial"
const ID_MID := &"ui_screen_banner_mid"
const ID_TAIL := &"ui_screen_banner_tail"

var title_key: String = ""
var _label: Label
var _mount: Texture2D
var _rod: Texture2D
var _finial: Texture2D
var _mid: Texture2D
var _tail: Texture2D
var _t := 0.0
var _phase := -1
var _cloth_w := 0  # px grafiki: szerokość środka (pod napis)


## Tworzy sztandar, dodaje do `parent` i kotwiczy w lewym górnym rogu pola rodzica.
static func attach(parent: Node, key: String) -> ScreenBanner:
	var b := ScreenBanner.new()
	b.name = "ScreenBanner"
	parent.add_child(b)
	b.set_title(key)
	return b


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 20
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.uppercase = true
	var f := load(FONT_PATH) as FontFile
	if f != null:
		_label.add_theme_font_override(&"font", f)
	_label.add_theme_font_size_override(&"font_size", FONT_SIZE)
	_label.add_theme_color_override(&"font_color", Pal.BONE)
	_label.add_theme_color_override(&"font_outline_color", Pal.VOID)
	_label.add_theme_constant_override(&"outline_size", 6)
	_label.add_theme_color_override(&"font_shadow_color", Pal.INK)
	_label.add_theme_constant_override(&"shadow_offset_x", 3)
	_label.add_theme_constant_override(&"shadow_offset_y", 3)
	_label.add_theme_constant_override(&"shadow_outline_size", 6)
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_label)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2(0, TOP_Y)
	if UiAssets.has(ID_MOUNT):
		_mount = UiAssets.texture(ID_MOUNT)
	if UiAssets.has(ID_ROD):
		_rod = UiAssets.texture(ID_ROD)
	if UiAssets.has(ID_FINIAL):
		_finial = UiAssets.texture(ID_FINIAL)
	if UiAssets.has(ID_MID):
		_mid = UiAssets.texture(ID_MID)
	if UiAssets.has(ID_TAIL):
		_tail = UiAssets.texture(ID_TAIL)
	_relayout()


## Zmienia napis (klucz z locale/strings.csv) i dopasowuje długość tkaniny.
func set_title(key: String) -> void:
	title_key = key
	_label.text = tr(key)
	_relayout()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and title_key != "" and _label != null:
		_label.text = tr(title_key)
		_relayout()


func _mount_size() -> Vector2i:
	return Vector2i(_mount.get_size()) if _mount != null else Vector2i(10, 32)


func _tail_size() -> Vector2i:
	return Vector2i(_tail.get_size()) if _tail != null else Vector2i(28, 32)


func _relayout() -> void:
	if _label == null:
		return
	var text_w := _label.get_minimum_size().x
	_cloth_w = int(ceil(text_w / SCALE)) + TEXT_PAD_L + TEXT_PAD_R
	var mw := _mount_size().x
	var h := _mount_size().y
	# pas tkaniny widoczny pod drzewcem: wiersze ROD_Y1 + 1 … CLOTH_Y1 − 1
	_label.size = Vector2(text_w, (CLOTH_Y1 - ROD_Y1 - 1) * SCALE)
	_label.position = Vector2((mw + TEXT_PAD_L) * SCALE, (ROD_Y1 + 1) * SCALE + TEXT_DY)
	size = Vector2((mw + _cloth_w + _tail_size().x) * SCALE, (h + WAVE_AMP) * SCALE)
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


## Przesunięcie pionowe (px grafiki) kolumny `x` licząc od początku tkaniny. Zero pod napisem (czytelność),
## od końca napisu rośnie ku jaskółczemu ogonowi; fala biegnie od drzewca ku końcowi (całe piksele, skokowo).
func _wave_dy(x: int, total: int) -> int:
	if Settings.reduce_motion:
		return 0
	var start := _cloth_w - TEXT_PAD_R
	if x < start:
		return 0
	var k := clampf(float(x - start) / maxf(1.0, float(total - start)), 0.0, 1.0)
	var amp := float(WAVE_AMP) * pow(k, 1.3)
	return int(round(sin(float(_phase) * 0.8 - float(x - start) * 0.28) * amp))


func _draw() -> void:
	var ms := _mount_size()
	var ts := _tail_size()
	var total := _cloth_w + ts.x
	var x := 0
	while x < total:
		var dy := _wave_dy(x, total)
		var sx := (ms.x + x) * SCALE
		if x < _cloth_w:
			var w := mini(WAVE_STRIP, _cloth_w - x)
			w = _draw_mid_strip(x, w, sx, dy)
			x += w
		else:
			var tx := x - _cloth_w
			var w2 := mini(WAVE_STRIP, ts.x - tx)
			_draw_tail_strip(tx, w2, sx, dy, ts)
			x += w2
	# drzewiec nad tkaniną (nieruchomy): kafle od mocowania do grotu
	var fin_x := ms.x + _cloth_w + FINIAL_OVER
	if _rod != null:
		var rw := int(_rod.get_size().x)
		var rx := ms.x
		while rx < fin_x:
			var w3 := mini(rw, fin_x - rx)
			draw_texture_rect_region(_rod, Rect2(rx * SCALE, 0, w3 * SCALE, _rod.get_size().y * SCALE),
				Rect2(0, 0, w3, _rod.get_size().y))
			rx += w3
	else:
		draw_rect(Rect2(ms.x * SCALE, 2 * SCALE, (fin_x - ms.x) * SCALE, 6 * SCALE), Pal.VOID)
		draw_rect(Rect2(ms.x * SCALE, 3 * SCALE, (fin_x - ms.x) * SCALE, 4 * SCALE), Pal.PANEL)
	if _finial != null:
		draw_texture_rect(_finial, Rect2(fin_x * SCALE, 0, _finial.get_size().x * SCALE,
			_finial.get_size().y * SCALE), false)
	if _mount != null:
		draw_texture_rect(_mount, Rect2(0, 0, ms.x * SCALE, ms.y * SCALE), false)
	else:
		draw_rect(Rect2(0, 0, 7 * SCALE, 14 * SCALE), Pal.VOID)
		draw_rect(Rect2(0, 2 * SCALE, ms.x * SCALE, 6 * SCALE), Pal.VOID)
		draw_rect(Rect2(0, 3 * SCALE, ms.x * SCALE, 4 * SCALE), Pal.PANEL)


## Pasek kafla tkaniny; zwraca faktyczną szerokość (nie przekracza krawędzi kafla).
func _draw_mid_strip(x: int, w: int, sx: int, dy: int) -> int:
	if _mid != null:
		var mw := int(_mid.get_size().x)
		var mh := int(_mid.get_size().y)
		var src_x := x % mw
		w = mini(w, mw - src_x)
		draw_texture_rect_region(_mid, Rect2(sx, dy * SCALE, w * SCALE, mh * SCALE), Rect2(src_x, 0, w, mh))
	else:
		draw_rect(Rect2(sx, (CLOTH_Y0 + dy) * SCALE, w * SCALE, (CLOTH_Y1 - CLOTH_Y0 + 1) * SCALE), Pal.VOID)
		draw_rect(Rect2(sx, (CLOTH_Y0 + 1 + dy) * SCALE, w * SCALE, (CLOTH_Y1 - CLOTH_Y0 - 1) * SCALE), Pal.SCAB)
	return w


func _draw_tail_strip(tx: int, w: int, sx: int, dy: int, ts: Vector2i) -> void:
	if _tail != null:
		draw_texture_rect_region(_tail, Rect2(sx, dy * SCALE, w * SCALE, ts.y * SCALE), Rect2(tx, 0, w, ts.y))
	else:
		var cut := int(float(tx) / float(ts.x) * 10.0)
		draw_rect(Rect2(sx, (CLOTH_Y0 + cut / 2 + dy) * SCALE, w * SCALE,
			(CLOTH_Y1 - CLOTH_Y0 - cut) * SCALE), Pal.SCAB)
