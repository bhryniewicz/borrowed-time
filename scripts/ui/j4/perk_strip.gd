# PerkStrip – rząd „kamiennych płytek” ogólnych perków na dole pola gry Piwnicy (decyzja autora 17.12.2026: zamiast
# wachlarza Ręki). Płytka = kamień pola bębna automatu (wycinek `side_panel_v6_top` ze slotu `reel_i`, jak w ReelGrid),
# przyciemniony mnożnikiem z tokenu `void-deep`, ścięte rogi; na nim ikona perka (ilustracja, filtr z manifestu).
# UI wokół (obrys `void` 2, twardy cień `ink`, obrys najechania `bone`) – tylko Pal.
# Dane: `set_items([{id, icon_id, name_key, desc_key, desc?, desc_args?, level?}])` – lista gotowa od rodzica (Piwnica
# składa ją z perków Blizn w `Meta.perks_owned` i Kajdan w `run.years_state.shackles`; pusta lista → losowy zestaw
# demonstracyjny `demo_items()` – kolejność z hash(ziarno `Rng` + id)). Nic nie liczy.
# Ruch (tylko podmianą położeń całymi pikselami): wejście – płytki wjeżdżają od dołu po kolei; najechanie – płytka
# unosi się o HOVER_LIFT, obrys `bone`, nad nią krótka podpowiedź `PanelTooltip` (sama nazwa). Szczegóły – papirus
# PerkScroll (ReelScroll): klik płytki albo najechanie dłuższe niż HOLD_S rozwija go nad paskiem (ikona, nazwa,
# rodzaj, opis z liczbami, cena Paktu); klik obok / Esc / ponowny klik płytki zwija. `dip(true)` –
# pasek zjeżdża w dół (gdy na środku dołu mówi demon), `dip(false)` – płytki wjeżdżają znowu po kolei.
# `reduce_motion`: bez wjazdu, bez uniesienia (tylko obrys), ulepszenie bez animacji.
# Układ (`layout`, 17.12 – życzenie autora „wersja z boku”): `&"bottom"` – rząd na dole pola gry (domyślny);
# `&"side"` – kolumna przy prawej krawędzi pola gry (obok automatu), między plakietką Daniny a przyciskami ofert;
# za długa kolumna zawija się w kolejną, w stronę środka pola. W bocznym płytki wjeżdżają zza automatu (od prawej),
# najechanie przesuwa płytkę w lewo, papirus rozwija się na lewo od płytki, a dymek demona pasek omija (bez dip).
# Poziomy (17.12): perk ma poziom 1…MAX_LEVEL (pole `level` wpisu; 0 = bez kropek) – kolor kamienia zależy od
# poziomu (LEVEL_TINT: ciemny kamień / bordowy / kość) i pod płytką rząd kropek ●○○ / ●●○ / ●●● (tylko Pal).
# `set_level(i, n)` – animacja ulepszenia: błysk `bone`, nowy kolor kamienia, kropka wbija się z góry, podskok.
class_name PerkStrip
extends Control

const TILE := Vector2(72, 80)
const GAP := 10
const CHAMFER := 9.0
const OUTLINE := 2.0
const SHADOW := Vector2(4, 4)
const ICON_BOX := 66.0  # ikony 128 px mają własny margines – pole prawie całej płytki
const BOTTOM_PAD := 14.0  # od dołu ekranu
const DARK := 0.36  # przyciemnienie kamienia poziomu 1 (lerp bieli do `void-deep`)
const RIM := 2.0  # obwódka poziomu 2–3
const LEVEL2_RED := 0.5  # kamień poziomu 2: `flesh` → `blood` (bordowy)
const HOVER_LIFT := 8.0
const ENTER_STEPS: Array[int] = [96, 48, 20, 6, 0]
const STEP_S := 0.04
const ENTER_STAGGER_S := 0.07
const DIP_PX := 136.0
const HOLD_S := 0.9  # najechanie tak długie rozwija papirus
const SCROLL_GAP := 6.0  # papirus nad górną krawędzią płytek
const TIP_GAP := 10
const TIP_PAD := Vector2i(16, 12)
const STONE_ID := &"side_panel_v6_top"
const STONE_SLOTS := 9  # reel_0 … reel_8 – różne wycinki kamienia
const DEMO_COUNT := 10
const DEMO_SHACKLES := 2
const DEMO_LEVELS: Array[int] = [1, 2, 1, 3, 2, 1, 3, 1, 2, 1]  # zestaw demonstracyjny – logika nie ma jeszcze poziomów
const MAX_LEVEL := 3  # liczba kropek pod płytką (wpis może nieść `max_level`)
# kropki poziomu pod płytką
const DOT := 8.0
const DOT_GAP := 4.0
const DOT_EDGE := 2.0
const DOTS_GAP := 6.0  # od dolnej krawędzi płytki (nad cieniem) do kropek
# układ boczny – px pola gry (rodzic = BottomLayer, pełny ekran)
const SIDE_TOP := 124.0  # pod plakietką Daniny (TributeBadge: margines 20 + ramka)
const SIDE_BOTTOM := 972.0  # nad przyciskami ofert (OfferSlot y 984)
const SIDE_RIGHT := 16.0  # od prawej krawędzi pola (lewego brzegu ramy automatu)
const SIDE_GAP := 4.0
const COL_GAP := 12.0
# ulepszenie: klatki co UP_STEP_S; 0–2 błysk (bone / stary kamień / bone), od 3 nowy kamień i obrys bone,
# kropka spada o UP_DOT_DROP[k] px i jest większa o UP_DOT_GROW[k], na klatce UP_BUMP_AT płytka siada o 2 px
const UP_STEP_S := 0.06
const UP_FRAMES := 12
const UP_DOT_DROP: Array[float] = [-22.0, -22.0, -22.0, -16.0, -9.0, -3.0, 0.0]
const UP_DOT_GROW: Array[float] = [6.0, 6.0, 6.0, 4.0, 4.0, 2.0, 0.0]
const UP_BUMP_AT := 6
const UP_EDGE_UNTIL := 9

var _items: Array = []
var _tiles: Array[Control] = []
var _enter: Array[Dictionary] = []  # {i, t, step}
var _hover := -1
var _tip: PanelContainer
var _tip_name: Label
var _scroll: PerkScroll
var _hold := 0.0
var _stone: Texture2D
var _dip := false
var _field_w := 0.0
var _sig := ""
## `&"bottom"` (rząd na dole pola) albo `&"side"` (kolumna przy prawej krawędzi pola) – zmiana przez `set_layout`.
var layout: StringName = &"bottom"


func _init() -> void:
	name = "PerkStrip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_stone = UiAssets.texture(STONE_ID)
	_tip = UiBits.panel(&"PanelTooltip")
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.top_level = true
	_tip.z_index = 10
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k: String in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + k, TIP_PAD.x)
	for k2: String in ["top", "bottom"]:
		pad.add_theme_constant_override("margin_" + k2, TIP_PAD.y)
	_tip.add_child(pad)
	var col := UiBits.vbox(6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(col)
	_tip_name = UiBits.label("", &"LabelTitle", Pal.BONE)
	_tip_name.uppercase = true
	col.add_child(_tip_name)
	_tip.visible = false
	add_child(_tip)
	_scroll = PerkScroll.new()
	_scroll.closed.connect(_layout)
	add_child(_scroll)
	move_child(_scroll, 0)  # łapka kliku obok leży pod płytkami (klik w inną płytkę przełącza papirus)


## Szerokość pola gry (ekran − rama prawego panelu) – pasek wyśrodkowany w polu, przy dolnej krawędzi rodzica.
func place(field_w: float) -> void:
	_field_w = field_w
	_layout()


## Przełącza układ (`&"bottom"` / `&"side"`) – płytki dostają nowy rozmiar i wjeżdżają znowu.
func set_layout(l: StringName) -> void:
	if l == layout:
		return
	layout = l
	_on_exit(_hover)
	if _scroll != null:
		_scroll.close()
	for t in _tiles:
		t.size = _tile_size()
	if is_inside_tree():
		_start_enter()


func is_side() -> bool:
	return layout == &"side"


## Pole płytki: obrys + cień + kropki poziomu + zapas uniesienia (u dołu / z prawej w bocznym), żeby uniesiona płytka
## nie uciekała spod kursora (bez migotania najechania).
func _tile_size() -> Vector2:
	var s := TILE + Vector2(OUTLINE * 2.0, OUTLINE * 2.0) + SHADOW + Vector2(0, DOTS_GAP + DOT + DOT_EDGE * 2.0)
	return s + (Vector2(HOVER_LIFT, 0) if is_side() else Vector2(0, HOVER_LIFT))


## Pas kropek poziomu pod płytką (odstęp + kropka z obrysem).
func _dots_h() -> float:
	return DOTS_GAP + DOT + DOT_EDGE * 2.0


## Odstęp kolejnych płytek w kolumnie bocznej (w pionie).
func _pitch_y() -> float:
	return TILE.y + OUTLINE * 2.0 + DOTS_GAP + DOT + DOT_EDGE * 2.0 + SIDE_GAP


## Pasek schowany pod dymkiem demona – tylko w układzie dolnym (boczna kolumna dymka nie zasłania).
func _dipped() -> bool:
	return _dip and not is_side()


## Poziom płytki `i` (0 = bez kropek).
func level(i: int) -> int:
	return int((_items[i] as Dictionary).get("level", 1)) if i >= 0 and i < _items.size() else 0


static func max_level(it: Dictionary) -> int:
	return maxi(1, int(it.get("max_level", MAX_LEVEL)))


## Ulepszenie płytki `i` do poziomu `n` (1…max): animacja błysku i wbicia kropki; „Ogranicz ruch” – od razu.
func set_level(i: int, n: int) -> void:
	if i < 0 or i >= _tiles.size():
		return
	var it: Dictionary = _items[i]
	var old := int(it.get("level", 1))
	n = clampi(n, 0, max_level(it))
	if n == old:
		return
	it["level"] = n
	var t := _tiles[i]
	t.set_meta(&"up_from", old)
	t.set_meta(&"up_t", -1.0 if Settings.reduce_motion or n < old else 0.0)
	if _scroll != null and _scroll.is_open() and _scroll.item_id() == str(it.get("id", "")):
		_scroll.close()
	t.queue_redraw()
	_layout()


## Trwa animacja ulepszenia płytki `i` (sondy, testy).
func upgrading(i: int) -> bool:
	return i >= 0 and i < _tiles.size() and float(_tiles[i].get_meta(&"up_t", -1.0)) >= 0.0


func set_items(items: Array) -> void:
	var sig := JSON.stringify(items) + TranslationServer.get_locale()
	if sig == _sig:
		return
	_sig = sig
	_items = items.duplicate(true)
	for t in _tiles:
		t.queue_free()
	_tiles.clear()
	_enter.clear()
	_hover = -1
	_tip.visible = false
	_scroll.close()
	for i in _items.size():
		var t := Control.new()
		t.name = "Tile%d" % i
		t.size = _tile_size()
		t.mouse_filter = Control.MOUSE_FILTER_STOP
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # kamień i ikony to ilustracje
		t.draw.connect(_draw_tile.bind(t, i))
		t.mouse_entered.connect(_on_enter.bind(i))
		t.mouse_exited.connect(_on_exit.bind(i))
		t.gui_input.connect(_on_tile_input.bind(i))
		t.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		t.set_meta(&"enter_dy", 0.0)
		t.set_meta(&"up_t", -1.0)
		add_child(t)
		_tiles.append(t)
	move_child(_tip, get_child_count() - 1)
	_start_enter()


## Wjazd płytek od dołu po kolei (całymi pikselami, ENTER_STEPS); przy „Ogranicz ruch” od razu na miejscu.
func _start_enter() -> void:
	_enter.clear()
	for i in _tiles.size():
		var t := _tiles[i]
		t.set_meta(&"enter_dy", 0.0)
		t.modulate.a = 1.0
		if not Settings.reduce_motion and not _dipped():
			t.set_meta(&"enter_dy", float(ENTER_STEPS[0]))
			t.modulate.a = 0.0
			t.set_meta(&"up_t", -1.0)
			_enter.append({"i": i, "t": -ENTER_STAGGER_S * i, "step": 0})
	_layout()


func items() -> Array:
	return _items


func tiles() -> Array[Control]:
	return _tiles


## Górna krawędź rzędu płytek w spoczynku (px rodzica; układ `&"bottom"`, bez zjazdu i uniesienia) – Piwnica stawia
## nad nią dymek demona (18.12.2026); układ boczny – -1.
func top_y() -> float:
	if is_side():
		return -1.0
	var p := get_parent() as Control
	var h := p.size.y if p != null else 1080.0
	return h - BOTTOM_PAD - _dots_h() - TILE.y - OUTLINE * 2.0


## Uniesiona płytka (-1 = żadna) – dla sond i testów.
func hovered() -> int:
	return _hover


## Pasek zjeżdża w dół (mówi demon – dymek na środku dołu) / wraca.
func dip(on: bool) -> void:
	if on == _dip:
		return
	_dip = on
	if is_side():
		return  # boczna kolumna stoi – dymek demona jej nie zasłania
	if on:
		_on_exit(_hover)
		_scroll.close()
		_layout()
	else:
		_start_enter()  # demon skończył – płytki wjeżdżają znowu po kolei


## Sondy: najechanie bez myszy (ten sam stan co mouse_entered).
func hover_tile(i: int) -> void:
	if _hover >= 0 and _hover != i:
		_on_exit(_hover)
	if i >= 0 and i < _tiles.size():
		_on_enter(i)


## Rozwija papirus płytki `i` (klik / długie najechanie / sondy); ta sama płytka drugi raz – zwija.
func toggle_scroll(i: int) -> void:
	if i < 0 or i >= _tiles.size() or _dipped():
		return
	var it: Dictionary = _items[i]
	if _scroll.is_open() and _scroll.item_id() == str(it.get("id", "")):
		_scroll.close()
		return
	var t := _tiles[i]
	if is_side():  # papirus na lewo od kolumny, środkiem na wysokości płytki
		var mid := t.global_position.y + (TILE.y + OUTLINE * 2.0) * 0.5
		_scroll.open_beside(it, _side_left() - SCROLL_GAP * 2.0, mid, get_viewport_rect().size.y)
	else:
		var x := t.global_position.x + (TILE.x + OUTLINE * 2.0) * 0.5
		var fw := _field_w if _field_w > 0.0 else get_viewport_rect().size.x
		_scroll.open(it, x, _tiles_top() - SCROLL_GAP, fw)
	_tip.visible = false


func scroll() -> PerkScroll:
	return _scroll


## Górna krawędź płytek w spoczynku (px ekranu) – papirus stoi nad nią.
func _tiles_top() -> float:
	var p := get_parent() as Control
	var h := p.size.y if p != null else 1080.0
	var top := h - BOTTOM_PAD - _dots_h() - TILE.y - OUTLINE * 2.0 - HOVER_LIFT
	return (p.get_global_transform() * Vector2(0, top)).y if p != null else top


func _on_tile_input(e: InputEvent, i: int) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		_tiles[i].accept_event()
		_hold = -1.0  # klik – bez ponownego rozwinięcia z najechania
		toggle_scroll(i)


func _unhandled_input(e: InputEvent) -> void:
	if _scroll.is_open() and e.is_action_pressed(&"ui_cancel"):
		_scroll.close()
		get_viewport().set_input_as_handled()


## Losowy zestaw demonstracyjny (perki Blizn + Kajdany z danych; kolejność z ziarna życia – `_mix`).
static func demo_items(count := DEMO_COUNT) -> Array:
	var perks: Array = []
	for r: Resource in DB.all(&"perks"):
		if str(r.get(&"icon_id")) != "" and UiAssets.has(StringName(str(r.get(&"icon_id")))):
			perks.append(perk_item(r))
	var shackles: Array = []
	for r2: Resource in DB.all(&"shackles"):
		var s := (r2 as ShackleDef).to_json() if r2 is ShackleDef else {}
		if not s.is_empty() and not bool(s.get("is_final", false)):
			shackles.append(shackle_item(s))
	_mix(perks)
	_mix(shackles)
	var out: Array = shackles.slice(0, mini(DEMO_SHACKLES, shackles.size()))
	out.append_array(perks.slice(0, maxi(0, count - out.size())))
	_mix(out)
	for k in out.size():
		(out[k] as Dictionary)["level"] = DEMO_LEVELS[k % DEMO_LEVELS.size()]
	return out


## Kolejność „losowa” bez zużywania strumieni gry: hash(ziarno życia z Rng + id) – kosmetyka UI (recenzja M2).
static func _mix(arr: Array) -> void:
	var salt := str(Rng.master_seed())
	arr.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return hash(salt + str(a.get("id", ""))) < hash(salt + str(b.get("id", ""))))


## Wpis paska z definicji perka (PerkDef) – opis z liczbami przez TextFmt (desc_args z danych).
static func perk_item(def: Resource) -> Dictionary:
	var key := str(def.get(&"desc_key"))
	var pact := StringName(str(def.get(&"branch"))) == &"pact"
	var price := ""
	if pact:  # cena Paktu (klucz `_PRICE` obok nazwy) – liczby z desc_args definicji
		var pk := str(def.get(&"name_key")).replace("_NAME", "_PRICE")
		if TranslationServer.translate(pk) != pk:
			price = TranslationServer.translate("UI_YEARS_PREVIEW_PRICE_FMT").format(
				{"t": TextFmt.desc(pk, def.get(&"desc_args"), def)})
	return {"id": str(def.get(&"id")), "icon_id": str(def.get(&"icon_id")), "name_key": str(def.get(&"name_key")),
		"desc_key": key, "desc": TextFmt.desc(key, def.get(&"desc_args"), def), "kind": "pact" if pact else "perk",
		"price": price, "level": 1}  # logika nie zna jeszcze poziomów perków – zawsze 1


## Wpis paska z Kajdan ze stanu (`run.years_state.shackles[]`).
static func shackle_item(s: Dictionary) -> Dictionary:
	return {"id": str(s.get("id", "")), "icon_id": String(ShackleBits.icon_id(s)),
		"name_key": str(s.get("name_key", "")), "desc_key": str(s.get("desc_key", "")),
		"desc": ShackleBits.shackle_desc(s), "kind": "shackle", "level": 1}


func _layout() -> void:
	if is_side():
		_layout_side()
		return
	var p := get_parent() as Control
	var h := p.size.y if p != null else 1080.0
	var fw := _field_w if _field_w > 0.0 else (p.size.x if p != null else 1920.0)
	var n := _tiles.size()
	var w := n * (TILE.x + OUTLINE * 2.0) + maxi(0, n - 1) * GAP
	var x0 := roundf((fw - w) * 0.5)
	var y0 := h - BOTTOM_PAD - _dots_h() - TILE.y - OUTLINE * 2.0 + (DIP_PX if _dip else 0.0)
	for i in n:
		var t := _tiles[i]
		var dy := float(t.get_meta(&"enter_dy", 0.0))
		if i == _hover and not Settings.reduce_motion:
			dy -= HOVER_LIFT
		t.position = Vector2(x0 + i * (TILE.x + OUTLINE * 2.0 + GAP), y0 + dy + _bump(t))
	_place_tip()


## Ile płytek mieści jedna kolumna boczna.
func _per_col() -> int:
	return maxi(1, int(floorf((SIDE_BOTTOM - SIDE_TOP + SIDE_GAP) / _pitch_y())))


## Lewa krawędź najbardziej wysuniętej kolumny bocznej (px ekranu) – papirus i podpowiedź stoją na lewo od niej.
func _side_left() -> float:
	var cols := ceili(float(_tiles.size()) / float(_per_col()))
	var x := _side_x0() - float(maxi(0, cols - 1)) * (TILE.x + OUTLINE * 2.0 + COL_GAP)
	var p := get_parent() as Control
	return (p.get_global_transform() * Vector2(x, 0)).x if p != null else x


## x płytek pierwszej kolumny (px rodzica): przy prawej krawędzi pola gry.
func _side_x0() -> float:
	var p := get_parent() as Control
	var fw := _field_w if _field_w > 0.0 else (p.size.x if p != null else 1920.0)
	return fw - SIDE_RIGHT - TILE.x - OUTLINE * 2.0 - SHADOW.x


## Kolumna przy prawej krawędzi pola: od SIDE_TOP w dół, po _per_col() płytek – następna kolumna na lewo.
## Wjazd (`enter_dy`) w bocznym przesuwa płytkę w prawo (zza automatu), najechanie – w lewo.
func _layout_side() -> void:
	var per := _per_col()
	var x0 := _side_x0()
	for i in _tiles.size():
		var t := _tiles[i]
		var dx := float(t.get_meta(&"enter_dy", 0.0))
		if i == _hover and not Settings.reduce_motion:
			dx -= HOVER_LIFT
		var col := floori(float(i) / float(per))
		var row := i % per
		t.position = Vector2(x0 - col * (TILE.x + OUTLINE * 2.0 + COL_GAP) + dx, SIDE_TOP + row * _pitch_y() + _bump(t))
	_place_tip()


## Podskok płytki przy wbiciu kropki (klatka UP_BUMP_AT: 2 px w dół, następna 1 px).
func _bump(t: Control) -> float:
	var ut := float(t.get_meta(&"up_t", -1.0))
	if ut < 0.0:
		return 0.0
	var f := int(ut / UP_STEP_S)
	return 2.0 if f == UP_BUMP_AT else (1.0 if f == UP_BUMP_AT + 1 else 0.0)


func _process(delta: float) -> void:
	if _hover >= 0 and _hold >= 0.0 and not _scroll.is_open():
		_hold += delta
		if _hold >= HOLD_S:
			_hold = -1.0
			toggle_scroll(_hover)
	_tick_upgrades(delta)
	if _enter.is_empty():
		return
	var done: Array[Dictionary] = []
	for e: Dictionary in _enter:
		e["t"] = float(e["t"]) + delta
		if float(e["t"]) < 0.0:
			continue
		var t := _tiles[int(e["i"])]
		t.modulate.a = 1.0
		while float(e["t"]) >= STEP_S and int(e["step"]) < ENTER_STEPS.size() - 1:
			e["t"] = float(e["t"]) - STEP_S
			e["step"] = int(e["step"]) + 1
		t.set_meta(&"enter_dy", float(ENTER_STEPS[int(e["step"])]))
		if int(e["step"]) >= ENTER_STEPS.size() - 1:
			done.append(e)
	for e2 in done:
		_enter.erase(e2)
	_layout()


## Animacje ulepszenia: licznik czasu per płytka, przerysowanie przy zmianie klatki.
func _tick_upgrades(delta: float) -> void:
	var moved := false
	for t in _tiles:
		var ut := float(t.get_meta(&"up_t", -1.0))
		if ut < 0.0:
			continue
		var f0 := int(ut / UP_STEP_S)
		ut += delta
		if int(ut / UP_STEP_S) >= UP_FRAMES:
			ut = -1.0
		t.set_meta(&"up_t", ut)
		if ut < 0.0 or int(ut / UP_STEP_S) != f0:
			t.queue_redraw()
			moved = true
	if moved:
		_layout()


func _on_enter(i: int) -> void:
	if _dipped():
		return
	_hover = i
	_hold = 0.0
	var it: Dictionary = _items[i]
	_tip_name.text = CardBits.tr_or(str(it.get("name_key", "")), str(it.get("id", "")).replace("_", " "))
	_tip.visible = not _scroll.is_open()
	_tip.reset_size()
	_layout()
	_tiles[i].queue_redraw()


func _on_exit(i: int) -> void:
	if i < 0 or i != _hover:
		return
	_hover = -1
	_tip.visible = false
	_layout()
	if i < _tiles.size():
		_tiles[i].queue_redraw()


## Podpowiedź nad uniesioną płytką, w granicach pola gry.
func _place_tip() -> void:
	if not _tip.visible or _hover < 0 or _hover >= _tiles.size():
		return
	var t := _tiles[_hover]
	var g := t.global_position
	var sz := _tip.get_combined_minimum_size()
	_tip.size = sz
	if is_side():  # na lewo od kolumny, środkiem na wysokości płytki
		_tip.position = Vector2(roundf(_side_left() - sz.x - TIP_GAP),
			roundf(g.y + (TILE.y + OUTLINE * 2.0 - sz.y) * 0.5))
		return
	var fw := _field_w if _field_w > 0.0 else get_viewport_rect().size.x
	var x := clampf(roundf(g.x + (TILE.x + OUTLINE * 2.0 - sz.x) * 0.5), 8.0, maxf(8.0, fw - sz.x - 8.0))
	_tip.position = Vector2(x, roundf(g.y - sz.y - TIP_GAP))


func _chamfer(r: Rect2, c: float) -> PackedVector2Array:
	var a := r.position
	var b := r.end
	return PackedVector2Array([Vector2(a.x + c, a.y), Vector2(b.x - c, a.y), Vector2(b.x, a.y + c),
		Vector2(b.x, b.y - c), Vector2(b.x - c, b.y), Vector2(a.x + c, b.y), Vector2(a.x, b.y - c),
		Vector2(a.x, a.y + c)])


## Mnożnik kamienia wg poziomu: 1 – ciemny kamień (`void-deep`), 2 – bordowy (`flesh`→`blood`), 3 – kość (`bone`).
static func stone_tint(lvl: int) -> Color:
	match lvl:
		2:
			return Pal.FLESH.lerp(Pal.BLOOD, LEVEL2_RED)
		3:
			return Pal.BONE
		_:
			return Color.WHITE.lerp(Pal.VOID_DEEP, DARK)


## Obwódka kamienia wg poziomu (przezroczysta = brak): 2 – `scab`, 3 – `bone-shade`.
static func level_rim(lvl: int) -> Color:
	match lvl:
		2:
			return Pal.SCAB
		3:
			return Pal.BONE_SHADE
		_:
			return Color(Pal.VOID, 0.0)


func _draw_tile(t: Control, i: int) -> void:
	var it: Dictionary = _items[i]
	var lvl := int(it.get("level", 1))
	var ut := float(t.get_meta(&"up_t", -1.0))
	var f := int(ut / UP_STEP_S) if ut >= 0.0 else -1  # klatka animacji ulepszenia (-1 – brak)
	var outer := Rect2(Vector2.ZERO, TILE + Vector2(OUTLINE * 2.0, OUTLINE * 2.0))
	var lifted := i == _hover and not Settings.reduce_motion
	var lift := Vector2(HOVER_LIFT, 0) if is_side() else Vector2(0, HOVER_LIFT)
	var sh := SHADOW + (lift if lifted else Vector2.ZERO)
	t.draw_colored_polygon(_chamfer(Rect2(outer.position + sh, outer.size), CHAMFER + OUTLINE), Pal.INK)
	var edge := Pal.BONE if i == _hover or (f >= 0 and f < UP_EDGE_UNTIL) else Pal.VOID
	t.draw_colored_polygon(_chamfer(outer, CHAMFER + OUTLINE), edge)
	var inner := Rect2(Vector2(OUTLINE, OUTLINE), TILE)
	var pts := _chamfer(inner, CHAMFER)
	if f == 0 or f == 2:  # błysk ulepszenia – pełna kość, bez ikony
		t.draw_colored_polygon(pts, Pal.BONE)
	else:
		var src := SidePanelSlots.rect("reel_%d" % (i % STONE_SLOTS)).grow(-2.0)
		var tsz := _stone.get_size()
		var uvs := PackedVector2Array()
		for p in pts:
			var fr := (p - inner.position) / inner.size
			uvs.append((src.position + fr * src.size) / tsz)
		var shown := int(t.get_meta(&"up_from", lvl)) if f == 1 else lvl
		t.draw_polygon(pts, PackedColorArray([stone_tint(shown)]), uvs, _stone)
		var rim := level_rim(shown)
		if rim.a > 0.0:  # obwódka poziomu wewnątrz obrysu (2: `scab`, 3: `bone-shade`)
			var ring := _chamfer(inner.grow(-RIM * 0.5), CHAMFER - RIM * 0.5)
			ring.append(ring[0])
			t.draw_polyline(ring, rim, RIM)
		var iid := StringName(str(it.get("icon_id", "")))
		var tex := UiAssets.texture(iid, Vector2i(int(ICON_BOX), int(ICON_BOX)))
		var ts := tex.get_size()
		var sc := minf(ICON_BOX / ts.x, ICON_BOX / ts.y)
		var isz := (ts * sc).round()
		t.draw_texture_rect(tex, Rect2((inner.get_center() - isz * 0.5).round(), isz), false)
	_draw_dots(t, outer, it, f)


## Kropki poziomu pod płytką: pełne `bone`, puste `panel`, obrys `void`; w ulepszeniu nowa kropka spada
## z góry i jest większa (UP_DOT_DROP / UP_DOT_GROW), do klatki 2 widać jeszcze stary poziom.
func _draw_dots(t: Control, outer: Rect2, it: Dictionary, f: int) -> void:
	var lvl := int(it.get("level", 1))
	if lvl <= 0:
		return
	var n := max_level(it)
	var w := n * (DOT + DOT_EDGE * 2.0) + (n - 1) * DOT_GAP
	var x0 := roundf(outer.position.x + (outer.size.x - w) * 0.5)
	var y0 := outer.end.y + DOTS_GAP
	var from := int(t.get_meta(&"up_from", lvl)) if f >= 0 else lvl
	for k in n:
		var box := Rect2(Vector2(x0 + k * (DOT + DOT_EDGE * 2.0 + DOT_GAP), y0), Vector2.ONE * (DOT + DOT_EDGE * 2.0))
		var full := k < lvl
		var fresh := f >= 0 and k >= from and k < lvl  # kropka, która się właśnie wbija
		if fresh:
			var j := mini(f, UP_DOT_DROP.size() - 1)
			t.draw_rect(box, Pal.VOID)
			t.draw_rect(box.grow(-DOT_EDGE), Pal.PANEL)  # gniazdo czeka na kropkę
			box = box.grow(UP_DOT_GROW[j] * 0.5)
			box.position.y += UP_DOT_DROP[j]
			box = Rect2(box.position.round(), box.size.round())
		t.draw_rect(box, Pal.VOID)
		t.draw_rect(box.grow(-DOT_EDGE), Pal.BONE if full else Pal.PANEL)
