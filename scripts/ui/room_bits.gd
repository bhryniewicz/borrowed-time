# Klocki ekranów-nakładek pola gry M4 (Lada, Zaplecze, Lombard – D249, Złomowisko) wg CSS
# ScreenDemonCounter / ScreenBackroom / ScreenChapel (system designu v138): napis działu na ścianie (.rm-wall),
# plakietka obiektu mapy
# (.rm-lbl), cena pod towarem (.rm-ptag), `THE SAND STILL FALLS · n WAITING` (.ov-badge--run), pasek przejść
# (.rm-nav), przycisk powrotu (.ov-back). Kolory tylko Pal / Theme; teksty podaje wołający (tr()). Nic nie liczy.
class_name RoomBits
extends RefCounted

## Pole nakładki = pole gry Piwnicy (makieta .ov: 1416×960 od 60,60 ramy).
const FIELD := Vector2(1416, 960)
const NAV_BOTTOM := 22  # .rm-nav bottom:22
const BACK_POS := Vector2(40, 22)  # .ov-back--left: left 40, bottom 22
const BADGE_RIGHT := 40  # .ov-badge--run right:40, top:22
const BADGE_TOP := 22
## Liczba w `UI_WORKSHOP_DISCOUNT` (`WORKSHOP -{pct}% SAND`) – ścieżka balance.json, formatuje TextFmt (Q-095, Q-116).
const WORKSHOP_ARGS := {"pct": ["backroom.workshop_build_sand_mult", "inv_pct"]}


## Napis działu na ścianie: tytuł 24 + dopisek 16 `flesh` (PAID IN BLOOD, FLESH PAWNSHOP…).
static func wall(title: String, sub := "") -> PanelContainer:
	var p := UiBits.panel(&"PanelRoomWall")
	var row := UiBits.hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(UiBits.label(title, &"LabelTitle"))
	if sub != "":
		var s := UiBits.label(sub, &"LabelMuted")
		s.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		row.add_child(s)
	p.add_child(row)
	return p


## Plakietka obiektu mapy (.rm-lbl): nazwa 16 `bone` + linia stanu 16 (`flesh`, zamknięte `flesh-dark`).
static func map_label(name: String, line: Control) -> PanelContainer:
	var p := UiBits.panel(&"PanelMapLabel")
	var col := UiBits.vbox(4)
	var n := UiBits.label(name)
	n.uppercase = true
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(n)
	if line != null:
		line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(line)
	p.add_child(col)
	return p


## Cena (ikona waluty + liczba) w wierszu; `poor` → liczba `alarm` (F9: zawsze liczbą).
static func price_row(currency: String, price: int, variation: StringName = &"LabelLabel", poor := false,
		dark := false, icon_scale := 2) -> HBoxContainer:
	var row := UiBits.hbox(6)
	row.add_child(currency_icon(currency, icon_scale))
	var l := UiBits.label(str(price), variation)
	if poor:
		l.add_theme_color_override(&"font_color", Pal.ALARM)
	elif dark:
		l.add_theme_color_override(&"font_color", Pal.VOID)
	row.add_child(l)
	return row


## Ikona waluty Lady: Krew, Dusze, Lata (`icon_years`).
static func currency_icon(currency: String, scale := 2) -> TextureRect:
	if currency == "years":
		return UiBits.icon(&"icon_years", scale)
	return UiBits.currency_icon(currency, false, scale)


## Plakietka „czas płynie” (.ov-badge--run): `THE SAND STILL FALLS · n WAITING`.
static func badge_run() -> PanelContainer:
	var p := UiBits.panel(&"PanelBadgeRun")
	var l := UiBits.label("", &"LabelTitle", Pal.FLESH)
	l.name = &"Text"
	p.add_child(l)
	return p


static func set_badge_run(p: PanelContainer) -> void:
	var l := p.get_node(^"Text") as Label
	l.text = TranslationServer.translate("UI_SAND_STILL_FALLS_FMT").format({"n": waiting()})
	p.reset_size()
	p.position = Vector2(FIELD.x - BADGE_RIGHT - p.size.x, BADGE_TOP)


## Liczba Potępionych czekających przy pierścieniach (snapshot `chute`; rynny nie ma – D204) – licznik do napisu.
static func waiting() -> int:
	if not Run.is_alive:
		return 0
	var ch: Dictionary = Run.snapshot().get("chute", {})
	var n := 0
	for r: Variant in ch.get("rings", []):
		if r != null:
			n += 1
	return n


## Przycisk w panelach pomieszczeń (pasek przejść, wybór Maszyny) = PlaqueButton 64 px (15.11: nowa tabliczka
## wszędzie); `primary` – wyróżniona (lampka świeci).
static func small_button(text: String, primary := false) -> PlaqueButton:
	var b := PlaqueButton.make(text, Vector2(0, 64), primary)
	b.focus_mode = Control.FOCUS_NONE
	return b


## Przycisk w prawym panelu 372 px (zakładki MACHINES / HELPERS / CRYSTALS / DEMON): tabliczka 64 px bez lampki,
## napis Silkscreen 16 – wyjątek szerokości (napis 24 z marginesami lampki nie mieści się w panelu).
static func panel_button(text: String, primary := false) -> PlaqueButton:
	var b := small_button(text, primary)
	b.seal = false
	b.text_style = &"LabelLabel"
	return b


## Czas `m:ss` z sekund (wyświetlanie wartości z snapshotu).
## Żeton Warsztatu `WORKSHOP -15% SAND` (budowa i schematy; liczba z balance.json, nie z tekstu). `short` – bez
## nazwy pomieszczenia (plakietka mapy i wiersz ROOMS stoją przy nazwie `WORKSHOP`): `-15% SAND`.
static func workshop_discount(short := false) -> String:
	return TextFmt.desc("UI_WORKSHOP_DISCOUNT_SHORT" if short else "UI_WORKSHOP_DISCOUNT", WORKSHOP_ARGS)


static func mmss(s: float) -> String:
	return Hourglass.format_seconds(maxi(0, ceili(s)))


## Wskaźnik myszy „ręka” i odbieranie kliknięć na kontrolce-obrazku.
static func clickable(c: Control, on_click: Callable) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed \
				and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			c.accept_event()
			on_click.call())


## Tło pola nakładki: grafika 1416×960 (tło ×3 albo posadzka mapy w skali 1).
static func backdrop(id: StringName) -> TextureRect:
	var r := UiAssets.sprite(id)
	r.position = Vector2.ZERO
	return r
