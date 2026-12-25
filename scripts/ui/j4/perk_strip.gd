# PerkStrip – rząd kamieni ogólnych perków na dole pola gry Piwnicy (17.12.2026: zamiast wachlarza Ręki; 22.12.2026:
# kamień jak na wyborze postaci, kropki na kamieniu). Kamień = ten sam co w CharStoneRow (wycinek `side_panel_v6_top`
# ze slotu `reel_i`, to samo przyciemnienie, ścięte rogi, twardy cień `ink`, poświata `char_stone_glow_*`) – jeden dla
# wszystkich poziomów; na nim duża ikona perka (przycięta do treści pliku, więc wielkość nie zależy od marginesów).
# Dane: `set_items([{id, icon_id, name_key, desc_key, desc?, desc_args?, level?}])` – lista gotowa od rodzica (Piwnica
# składa ją z perków biegu (`run.perks`) i Kajdan w `run.years_state.shackles`; pusta lista – brak płytek; zestaw
# pokazowy `demo_items()` jest tylko dla sond i testów). Nic nie liczy.
# Ruch (położenia całymi pikselami): wejście – płytki wjeżdżają od dołu po kolei; najechanie – płytka unosi się
# o HOVER_LIFT i dostaje poświatę, nad nią krótka podpowiedź UiTip (sama nazwa). Szczegóły – papirus
# PerkScroll (ReelScroll): klik płytki albo najechanie dłuższe niż HOLD_S rozwija go nad paskiem (ikona, nazwa,
# rodzaj, opis z liczbami, cena Paktu); klik obok / Esc / ponowny klik płytki zwija.
# `reduce_motion`: bez wjazdu, bez uniesienia (tylko poświata), ulepszenie bez animacji.
# Układ (`layout`, 17.12 – życzenie autora „wersja z boku”): `&"bottom"` – rząd na dole pola gry (domyślny);
# `&"side"` – kolumna przy prawej krawędzi pola gry (obok automatu), nad przyciskami ofert;
# za długa kolumna zawija się w kolejną, w stronę środka pola. W bocznym płytki wjeżdżają zza automatu (od prawej),
# najechanie przesuwa płytkę w lewo, papirus rozwija się na lewo od płytki.
# Poziomy: wpis niesie `level` i `max_level` (1…MAX_LEVEL). Pod ikoną, przy dolnej krawędzi kamienia, tyle kropek, ile
# poziomów ma perk: zdobyte – jasna szarość, niezdobyte – wyryty dołek (bez tła pod kropkami). Perk jednopoziomowy
# nie ma kropek (`single_dot` = pokaż jedną).
# Perk zablokowany karą kontrolera (`blocked` – block_item): kamień i ikona przygaszone, w rogu kłódka, na papirusie
# powód zamiast poziomu; Kajdany bez perka na pasku mają jak dotąd własną płytkę.
# `set_level(i, n)` – animacja ulepszenia: kamień rozbłyska, kropka wbija się z góry w dołek, podskok.
class_name PerkStrip
extends Control

const TILE := Vector2(92, 114)
# odstęp płytek; 10 perków (maksimum na bieg) mieści się z pełnym, więcej – ciaśniej, a w ostateczności na zakładkę
const GAP := 18
const EDGE_KEEP := 24.0
const CHAMFER := 10.0
const OUTLINE := 2.0
const SHADOW := Vector2(4, 4)
const ICON_BOX := 76.0  # dłuższy bok treści ikony
const ICON_TOP := 9.0  # od górnej krawędzi kamienia (z kropkami; bez kropek ikona na środku)
const ICON_PX := 2.0 / 3.0  # ikony pikselowe (`filter: "nearest"`): piksel 3 px w pliku → 2 px na ekranie
const ICON_LIT := 1.12  # ikona jaśniejsza od kamienia
const ICON_FRAME_CUT := 0.12  # ikona z własnym tłem (Kajdany) – tyle obcina się z brzegu, żeby zniknęła jej ramka
const BOTTOM_PAD := 14.0  # od dołu ekranu
const HOVER_LIFT := 8.0
const ENTER_STEPS: Array[int] = [96, 48, 20, 6, 0]
const STEP_S := 0.04
const ENTER_STAGGER_S := 0.07
const HOLD_S := 0.9  # najechanie tak długie rozwija papirus
const SCROLL_GAP := 6.0  # papirus nad górną krawędzią płytek
const TIP_GAP := 10
const RIM_ID := CharStoneRow.RIM_ID
const SOFT_ID := CharStoneRow.SOFT_ID
const GLOW_PAD := CharStoneRow.GLOW_PAD
const GLOW_SLICE := GLOW_PAD + 16.0  # nieskalowany brzeg poświaty (kamień postaci jest większy)
const GLOW_HOVER := 0.7  # siła poświaty: najechany; kamień z otwartym papirusem i ulepszany = 1
const STONE_ID := &"side_panel_v6_top"
const STONE_SLOTS := 9  # reel_0 … reel_8 – różne wycinki kamienia
const LOCK_ID := &"mbuild_permit_lock"
const LOCK_PAD := Vector2(5, 6)  # kłódka od prawego dolnego rogu kamienia
const BLOCKED_DIM := 0.62  # ile zablokowany perk ciemnieje
const DEMO_COUNT := 10
# zestaw demonstracyjny [poziom, liczba poziomów] – logika nie ma jeszcze poziomów
const DEMO_LEVELS: Array = [[1, 2], [2, 3], [1, 1], [3, 3], [1, 3], [2, 2], [1, 1], [2, 3], [1, 2], [3, 3]]
const MAX_LEVEL := 3
# kropki poziomu (piksel UI = 2 px)
const DOT := 8.0
const DOT_STEP := 16.0
const DOT_EDGE := 9.0  # od dolnej krawędzi kamienia
const DOT_FULL := 0.65  # zdobyta: `ash-light` → `bone-shade`
# układ boczny – px pola gry (rodzic = BottomLayer, pełny ekran)
const SIDE_TOP := 124.0
const SIDE_BOTTOM := 972.0  # nad przyciskami ofert (OfferSlot y 984)
const SIDE_RIGHT := 16.0  # od prawej krawędzi pola (lewego brzegu ramy automatu)
const SIDE_GAP := 4.0
const COL_GAP := 12.0
# ulepszenie: klatki co UP_STEP_S; kamień jaśnieje (UP_LIT), kropka spada o UP_DOT_DROP[k] px i jest większa
# o UP_DOT_GROW[k], na klatce UP_BUMP_AT płytka siada o 2 px, poświata trzyma się do UP_GLOW_UNTIL
const UP_STEP_S := 0.06
const UP_FRAMES := 12
const UP_DOT_DROP: Array[float] = [-22.0, -22.0, -22.0, -16.0, -9.0, -3.0, 0.0]
const UP_DOT_GROW: Array[float] = [6.0, 6.0, 6.0, 4.0, 4.0, 2.0, 0.0]
const UP_BUMP_AT := 6
const UP_GLOW_UNTIL := 9
const UP_LIT: Array[float] = [2.6, 2.1, 1.7, 1.45, 1.3]

var _items: Array = []
var _tiles: Array[Control] = []
var _enter: Array[Dictionary] = []  # {i, t, step}
var _hover := -1
var _tip: PanelContainer
var _tip_name: Label
var _scroll: PerkScroll
var _hold := 0.0
var _stone: Texture2D
var _field_w := 0.0
var _left_keep := EDGE_KEEP  # miejsce teczki przedmiotów z lewej (GearFolder)
var _keep_min := EDGE_KEEP  # …a gdy płytki by się nakładały, tyle wystarczy
var _sig := ""
## `&"bottom"` (rząd na dole pola) albo `&"side"` (kolumna przy prawej krawędzi pola) – zmiana przez `set_layout`.
var layout: StringName = &"bottom"
## Perk jednopoziomowy z jedną pełną kropką (domyślnie bez kropek).
var single_dot := false:
	set(v):
		single_dot = v
		_redraw()

var _glow: Array[float] = []  # bieżąca siła poświaty płytek
var _glow_layer: Control  # poświaty pod wszystkimi płytkami
var _glow_box := {}  # id poświaty → StyleBoxTexture

static var _icon_src := {}  # id ikony → Rect2 treści pliku
static var _icon_framed := {}  # id ikon z własnym tłem


func _init() -> void:
	name = "PerkStrip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_stone = UiAssets.texture(STONE_ID)
	_glow_layer = Control.new()
	_glow_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_glow_layer.draw.connect(_draw_glows)
	add_child(_glow_layer)
	for id: StringName in [RIM_ID, SOFT_ID]:
		var sb := StyleBoxTexture.new()
		sb.texture = UiAssets.texture(id)
		sb.set_texture_margin_all(GLOW_SLICE)
		_glow_box[id] = sb
	_tip = UiTip.panel()
	_tip.top_level = true
	_tip.z_index = 10
	_tip_name = UiTip.text("")
	_tip.add_child(_tip_name)
	_tip.visible = false
	add_child(_tip)
	_scroll = PerkScroll.new()
	_scroll.closed.connect(_layout)
	add_child(_scroll)
	move_child(_scroll, 0)  # łapka kliku obok leży pod płytkami (klik w inną płytkę przełącza papirus)


## Szerokość pola gry (ekran − rama prawego panelu) – pasek wyśrodkowany w polu, przy dolnej krawędzi rodzica.
## `left_keep` – pas z lewej, w który płytki nie wchodzą; `keep_min` (> 0) – węższy, gdy inaczej by się nakładały.
func place(field_w: float, left_keep := EDGE_KEEP, keep_min := 0.0) -> void:
	_field_w = field_w
	_left_keep = left_keep
	_keep_min = keep_min if keep_min > 0.0 else left_keep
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


## Pole płytki: obrys + cień + zapas uniesienia (u dołu / z prawej w bocznym), żeby uniesiona płytka
## nie uciekała spod kursora (bez migotania najechania).
func _tile_size() -> Vector2:
	var s := TILE + Vector2(OUTLINE * 2.0, OUTLINE * 2.0) + SHADOW
	return s + (Vector2(HOVER_LIFT, 0) if is_side() else Vector2(0, HOVER_LIFT))


## Płytka = kamień (węzeł `t`) + ikona i kropki (dziecko `Face` – filtr ikony z manifestu).
func _redraw_tile(t: Control) -> void:
	t.queue_redraw()
	(t.get_node(^"Face") as Control).queue_redraw()


func _redraw() -> void:
	for t in _tiles:
		_redraw_tile(t)


## Odstęp kolejnych płytek w kolumnie bocznej (w pionie).
func _pitch_y() -> float:
	return TILE.y + OUTLINE * 2.0 + SHADOW.y + SIDE_GAP


## Poziom płytki `i` (0 = brak płytki).
func level(i: int) -> int:
	return int((_items[i] as Dictionary).get("level", 1)) if i >= 0 and i < _items.size() else 0


static func max_level(it: Dictionary) -> int:
	return clampi(int(it.get("max_level", 1)), 1, MAX_LEVEL)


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
	_redraw_tile(t)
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
	_glow.clear()
	_enter.clear()
	_hover = -1
	_tip.visible = false
	_scroll.close()
	for i in _items.size():
		var t := Control.new()
		t.name = "Tile%d" % i
		t.size = _tile_size()
		t.mouse_filter = Control.MOUSE_FILTER_STOP
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS  # kamień i ikony
		t.draw.connect(_draw_tile.bind(t, i))
		var face := Control.new()
		face.name = "Face"
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var iid := StringName(str((_items[i] as Dictionary).get("icon_id", "")))
		if UiAssets.texture_filter(iid) == CanvasItem.TEXTURE_FILTER_NEAREST:
			face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		face.draw.connect(_draw_face.bind(face, t, i))
		t.add_child(face)
		if is_blocked(_items[i]):
			var sz := Vector2(UiAssets.texture(LOCK_ID).get_size())
			var lock := LevelPaper.art(UiAssets.texture(LOCK_ID),
				Rect2(Vector2.ONE * OUTLINE + TILE - sz - LOCK_PAD, sz))
			lock.name = "Lock"
			lock.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			t.add_child(lock)
		t.mouse_entered.connect(_on_enter.bind(i))
		t.mouse_exited.connect(_on_exit.bind(i))
		t.gui_input.connect(_on_tile_input.bind(i))
		t.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		t.set_meta(&"enter_dy", 0.0)
		t.set_meta(&"up_t", -1.0)
		add_child(t)
		_tiles.append(t)
		_glow.append(0.0)
	move_child(_tip, get_child_count() - 1)
	_start_enter()


## Wjazd płytek od dołu po kolei (całymi pikselami, ENTER_STEPS); przy „Ogranicz ruch” od razu na miejscu.
func _start_enter() -> void:
	_enter.clear()
	for i in _tiles.size():
		var t := _tiles[i]
		t.set_meta(&"enter_dy", 0.0)
		t.modulate.a = 1.0
		if not Settings.reduce_motion:
			t.set_meta(&"enter_dy", float(ENTER_STEPS[0]))
			t.modulate.a = 0.0
			t.set_meta(&"up_t", -1.0)
			_enter.append({"i": i, "t": -ENTER_STAGGER_S * i, "step": 0})
	_layout()


func items() -> Array:
	return _items


func tiles() -> Array[Control]:
	return _tiles


## Uniesiona płytka (-1 = żadna) – dla sond i testów.
func hovered() -> int:
	return _hover


## Sondy: najechanie bez myszy (ten sam stan co mouse_entered).
func hover_tile(i: int) -> void:
	if _hover >= 0 and _hover != i:
		_on_exit(_hover)
	if i >= 0 and i < _tiles.size():
		_on_enter(i)


## Rozwija papirus płytki `i` (klik / długie najechanie / sondy); ta sama płytka drugi raz – zwija.
func toggle_scroll(i: int) -> void:
	if i < 0 or i >= _tiles.size():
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
	var top := h - BOTTOM_PAD - TILE.y - OUTLINE * 2.0 - HOVER_LIFT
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


## Zestaw pokazowy dla sond i testów – gra go nie używa (perki z danych; kolejność z ziarna życia – `_mix`).
static func demo_items(count := DEMO_COUNT) -> Array:
	var perks: Array = []
	for r: Resource in DB.all(&"perks"):
		if str(r.get(&"icon_id")) != "" and UiAssets.has(StringName(str(r.get(&"icon_id")))):
			perks.append(perk_item(r))
	_mix(perks)
	var out: Array = perks.slice(0, count)
	for k in out.size():
		var lv: Array = DEMO_LEVELS[k % DEMO_LEVELS.size()]
		(out[k] as Dictionary)["level"] = int(lv[0])
		(out[k] as Dictionary)["max_level"] = int(lv[1])
	return out


## Kolejność „losowa” bez zużywania strumieni gry: hash(ziarno życia z Rng + id) – kosmetyka UI (recenzja M2).
static func _mix(arr: Array) -> void:
	var salt := str(Rng.master_seed())
	arr.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return hash(salt + str(a.get("id", ""))) < hash(salt + str(b.get("id", ""))))


## Wpis paska z definicji perka (PerkDef) – opis z liczbami przez TextFmt (desc_args z danych).
static func perk_item(def: Resource) -> Dictionary:
	var key := str(def.get(&"desc_key"))
	return {"id": str(def.get(&"id")), "icon_id": str(def.get(&"icon_id")), "name_key": str(def.get(&"name_key")),
		"desc_key": key, "desc": TextFmt.desc(key, def.get(&"desc_args"), def), "kind": "perk", "price": "",
		"level": 1, "max_level": 1}  # logika nie zna jeszcze poziomów perków – zawsze 1/1


## Wpis paska z Kajdan ze stanu (`run.years_state.shackles[]`).
static func shackle_item(s: Dictionary) -> Dictionary:
	return {"id": str(s.get("id", "")), "icon_id": String(ShackleBits.icon_id(s)),
		"name_key": str(s.get("name_key", "")), "desc_key": str(s.get("desc_key", "")),
		"desc": ShackleBits.shackle_desc(s), "kind": "shackle", "level": 1,
		"max_level": 1}


## Oznacza w `items` perk zablokowany karą `s` (wpis `shackles[]` z polem `perk`); false – nie ma go na pasku.
static func block_item(items: Array, s: Dictionary) -> bool:
	for it: Dictionary in items:
		if s.has("perk") and str(it.get("id", "")) == str(s["perk"]) and str(it.get("kind", "")) == "perk":
			it["blocked"] = true
			it["blocked_text"] = ShackleBits.shackle_desc(s)
			return true
	return false


static func is_blocked(it: Dictionary) -> bool:
	return bool(it.get("blocked", false))


## Barwa przygaszenia zablokowanego perka (mnożnik; zwykły – biel).
static func _dim(it: Dictionary) -> Color:
	return LevelPaper.shade(BLOCKED_DIM if is_blocked(it) else 0.0)


func _layout() -> void:
	if is_side():
		_layout_side()
		return
	var p := get_parent() as Control
	var h := p.size.y if p != null else 1080.0
	var fw := _field_w if _field_w > 0.0 else (p.size.x if p != null else 1920.0)
	var n := _tiles.size()
	var tw := TILE.x + OUTLINE * 2.0
	var end := fw - EDGE_KEEP - SHADOW.x
	var keep := clampf(end - n * tw, _keep_min, _left_keep)
	var room := end - keep
	var gap := float(GAP)
	if n > 1:
		gap = minf(floorf((room - n * tw) / (n - 1)), GAP)
	var w := n * tw + maxi(0, n - 1) * gap
	var x0 := maxf(keep, roundf((fw - w) * 0.5))  # środek pola, ale za teczką
	var y0 := h - BOTTOM_PAD - TILE.y - OUTLINE * 2.0
	for i in n:
		var t := _tiles[i]
		var dy := float(t.get_meta(&"enter_dy", 0.0))
		if i == _hover and not Settings.reduce_motion:
			dy -= HOVER_LIFT
		t.position = Vector2(x0 + i * (tw + gap), y0 + dy + _bump(t))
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
	_tick_glow(delta)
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
			_redraw_tile(t)
			moved = true
	if moved:
		_layout()


## Docelowa siła poświaty płytki `i`.
func _glow_to(i: int) -> float:
	var ut := float(_tiles[i].get_meta(&"up_t", -1.0))
	if ut >= 0.0 and int(ut / UP_STEP_S) < UP_GLOW_UNTIL:
		return 1.0
	if _scroll.is_open() and _scroll.item_id() == str((_items[i] as Dictionary).get("id", "")):
		return 1.0
	return GLOW_HOVER if i == _hover else 0.0


func _tick_glow(delta: float) -> void:
	var on := false
	for i in _glow.size():
		var to := _glow_to(i)
		if not is_equal_approx(_glow[i], to):
			_glow[i] = to if Settings.reduce_motion else move_toward(_glow[i], to, delta / CharStoneRow.FADE_S)
			_redraw_tile(_tiles[i])
			on = true
		on = on or _glow[i] > 0.0
	if on:  # poświata idzie za płytką
		_glow_layer.queue_redraw()


func _draw_glows() -> void:
	for i in _tiles.size():
		if _glow[i] <= 0.0:
			continue
		var g := _glow[i] * CharStoneRow.GLOW
		var box := Rect2(_tiles[i].position, TILE + Vector2.ONE * OUTLINE * 2.0).grow(GLOW_PAD)
		for id: StringName in [SOFT_ID, RIM_ID]:
			var sb: StyleBoxTexture = _glow_box[id]
			sb.modulate_color = Color(Pal.BONE_SHADE if id == SOFT_ID else Pal.BONE, g)
			_glow_layer.draw_style_box(sb, box)


func _on_enter(i: int) -> void:
	_hover = i
	_hold = 0.0
	var it: Dictionary = _items[i]
	_tip_name.text = CardBits.tr_or(str(it.get("name_key", "")), str(it.get("id", "")).replace("_", " "))
	_tip.visible = not _scroll.is_open()
	_tip.reset_size()
	_layout()
	_redraw_tile(_tiles[i])


func _on_exit(i: int) -> void:
	if i < 0 or i != _hover:
		return
	_hover = -1
	_tip.visible = false
	_layout()
	if i < _tiles.size():
		_redraw_tile(_tiles[i])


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


## Pole treści pliku ikony (bez przezroczystych marginesów); ikona z własnym tłem – bez jej ramki.
static func icon_src(id: StringName, tex: Texture2D) -> Rect2:
	if _icon_src.has(id):
		return _icon_src[id]
	var r := Rect2(Vector2.ZERO, tex.get_size())
	var img := tex.get_image()
	if img != null and not img.is_empty():
		if img.is_compressed():
			img.decompress()
		var u := img.get_used_rect()
		if u.has_area():
			r = Rect2(u)
			var c := u.position + Vector2i.ONE * 2
			var e := u.end - Vector2i.ONE * 3
			if minf(img.get_pixelv(c).a, img.get_pixelv(e).a) > 0.9:  # pełne rogi = własne tło
				r = r.grow(-roundf(r.size.x * ICON_FRAME_CUT))
				_icon_framed[id] = true
	_icon_src[id] = r
	return r


## Liczba kropek na kamieniu wpisu `it` (0 = bez kropek).
func dot_count(it: Dictionary) -> int:
	var n := max_level(it)
	return n if n > 1 or single_dot else 0


func _draw_tile(t: Control, i: int) -> void:
	var outer := Rect2(Vector2.ZERO, TILE + Vector2(OUTLINE * 2.0, OUTLINE * 2.0))
	var sh := Rect2(SHADOW, outer.size)
	t.draw_colored_polygon(CharStoneRow._chamfer(sh, CHAMFER + OUTLINE), Color(Pal.INK, 1.0 - _glow[i]))
	t.draw_colored_polygon(CharStoneRow._chamfer(outer, CHAMFER + OUTLINE), Pal.VOID)
	var inner := outer.grow(-OUTLINE)
	var pts := CharStoneRow._chamfer(inner, CHAMFER)
	var lit := _lit(i, _up_frame(t))
	var src := SidePanelSlots.rect("reel_%d" % (i % STONE_SLOTS)).grow(-2.0)
	var tsz := _stone.get_size()
	var uvs := PackedVector2Array()
	for p in pts:
		uvs.append((src.position + (p - inner.position) / inner.size * src.size) / tsz)
	var tint := Color.WHITE.lerp(Pal.VOID_DEEP, CharStoneRow.DIM_IDLE) * lit
	tint *= _dim(_items[i])
	t.draw_polygon(pts, PackedColorArray([Color(tint, 1.0)]), uvs, _stone)


## Rozjaśnienie płytki `i` w klatce ulepszenia `f` (-1 – bez animacji).
func _lit(i: int, f: int) -> float:
	return UP_LIT[f] if f >= 0 and f < UP_LIT.size() else lerpf(1.0, CharStoneRow.LIT, _glow[i])


## Klatka animacji ulepszenia (-1 – brak).
static func _up_frame(t: Control) -> int:
	var ut := float(t.get_meta(&"up_t", -1.0))
	return int(ut / UP_STEP_S) if ut >= 0.0 else -1


func _draw_face(face: Control, t: Control, i: int) -> void:
	var it: Dictionary = _items[i]
	var f := _up_frame(t)
	var inner := Rect2(Vector2.ONE * OUTLINE, TILE)
	var n := dot_count(it)
	var at := inner.get_center() - Vector2.ONE * ICON_BOX * 0.5
	if n > 0:
		at.y = inner.position.y + ICON_TOP
	_draw_icon(face, Rect2(at.round(), Vector2.ONE * ICON_BOX), StringName(str(it.get("icon_id", ""))), _lit(i, f),
		_dim(it))
	if n > 0:
		_draw_dots(face, inner, it, n, f, int(t.get_meta(&"up_from", 0)))


func _draw_icon(t: Control, area: Rect2, id: StringName, lit: float, dim: Color) -> void:
	var tex := UiAssets.texture(id, Vector2i(area.size))
	var src := icon_src(id, tex)
	var sc := minf(area.size.x / src.size.x, area.size.y / src.size.y)
	if t.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST:
		sc = minf(sc, ICON_PX)  # równe piksele
	var sz := (src.size * sc).round()
	var r := Rect2((area.get_center() - sz * 0.5).round(), sz)
	if not _icon_framed.has(id):  # twardy cień; ikona z własnym tłem – bez
		t.draw_texture_rect_region(tex, Rect2(r.position + Vector2(2, 3), sz), src, Pal.INK)
	var k := ICON_LIT * lit
	t.draw_texture_rect_region(tex, r, src, Color(k, k, k) * dim)


## Kropki przy dolnej krawędzi kamienia: zdobyte – jasna szarość z cieniem, puste – wyryty dołek; w ulepszeniu nowa
## kropka spada z góry i jest większa (UP_DOT_DROP / UP_DOT_GROW), pod nią czeka dołek.
func _draw_dots(t: Control, inner: Rect2, it: Dictionary, n: int, f: int, up_from: int) -> void:
	var lvl := int(it.get("level", 1))
	var from := up_from if f >= 0 else lvl
	var full := Pal.ASH_LIGHT.lerp(Pal.BONE_SHADE, DOT_FULL)
	var x0 := roundf(inner.get_center().x - ((n - 1) * DOT_STEP + DOT) * 0.5)
	for k in n:
		var box := Rect2(x0 + k * DOT_STEP, inner.end.y - DOT_EDGE - DOT, DOT, DOT)
		var fresh := f >= 0 and k >= from and k < lvl
		if k >= lvl or fresh:  # dołek: ciemniejszy kamień, dolna warga łapie światło
			_disc(t, Rect2(box.position + Vector2(0, 2), box.size), Pal.ASH_LIGHT)
			_disc(t, box, Pal.VOID)
		if fresh:
			var j := mini(f, UP_DOT_DROP.size() - 1)
			box = box.grow(UP_DOT_GROW[j] * 0.5)
			box.position.y += UP_DOT_DROP[j]
			box = Rect2(box.position.round(), box.size.round())
		if k < lvl:
			_disc(t, Rect2(box.position + Vector2(0, 2), box.size), Pal.VOID)
			_disc(t, box, full)
			t.draw_rect(Rect2(box.position + Vector2(2, 0), Vector2(box.size.x - 4, 2)), full.lerp(Pal.BONE_SHADE, 0.5))


## Pikselowa kropka: kwadrat bez rogów (piksel 2 px; większa w locie – rogi ścięte schodkiem 4 px).
static func _disc(t: Control, r: Rect2, c: Color) -> void:
	if r.size.x >= 13.0:
		t.draw_rect(Rect2(r.position + Vector2(4, 0), r.size - Vector2(8, 0)), c)
		t.draw_rect(Rect2(r.position + Vector2(0, 4), r.size - Vector2(0, 8)), c)
		r = r.grow(-2.0)
		t.draw_rect(r, c)
		return
	t.draw_rect(Rect2(r.position + Vector2(2, 0), r.size - Vector2(4, 0)), c)
	t.draw_rect(Rect2(r.position + Vector2(0, 2), r.size - Vector2(0, 4)), c)
