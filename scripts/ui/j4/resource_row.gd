# ResourceRowJ4 – waluty prawego panelu Piwnicy v5 (paczka autora `pakiet 2`, 27.11.2026, PANEL_BOCZNY_INSTRUKCJA §5).
# Trzy równe kolumny w slotach ramy `cur_blood`, `cur_souls`, `cur_slots` (SidePanelSlots): ikona wyśrodkowana nad
# liczbą BT Elite 24 `bone-shade` (cień `ink` 2; najechanie – `bone`); 18.12.2026: liczby ≥ 1000 skrócone
# (UiBits.short_num: 1100 → „1.1k”), dokładna wartość w podpowiedzi; rozmiar 40 → 24 (do 5 znaków w slocie 94 px).
# Krew, Dusze, Gniazda `used/total` (zębatka; w referencji `1/4` – rekomendacja Reżysera 27.11: liczba Maszyn /
# Gniazd, nie Złom). Podpowiedź z SAMĄ nazwą waluty
# (Z22) + dokładna wartość. Pasek Krew/Dusze i rząd małych walut z v4 usunięte (§6).
# 18.12.2026 (decyzje autora): ikony walut nie są już wpieczone w ramę – malowane sprite'y (rysunki
# symboli automatu, PNG 66×60) nad slotem liczby; od 24.12.2026 każda o widocznej wysokości ICON_H, z równym
# odstępem od góry i dołu ramki (kolumna = slot poszerzony w górę o ikonę).
# 24.12.2026 (autor): limit Gniazd wyłączony – trzecią przegródkę zajmuje ZŁOM; z limitem (SchemBits.slots_shown)
# wracają w niej Gniazda, a Złom nie ma wtedy miejsca w panelu.
# `solo(waluta)` (29.12.2026, autor: „w walce tylko duch i jego wartość”) – jedna waluta na środku kieszeni, ikona obok
# liczby, bez dymka; reszta schowana. Zero jest w tym samym kolorze co każda liczba (30.12.2026); próba kręcenia bez
# Dusz trzęsie ikoną (`shake`, przy „Ogranicz ruch” nic). „” – zwykłe trzy kolumny.
# `anchor(waluta)` – cel lecących kwot (cellar.gd, PhasePaySlip).
# UI tylko czyta (Run, Meta, snapshot) – nic nie liczy.
class_name ResourceRowJ4
extends Control

const GROUP := &"resource_row"
const NUM_SIZE := 24
const NUM_SHADOW := 2
## 24.12.2026 (autor: „za mały padding z góry”): wspólna wysokość widocznego rysunku ikony (bez pustego marginesu
## PNG); tylko ten wiersz – wpisy `side_cur_v6_*` w manifeście (także bęben bonusu) zostają 66×60
const ICON_H := 46.0
const ICON_H_SCRAP := 44.0  # koło zaworu od frontu: 22 komórki po 2 px, z obrysem (27.12.2026)
const ICON_GAP_V6 := 3  # dół ikony → góra slotu liczby (ikony rysowane przez grę, v6)
## liczba o tyle px wyżej niż środek slotu (18.12.2026: 3; 24.12.2026: 6 – równy oddech nad ikoną i pod liczbą)
const NUM_LIFT := 6
const REFRESH_S := 0.5
const SOLO := Rect2(94, 700, 330, 62)  # układ panelu
const SOLO_SIZE := 32
const SOLO_DROP := 17.0  # do środka kieszeni
const SOLO_ICON_H := 50.0
const SOLO_GAP := 12.0
## [klucz, id ikony, klucz nazwy w podpowiedzi, slot ramy]
const COLS := [
	[&"blood", &"side_cur_v6_blood", CurrencySkin.NAME_KEY, "cur_blood"],
	[&"souls", &"side_cur_v6_soul", "HUD_SOULS", "cur_souls"],
	[&"slots", &"side_cur_v6_slots", "HUD_SLOTS_NAME", "cur_slots"],
	[&"scrap", &"icon_scrap", "HUD_SCRAP", "cur_slots"],  # ten sam slot: widać Gniazda albo Złom
]
## ikony w ramie (v6 do 18.12.2026) – gra rysuje tylko liczby
var _baked := bool(SidePanelSlots.meta("_baked_cur_icons", false))

var _cols: Dictionary = {}  # klucz → {box: Control, icon: TextureRect, label: Label}
var _dirty := true
var _t := 0.0
## Automat v3: wygrana już w stanie, ale jeszcze niepokazana (ReelHud dolicza ją, gdy nagroda dolatuje) – prezentacja
var _held: Dictionary = {&"blood": 0, &"souls": 0, &"scrap": 0}
var _bump: Dictionary = {}  # klucz → s od doliczenia
const BUMP_S := 0.12
const SHAKE_S := 0.32
const SHAKE_PX := 7.0
const SHAKE_SWINGS := 3.0  # pełnych wychyleń w obie strony
var _solo: StringName = &""
var _drop := 0.0
var _shake: Dictionary = {}  # klucz → s od odmowy


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ids: Array = []
	for c: Array in COLS:
		ids.append(c[3])
	var box := SidePanelSlots.union(ids)
	position = box.position
	size = box.size
	custom_minimum_size = box.size
	for c: Array in COLS:
		var r := SidePanelSlots.rect(c[3])
		var top := 0.0 if _baked else ICON_H + ICON_GAP_V6  # kolumna z ikoną nad slotem
		_cols[c[0]] = _make_col(c[0], c[1], c[2], Rect2(r.position - box.position - Vector2(0, top),
			r.size + Vector2(0, top)))
		_cols[c[0]]["num_h"] = r.size.y
		_cols[c[0]]["home"] = Rect2((_cols[c[0]]["box"] as Control).position, (_cols[c[0]]["box"] as Control).size)
		_cols[c[0]]["id"] = c[1]


## Kolumna: obszar slotu (podpowiedź, najechanie), ikona o wysokości ICON_H wyśrodkowana nad liczbą.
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
	fit_icon(ic, CurrencySkin.icon(icon), ICON_H_SCRAP if key == &"scrap" else ICON_H)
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


## Ikona przycięta do widocznego rysunku i przeskalowana do wysokości `h` (filtr z manifestu; także ReelBonusLower).
## Z rysunków tej samej ikony (`sizes`, `small` w manifeście) bierze ten najbliższy wysokości `h` – 1:1 bez rozmycia.
static func fit_icon(ic: TextureRect, id: StringName, h: float) -> void:
	id = _drawing(id, h)
	var tex := UiAssets.texture(id)
	var used := Rect2(tex.get_image().get_used_rect()) if tex != null else Rect2()
	if used.size.y <= 0.0:
		return
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = used
	ic.texture = at
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_SCALE
	UiAssets.apply_filter(ic, id)
	if fmod(h, used.size.y) > 0.0:  # skala niecałkowita: Nearest gubiłby rzędy dokładnego rysunku
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	ic.custom_minimum_size = Vector2(roundf(used.size.x * h / used.size.y), h)
	ic.size = ic.custom_minimum_size


static func _drawing(id: StringName, h: float) -> StringName:
	var e := UiAssets.entry(id)
	var ids: Array = [id] + (e.get("sizes", []) as Array)
	if e.has("small"):
		ids.append(e["small"])
	var best := id
	var off := INF
	for i: Variant in ids:
		var used := UiAssets.texture(StringName(str(i))).get_image().get_used_rect().size.y
		var d := absf(log(h / maxf(1.0, used)))
		if d < off:
			off = d
			best = StringName(str(i))
	return best


func _ready() -> void:
	add_to_group(GROUP)
	for s: Signal in [EventBus.life_started, EventBus.currency_changed, EventBus.machine_built,
			EventBus.machine_dismantled, EventBus.scars_changed]:
		s.connect(func(_p: Dictionary) -> void: _dirty = true)
	EventBus.currency_changed.connect(_on_currency)


## Zawory spoza automatu nie lecą do licznika, więc podskakuje od razu; z automatu – gdy doleci żeton (release).
func _on_currency(p: Dictionary) -> void:
	if p.get("currency", "") == "scrap" and int(p.get("delta", 0)) > 0 and int(_held[&"scrap"]) == 0 \
			and not Settings.reduce_motion:
		_bump[&"scrap"] = 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_dirty = true


## Automat: `n` jednostek waluty `key` (&"blood" / &"souls" / &"scrap") nie pokazuj, dopóki nie doleci (release).
func hold(key: StringName, n: int) -> void:
	_held[key] = int(_held.get(key, 0)) + maxi(0, n)
	_dirty = true


## Zmiana waluty (także strata), której gracz ma jeszcze nie zobaczyć – rzut monetą; odsłania ją `veil(key, -delta)`.
func veil(key: StringName, delta: int) -> void:
	_held[key] = int(_held.get(key, 0)) + delta
	_bump.erase(key)
	_dirty = true


func release(key: StringName, n: int) -> void:
	_held[key] = maxi(0, int(_held.get(key, 0)) - maxi(0, n))
	if not Settings.reduce_motion:
		_bump[key] = 0.0
	_dirty = true


## Ilość waluty `key` do pokazania (bez wygranej, która jeszcze nie doleciała).
func shown(key: StringName) -> int:
	return maxi(0, Run.currency_value(key) - int(_held.get(key, 0)))


## Nie stać: ikona waluty `key` chwilę kręci się na boki.
func shake(key: StringName) -> void:
	if not Settings.reduce_motion:
		_shake[key] = 0.0


## Wychylenie ikony w bok (px), gasnące.
func shake_x(key: StringName) -> float:
	var u := float(_shake.get(key, SHAKE_S)) / SHAKE_S
	return roundf(SHAKE_PX * sin(TAU * SHAKE_SWINGS * u) * (1.0 - u))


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
	for k: StringName in _shake.keys():
		_shake[k] = float(_shake[k]) + delta
		if float(_shake[k]) >= SHAKE_S:
			_shake.erase(k)
		_dirty = true
	_t -= delta
	if _t <= 0.0:  # odświeżenie co REFRESH_S także bez zdarzenia
		_t = REFRESH_S
		_dirty = true
	if _dirty and is_visible_in_tree():
		_dirty = false
		refresh()


## `room` 0…1 – ile miejsca pod spodem zajmują płytki stawek; bez nich waluta stoi na środku kieszeni.
func solo(key: StringName, room := 1.0) -> void:
	if key != &"":
		_drop = roundf(SOLO_DROP * (1.0 - room))
		if key == _solo:
			(_cols[key]["box"] as Control).position = _solo_at()
	if key == _solo:
		return
	_dirty = true
	var old := _solo
	_solo = key
	for k: StringName in [old, key]:
		if k == &"":
			continue
		var c: Dictionary = _cols[k]
		var on: bool = k == key
		var home: Rect2 = c["home"]
		(c["box"] as Control).position = _solo_at() if on else home.position
		(c["box"] as Control).size = SOLO.size if on else home.size
		(c["label"] as Label).add_theme_font_size_override(&"font_size", SOLO_SIZE if on else NUM_SIZE)
		fit_icon(c["icon"], CurrencySkin.icon(c["id"]), SOLO_ICON_H if on else ICON_H)
	refresh()


func _solo_at() -> Vector2:
	return SOLO.position - position + Vector2(0, _drop)


## Środek ikony waluty (globalnie) – cel lecących kwot.
func anchor(cur: String) -> Vector2:
	var key := StringName(cur) if _cols.has(StringName(cur)) else &"blood"
	return (_cols[key]["icon"] as Control).get_global_rect().get_center()


func refresh() -> void:
	var blood := shown(&"blood")
	var souls := shown(&"souls")
	_set_col(&"blood", UiBits.short_num(blood))
	_set_col(&"souls", UiBits.short_num(souls))
	_set_col(&"slots", str(Run.slots_used))  # autor 18.12: sama liczba zajętych; limit w podpowiedzi
	_set_col(&"scrap", UiBits.short_num(shown(&"scrap")))
	(_cols[&"slots"]["box"] as Control).visible = SchemBits.slots_shown()
	(_cols[&"scrap"]["box"] as Control).visible = not SchemBits.slots_shown()
	if _solo != &"":
		for k: StringName in _cols:
			(_cols[k]["box"] as Control).visible = k == _solo
	else:
		for k: StringName in [&"blood", &"souls"]:
			(_cols[k]["box"] as Control).visible = true
	_place()
	(_cols[&"blood"]["box"] as Control).tooltip_text = "%s %d" % [tr(CurrencySkin.NAME_KEY), blood]
	(_cols[&"souls"]["box"] as Control).tooltip_text = "%s %d" % [tr("HUD_SOULS"), souls]
	(_cols[&"scrap"]["box"] as Control).tooltip_text = "%s %d" % [tr("HUD_SCRAP"), shown(&"scrap")]
	(_cols[&"slots"]["box"] as Control).tooltip_text = "%s · %d/%d" % [tr("HUD_SLOTS_NAME"), Run.slots_used,
		Run.slots_total]
	if _solo != &"":
		(_cols[_solo]["box"] as Control).tooltip_text = ""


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
		if k == _solo:
			var x := roundf((box.size.x - ic.size.x - SOLO_GAP - l.size.x) * 0.5)
			ic.position = Vector2(x + shake_x(k), roundf((box.size.y - ic.size.y) * 0.5))
			l.position = Vector2(x + ic.size.x + SOLO_GAP, roundf((box.size.y - l.size.y) * 0.5)
				- (2.0 if _bump.has(k) else 0.0))
			l.add_theme_color_override(&"font_color", Pal.BONE)
			continue
		if _bump.has(k):
			l.add_theme_color_override(&"font_color", Pal.BONE)
		elif not (_cols[k]["box"] as Control).get_global_rect().has_point(get_global_mouse_position()):
			l.add_theme_color_override(&"font_color", Pal.BONE_SHADE)
