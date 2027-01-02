# Sklep Demona v3 (zakładka prawego panelu Piwnicy; 21.12.2026 – decyzja autora: stary sklep z demonem za Ladą,
# regałem 4×2 i szyldami wyrzucony, Lada (CounterScreen) wyrzucona; zostaje jeden sklep w nowej grafice). ROBOCZE.
# Przystanek trasy na warstwie PanelTabs (bez własnej CanvasLayer), od 30.12.2026 na cały ekran: prawy panel jest
# schowany (`full_screen`), a pasek trasy, podpowiedź i menu dokłada RouteStop.
#
# UKŁAD (px projektu STAGE; na szerszym albo wyższym oknie treść stoi na środku):
# - tło `shop_bg` (ilustracja autora: kupiec w kapturze za ladą, półki, kapsuły) zakrywa cały ekran (BG_FOCUS);
#   kupca, lampę i okazy rusza LivingArt (data/living_art/shop_bg.json);
# - sztandar nazwy ekranu `ScreenBanner` „SKLEP” w lewym górnym rogu;
# - JEDEN rząd kamiennych płyt StoneSlab – tych samych co zakładki prawego panelu (autor 31.12.2026: zamiast „dziwnych
#   kamieni”; miejsce ikony, ceny i odstęp dalej z shop-slot-frame.json) – na środku, pod ladą: półka z
#   `Run.snapshot().counter.items` (`shelf_size` towarów, zależnie od piętra, z puli `data/counter_items.json`; reset
#   i odnowienie losują nowe – autor 22.12.2026). Bez zakładek, bez stronicowania, bez schematów (te – tylko z bonusu
#   automatu). Na płycie ikona towaru, pod nią cena wprost na kamieniu (autor 01.01.2027: bez
#   czarnego prostokąta) – ikona waluty i liczba z cienkim obrysem `ink` (F9). Stany płyty jak u zakładek:
#   zwykła, najechana (jaśniejsza), wciśnięta = wykupione (BOUGHT), ciemna = niedostępne; brak środków – liczba
#   `alarm`; zablokowane i wykupione – ikona przygaszona (`DIM`) i kłódka przy cenie;
# - najechanie: poświata kamieni (CharStoneRow, `bone`) ZA płytą + jaśniejsza płyta i druczek firmowy
#   ShopItemNote (numer przedmiotu, nazwa, powód blokady, opis – bez ceny); miejsce druczka: `note_place`;
# - rząd (towary i kamień resetu) zawsze wyśrodkowany: odstęp rośnie, gdy kamieni jest mało (PITCH_LOOSE), a gdy nie
#   mieszczą się w skali rysunku (osiem) – kamienie wracają do rozmiaru pliku (28.12.2026);
# - OSTATNI KAMIEŃ rzędu = reset sklepu (akcja `counter_reset`; 23.12.2026, autor: zamiast przycisku RESTOCK): ta sama
#   płyta z ceną, ikona odświeżenia `shop_reset*`. Tylko w sklepie, który ma reset (akcja na liście).
#   Zużyty na tym piętrze – przygaszony kamień z samą kłódką, bez najechania i druczka. Inna odmowa (brak środków,
#   półka pełna) – ikona wyszarzona, ciemna płyta, powód na druczku. Klik: ikona robi pełny obrót, stare ramki opadają,
#   nowe wsuwają się po kolei (SWAP_*), kamień resetu stoi.
# - posiadane przedmioty: rząd kafelków GearShelf przy prawym brzegu, pod zasobami (wyłącznik: GearShelf.ENABLED);
# - klawiatura / pad: `ui_left` / `ui_right` – następna ramka, `ui_accept` (bez spacji – to wajcha automatu) – klik.
# Klik w ramkę = kupno (`GameAPI.decide({"id": "buy_counter", "params": {"item": …}})`); udany zakup – krótki rozbłysk
# aureoli. UI tylko czyta (`GameAPI.available_actions()`, `Run.snapshot()`), nic nie liczy. Piasek płynie (D237).
# „Ogranicz ruch” – bez przejść.
# API (kontrakt zakładki PanelTabs): `setup(args)` przyjmowane i ignorowane (dawne `{"tab": …}` – zawsze towary);
# Esc / `close()` → sygnał `close_requested` (zwalnia host). Dla sond i testów: `hover(key)`, `buy(key)`.
class_name ShopScreen
extends Control

signal close_requested

const SLAB := preload("res://scripts/ui/stone_slab.gd")
const LIVING := preload("res://scripts/ui/living_art.gd")
const GEO_PATH := "res://assets/sprites/v3/shop/shop-slot-frame.json"
const STAGE := Vector2(1920, 1080)
const BG_FOCUS := Vector2(0.5, 0.5)
const STONE_SCALE := 1.32  # px pliku ramki → px ekranu
const ROW_Y := 660.0  # pod blatem lady
const NOTE_BOTTOM := 4.0  # druczek z cieniem kończy się tyle nad dolną krawędzią
const MARGIN := 24.0
const PITCH_LOOSE := 1.15  # najluźniejszy odstęp ramek (× odstęp z rysunku)
const GAP_MIN := 24.0  # ciaśniej kamienie nie stoją – wtedy maleją do rozmiaru pliku
## Poświata najechania (autor 21.12.2026: „biała, chamska” → przygaszona): alfa, przy ciemnej płycie słabsza.
const HALO_A := 0.45
const HALO_OFF := 0.5
const FADE_S := 0.12
const FLASH_S := 0.45  # rozbłysk aureoli po udanym zakupie
## Wymiana półki po resecie: opadanie starych ramek, potem wjazd nowych (px, s, odstęp między ramkami).
const TARGET_GAP := 24.0
const SWAP_DROP := 90.0
const SWAP_OUT_S := 0.22
const SWAP_IN_S := 0.28
const SWAP_STEP_S := 0.05
## Okno ramki: ikona towaru wpasowana z marginesem.
const ICON_INSET := Vector2(10, 8)
const RARE_S := 1.0
const RESET_KEY := "reset"
const RESET_ICON := Vector2i(40, 40)  # klatka taśmy `shop_reset*`
const RESET_FRAMES := 6  # pół obrotu (kształt symetryczny)
const RESET_SPIN_S := 0.6  # pełny obrót po kliknięciu
const WHY_USED := "reset_used"  # reset zużyty na tym piętrze
const USED_TINT := 0.6
const USED_LOCK := Vector2(24, 28)
const PRICE_OUTLINE := 2  # obrys liczb ceny – czytelne wprost na kamieniu
const BOUGHT: Array[String] = ["limit", "sold_out"]
## Przygaszenie zamkniętego towaru (mnożnik koloru – token `flesh-dark`).
const DIM := Pal.FLESH_DARK
## Ikony walut ceny (klucz `cost` akcji → id grafiki); `sand_s` – piasek `m:ss`.
const COST_ICONS := [["blood", &"icon_blood"], ["souls", &"icon_soul"], ["scrap", &"icon_scrap"],
	["crystals", &"icon_crystal_quartz"], ["sand_s", &"ui_hourglass_small"]]

## Miejsce druczka opisu: `&"stone"` – pod najechanym kamieniem, `&"wall"` – stałe, na ścianie z lewej (sonda).
static var note_place := &"stone"

var _field: Control
var _bg: TextureRect
var _stage: Control  # treść w układzie projektu
var _row: Control
var _old_row: Control  # ramki schodzące z półki po resecie
var _reset: Dictionary = {}  # ostatni kamień: {key, ctrl, frame, halo}; stały – reset go nie przebudowuje
var _reset_art: AtlasTexture
var _reset_tw: Tween
var _reset_act: Dictionary = {}
var _geo: Dictionary = {}
var _k := 1.0  # skala kamieni rzędu (px pliku → px ekranu)
var _target: ShopTarget  # wybór Maszyny dla towaru z celem (Szał)
var _items: Array[Dictionary] = []  # wystawione towary: {key, name, desc, art, cost, act, why}
var _slots: Array[Dictionary] = []  # {key, ctrl, frame, halo}
var _sig := ""
var _rare := 0.0
var _dirty := false
var _hover_key := ""
var _note: ShopItemNote
var _note_key := ""
var _gear: GearShelf  # posiadane przedmioty (null – wyłączone)


## Kontrakt PanelTabs; dawny argument `{"tab": "schematics"|"machines"}` nic nie zmienia – zawsze towary.
func setup(_args: Dictionary) -> void:
	pass


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_geo = JSON.parse_string(FileAccess.get_file_as_string(GEO_PATH))
	_field = Control.new()
	_field.name = "Field"
	_field.mouse_filter = Control.MOUSE_FILTER_STOP
	_field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_field)
	_bg = LevelPaper.art(UiAssets.texture(&"shop_bg"), Rect2())
	_bg.name = "Background"
	_field.add_child(_bg)
	LIVING.attach(_bg, &"shop_bg")
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.size = STAGE
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field.add_child(_stage)
	_row = _layer("Row")
	_old_row = _layer("OldRow")
	_build_reset()
	_note = ShopItemNote.new(note_place)
	_stage.add_child(_note)
	ScreenBanner.attach(_field, "SCREEN_TITLE_SHOP")  # sztandar nazwy ekranu (lewy górny róg)
	_gear = GearShelf.attach(_field)
	_field.resized.connect(_center)
	_center()
	TabBits.watch(_on_event)
	refresh.call_deferred()


## Kontrakt PanelTabs: ekran bez prawego panelu.
func full_screen() -> bool:
	return true


func _center() -> void:
	UiBits.cover(_bg, _field.size, BG_FOCUS)
	_stage.position = ((_field.size - STAGE) * 0.5).max(Vector2.ZERO).round()


func _layer(n: String) -> Control:
	var c := Control.new()
	c.name = n
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.add_child(c)
	return c


## Prośba o zamknięcie (Esc / ponowny klik w ikonę sklepu) – zwalnia host (PanelTabs).
func close() -> void:
	close_requested.emit()


func _input(e: InputEvent) -> void:
	if e.is_action_pressed(&"ui_cancel") and not e.is_echo() and is_visible_in_tree():
		get_viewport().set_input_as_handled()
		if _target != null:
			_close_target()
		else:
			close()
	elif _target == null and is_visible_in_tree():
		_nav(e)


## Klawiatura / pad: strzałki po ramkach (z resetem na końcu), zatwierdzenie = klik.
func _nav(e: InputEvent) -> void:
	var dir := 0
	if e.is_action_pressed(&"ui_left", true):
		dir = -1
	elif e.is_action_pressed(&"ui_right", true):
		dir = 1
	var k := e as InputEventKey
	var ok := e.is_action_pressed(&"ui_accept") and _hover_key != "" and (k == null or k.keycode != KEY_SPACE)
	if dir == 0 and not ok:
		return
	get_viewport().set_input_as_handled()
	if ok:
		press(_hover_key)
		if _target != null:
			_target.focus_first()
		return
	var keys := _all_slots().map(func(s: Dictionary) -> String: return str(s["key"]))
	if keys.is_empty():
		return
	var i := keys.find(_hover_key)
	hover(keys[(0 if dir > 0 else keys.size() - 1) if i < 0 else posmod(i + dir, keys.size())])


func _on_event(_p: Dictionary) -> void:
	_dirty = true


func _process(delta: float) -> void:
	_rare -= delta
	if _rare <= 0.0:
		_rare = RARE_S
		if _sand_priced():
			_dirty = true
	if _dirty:
		_dirty = false
		refresh()


## Czy na półce jest cena w piasku – dostępność zmienia się z upływem czasu (rzadki zegar).
func _sand_priced() -> bool:
	for it: Dictionary in _items:
		if float((it["cost"] as Dictionary).get("sand_s", 0.0)) > 0.0:
			return true
	return false


## Przebudowa tylko, gdy zmieniły się pozycje (ceny, blokady).
func refresh() -> void:
	if not Run.is_alive or _field == null:
		return
	if _gear != null:
		_gear.refresh()
	_read()
	var sig := str(_items.map(func(it: Dictionary) -> String:
		return "%s:%s:%s" % [it["key"], str(it["cost"]), str(it["why"])])) + str(_reset_act)
	if sig == _sig:
		return
	_sig = sig
	_close_target()
	_k = _stone_scale(_count())
	_fill_row()
	_fill_reset()
	if (_hover_key == RESET_KEY and _reset_usable()) or (_hover_key != "" and _slot_index(_hover_key) >= 0):
		_apply_hover(_hover_key, true)  # przebudowa pod kursorem – stan najechania zostaje
	else:
		_hover_key = ""
		_show_note("", true)


# --- dane ---------------------------------------------------------------------------------------------------------

func _read() -> void:
	_items.clear()
	var acts := GameAPI.available_actions()
	var by_act := {}
	_reset_act = {}
	for a: Dictionary in acts:
		if a["id"] == &"counter_reset":
			_reset_act = a
		var p: Dictionary = a.get("params", {})
		if a["id"] == &"buy_counter":
			(by_act.get_or_add(str(p.get("item", "")), []) as Array).append(a)
	for it: Dictionary in (Run.snapshot().get("counter", {}) as Dictionary).get("items", []):
		var id := str(it.get("id", ""))
		var targets: Array = by_act.get(id, [])
		if targets.is_empty():
			continue
		var on := targets.filter(func(x: Dictionary) -> bool: return bool(x.get("enabled", false)))
		var a: Dictionary = targets[0] if on.is_empty() else on[0]
		var why := str(a.get("why_disabled", "")) if not bool(a.get("enabled", false)) else ""
		if why == "unknown":
			continue
		if why == "no_target":  # towar z celem, a na posadzce nie ma żadnej Maszyny
			why = "no_machine"
		_items.append({"key": "w:" + id, "name": tr(str(it.get("name_key", ""))),
			"desc": tr(str(it.get("desc_key", ""))).format(it.get("desc_args", {})),
			"art": StringName(str(it.get("icon_id", ""))), "cost": a.get("cost", {}), "act": a, "why": why,
			"targets": on})


func _find(key: String) -> Dictionary:
	if key == RESET_KEY and not _reset_act.is_empty():
		return {"key": key, "name": tr(str(_reset_act.get("label_key", ""))), "desc": _reset_desc(),
			"cost": _reset_act.get("cost", {}),
			"why": "" if _reset_ok() else str(_reset_act.get("why_disabled", ""))}
	for it in _items:
		if str(it["key"]) == key:
			return it
	return {}


## Opis resetu; pod nim szansa każdej brakującej części spustu na nowej półce (płatny los = liczba na wierzchu).
func _reset_desc() -> String:
	var odds: Array = Run.counter.part_chances().map(func(p: Dictionary) -> String:
		return tr("UI_SHOP_PART_CHANCE_FMT").format({"part": tr(p["name_key"]), "p": roundi(p["chance"] * 100.0)}))
	return tr("UI_SHOP_RESET_DESC") + ("" if odds.is_empty() else "\n" + " · ".join(odds))


## Zamknięte (przygaszone): zablokowane, jeszcze nie, wyprzedane, limit (brak środków to nie blokada – cena `alarm`).
static func _closed(it: Dictionary) -> bool:
	var why := str(it["why"])
	return why != "" and not why.begins_with("no_")


# --- geometria rzędu ----------------------------------------------------------------------------------------------

## Ile kamieni stoi w rzędzie: towary (pusta półka – jej pełna długość) i reset, jeśli ten sklep go ma.
func _count() -> int:
	return _shelf_count() + (0 if _reset_act.is_empty() else 1)


func _shelf_count() -> int:
	return _items.size() if not _items.is_empty() else CounterSystem.shelf_size()


## Skala kamieni dla `n` w rzędzie: STONE_SCALE, a gdy stałyby ciaśniej niż GAP_MIN – rozmiar pliku 1:1.
func _stone_scale(n: int) -> float:
	return STONE_SCALE if n * (_file_size().x * STONE_SCALE + GAP_MIN) - GAP_MIN <= _room() else 1.0


func _file_size() -> Vector2:
	return Vector2(_geo["size"][0], _geo["size"][1])


## Rozmiar kamienia na ekranie.
func _stone() -> Vector2:
	return (_file_size() * _k).round()


## Szerokość na rząd.
func _room() -> float:
	return (_axis() - MARGIN) * 2.0


## Odstęp ramek: luźny, ściśnięty tylko tyle, żeby rząd zmieścił się w polu.
func _pitch() -> float:
	var loose := float(_geo["pitch"]) * _k * PITCH_LOOSE
	return floorf(minf(loose, (_room() - _stone().x) / maxf(1.0, _count() - 1.0)))


## Lewa krawędź rzędu – wyśrodkowany na ekranie.
func _row_x() -> float:
	return roundf(_axis() - (_pitch() * (_count() - 1) + _stone().x) * 0.5)


## Oś ekranu (rząd, okienko wyboru Maszyny).
func _axis() -> float:
	return STAGE.x * 0.5


# --- rząd ramek ---------------------------------------------------------------------------------------------------

func _fill_row() -> void:
	UiBits.clear(_row)
	_slots.clear()
	var page := _items
	if page.is_empty():
		var e := UiBits.label(tr("UI_SHOP_EMPTY"), &"LabelTitle", Pal.BONE_SHADE)
		e.name = "Empty"
		e.uppercase = true
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		e.add_theme_color_override(&"font_shadow_color", Pal.INK)
		e.add_theme_constant_override(&"shadow_offset_x", 2)
		e.add_theme_constant_override(&"shadow_offset_y", 2)
		var w := _pitch() * (_shelf_count() - 1) + _stone().x
		e.position = Vector2(_row_x(), ROW_Y + 60.0)
		e.size = Vector2(w, 48)
		_row.add_child(e)
		return
	var x0 := _row_x()
	var wr := _window()
	for i in page.size():
		var it := page[i]
		var key := str(it["key"])
		var s := _make_slot(key, "Item_%s" % key.replace(":", "_"))
		var slot := s["ctrl"] as Button
		(s["frame"] as SLAB).row = _slab_row(str(it["why"]))
		slot.position = Vector2(roundf(x0 + _pitch() * i), ROW_Y)
		_row.add_child(slot)
		var art := _art(it, wr)
		if art != null:
			if _closed(it):
				art.modulate = DIM  # zamknięte – przygaszone tokenem (kształt: kłódka na plakietce)
			slot.add_child(art)
		_add_price(slot, it)
		_slots.append(s)


## Stan płyty wg powodu odmowy: wykupione zostaje wciśnięte jak otwarta zakładka, reszta odmów – ciemna.
static func _slab_row(why: String) -> int:
	if why == "":
		return SLAB.ROW_IDLE
	return SLAB.ROW_DOWN if why in BOUGHT else SLAB.ROW_OFF


## Okno ramki (px ekranu, względem ramki).
func _window() -> Rect2:
	var win: Array = _geo["window"]
	return Rect2(Vector2(win[0], win[1]) * _k, Vector2(win[2], win[3]) * _k)


## Pusty kamień półki: przycisk z poświatą i płytą.
func _make_slot(key: String, n: String) -> Dictionary:
	var slot := Button.new()
	slot.name = n
	slot.flat = true
	slot.focus_mode = Control.FOCUS_NONE
	for st: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled", &"hover_pressed"]:
		slot.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	slot.mouse_entered.connect(hover.bind(key))
	slot.mouse_exited.connect(func() -> void:
		if _hover_key == key:
			hover(""))
	slot.pressed.connect(press.bind(key))
	# poświata ZA płytą (pierwsze dziecko), zgaszona
	var halo := Control.new()
	halo.name = "Halo"
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halo.modulate.a = 0.0
	halo.draw.connect(_draw_halo.bind(halo))
	slot.add_child(halo)
	var fr := SLAB.new()
	fr.name = "Frame"
	slot.add_child(fr)
	slot.button_down.connect(func() -> void: fr.down = true)
	slot.button_up.connect(func() -> void: fr.down = false)
	var s := {"key": key, "ctrl": slot, "frame": fr, "halo": halo}
	_fit_slot(s)
	return s


## Ta sama poświata co kamieni postaci i kategorii Maszyn, światło `bone`.
static func _draw_halo(halo: Control) -> void:
	for id: StringName in [CharStoneRow.SOFT_ID, CharStoneRow.RIM_ID]:
		var sb := MenuStoneButton.glow_slice(id)
		sb.modulate_color = Pal.BONE
		halo.draw_style_box(sb, Rect2(Vector2.ZERO, halo.size).grow(CharStoneRow.GLOW_PAD))


## Kamień, płyta i poświata w skali rzędu.
func _fit_slot(s: Dictionary) -> void:
	var fr := s["frame"] as SLAB
	(s["halo"] as Control).size = _stone()
	fr.size = _stone()
	(s["ctrl"] as Control).size = _stone()


## Miejsce ceny na kamieniu.
func _price_rect() -> Rect2:
	var pq: Array = _geo["plaque"]
	return Rect2((Vector2(pq[0], pq[1]) * _k).round(), (Vector2(pq[2], pq[3]) * _k).round())


## Towar w oknie ramki: rysunek 1:1 (ostre, równe piksele), a gdy się nie mieści – wpasowany z marginesem.
func _art(it: Dictionary, wr: Rect2) -> Control:
	var id := StringName(str(it["art"]))
	if id == &"":
		return null
	var box := UiAssets.screen_size(id)
	if box.x > wr.size.x or box.y > wr.size.y:
		box = (wr.size - ICON_INSET).round()
	var icon := UiAssets.boxed(id, box)
	icon.name = "Art"
	icon.position = (wr.position + (wr.size - box) * 0.5).round()
	return icon


## Kładzie cenę na kamieniu (towary i reset – ten sam układ).
func _add_price(slot: Control, it: Dictionary) -> void:
	var price := _plaque(it)
	price.position = _price_rect().position
	price.size = _price_rect().size
	slot.add_child(price)


## Cena ikonami walut i liczbami; zablokowane – kłódka przy cenie.
func _plaque(it: Dictionary) -> Control:
	var box := HBoxContainer.new()
	box.name = "Price"
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override(&"separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var why := str(it["why"])
	if why == WHY_USED:  # zużyty reset – sama kłódka
		box.add_child(_lock(USED_LOCK))
		return box
	var pairs: Array[Array] = []
	for ci: Array in COST_ICONS:
		var k := str(ci[0])
		var v := float((it["cost"] as Dictionary).get(k, 0.0))
		if v > 0.0:
			pairs.append([k, CurrencySkin.icon(ci[1]), v])
	var closed := _closed(it)
	if pairs.is_empty():
		box.add_child(_shadowed(tr("UI_PRICE_FREE"), &"LabelLabel", Pal.BONE))
		return box
	# jedna waluta – ikona 24 + BT Elite 24; kilka walut – ikony 14
	# + BT Elite 16, od trzech walut w dwóch linijkach (żeby zmieściły się na kamieniu)
	var small := pairs.size() > 1
	var lines: Array[HBoxContainer] = [box]
	if pairs.size() > 2:
		var col := VBoxContainer.new()
		col.name = "Price"
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override(&"separation", -2)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lines = [UiBits.hbox(8), UiBits.hbox(8)]
		for l in lines:
			l.alignment = BoxContainer.ALIGNMENT_CENTER
			col.add_child(l)
		box.queue_free()
		box = null
		@warning_ignore("integer_division")
		var cut := (pairs.size() + 1) / 2
		for i in pairs.size():
			_price_pair(lines[0 if i < cut else 1], pairs[i], why, closed, small)
		if closed:
			lines[1].add_child(_lock(Vector2(14, 16)))
		return col
	box.add_theme_constant_override(&"separation", 8 if small else 6)
	for p: Array in pairs:
		_price_pair(box, p, why, closed, small)
	if closed:
		box.add_child(_lock(Vector2(16, 20)))
	return box


## [ikona waluty, liczba] – brak środków tej waluty: liczba `alarm`; zamknięte – `bone-shade`.
func _price_pair(row: HBoxContainer, p: Array, why: String, closed: bool, small: bool) -> void:
	var k := str(p[0])
	var poor := why == "no_currency" or why == "no_%s" % k.trim_suffix("_s") \
		or (k == "crystals" and why == "no_crystal")
	var pair := UiBits.hbox(2 if small else 6)
	var ic := UiAssets.boxed(p[1], Vector2(14, 14) if small else Vector2(24, 24))
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pair.add_child(ic)
	var v := float(p[2])
	var txt := Hourglass.format_seconds(ceili(v)) if k == "sand_s" else str(int(v))
	var col := Pal.ALARM if poor else (Pal.BONE_SHADE if closed else Pal.BONE)
	pair.add_child(_shadowed(txt, &"LabelLabel" if small else &"LabelTitle", col))
	row.add_child(pair)


static func _lock(box: Vector2) -> TextureRect:
	var lk := UiAssets.boxed(&"icon_lock_closed", box)
	lk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return lk


static func _shadowed(text: String, variation: StringName, color: Color) -> Label:
	var l := UiBits.label(text, variation, color)
	l.uppercase = true
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_theme_color_override(&"font_outline_color", Pal.INK)
	l.add_theme_constant_override(&"outline_size", PRICE_OUTLINE)
	l.add_theme_color_override(&"font_shadow_color", Pal.INK)
	l.add_theme_constant_override(&"shadow_offset_x", 1)
	l.add_theme_constant_override(&"shadow_offset_y", 1)
	return l


func _slot_index(key: String) -> int:
	for i in _slots.size():
		if str(_slots[i]["key"]) == key:
			return i
	return -1


# --- reset sklepu --------------------------------------------------------------------------------------------------

func _build_reset() -> void:
	_reset = _make_slot(RESET_KEY, "Reset")
	var slot := _reset["ctrl"] as Button
	_reset_art = AtlasTexture.new()
	_reset_art.region = Rect2(Vector2.ZERO, RESET_ICON)
	var icon := TextureRect.new()
	icon.name = "Art"
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = _reset_art
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.size = Vector2(RESET_ICON * UiAssets.scale_of(&"shop_reset"))
	slot.add_child(icon)
	_stage.add_child(slot)


func _reset_ok() -> bool:
	return bool(_reset_act.get("enabled", false))


func _reset_used() -> bool:
	return str(_reset_act.get("why_disabled", "")) == WHY_USED


## Kamień resetu reaguje na najechanie i klawiaturę: jest w tym sklepie i nie został zużyty.
func _reset_usable() -> bool:
	return not _reset_act.is_empty() and not _reset_used()


## Miejsce za ostatnim towarem i wygląd: dostępny / wyszarzony / zużyty (zablokowany) kamień.
func _fill_reset() -> void:
	var slot := _reset["ctrl"] as Button
	slot.visible = not _reset_act.is_empty()
	_fit_slot(_reset)
	slot.position = Vector2(roundf(_row_x() + _pitch() * _shelf_count()), ROW_Y)
	slot.disabled = _reset_used()
	(_reset["halo"] as Control).visible = not _reset_used()
	var art := slot.get_node(^"Art") as Control
	art.position = (_window().get_center() - art.size * 0.5).round()
	art.modulate = Color(USED_TINT, USED_TINT, USED_TINT) if _reset_used() else Color.WHITE
	(_reset["frame"] as SLAB).row = SLAB.ROW_IDLE if _reset_ok() else SLAB.ROW_OFF
	var old := slot.find_child("Price", false, false)
	if old != null:
		slot.remove_child(old)
		old.queue_free()
	if slot.visible:
		_add_price(slot, _find(RESET_KEY))
	_reset_look()


func _reset_look() -> void:
	var id := &"shop_reset_off"
	if _reset_ok():
		id = &"shop_reset_lit" if _hover_key == RESET_KEY else &"shop_reset"
	_reset_art.atlas = UiAssets.texture(id, RESET_ICON)


## Pełny obrót ikony skokami klatek; dopiero po nim ikona gaśnie (reset zużyty).
func _spin_reset() -> void:
	if _reset_tw != null and _reset_tw.is_valid():
		_reset_tw.kill()
	_reset_art.atlas = UiAssets.texture(&"shop_reset_lit", RESET_ICON)
	_reset_tw = create_tween()
	_reset_tw.tween_method(func(f: float) -> void:
		_reset_art.region.position.x = float((int(f) % RESET_FRAMES) * RESET_ICON.x),
		0.0, float(RESET_FRAMES * 2), RESET_SPIN_S)
	_reset_tw.tween_callback(_reset_look)


func _on_reset() -> void:
	if not _reset_ok():
		AudioHub.play("ui_error")
		return
	var ok := bool(GameAPI.decide({"id": "counter_reset"}).get("ok", false))
	var swap := ok and not Settings.reduce_motion
	if swap:
		_drop_old()
	_sig = ""
	refresh()
	if swap:
		_spin_reset()
		_slide_new()


## Stare ramki schodzą z półki (nieklikalne) i znikają.
func _drop_old() -> void:
	if _hover_key != RESET_KEY:
		hover("")
	for i in _slots.size():
		var c := _slots[i]["ctrl"] as Button
		c.reparent(_old_row)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tw := c.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		var wait := SWAP_STEP_S * i
		tw.tween_property(c, "position:y", c.position.y + SWAP_DROP, SWAP_OUT_S).set_delay(wait)
		tw.tween_property(c, "modulate:a", 0.0, SWAP_OUT_S).set_delay(wait)
		tw.chain().tween_callback(c.queue_free)
	_slots.clear()


## Nowe ramki wsuwają się z góry na miejsca, gdy stara zeszła.
func _slide_new() -> void:
	for i in _slots.size():
		var c := _slots[i]["ctrl"] as Button
		var y := c.position.y
		c.position.y = y - SWAP_DROP
		c.modulate.a = 0.0
		var tw := c.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		var wait := SWAP_OUT_S + SWAP_STEP_S * i
		tw.tween_property(c, "position:y", y, SWAP_IN_S).set_delay(wait)
		tw.tween_property(c, "modulate:a", 1.0, SWAP_IN_S).set_delay(wait)


# --- najechanie, druczek, zakup -----------------------------------------------------------------------------------

## Najechanie na pozycję `key` ("" – nic): poświata za płytą, jaśniejsza płyta, druczek opisu.
func hover(key: String) -> void:
	if key == RESET_KEY and not _reset_usable():
		key = ""
	if key == _hover_key:
		return
	_hover_key = key
	_apply_hover(key, false)


func _apply_hover(key: String, instant: bool) -> void:
	var quick := instant or Settings.reduce_motion
	_reset_look()
	for s: Dictionary in _all_slots():
		var on := str(s["key"]) == key
		var fr := s["frame"] as SLAB
		var halo := s["halo"] as Control
		fr.lit = on
		var ha := (HALO_A if fr.row == SLAB.ROW_IDLE else HALO_A * HALO_OFF) if on else 0.0
		if quick:
			halo.modulate.a = ha
		else:
			var tw := halo.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.tween_property(halo, "modulate:a", ha, FADE_S)
	_show_note(key, quick)


## Towary i na końcu kamień resetu (gdy da się na niego najechać).
func _all_slots() -> Array[Dictionary]:
	var out := _slots.duplicate()
	if _reset_usable():
		out.append(_reset)
	return out


## Klik w kamień: reset albo zakup.
func press(key: String) -> void:
	if key == RESET_KEY:
		_on_reset()
	else:
		buy(key)


## Klik w ramkę = kupno. Zablokowane / nie stać – nic (powód na druczku).
func buy(key: String) -> void:
	var it := _find(key)
	if it.is_empty() or str(it["why"]) != "":
		if not it.is_empty():
			AudioHub.play("ui_error")  # nie stać / zablokowane (dźwięk v2, 21.12.2026)
		return
	if (it["targets"] as Array).size() > 1:
		_toggle_target(key, it["targets"])
	else:
		_buy_act(key, it["act"])


## Towar z celem przy kilku Maszynach: okienko wyboru nad półką (drugi klik zamyka).
func _toggle_target(key: String, acts: Array) -> void:
	var same := _target != null and _target.key == key
	_close_target()
	if same:
		return
	_target = ShopTarget.make(key, acts)
	_target.chosen.connect(func(a: Dictionary) -> void: _buy_act(key, a))
	_stage.add_child(_target)
	var s := _target.get_combined_minimum_size()
	_target.position = Vector2(maxf(MARGIN, roundf(_axis() - s.x * 0.5)),
		ROW_Y - s.y - TARGET_GAP)


func _close_target() -> void:
	if _target != null:
		_target.queue_free()
		_target = null


func _buy_act(key: String, a: Dictionary) -> void:
	var params: Dictionary = (a.get("params", {}) as Dictionary).duplicate()
	var res := GameAPI.decide({"id": String(a["id"]), "params": params})
	_sig = ""
	refresh()
	if bool(res.get("ok", false)):
		_flash(key)


## Udany zakup: aureola na chwilę w pełni, potem wraca do stanu najechania.
func _flash(key: String) -> void:
	var i := _slot_index(key)
	if i < 0 or Settings.reduce_motion:
		return
	var halo := _slots[i]["halo"] as Control
	halo.modulate.a = 1.0
	var tw := halo.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(halo, "modulate:a", HALO_A if _hover_key == key else 0.0, FLASH_S)


## Druczek opisu najechanego kamienia; ta sama pozycja (np. po przebudowie rzędu) – tylko podmiana tekstu.
func _show_note(key: String, quick: bool) -> void:
	var it := _find(key)
	if it.is_empty():
		_note.close()
		_note_key = ""
		return
	var why := str(it["why"])
	var d := str(it["desc"])
	_note.fill(ShopItemNote.item_no(key.trim_prefix("w:")), str(it["name"]),
		d if d != "" else tr("UI_SHOP_UNKNOWN_DESC"), tr("WHY_%s" % why.to_upper()) if why != "" else "")
	if _note.visible and key == _note_key:
		return
	_note_key = key
	for s: Dictionary in _all_slots():
		if str(s["key"]) == key:
			var stone := (s["ctrl"] as Control).get_rect()
			stone.end.y = minf(stone.end.y, STAGE.y - NOTE_BOTTOM - _note.size.y)  # zachodzi na dół kamienia
			_note.open(stone, _axis() * 2.0, MARGIN, quick)
