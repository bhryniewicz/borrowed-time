# ResourceRowJ4 – waluty prawego panelu Piwnicy v5 (paczka autora `pakiet 2`, 27.11.2026, PANEL_BOCZNY_INSTRUKCJA §5).
# Trzy równe kolumny w slotach ramy `cur_blood`, `cur_souls`, `cur_slots` (SidePanelSlots): ikona wyśrodkowana nad
# liczbą Silkscreen 24 `bone-shade` (cień `ink` 2; najechanie – `bone`); 18.12.2026: liczby ≥ 1000 skrócone
# (UiBits.short_num: 1100 → „1.1k”), dokładna wartość w podpowiedzi; rozmiar 40 → 24 (do 5 znaków w slocie 94 px).
# Krew, Dusze, Gniazda `used/total` (zębatka; w referencji `1/4` – rekomendacja Reżysera 27.11: liczba Maszyn /
# Gniazd, nie Złom). Podpowiedź z SAMĄ nazwą waluty
# (Z22) + szczegóły jak dotąd (Krew: Passa i Waga, Dusze: Chór). Lata – pasek YearsStripJ4 w gzymsie pod walutami
# (slot `years_strip`); Blizny i Złom w podpowiedzi klepsydry (HourglassNiche). Pasek Krew/Dusze i rząd małych walut
# z v4 usunięte (§6).
# 18.12.2026 (decyzje autora): ikony walut nie są już wpieczone w ramę – malowane sprite'y 22×24 ×2 (Nearest, 21
# tokenów, styl ikon zakładek; art/v3/gen_panel_cur_icons.py) nad slotem liczby, mniejsze niż dawne, z większym
# odstępem od górnej krawędzi ramki (kolumna = slot poszerzony w górę o ikonę). Pasek Lat (YearsStripJ4) zdjęty
# z widoku (`SHOW_YEARS_STRIP`; „inaczej go zrealizujemy później”) – węzeł zostaje (kotwica `+2 YEARS`, samouczek).
# `blood_anchor` / `souls_anchor` – cel wylatujących liczb łupu (cellar.gd, Z09), `years_anchor` – Z24.
# UI tylko czyta (Run, Meta, snapshot) – nic nie liczy.
class_name ResourceRowJ4
extends Control

const NUM_SIZE := 24
const NUM_SHADOW := 2
const ICON_GAP_V6 := 6  # dół ikony → góra slotu liczby (ikony rysowane przez grę, v6)
## 18.12.2026 (autor: „padding bottom na liczby minimalnie większy”): liczba o tyle px wyżej niż środek slotu
const NUM_LIFT := 3
## pasek Lat pod walutami – zdjęty z widoku 18.12.2026 (decyzja autora), komponent zostaje
const SHOW_YEARS_STRIP := false
const REFRESH_S := 0.5
## [klucz, id ikony, klucz nazwy w podpowiedzi, slot ramy, cele samouczka]
const COLS := [
	[&"blood", &"side_cur_v6_blood", "HUD_BLOOD", "cur_blood", ["blood", "streak"]],
	[&"souls", &"side_cur_v6_soul", "HUD_SOULS", "cur_souls", ["souls"]],
	[&"slots", &"side_cur_v6_slots", "HUD_SLOTS_NAME", "cur_slots", ["slots"]],
]
## ikony w ramie (v6 do 18.12.2026) – gra rysuje tylko liczby
var _baked := bool(SidePanelSlots.meta("_baked_cur_icons", false))

var _cols: Dictionary = {}  # klucz → {box: Control, icon: TextureRect, label: Label}
var _strip: YearsStripJ4
var _dirty := true
var _t := 0.0
## Automat v3: wygrana już w stanie, ale jeszcze niepokazana (ReelHud dolicza ją, gdy nagroda dolatuje) – prezentacja
var _held: Dictionary = {&"blood": 0, &"souls": 0}
var _bump: Dictionary = {}  # klucz → s od doliczenia
const BUMP_S := 0.12


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ids: Array = []
	for c: Array in COLS:
		ids.append(c[3])
	var box := SidePanelSlots.union(ids + ["years_strip"])
	position = box.position
	size = box.size
	custom_minimum_size = box.size
	for c: Array in COLS:
		var r := SidePanelSlots.rect(c[3])
		var top := 0.0 if _baked else UiAssets.screen_size(c[1]).y + ICON_GAP_V6  # kolumna z ikoną nad slotem
		_cols[c[0]] = _make_col(c[0], c[1], c[2], Rect2(r.position - box.position - Vector2(0, top),
			r.size + Vector2(0, top)))
		_cols[c[0]]["num_h"] = r.size.y
		for h: String in c[4]:
			TutorialHint.tag(_cols[c[0]]["box"], h)
	TutorialHint.tag(self, "currency")
	TutorialHint.tag(self, "scrap")
	TutorialHint.tag(self, "scars")
	var sr := SidePanelSlots.rect("years_strip")
	_strip = YearsStripJ4.new()
	_strip.name = "YearsStrip"
	_strip.position = sr.position - box.position + Vector2(0, roundf((sr.size.y - YearsStripJ4.H) / 2.0))
	_strip.size = Vector2(sr.size.x, YearsStripJ4.H)
	_strip.mouse_filter = Control.MOUSE_FILTER_STOP
	_strip.tooltip_text = tr("HUD_YEARS")
	TutorialHint.tag(_strip, "years")
	TutorialHint.tag(_strip, "shackles")
	if SHOW_YEARS_STRIP:
		add_child(_strip)
	else:  # pasek sam ustawia `visible` – ukryty rodzic zdejmuje go z widoku (pozycja dla kotwicy zostaje)
		var hold := Control.new()
		hold.name = "YearsStripHidden"
		hold.visible = false
		hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(hold)
		hold.add_child(_strip)


## Kolumna: obszar slotu (podpowiedź, najechanie), ikona natywna (Nearest) wyśrodkowana nad liczbą.
func _make_col(key: StringName, icon: StringName, name_key: String, r: Rect2) -> Dictionary:
	var box := Control.new()
	box.name = "Cur_%s" % String(key)
	box.position = r.position
	box.size = r.size
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.tooltip_text = tr(name_key)
	box.set_meta(&"name_key", name_key)
	var ic := TextureRect.new()
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiAssets.set_sprite(ic, icon)  # pixel art ×2 (Nearest) – rozmiar i filtr z manifestu
	ic.visible = not _baked  # v6 do 18.12: ikony walut w ramie
	box.add_child(ic)
	var l := UiBits.label("0", &"LabelTitle", Pal.BONE_SHADE)
	l.add_theme_font_size_override(&"font_size", NUM_SIZE)
	l.add_theme_color_override(&"font_shadow_color", Pal.INK)
	l.add_theme_constant_override(&"shadow_offset_x", NUM_SHADOW)
	l.add_theme_constant_override(&"shadow_offset_y", NUM_SHADOW)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	box.mouse_entered.connect(func() -> void: l.add_theme_color_override(&"font_color", Pal.BONE))
	box.mouse_exited.connect(func() -> void: l.add_theme_color_override(&"font_color", Pal.BONE_SHADE))
	add_child(box)
	return {"box": box, "icon": ic, "label": l}


func _ready() -> void:
	for s: Signal in [EventBus.life_started, EventBus.currency_changed, EventBus.streak_changed,
			EventBus.scales_changed, EventBus.machine_built, EventBus.machine_dismantled, EventBus.choir_joined,
			EventBus.choir_left, EventBus.choir_seat_bought, EventBus.trophy_hung, EventBus.trophy_burnt,
			EventBus.years_changed, EventBus.scars_changed]:
		s.connect(func(_p: Dictionary) -> void: _dirty = true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_strip.tooltip_text = tr("HUD_YEARS")
		_dirty = true


## Automat: `n` jednostek waluty `key` (&"blood" / &"souls") nie pokazuj, dopóki nie doleci (release).
func hold(key: StringName, n: int) -> void:
	_held[key] = int(_held.get(key, 0)) + maxi(0, n)
	_dirty = true


func release(key: StringName, n: int) -> void:
	_held[key] = maxi(0, int(_held.get(key, 0)) - maxi(0, n))
	if not Settings.reduce_motion:
		_bump[key] = 0.0
	_dirty = true


func clear_held() -> void:
	for k: StringName in _held:
		_held[k] = 0
	_dirty = true


func _process(delta: float) -> void:
	for k: StringName in _bump.keys():
		_bump[k] = float(_bump[k]) + delta
		if float(_bump[k]) >= BUMP_S:
			_bump.erase(k)
		_dirty = true
	_t -= delta
	if _t <= 0.0:  # Lata płyną strumieniami – odświeżenie co REFRESH_S także bez zdarzenia
		_t = REFRESH_S
		_dirty = true
	if _dirty and is_visible_in_tree():
		_dirty = false
		refresh()


## Środek ikony Krwi / Dusz (globalnie) – cel wylatującego łupu.
func blood_anchor() -> Vector2:
	return (_cols[&"blood"]["icon"] as Control).get_global_rect().get_center()


func souls_anchor() -> Vector2:
	return (_cols[&"souls"]["icon"] as Control).get_global_rect().get_center()


## Z24: punkt pod paskiem Lat (globalnie; dół napisu) – `+2 YEARS` po spłacie Daniny.
func years_anchor() -> Vector2:
	var r := _strip.get_global_rect()
	return Vector2(r.get_center().x, r.end.y + 34)


func refresh() -> void:
	var snap := Run.snapshot() if Run.is_alive else {}
	var blood := maxi(0, Run.blood - int(_held[&"blood"]))
	var souls := maxi(0, Run.souls - int(_held[&"souls"]))
	_set_col(&"blood", UiBits.short_num(blood))
	_set_col(&"souls", UiBits.short_num(souls))
	_set_col(&"slots", str(Run.slots_used))  # autor 18.12: sama liczba zajętych; limit w podpowiedzi
	_strip.set_view(snap.get("years_state", {}))
	var thr := int(float((snap.get("years_state", {}) as Dictionary).get("threshold", 0.0)))
	var yrs := int(float(snap.get("years", 0.0)))
	_strip.tooltip_text = "%s %s" % [tr("HUD_YEARS"), "%d/%d" % [yrs, thr] if thr > 0 else str(yrs)]
	_place()
	# Passa i strefa Wagi → podpowiedź Krwi (Q-037: mnożnik ze snapshotu)
	var streak: Dictionary = snap.get("streak", {})
	var bt := "%s %d" % [tr("HUD_BLOOD"), blood]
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
	(_cols[&"blood"]["box"] as Control).tooltip_text = bt
	# Chór → podpowiedź Dusz (M6 `choir`)
	var ch: Dictionary = snap.get("choir", {})
	(_cols[&"souls"]["box"] as Control).tooltip_text = "%s %d\n%s · %s" % [tr("HUD_SOULS"), souls,
		tr("HUD_CHOIR_SEATS_FMT").format({"n": int(ch.get("count", ch.get("choir_count", 0))),
			"seats": int(ch.get("seats", ch.get("choir_slots", 0))), "sp": int(ch.get("special_seats", 0))}),
		tr("HUD_CHOIR_FMT").format({"n": int(ch.get("income", 0)), "s": int(ch.get("every_s", 0))})]
	(_cols[&"slots"]["box"] as Control).tooltip_text = "%s · %d/%d" % [tr("HUD_SLOTS_NAME"), Run.slots_used,
		Run.slots_total]


func _set_col(key: StringName, text: String) -> void:
	var l: Label = _cols[key]["label"]
	if l.text != text:
		l.text = text


## Ikona nad slotem liczby (dół ikony ICON_GAP_V6 nad slotem), liczba wyśrodkowana w slocie; obie wyśrodkowane
## w poziomie. Ikony wpieczone w ramę – sama liczba na środku slotu.
func _place() -> void:
	for k: StringName in _cols:
		var box: Control = _cols[k]["box"]
		var ic: TextureRect = _cols[k]["icon"]
		var l: Label = _cols[k]["label"]
		l.reset_size()
		var num_h := float(_cols[k]["num_h"])
		var ny := box.size.y - num_h + roundf((num_h - l.size.y) / 2.0) - NUM_LIFT
		ic.position = Vector2(roundf((box.size.x - ic.size.x) / 2.0), box.size.y - num_h - ICON_GAP_V6 - ic.size.y)
		l.position = Vector2(roundf((box.size.x - l.size.x) / 2.0), ny - (2.0 if _bump.has(k) else 0.0))
		if _bump.has(k):
			l.add_theme_color_override(&"font_color", Pal.BONE)
		elif not (_cols[k]["box"] as Control).get_global_rect().has_point(get_global_mouse_position()):
			l.add_theme_color_override(&"font_color", Pal.BONE_SHADE)
