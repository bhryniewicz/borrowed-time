# ResourceRowJ4 – waluty prawego panelu Piwnicy v4 (Z22, D222; makieta ScreenCellar-v4 `.eco`, `.mini`, `.tip`).
# Wiersz 1 (36 px): Krew i Dusze duże – ikona 36 + liczba Silkscreen 32 `bone` z cieniem `ink` 3 (Krew od lewej,
# Dusze do prawej). Wiersz 2 (36 px, 16 px niżej): jeden rząd małych walut wyśrodkowany – Lata, Blizny, Gniazda
# (`used/total`), Złom: plakietka `void` z obrysem `ink` 3 i cieniem 3, ikona 22 + liczba Silkscreen 16
# `bone-shade`; najechanie – liczba `bone` i ramka wewnętrzna `flesh-dark` 2, podpowiedź z SAMĄ nazwą waluty
# (HUD_YEARS / HUD_SCARS / HUD_SLOTS_NAME / HUD_SCRAP; Piasek – tabliczka czasu w HourglassNiche). Pasek Wagi z J4
# usunięty (makieta v4) – strefa Wagi, Passa i Chór zostają w podpowiedziach Krwi i Dusz (F9).
# `blood_anchor` / `souls_anchor` – cel wylatujących liczb łupu (cellar.gd, Z09). UI tylko czyta (Run, Meta,
# snapshot) – nic nie liczy.
# Feedback 14.11 (decyzja autora): wiersz 3 – YearsStripJ4, cienki pasek Lat do Progu z kreskami progów Kajdan
# (`run.years_state`), 4 px pod małymi walutami.
class_name ResourceRowJ4
extends Control

const W := 320
const BIG_H := 36
const MINI_Y := 52
const MINI_H := 36
const STRIP_Y := MINI_Y + MINI_H + 4  # pasek Lat do Progu (feedback 14.11) pod rzędem małych walut
const H := STRIP_Y + YearsStripJ4.H
const BIG_ICON := 36
const MINI_ICON := 22
const PAD_X := 4  # wnętrze plakietki małej waluty (lewo)
const BIG_PAD := 6  # Krew / Dusze od krawędzi wiersza
const PAD_R := 6
const MINI_SEP := 6
const MINI_OUT := 11  # rząd małych walut wystaje o tyle poza W z obu stron (panel 356: x 18−11 … 338+11)
const REFRESH_S := 0.5
## [klucz, id ikony, klucz nazwy w podpowiedzi]
const MINI := [
	[&"years", &"icon_years", "HUD_YEARS"],
	[&"scars", &"icon_scar", "HUD_SCARS"],
	[&"slots", &"icon_slot", "HUD_SLOTS_NAME"],
	[&"scrap", &"icon_scrap", "HUD_SCRAP"],
]

var _blood_icon: TextureRect
var _blood: Label
var _souls: Label
var _souls_icon: TextureRect
var _mini_row: HBoxContainer
var _mini: Dictionary = {}  # klucz → {box: J4Box, label: Label}
var _strip: YearsStripJ4
var _dirty := true
## Samouczek modalny (D250): strefy-cele `blood` / `streak` (ikona + liczba Krwi) i `souls` (Dusze) – bez rysowania.
var _blood_zone: Control
var _souls_zone: Control
var _t := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(W, H)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blood_icon = _hot(UiAssets.boxed(&"icon_blood", Vector2(BIG_ICON, BIG_ICON)))
	_blood = _hot(_big_label())
	_souls = _hot(_big_label())
	_souls.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_souls_icon = _hot(UiAssets.boxed(&"icon_soul", Vector2(BIG_ICON, BIG_ICON)))
	_mini_row = HBoxContainer.new()
	_mini_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mini_row.add_theme_constant_override(&"separation", MINI_SEP)
	_mini_row.alignment = BoxContainer.ALIGNMENT_CENTER
	# D250 (Lata `n/Próg`): rząd na całą szerokość wnętrza panelu (od lewej krawędzi do `ink` przy ekranie)
	_mini_row.position = Vector2(-MINI_OUT, MINI_Y)
	_mini_row.size = Vector2(W + 2 * MINI_OUT, MINI_H)
	add_child(_mini_row)
	for m: Array in MINI:
		_mini[m[0]] = _make_mini(m[1], m[2])
		TutorialHint.tag(_mini[m[0]]["box"], String(m[0]))  # years, scars, slots, scrap
	TutorialHint.tag(self, "currency")
	TutorialHint.tag(_mini[&"years"]["box"], "shackles")  # v4 bez rzędu Kajdan w HUD – Lata/Próg najbliżej
	_blood_zone = _zone(["blood", "streak"])
	_souls_zone = _zone(["souls"])
	_strip = YearsStripJ4.new()
	_strip.name = "YearsStrip"
	_strip.position = Vector2(PAD_X, STRIP_Y)
	_strip.size = Vector2(W - 2 * PAD_X, YearsStripJ4.H)
	add_child(_strip)


func _big_label() -> Label:
	var l := UiBits.label("0", &"LabelPlaque", Pal.BONE)
	l.add_theme_color_override(&"font_shadow_color", Pal.INK)
	l.add_theme_constant_override(&"shadow_offset_x", 3)
	l.add_theme_constant_override(&"shadow_offset_y", 3)
	return l


func _make_mini(icon: StringName, name_key: String) -> Dictionary:
	var box := J4Box.make([[Pal.INK, 3]], Pal.VOID, 3, Vector4(PAD_X, 0, PAD_R, 0))
	box.custom_minimum_size = Vector2(0, MINI_H)
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.tooltip_text = tr(name_key)
	box.set_meta(&"name_key", name_key)
	var row := UiBits.hbox(6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var ic := UiAssets.boxed(icon, Vector2(MINI_ICON, MINI_ICON))
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ic)
	var l := UiBits.label("0", &"LabelLabel", Pal.BONE_SHADE)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	box.add_child(row)
	box.mouse_entered.connect(_hover.bind(box, l, true))
	box.mouse_exited.connect(_hover.bind(box, l, false))
	_mini_row.add_child(box)
	return {"box": box, "label": l}


## Najechanie: liczba `bone`, ramka wewnętrzna `flesh-dark` 2 (makieta `.m.hov`).
static func _hover(box: J4Box, l: Label, on: bool) -> void:
	box.rings = [[Pal.INK, 3], [Pal.FLESH_DARK, 2]] if on else [[Pal.INK, 3]]
	box.pad = Vector4(PAD_X - 2, 0, PAD_R - 2, 0) if on else Vector4(PAD_X, 0, PAD_R, 0)
	box.restyle()
	l.add_theme_color_override(&"font_color", Pal.BONE if on else Pal.BONE_SHADE)


func _hot(c: Control) -> Control:
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(c)
	return c


func _ready() -> void:
	for s: Signal in [EventBus.life_started, EventBus.currency_changed, EventBus.streak_changed,
			EventBus.scales_changed, EventBus.machine_built, EventBus.machine_dismantled, EventBus.choir_joined,
			EventBus.choir_left, EventBus.choir_seat_bought, EventBus.trophy_hung, EventBus.trophy_burnt,
			EventBus.years_changed, EventBus.scars_changed]:
		s.connect(func(_p: Dictionary) -> void: _dirty = true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		for k: StringName in _mini:
			var b: J4Box = _mini[k]["box"]
			b.tooltip_text = tr(str(b.get_meta(&"name_key")))
		_dirty = true


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:  # Lata płyną strumieniami – odświeżenie co REFRESH_S także bez zdarzenia
		_t = REFRESH_S
		_dirty = true
	if _dirty and is_visible_in_tree():
		_dirty = false
		refresh()


## Środek liczby Krwi / Dusz (globalnie) – cel wylatującego łupu.
func blood_anchor() -> Vector2:
	return _blood_icon.get_global_rect().get_center()


## Z24: punkt pod plakietką Lat (globalnie; dół napisu) – `+2 YEARS` po spłacie Daniny.
func years_anchor() -> Vector2:
	var r := (_mini[&"years"]["box"] as Control).get_global_rect()
	return Vector2(r.get_center().x + 24, r.end.y + 34)


func souls_anchor() -> Vector2:
	return _souls_icon.get_global_rect().get_center()


func refresh() -> void:
	var snap := Run.snapshot() if Run.is_alive else {}
	_blood.text = str(Run.blood)
	_souls.text = str(Run.souls)
	var cp: Dictionary = snap.get("cellar_panel", {})
	var st: Dictionary = cp.get("scar_tree", {})
	# Lata jako `lata / Próg` (decyzja autora 14.11 – samouczek; Próg z widoku Lat `run.years_state.threshold`)
	var thr := int(float((snap.get("years_state", {}) as Dictionary).get("threshold", 0.0)))
	var yrs := int(float(snap.get("years", 0.0)))
	_set_mini(&"years", "%d/%d" % [yrs, thr] if thr > 0 else str(yrs))  # jak Gniazda `used/total` (bez spacji)
	_set_mini(&"scars", str(int(st.get("scars", Meta.scars))))
	_set_mini(&"slots", "%d/%d" % [Run.slots_used, Run.slots_total])
	_set_mini(&"scrap", str(Run.scrap))
	_strip.set_view(snap.get("years_state", {}))
	_place()
	# Passa i strefa Wagi → podpowiedź Krwi (Q-037: mnożnik ze snapshotu)
	var streak: Dictionary = snap.get("streak", {})
	var bt := "%s %d" % [tr("HUD_BLOOD"), Run.blood]
	if int(streak.get("level", 0)) > 0:
		bt += "\n" + tr("HUD_STREAK_FMT").format({"m": "%.2f" % float(streak.get("mult", 1.0))})
		bt += " · %s" % Hourglass.format_seconds(ceili(float(streak.get("left_s", 0.0))))
	var prof: Dictionary = snap.get("profile", {})
	var share := clampf(float(prof.get("blood_share", 0.5)), 0.0, 1.0)
	var zone := str(prof.get("scales", "even"))
	var zt := tr("HUD_SCALES_EVEN")
	if zone == "bloody":
		zt = tr("HUD_SCALES_BLOODY").format({"pct": roundi(share * 100.0)})
	elif zone == "soulful":
		zt = tr("HUD_SCALES_SOULFUL").format({"pct": roundi((1.0 - share) * 100.0)})
	bt += "\n%s · %s" % [tr("HUD_SCALES"), zt]
	_blood.tooltip_text = bt
	_blood_icon.tooltip_text = bt
	# Chór → podpowiedź Dusz (M6 `choir`)
	var ch: Dictionary = snap.get("choir", {})
	var sot := "%s %d\n%s · %s" % [tr("HUD_SOULS"), Run.souls,
		tr("HUD_CHOIR_SEATS_FMT").format({"n": int(ch.get("count", ch.get("choir_count", 0))),
			"seats": int(ch.get("seats", ch.get("choir_slots", 0))), "sp": int(ch.get("special_seats", 0))}),
		tr("HUD_CHOIR_FMT").format({"n": int(ch.get("income", 0)), "s": int(ch.get("every_s", 0))})]
	_souls.tooltip_text = sot
	_souls_icon.tooltip_text = sot


func _set_mini(key: StringName, text: String) -> void:
	var l: Label = _mini[key]["label"]
	if l.text != text:
		l.text = text


## Krew od lewej (BIG_PAD), Dusze do prawej; środki wiersza na y BIG_H / 2.
func _place() -> void:
	_blood.reset_size()
	_souls.reset_size()
	var cy := BIG_H / 2.0
	_at(_blood_icon, BIG_PAD, cy)
	_at(_blood, BIG_PAD + BIG_ICON + 10, cy)
	_at(_souls_icon, W - BIG_PAD - BIG_ICON, cy)
	_at(_souls, W - BIG_PAD - BIG_ICON - 10 - _souls.size.x, cy)


	_blood_zone.position = Vector2(0, 0)
	_blood_zone.size = Vector2(_blood.position.x + _blood.size.x + BIG_PAD, BIG_H)
	_souls_zone.position = Vector2(_souls.position.x - BIG_PAD, 0)
	_souls_zone.size = Vector2(W - _souls_zone.position.x, BIG_H)


func _zone(ids: Array) -> Control:
	var z := Control.new()
	z.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for id: String in ids:
		TutorialHint.tag(z, id)
	add_child(z)
	return z


func _at(c: Control, x: float, cy: float) -> void:
	c.position = Vector2(roundf(x), roundf(cy - c.size.y / 2.0))
