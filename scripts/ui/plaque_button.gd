# PlaqueButton – przycisk-tabliczka, jeden komponent dla wszystkich przycisków tekstowych gry (Z15, D211; nowa
# grafika 15.11.2026 – `_incoming/INSTRUKCJA_DLA_LLM.md` cz. 2, opis: docs/grafika/02_komponenty.md „PlaqueButton”).
# Żelazna tabliczka z rdzą i czerwoną lampką to bitmapa (`data/assets.json`, id `ui_btn*`, filtr Nearest) rysowana
# jako `StyleBoxTexture` 9-slice (marginesy z pola `nine_slice` manifestu) – lampka i nity zostają w rogach,
# rozciąga się tylko środek. Wysokość tabliczki zawsze jak tekstury: 75 px (menu główne; żądana wysokość ≥ 72) albo
# 64 px (okna, zakładki, pary wyboru); szerokość dowolna. `sub` (druga linia, np. CONTINUE) = tabliczka duża 580×124
# bez 9-slice.
# Tekstura: `seal` (lampka, domyślnie) → `ui_btn` / `ui_btn_64`; bez lampki albo tabliczka < 200 px → `ui_btn_nolamp*`.
# Stany: zwykły – bez przyrostka, napis `bone-shade`; najechany / fokus – `_hover`, napis `bone`, tabliczka +2 px
# w górę; wciśnięty – `_hover`, 2 px w dół (min. 0,12 s) + dźwięk zamka; `primary` i wybrana zakładka (`toggle_mode`
# + wciśnięty) – na stałe `_hover`, napis `bone`, bez ruchu; nieaktywny – `_disabled`, napis `flesh-dark`, bez ruchu
# i dźwięku. „Ogranicz ruch” – bez przesunięć. Cień tabliczki 6 px `ink` (twardy prostokąt, nie w grafice).
# Napis: Silkscreen wielkimi literami, odstęp liter 2 px, cień 2 px `ink`; 32 przy 75 px, 24 przy 64 px; wyśrodkowany
# w całej tabliczce (lampka to ozdoba przy lewej krawędzi – długi napis poszerza tabliczkę symetrycznie).
# Napis to zwykły `Button.text` (testy i czytniki go widzą), rysowany przez _draw – kolory fontu Buttona przezroczyste.
class_name PlaqueButton
extends Button

const SHADOW := 6
const LIFT := 2
const PRESS_S := 0.12
const TALL_MIN := 72  # żądana wysokość ≥ 72 → tabliczka 75 px (menu główne), mniej → 64 px (okna)
const NARROW := 200  # węższa tabliczka – bez lampki
const TEXT_GAP := 8  # napis od marginesu tekstury (po obu stronach – symetrycznie)
const SUB_GAP := 12
const LETTER_SPACING := 2
const TEXT_SHADOW := 2
const ID_LAMP := &"ui_btn"
const ID_LAMP_64 := &"ui_btn_64"
const ID_NOLAMP := &"ui_btn_nolamp"
const ID_NOLAMP_64 := &"ui_btn_nolamp_64"
const ID_LARGE := &"ui_btn_large"

## Wyróżniona tabliczka (jedna na okno): na stałe tekstura `_hover`, napis `bone`.
@export var primary := false:
	set(v):
		primary = v
		queue_redraw()
## Druga linia (Silkscreen 16) – ustawiona = tabliczka duża 580×124; pusta = brak.
@export var sub := "":
	set(v):
		sub = v
		if is_node_ready():
			_fit()
		queue_redraw()
## Styl napisu (`LabelPlaque` 32 / `LabelTitle` 24); pusty = wg wysokości tabliczki (75 → 32, 64 → 24).
@export var text_style: StringName = &""
## Lampka po lewej (`false` – zakładki, pary wyboru).
@export var seal := true:
	set(v):
		seal = v
		if is_node_ready():
			_fit()
		queue_redraw()
## Napis `alarm` – tylko akcja grożąca utratą (np. sprzedaż = śmierć w Lombardzie).
@export var warn := false:
	set(v):
		warn = v
		queue_redraw()
## Podgląd stanu bez myszy (sceny zrzutów, system designu): `hover` / `pressed`; puste = stan z wejścia.
@export var preview_state: StringName = &""

static var _boxes: Dictionary = {}
static var _fonts: Dictionary = {}

var _press := 0.0
var _hover := false
var _content_w := 0.0
var _fitted_text := ""


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var empty := StyleBoxEmpty.new()
	for st: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(st, empty)
	var clear := Color(Pal.VOID, 0.0)
	for c: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color",
			&"font_focus_color", &"font_disabled_color", &"font_outline_color"]:
		add_theme_color_override(c, clear)


func _ready() -> void:
	set_process(false)
	_fit()
	mouse_entered.connect(func() -> void:
		_hover = true
		if not disabled:
			AudioHub.play("ui_hover")
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_hover = false
		queue_redraw())
	button_down.connect(func() -> void:
		if disabled:
			return
		_press = PRESS_S
		set_process(true)
		if not AudioHub.play("ui_lock"):  # Z18: dźwięk zamka; do tego czasu klik UI
			AudioHub.play("ui_click")
		queue_redraw())
	button_up.connect(queue_redraw)
	toggled.connect(func(_on: bool) -> void: queue_redraw())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: queue_redraw())


## Tabliczka w kodzie: napis, rozmiar (px ekranu; wysokość ≥ 72 → 75, mniej → 64), wyróżnienie, druga linia.
static func make(caption: String, size_px: Vector2, is_primary := false, sub_line := "",
		style: StringName = &"") -> PlaqueButton:
	var b := PlaqueButton.new()
	b.text = caption
	b.sub = sub_line
	b.primary = is_primary
	b.text_style = style
	b.custom_minimum_size = size_px
	return b


## Tabliczka bez lampki (zakładka, para wyboru, mały przycisk w panelu).
static func make_plain(caption: String, size_px: Vector2 = Vector2.ZERO, is_primary := false) -> PlaqueButton:
	var b := make(caption, size_px, is_primary)
	b.seal = false
	return b


## Tabliczka z własną treścią zamiast napisu (np. napis + cena z ikoną Dusz): `content` wyśrodkowany na licu,
## szerokość = treść + marginesy jak dla napisu. Treść nie unosi się z tabliczką (bez ruchu – tylko tekstura stanu).
static func with_content(content: Control, height := 64, is_primary := false, lamp := true) -> PlaqueButton:
	var b := make("", Vector2(0, height), is_primary)
	b.seal = lamp
	var cc := CenterContainer.new()
	cc.name = "Content"
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.offset_right = -SHADOW
	cc.offset_bottom = -SHADOW
	cc.add_child(content)
	b.add_child(cc)
	var fit := func() -> void:
		b._content_w = content.get_combined_minimum_size().x
		b._fit()
	content.minimum_size_changed.connect(fit)
	fit.call()
	return b


## Wysokość tabliczki (bez cienia): 124 (z `sub`), 75 albo 64.
func plaque_height() -> int:
	return _tex_size(_base_id()).y


## Najmniejsza szerokość kontrolki, przy której wyśrodkowany napis nie wjeżdża na lampkę: szerokość napisu +
## 2 × (lewy margines tekstury + 8) + cień. Tabliczka duża – stała 580 + cień.
func needed_width() -> float:
	var id := _base_id()
	if id == ID_LARGE:
		return float(_tex_size(id).x + SHADOW)
	return _need_for(id)


func _need_for(id: StringName) -> float:
	var side := float(int(_margins(id)[0]) + TEXT_GAP)
	return ceilf(_text_width() + side * 2.0 + SHADOW)


## Szerokość napisu (z odstępem liter) albo treści `with_content` – większa z nich.
func _text_width() -> float:
	var tw := 0.0
	if text != "":
		tw = _font(_style(), LETTER_SPACING).get_string_size(text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1,
			_font_size()).x
	return maxf(tw, _content_w)


## Poszerza `custom_minimum_size.x` do `needed_width()` (nigdy nie zwęża); wysokość ≥ tabliczka + cień.
func _fit() -> void:
	_fitted_text = text
	var id := _base_id()
	var ms := custom_minimum_size
	ms.x = needed_width() if id == ID_LARGE else maxf(ms.x, needed_width())
	ms.y = maxf(ms.y, float(_tex_size(id).y + SHADOW))
	if ms != custom_minimum_size:
		custom_minimum_size = ms


func _tall() -> bool:
	return custom_minimum_size.y >= TALL_MIN


## Rodzina tekstur bez stanu – wąska tabliczka (< 200 px) zawsze bez lampki.
func _base_id() -> StringName:
	if sub != "":
		return ID_LARGE
	var tall := _tall()
	var lamp_id := ID_LAMP if tall else ID_LAMP_64
	var plain_id := ID_NOLAMP if tall else ID_NOLAMP_64
	if not seal:
		return plain_id
	# lampka tylko na tabliczce ≥ 200 px (wąska – bez lampki); szerokość z lampką nigdy mniejsza niż napis +
	# marginesy lampki (`_fit` poszerza), więc napis jej nie zasłoni
	var w := maxf(maxf(size.x, custom_minimum_size.x), _need_for(lamp_id))
	return lamp_id if w - SHADOW >= NARROW else plain_id


func _style() -> StringName:
	if text_style != &"":
		return text_style
	return &"LabelPlaque" if sub != "" or _tall() else &"LabelTitle"


func _font_size() -> int:
	return get_theme_font_size(&"font_size", _style())


func _process(delta: float) -> void:
	_press = maxf(0.0, _press - delta)
	if _press <= 0.0:
		set_process(false)
	queue_redraw()


func _hovered() -> bool:
	return not disabled and (_hover or has_focus() or preview_state == &"hover")


func _sunk() -> bool:
	return not disabled and (preview_state == &"pressed" or _press > 0.0 or get_draw_mode() == DRAW_PRESSED
		or get_draw_mode() == DRAW_HOVER_PRESSED)


func _picked() -> bool:
	return toggle_mode and button_pressed


func _draw() -> void:
	if text != _fitted_text:
		_fit.call_deferred()
	var base := _base_id()
	var ts := _tex_size(base)
	var large := base == ID_LARGE
	var w := float(ts.x) if large else size.x - SHADOW
	var h := float(ts.y)
	var x0 := floorf((size.x - SHADOW - w) * 0.5) if large else 0.0
	var y0 := floorf((size.y - SHADOW - h) * 0.5)
	var picked := _picked()
	var dy := 0.0
	if not Settings.reduce_motion and not disabled and not picked:
		if _sunk():
			dy = LIFT
		elif _hovered():
			dy = -LIFT
	# twardy cień (stoi w miejscu – tabliczka unosi się nad nim / wciska w niego)
	draw_rect(Rect2(x0 + SHADOW, y0 + SHADOW, w, h), Pal.INK)
	var lit := primary or picked or _hovered() or _sunk()
	var id := StringName(String(base) + ("_disabled" if disabled else ("_hover" if lit else "")))
	var r := Rect2(x0, y0 + dy, w, h)
	draw_style_box(_box(id), r)
	var pad := float(int(_margins(base)[2]) + TEXT_GAP)
	_text(Rect2(r.position.x + pad, r.position.y, r.size.x - pad * 2.0, r.size.y), lit)


func _text(area: Rect2, lit: bool) -> void:
	var cap := text.to_upper()
	var fs := _font_size()
	var f := _font(_style(), LETTER_SPACING)
	var col := Pal.FLESH_DARK if disabled else (Pal.ALARM if warn else (Pal.BONE if lit else Pal.BONE_SHADE))
	var sf := _font(&"LabelLabel", 0)
	var sfs := get_theme_font_size(&"font_size", &"LabelLabel")
	var main_h := f.get_ascent(fs) + f.get_descent(fs)
	var sub_h := (sf.get_ascent(sfs) + sf.get_descent(sfs) + SUB_GAP) if sub != "" else 0.0
	var top := area.position.y + roundf((area.size.y - main_h - sub_h) * 0.5)
	var at := Vector2(area.position.x, top + f.get_ascent(fs)).round()
	var sh := Vector2(TEXT_SHADOW, TEXT_SHADOW)
	draw_string(f, at + sh, cap, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, fs, Pal.INK)
	draw_string(f, at, cap, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, fs, col)
	if sub != "":
		var cap2 := sub.to_upper()
		var sb := Vector2(area.position.x, top + main_h + SUB_GAP + sf.get_ascent(sfs)).round()
		draw_string(sf, sb + sh, cap2, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, sfs, Pal.INK)
		draw_string(sf, sb, cap2, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, sfs,
			Pal.FLESH_DARK if disabled else Pal.BONE_SHADE)


## Font stylu Theme z odstępem liter (FontVariation, cache na font + odstęp).
func _font(style: StringName, spacing: int) -> Font:
	var base := get_theme_font(&"font", style)
	if base == null:
		base = ThemeDB.fallback_font
	var key := "%d:%d" % [base.get_instance_id(), spacing]
	if not _fonts.has(key):
		var fv := FontVariation.new()
		fv.base_font = base
		fv.spacing_glyph = spacing
		_fonts[key] = fv
	return _fonts[key]


## Marginesy 9-slice [lewy, górny, prawy, dolny] z manifestu (pole `nine_slice`; brak – 0, rozmiar stały).
static func _margins(id: StringName) -> Array:
	var m: Variant = UiAssets.entry(id).get("nine_slice", null)
	if m is Array and (m as Array).size() == 4:
		return m
	return [0, 0, 0, 0]


static func _tex_size(id: StringName) -> Vector2i:
	return UiAssets.frame_size(id, Vector2i(478, 64))


## StyleBoxTexture tabliczki po id (cache): 9-slice z manifestu, rozciąganie STRETCH, środek rysowany.
static func _box(id: StringName) -> StyleBoxTexture:
	if _boxes.has(id):
		return _boxes[id]
	var base := StringName(String(id).trim_suffix("_hover").trim_suffix("_disabled"))
	var m := _margins(base)
	var sb := StyleBoxTexture.new()
	sb.texture = UiAssets.texture(id, _tex_size(base))
	sb.texture_margin_left = float(m[0])
	sb.texture_margin_top = float(m[1])
	sb.texture_margin_right = float(m[2])
	sb.texture_margin_bottom = float(m[3])
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.draw_center = true
	_boxes[id] = sb
	return sb


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED or what == NOTIFICATION_THEME_CHANGED:
		if is_node_ready():
			_fit()
