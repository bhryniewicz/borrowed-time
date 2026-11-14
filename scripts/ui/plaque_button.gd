# PlaqueButton – przycisk-tabliczka (Z15, D211; plan przeglądu §2 „Przycisk – wspólny komponent dla całej gry”).
# Żelazna tabliczka z nitami w rogach i czerwoną woskową pieczęcią po lewej, rysowana natywnie w 1920×1080 (UI pixel
# art: tylko Pal, bez gradientów, zaokrągleń i AA – koła schodkami co 2 px, twardy cień `ink`).
# Stany:
#   zwykły      – lico `panel`, blik `ash-light` u góry/z lewej, dół `void-2`, krawędź 4 `ink`, cień 6 `ink`;
#   najechany   – tabliczka +2 px w górę (cień rośnie do 8), nity świecą (`bone` + poświata `bulb-glow`), z pieczęci
#                 kapie kropla wosku (pętla 1,4 s);
#   wciśnięty   – tabliczka −2 px w dół (cień 4), błysk ramki `bone` 0,12 s, dźwięk zamka (AudioHub `ui_lock`, do Z18
#                 zastępczo `ui_click`);
#   nieaktywny  – lico `void-2`, tekst `flesh-dark`, pieczęć `scab`, nity `panel`; bez ruchu i dźwięku;
#   wybrany     – (toggle_mode, np. zakładka) tabliczka wciśnięta na stałe, obwódka `blood`, tekst `bone`.
# `primary` = wyróżniona (jedna na okno): obwódka wewnętrzna `blood` 3 px, tekst `bone` (zwykła – `bone-shade`).
# „Ogranicz ruch” (Settings.reduce_motion): bez kropli i bez przesunięć ±2 px (nity i błysk zostają – to nie ruch).
# `sub` – druga linia małą czcionką (hd-label 16, np. stan zapisu przy CONTINUE). Napis i druga linia są wyśrodkowane
# w całej tabliczce; pieczęć jest ozdobą na lewej krawędzi (długi napis poszerza tabliczkę symetrycznie).
# Napis to zwykły `Button.text` (testy i czytniki go widzą), rysowany jednak przez _draw (font Theme `LabelPlaque`/
# `LabelTitle`) – kolory fontu Buttona są przezroczyste. Kliknięcie przez sygnał `pressed` jak w Button.
class_name PlaqueButton
extends Button

const SHADOW := 6
const EDGE := 4
const BEVEL := 4
const LIFT := 2
const RIVET := 10
const RIVET_IN := 12
const SEAL_R := 22
const SEAL_X := 40
const FLASH_S := 0.12
const DRIP_PERIOD := 1.4
const DRIP_GROW := 0.5
const DRIP_FALL := 0.45
const DRIP_DIST := 34.0
const SUB_GAP := 6
const SEAL_GAP := 8  # odstęp napisu od pieczęci (po obu stronach – symetrycznie)
const TEXT_PAD := 16  # margines napisu bez pieczęci

## Wyróżniona tabliczka (jedna na okno): obwódka `blood`, tekst `bone`.
@export var primary := false
## Druga linia (mała czcionka) – pusta = brak.
@export var sub := "":
	set(v):
		sub = v
		if is_node_ready():
			_fit_width()
		queue_redraw()
## Styl napisu: `LabelPlaque` (32, menu główne) albo `LabelTitle` (24, okna i Ustawienia).
@export var text_style: StringName = &"LabelTitle"
## Pieczęć po lewej (małe tabliczki, np. zakładki – bez pieczęci).
@export var seal := true
## Podgląd stanu bez myszy (sceny zrzutów, system designu): `hover` / `pressed`; puste = stan z wejścia.
@export var preview_state: StringName = &""

var _flash := 0.0
var _drip_t := 0.0
var _hover := false


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	for st: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(st, empty)
	var clear := Color(Pal.VOID, 0.0)
	for c: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color",
			&"font_focus_color", &"font_disabled_color", &"font_outline_color"]:
		add_theme_color_override(c, clear)


func _ready() -> void:
	_fit_width()
	mouse_entered.connect(func() -> void:
		_hover = true
		_drip_t = 0.0
		if not disabled:
			AudioHub.play("ui_hover")
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_hover = false
		queue_redraw())
	button_down.connect(func() -> void:
		if disabled:
			return
		_flash = FLASH_S
		if not AudioHub.play("ui_lock"):  # Z18: dźwięk zamka; do tego czasu klik UI
			AudioHub.play("ui_click")
		queue_redraw())
	button_up.connect(queue_redraw)
	toggled.connect(func(_on: bool) -> void: queue_redraw())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: queue_redraw())


## Tabliczka w kodzie: napis, druga linia, wyróżnienie, rozmiar (px ekranu 1920×1080).
static func make(caption: String, size_px: Vector2, is_primary := false, sub_line := "",
		style: StringName = &"LabelTitle") -> PlaqueButton:
	var b := PlaqueButton.new()
	b.text = caption
	b.sub = sub_line
	b.primary = is_primary
	b.text_style = style
	b.custom_minimum_size = size_px
	return b


## Najmniejsza szerokość tabliczki, przy której wyśrodkowany napis (i druga linia) nie nachodzi na pieczęć:
## szerokość tekstu + po obu stronach margines pieczęci (symetrycznie) + cień.
func needed_width() -> float:
	var f := _font(text_style)
	var tw := f.get_string_size(text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1,
		get_theme_font_size(&"font_size", text_style)).x
	if sub != "":
		var sf := _font(&"LabelLabel")
		tw = maxf(tw, sf.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1,
			get_theme_font_size(&"font_size", &"LabelLabel")).x)
	var side: float = float(SEAL_X + SEAL_R + SEAL_GAP) if seal else float(EDGE + BEVEL + TEXT_PAD)
	return ceilf(tw + side * 2.0 + SHADOW)


## Poszerza `custom_minimum_size.x` do `needed_width()` (nigdy nie zwęża).
func _fit_width() -> void:
	var need := needed_width()
	if custom_minimum_size.x < need:
		custom_minimum_size = Vector2(need, custom_minimum_size.y)


func _process(delta: float) -> void:
	var flashing := _flash > 0.0
	if flashing:
		_flash = maxf(0.0, _flash - delta)
	var dripping := _hovered() and seal and not Settings.reduce_motion
	if dripping:
		_drip_t = fmod(_drip_t + delta, DRIP_PERIOD)
	if flashing or dripping:
		queue_redraw()


func _hovered() -> bool:
	return not disabled and (_hover or has_focus() or preview_state == &"hover")


func _sunk() -> bool:
	return not disabled and (preview_state == &"pressed" or get_draw_mode() == DRAW_PRESSED
		or get_draw_mode() == DRAW_HOVER_PRESSED)


func _draw() -> void:
	var w := size.x - SHADOW
	var h := size.y - SHADOW
	var dy := 0.0
	if not Settings.reduce_motion and not disabled:
		if _sunk():
			dy = LIFT
		elif _hovered():
			dy = -LIFT
	# twardy cień (stoi w miejscu – tabliczka unosi się nad nim / wciska w niego)
	draw_rect(Rect2(SHADOW, SHADOW, w, h), Pal.INK)
	var r := Rect2(0, dy, w, h)
	var face := Pal.VOID_2 if disabled else Pal.PANEL
	var hi := Pal.PANEL if disabled else Pal.ASH_LIGHT
	var lo := Pal.VOID if disabled else Pal.VOID_2
	var edge := Pal.BONE if _flash > 0.0 or preview_state == &"pressed" else Pal.INK
	draw_rect(r, edge)
	var inner := r.grow(-EDGE)
	draw_rect(inner, face)
	draw_rect(Rect2(inner.position, Vector2(inner.size.x, BEVEL)), hi)
	draw_rect(Rect2(inner.position, Vector2(BEVEL, inner.size.y)), hi)
	draw_rect(Rect2(inner.position.x, inner.end.y - BEVEL, inner.size.x, BEVEL), lo)
	draw_rect(Rect2(inner.end.x - BEVEL, inner.position.y + BEVEL, BEVEL, inner.size.y - BEVEL), lo)
	var picked := toggle_mode and button_pressed
	if (primary or picked) and not disabled:
		_frame(inner.grow(-BEVEL - 2), Pal.BLOOD, 3)
	# nity w rogach
	var lit := _hovered()
	for c: Vector2 in [Vector2(inner.position.x + RIVET_IN - EDGE, inner.position.y + RIVET_IN - EDGE),
			Vector2(inner.end.x - RIVET_IN - RIVET + EDGE, inner.position.y + RIVET_IN - EDGE),
			Vector2(inner.position.x + RIVET_IN - EDGE, inner.end.y - RIVET_IN - RIVET + EDGE),
			Vector2(inner.end.x - RIVET_IN - RIVET + EDGE, inner.end.y - RIVET_IN - RIVET + EDGE)]:
		_rivet(c.round(), lit)
	# pieczęć woskowa po lewej + kropla
	# runda 2 (14.11): pieczęć to ozdoba na lewej krawędzi, nie element układu – napis wyśrodkowany w całej tabliczce;
	# długi napis poszerza tabliczkę symetrycznie (`_fit_width`), żeby nie nachodził na pieczęć
	if seal:
		var sc := Vector2(r.position.x + SEAL_X, r.position.y + roundf(h * 0.5))
		_seal(sc)
		if lit and not Settings.reduce_motion:
			_drip(sc)
	if has_focus() and not disabled:
		_frame(r.grow(7), Pal.BONE, 3)
	var pad := EDGE + BEVEL
	_text(Rect2(r.position.x + pad, r.position.y, w - pad * 2.0, h), picked)


## Ramka z 4 prostokątów (bez zaokrągleń), grubość `t` do środka prostokąta `r`.
func _frame(r: Rect2, c: Color, t: int) -> void:
	draw_rect(Rect2(r.position, Vector2(r.size.x, t)), c)
	draw_rect(Rect2(r.position.x, r.end.y - t, r.size.x, t), c)
	draw_rect(Rect2(r.position.x, r.position.y + t, t, r.size.y - 2 * t), c)
	draw_rect(Rect2(r.end.x - t, r.position.y + t, t, r.size.y - 2 * t), c)


func _rivet(p: Vector2, lit: bool) -> void:
	if lit:
		draw_rect(Rect2(p - Vector2(4, 4), Vector2(RIVET + 8, RIVET + 8)), Pal.BULB_GLOW)
		draw_rect(Rect2(p - Vector2(2, 2), Vector2(RIVET + 4, RIVET + 4)), Pal.BULB_GLOW)
	draw_rect(Rect2(p, Vector2(RIVET, RIVET)), Pal.VOID)
	var body := Pal.PANEL if disabled else (Pal.BONE if lit else Pal.FLESH_DARK)
	draw_rect(Rect2(p + Vector2(2, 2), Vector2(RIVET - 4, RIVET - 4)), body)
	if not disabled:
		draw_rect(Rect2(p + Vector2(2, 2), Vector2(2, 2)), Pal.BONE if lit else Pal.BONE_SHADE)


## Koło schodkami co 2 px (wiersze prostokątów) – wosk: obwódka `scab`, środek `blood`, blik `flesh`, odcisk `scab`.
func _disc(c: Vector2, rad: float, col: Color) -> void:
	var y := -rad
	while y < rad:
		var yy := y + 1.0
		var half := floorf(sqrt(maxf(0.0, rad * rad - yy * yy)) / 2.0) * 2.0
		if half > 0.0:
			draw_rect(Rect2(c.x - half, c.y + y, half * 2.0, 2), col)
		y += 2.0


func _seal(c: Vector2) -> void:
	var rim := Pal.VOID if disabled else Pal.SCAB
	var wax := Pal.SCAB if disabled else Pal.BLOOD
	_disc(c + Vector2(2, 2), SEAL_R, Pal.INK)
	_disc(c, SEAL_R, rim)
	_disc(c, SEAL_R - 3, wax)
	# odcisk pieczęci: pierścień `scab` i kropka w środku
	_disc(c, SEAL_R - 8, rim)
	_disc(c, SEAL_R - 11, wax)
	draw_rect(Rect2(c - Vector2(2, 2), Vector2(4, 4)), rim)
	if not disabled:
		draw_rect(Rect2(c + Vector2(-SEAL_R + 6, -SEAL_R + 8), Vector2(4, 2)), Pal.FLESH)
		draw_rect(Rect2(c + Vector2(-SEAL_R + 6, -SEAL_R + 10), Vector2(2, 2)), Pal.FLESH)
	# stały zaciek wosku pod pieczęcią
	draw_rect(Rect2(c.x - 2, c.y + SEAL_R - 2, 6, 6), wax)
	draw_rect(Rect2(c.x, c.y + SEAL_R + 4, 2, 2), rim)


## Kropla wosku z zacieku: rośnie (0–0,5 s), spada z przyspieszeniem (0,45 s), potem przerwa.
func _drip(c: Vector2) -> void:
	var t := _drip_t
	var base := Vector2(c.x, c.y + SEAL_R + 6)
	if t < DRIP_GROW:
		var k := t / DRIP_GROW
		var hh := 2.0 + floorf(k * 2.0) * 2.0
		draw_rect(Rect2(base.x - 2, base.y, 4, hh), Pal.BLOOD)
		draw_rect(Rect2(base.x - 2, base.y + hh, 4, 2), Pal.SCAB)
	elif t < DRIP_GROW + DRIP_FALL:
		var k2 := (t - DRIP_GROW) / DRIP_FALL
		var dy := floorf(DRIP_DIST * k2 * k2 / 2.0) * 2.0
		var p := Vector2(base.x - 2, base.y + 4 + dy)
		draw_rect(Rect2(p, Vector2(4, 6)), Pal.BLOOD)
		draw_rect(Rect2(p + Vector2(0, 6), Vector2(4, 2)), Pal.SCAB)
		draw_rect(Rect2(p + Vector2(0, -2), Vector2(2, 2)), Pal.BLOOD)


func _font(style: StringName) -> Font:
	var f := get_theme_font(&"font", style)
	return f if f != null else ThemeDB.fallback_font


func _text(area: Rect2, picked: bool) -> void:
	var cap := text.to_upper()
	var f := _font(text_style)
	var fs := get_theme_font_size(&"font_size", text_style)
	var col := Pal.FLESH_DARK if disabled else (Pal.BONE if primary or picked or _hovered() else Pal.BONE_SHADE)
	var sf := _font(&"LabelLabel")
	var sfs := get_theme_font_size(&"font_size", &"LabelLabel")
	var main_h := f.get_ascent(fs) + f.get_descent(fs)
	var sub_h := (sf.get_ascent(sfs) + sf.get_descent(sfs) + SUB_GAP) if sub != "" else 0.0
	var top := area.position.y + roundf((area.size.y - main_h - sub_h) * 0.5)
	var base := Vector2(area.position.x, top + f.get_ascent(fs)).round()
	draw_string(f, base + Vector2(2, 2), cap, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, fs, Pal.INK)
	draw_string(f, base, cap, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, fs, col)
	if sub != "":
		var sb := Vector2(area.position.x, top + main_h + SUB_GAP + sf.get_ascent(sfs)).round()
		draw_string(sf, sb + Vector2(2, 2), sub, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, sfs, Pal.INK)
		draw_string(sf, sb, sub, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, sfs,
			Pal.FLESH_DARK if disabled else Pal.BONE_SHADE)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED or what == NOTIFICATION_THEME_CHANGED:
		if is_node_ready():
			_fit_width()
