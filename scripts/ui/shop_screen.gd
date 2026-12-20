# Sklep Demona v2 (zakładka prawego panelu Piwnicy, przeróbka 17.12.2026 – „stary sklep” → scena w stylu Piwnicy,
# ROBOCZE). Scena zakładki na warstwie PanelTabs (bez własnej CanvasLayer): pole gry x 0 … 1920 −
# SidePanelJ4.frame_width() (prawy panel zostaje widoczny i klikalny; `cover_right_panel` = true zakrywa cały ekran).
#
# DWA PLANY (jak Warsztat i SOON – wspólny TabBackdrop `shop`):
# - tło: ta sama malowana Piwnica co ekran główny, w innym kadrze (łuki ze świecami), rozmyta, przyciemniona, mgła,
#   winieta, migoczące plamy świec;
# - pierwszy plan (styl Prop – obrys `void`, światło krawędzi `bone-shade`, twardy cień, cień kontaktowy):
#   po lewej demon za Ladą (`demon_counter_centre` + `counter_desk`), po prawej regał z towarem:
#     SCHEMATY – pergaminy węzłów (`SchemBits.node_art_px`) nabite na rzeźnickie haki pod żelazną szyną,
#     MASZYNY  – Maszyny z kupionym schematem na kamiennych postumentach,
#     TOWARY   – pozycje Lady (bez celu) na deskach półek.
#   Pod każdym towarem pikselowa metka (UI: nazwa + cena ikonami i liczbami – F9; brak środków – liczba `alarm`,
#   zablokowane – kłódka, kupione – `OWNED`). Zakładki półek – trzy pikselowe szyldy na łańcuszkach spod paska.
# - UI (pikselowe, tokeny Pal): górny pasek TabTopBar (‹ BACK, tytuł, Krew/Dusze/Złom, piasek `m:ss`), dymek demona
#   nad Ladą (kwestia półki / „SPRZEDANE”), karta wybranego towaru na Ladzie (rodzina, nazwa, linia, opis,
#   stan/cel, powód blokady `WHY_*`, cena, przycisk BUY / BUILD).
# Klik w towar = wybór (karta), BUY na karcie = `GameAPI.decide` (`buy_schematic` z `preview.crystals_auto`,
# `build_machine`, `buy_counter {item}`). UI tylko czyta (`GameAPI.available_actions()`, `Run.snapshot()`), nic nie
# liczy. Piasek płynie (D237). Bez efektów kasyna – zakup = ramka `bone` metki + kwestia demona.
# Odświeżanie: zdarzenia EventBus (`TabBits.EVENTS`) + rzadki zegar RARE_S tylko, gdy na półce jest cena w piasku.
# API (kontrakt zakładki PanelTabs): instancja `shop_screen.tscn` → add_child (pod CanvasLayer hosta);
# `setup({"tab": "machines"})` przed dodaniem (opcjonalnie); ‹ BACK / Esc / `close()` → sygnał `close_requested`
# (zwalnia host).
class_name ShopScreen
extends Control

signal close_requested

const TABS: Array[StringName] = [&"schematics", &"machines", &"wares"]
const FAM_ORDER: Array[String] = ["verdict", "trial", "penance"]
const TOP_H := TabTopBar.H
const MARGIN := 24
## Lewa strefa: demon za Ladą, dymek nad nim, karta towaru na Ladzie.
const LEFT_W := 520
const SAY_Y := 104
const SAY_H := 128
const DEMON_FOOT := 716.0
const DEMON_H := 520.0
const DESK_FOOT := 760.0
const DESK_SIZE := Vector2(500, 118)
const CARD_Y := 776
## Prawa strefa: szyldy-zakładki + regał 4×2.
const SHELF_X := 552
const SIGN_Y := 104
const SIGN_SIZE := Vector2(212, 56)
const COLS := 4
const ROWS := 2
const BASE_Y: Array[float] = [470.0, 850.0]  # linia stóp towaru (wierzch deski / postumentu) w rzędzie
const ITEM_H := {&"schematics": 184.0, &"machines": 208.0, &"wares": 156.0}
const ITEM_TOP := 238.0  # górna granica pola klikalnego nad linią stóp
const TAG_GAP := 40.0  # metka pod linią stóp (deska 28 px + sznurki)
const TAG_H := 84.0
const RAIL_ABOVE := 236.0  # szyna haków nad linią stóp (schematy)
const HOOK_TIP := 46.0  # czubek haka pod szyną – tu wisi górna krawędź pergaminu
const PAGER_Y := 996.0
const RARE_S := 1.0
## Przygaszenie zamkniętego towaru (mnożnik koloru – token `flesh-dark`, ok. 55% jasności, ciepły ton Piwnicy).
const DIM := Pal.FLESH_DARK
const SOLD_S := 2.5
## Ikony walut ceny (klucz `cost` akcji → id grafiki); `sand_s` – piasek `m:ss`.
const COST_ICONS := [["blood", &"icon_blood"], ["souls", &"icon_soul"], ["scrap", &"icon_scrap"],
	["years", &"icon_years"], ["crystals", &"icon_crystal_quartz"], ["sand_s", &"ui_hourglass_small"]]

@export var cover_right_panel := false

var tab := &"schematics"

var _full: Control
var _bd: TabBackdrop
var _ui: Control
var _bar: TabTopBar
var _signs: Control
var _slots: Control
var _say: J4Box
var _say_who: Label
var _say_text: Label
var _card: J4Box
var _tags := {}  # key → J4Box metki (podświetlenie bez przebudowy)
var _items: Array[Dictionary] = []  # towary bieżącej półki: {key, name, line, desc, art, cost, act, status...}
var _page := 0
var _sig := ""
var _rare := 0.0
var _dirty := false
var _sel_key := ""
var _hover_key := ""
var _sold_key := ""
var _sold_left := 0.0
var _sold_name := ""
var _foot_cache := {}


func setup(args: Dictionary) -> void:
	var t := StringName(str(args.get("tab", "")))
	if TABS.has(t):
		tab = t


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full = Control.new()
	_full.name = "Field"
	_full.mouse_filter = Control.MOUSE_FILTER_STOP
	_full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not cover_right_panel:
		_full.offset_right = -float(SidePanelJ4.frame_width())  # panel z przyciskami zostaje widoczny
	add_child(_full)
	_bd = TabBackdrop.make(&"shop")
	_full.add_child(_bd)
	_ui = Control.new()
	_ui.name = "UI"
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_full.add_child(_ui)
	_slots = _layer_node("Slots")
	_signs = _layer_node("Signs")
	_ui.add_child(_say_bubble())
	_card = J4Box.make([[Pal.INK, 3], [Pal.PANEL, 2]], Pal.VOID_2, 6, Vector4(18, 12, 18, 14))
	_card.name = "Card"
	_ui.add_child(_card)
	_bar = TabTopBar.new()
	_bar.back_pressed.connect(close)
	_ui.add_child(_bar)
	_full.resized.connect(func() -> void:
		_sig = ""
		refresh())
	TabBits.watch(_on_event)
	refresh.call_deferred()


func _layer_node(n: String) -> Control:
	var c := Control.new()
	c.name = n
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(c)
	return c


## Prośba o zamknięcie (‹ BACK / Esc) – zwalnia host (PanelTabs).
func close() -> void:
	close_requested.emit()


func _input(e: InputEvent) -> void:
	if e.is_action_pressed(&"ui_cancel") and not e.is_echo() and is_visible_in_tree():
		get_viewport().set_input_as_handled()
		close()


func _on_event(_p: Dictionary) -> void:
	_dirty = true


func _process(delta: float) -> void:
	if _sold_left > 0.0:
		_sold_left -= delta
		if _sold_left <= 0.0:
			_sold_key = ""
			_sig = ""
			_dirty = true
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


## Przebudowa tylko, gdy zmieniły się akcje, waluty, strona, wybór albo rozmiar pola (sonda/test może wołać wprost).
func refresh() -> void:
	if not Run.is_alive or _full == null or _full.size.x <= 0.0:
		return
	_read()
	var snap := Run.snapshot()
	var sig := "%s|%d|%s|%s|%d|%d|%d|%s|%s" % [tab, _page, _sel_key, str(_full.size), int(snap.get("blood", 0)),
		int(snap.get("souls", 0)), int(snap.get("scrap", 0)), _sold_key, str(_items.map(
			func(it: Dictionary) -> String:
				return "%s:%s:%s:%s" % [it["key"], str(it["cost"]), str(it["why"]), str(it["status"])]))]
	if sig == _sig:
		return
	_sig = sig
	_fill_top(snap)
	_fill_signs()
	_fill_room()
	_fill_card()
	_say_default()


# --- dane ---------------------------------------------------------------------------------------------------------

func _read() -> void:
	_items.clear()
	var acts := GameAPI.available_actions()
	match tab:
		&"schematics":
			_read_schematics(acts)
		&"machines":
			_read_machines(acts)
		_:
			_read_wares(acts)
	_page = clampi(_page, 0, _pages() - 1)
	var page := _page_items()
	if page.is_empty():
		_sel_key = ""
	elif _find_in(page, _sel_key).is_empty():
		_sel_key = str(_first_pick(page)["key"])


func _pages() -> int:
	return maxi(1, ceili(float(_items.size()) / float(COLS * ROWS)))


func _page_items() -> Array[Dictionary]:
	var per := COLS * ROWS
	return _items.slice(_page * per, mini(_items.size(), (_page + 1) * per))


## Domyślny wybór na stronie: pierwszy towar do kupienia, inaczej pierwszy.
func _first_pick(page: Array[Dictionary]) -> Dictionary:
	for it in page:
		if str(it["why"]) == "" and not bool(it["owned"]):
			return it
	return page[0]


func _read_schematics(acts: Array[Dictionary]) -> void:
	for a: Dictionary in acts:
		if a["id"] != &"buy_schematic":
			continue
		var n: Dictionary = a.get("preview", {})
		var st := str(n.get("state", ""))
		var status := ""
		if st == "bought":
			status = SchemBits.status_text(n)
			if int(n.get("built", 0)) > 0:
				status += " · " + tr("UI_MACHINES_BUILT_FMT").format({"n": int(n.get("built", 0))})
		elif st != "available":
			status = SchemBits.status_text(n)
		var goal: Array = SchemBits.goal_lines(n) if st == "goal" else []
		_items.append({"key": "s:" + str(n.get("id", "")), "fam": str(n.get("family", "")),
			"tier": int(n.get("tier", 1)), "name": SchemBits.name_of(n), "line": SchemBits.line_text(n),
			"desc": "" if SchemBits.unknown(n) or bool(n.get("legendary", false)) else SchemBits.desc_text(n),
			"node": n, "art": &"", "cost": a.get("cost", {}), "act": a, "why": _why(a, st),
			"status": status, "goal": goal, "verb": "UI_BUY", "owned": st == "bought"})
	_items.sort_custom(_by_family)


func _read_machines(acts: Array[Dictionary]) -> void:
	for a: Dictionary in acts:
		if a["id"] != &"build_machine":
			continue
		var md := DB.machine(StringName(str(a["params"]["machine"]))) as MachineDef
		if md == null:
			continue
		var pv: Dictionary = a.get("preview", {})
		var n := {"machine": String(md.id), "family": String(md.family), "tier": md.tier,
			"slot_size": md.slot_size, "desc_key": md.desc_key, "desc_args": pv.get("desc_args", {})}
		var built := int(pv.get("built", 0))
		_items.append({"key": "m:" + String(md.id), "fam": String(md.family), "tier": md.tier,
			"name": tr(md.name_key), "line": SchemBits.line_text(n), "desc": SchemBits.desc_text(n), "node": {},
			"art": md.art_id, "cost": a.get("cost", {}), "act": a, "why": _why(a, ""),
			"status": tr("UI_MACHINES_BUILT_FMT").format({"n": built}) if built > 0 else "", "goal": [],
			"verb": "UI_BUILD", "owned": false})
	_items.sort_custom(_by_family)


func _read_wares(acts: Array[Dictionary]) -> void:
	var by_item := {}
	for it: Dictionary in (Run.snapshot().get("counter", {}) as Dictionary).get("items", []):
		by_item[str(it.get("id", ""))] = it
	for a: Dictionary in acts:
		var p: Dictionary = a.get("params", {})
		if a["id"] != &"buy_counter" or p.size() != 1:
			continue  # pozycje z celem (Maszyna / Kajdany) – wybór celu tylko na Ladzie
		var it: Dictionary = by_item.get(str(p.get("item", "")), {})
		var why := str(a.get("why_disabled", "")) if not bool(a.get("enabled", false)) else ""
		if it.is_empty() or why in ["not_yet", "unknown"]:
			continue
		var cur := str(it.get("currency", ""))
		_items.append({"key": "w:" + str(it["id"]), "fam": "", "tier": 0, "name": tr(str(it.get("name_key", ""))),
			"line": tr("UI_SHOP_PAID_IN_FMT").format({"cur": tr("HUD_%s" % cur.to_upper())}),
			"desc": tr(str(it.get("desc_key", ""))).format(it.get("desc_args", {})), "node": {},
			"art": StringName(str(it.get("icon_id", ""))), "cost": a.get("cost", {}), "act": a, "why": why,
			"status": "", "goal": [], "verb": "UI_BUY", "owned": false})


func _by_family(x: Dictionary, y: Dictionary) -> bool:
	var fx := FAM_ORDER.find(str(x["fam"]))
	var fy := FAM_ORDER.find(str(y["fam"]))
	if fx != fy:
		return fx < fy
	if int(x["tier"]) != int(y["tier"]):
		return int(x["tier"]) < int(y["tier"])
	return str(x["key"]) < str(y["key"])


## Powód blokady: kupiony schemat to nie błąd (stan „OWNED” zamiast `WHY_BOUGHT`).
func _why(a: Dictionary, state: String) -> String:
	if bool(a.get("enabled", false)) or state == "bought":
		return ""
	return str(a.get("why_disabled", ""))


func _find(key: String) -> Dictionary:
	return _find_in(_items, key)


static func _find_in(list: Array[Dictionary], key: String) -> Dictionary:
	for it in list:
		if str(it["key"]) == key:
			return it
	return {}


## Ukryta cena (legendarne / nieznane – rzadkości nie widać przed odsłonięciem).
static func _hidden(it: Dictionary) -> bool:
	return bool(it["owned"]) or str(it["why"]) in ["legendary", "unknown"]


# --- górny pasek (TabTopBar) ---------------------------------------------------------------------------------------

func _fill_top(snap: Dictionary) -> void:
	_bar.begin()
	_bar.title(tr("UI_SHOP_TITLE"))
	_bar.spacer()
	_bar.res(&"icon_blood", int(snap.get("blood", 0)))
	_bar.res(&"icon_soul", int(snap.get("souls", 0)))
	_bar.res(&"icon_scrap", int(snap.get("scrap", 0)))
	_bar.time_pill()


# --- szyldy-zakładki i stronicowanie -----------------------------------------------------------------------------

## Trzy szyldy na łańcuszkach spod paska (aktywny – tabliczka wyróżniona); `‹ 1/2 ›` przy prawej krawędzi regału.
func _fill_signs() -> void:
	UiBits.clear(_signs)
	var x := float(SHELF_X)
	for t: StringName in TABS:
		var on := t == tab
		var chains := TabBits.SignChains.new()
		chains.position = Vector2(x, TOP_H)
		chains.size = Vector2(SIGN_SIZE.x, SIGN_Y - TOP_H + 8)
		_signs.add_child(chains)
		var b := PlaqueButton.make_plain(tr("UI_SHOP_TAB_%s" % String(t).to_upper()), Vector2(0, SIGN_SIZE.y), on)
		b.name = "Tab_%s" % t
		b.toggle_mode = true
		b.button_pressed = on
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(x, SIGN_Y)
		b.pressed.connect(_set_tab.bind(t))
		_signs.add_child(b)
		var bw := maxf(SIGN_SIZE.x, b.get_combined_minimum_size().x)
		b.size = Vector2(bw, SIGN_SIZE.y)
		chains.size.x = bw
		x += bw + 16.0
	var n := _pages()
	if n <= 1:
		return
	var row := UiBits.hbox(8)
	row.name = "Pager"
	var prev := PlaqueButton.make_plain("‹", Vector2(56, 56))
	prev.name = "PagePrev"
	prev.disabled = _page <= 0
	prev.focus_mode = Control.FOCUS_NONE
	prev.pressed.connect(_turn.bind(-1))
	row.add_child(prev)
	var l := UiBits.label(tr("UI_SHOP_PAGE_FMT").format({"p": _page + 1, "n": n}), &"LabelTitle", Pal.BONE)
	l.custom_minimum_size = Vector2(78, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(l)
	var nxt := PlaqueButton.make_plain("›", Vector2(56, 56))
	nxt.name = "PageNext"
	nxt.disabled = _page >= n - 1
	nxt.focus_mode = Control.FOCUS_NONE
	nxt.pressed.connect(_turn.bind(1))
	row.add_child(nxt)
	var w := row.get_combined_minimum_size().x
	row.size = Vector2(w, SIGN_SIZE.y)
	row.position = Vector2(_full.size.x - MARGIN - w, PAGER_Y)  # pod regałem, przy prawej krawędzi
	_signs.add_child(row)


func _set_tab(t: StringName) -> void:
	if t == tab:
		_sig = ""
		refresh()
		return
	tab = t
	_page = 0
	_sel_key = ""
	_sold_key = ""
	_sold_left = 0.0
	_hover_key = ""
	_sig = ""
	refresh()


func _turn(d: int) -> void:
	_page = clampi(_page + d, 0, _pages() - 1)
	_sel_key = ""
	_sig = ""
	refresh()


# --- scena: demon za Ladą + regał z towarem (pierwszy plan) -----------------------------------------------------

func _fill_room() -> void:
	UiBits.clear(_bd.props())
	UiBits.clear(_slots)
	_tags.clear()
	var shelf_w := _full.size.x - SHELF_X - MARGIN
	var slot_w := floorf(shelf_w / COLS)
	var page := _page_items()
	@warning_ignore("integer_division")
	var rows := clampi((page.size() + COLS - 1) / COLS, 1, ROWS)
	for r in rows:  # oprawy tylko pod zajętymi rzędami; postumenty tylko pod Maszynami
		_fixture(r, shelf_w, slot_w, mini(COLS, page.size() - r * COLS))
	for i in page.size():
		@warning_ignore("integer_division")
		var r := i / COLS
		var cx := SHELF_X + slot_w * (i % COLS + 0.5)
		_place_item(page[i], Vector2(roundf(cx), BASE_Y[r]), slot_w)
	if tab == &"schematics":
		for i in page.size():  # haki przed pergaminami (przebijają górną krawędź)
			@warning_ignore("integer_division")
			var at := Vector2(roundf(SHELF_X + slot_w * (i % COLS + 0.5)), BASE_Y[i / COLS] - RAIL_ABOVE)
			_bd.add_prop(_Hook.new(), at, {"anchor": &"top", "shadow": false, "drop": Vector2(4, 4)})
	if page.is_empty():
		var e := UiBits.label(tr("UI_SHOP_EMPTY"), &"LabelTitle", Pal.FLESH)
		e.uppercase = true
		e.position = Vector2(SHELF_X, BASE_Y[0] - 140)
		e.size = Vector2(shelf_w, 48)
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_slots.add_child(e)
	# demon w głębi Lady, potem Lada przed nim
	var mid := roundf(MARGIN + (LEFT_W - MARGIN) * 0.5)
	_bd.add_prop(&"demon_counter_centre", Vector2(mid, DEMON_FOOT), {"height": DEMON_H, "shadow": false,
		"drop": Vector2(10, 6)})
	_bd.add_prop(&"counter_desk", Vector2(mid, DESK_FOOT), {"size": DESK_SIZE, "shadow_w": 1.0})


## Oprawa rzędu: szyna haków (schematy), postumenty (Maszyny) albo deska półki (towary).
func _fixture(r: int, shelf_w: float, slot_w: float, used: int) -> void:
	var y := BASE_Y[r]
	match tab:
		&"schematics":
			_bd.add_prop(_Rail.new(shelf_w), Vector2(SHELF_X + shelf_w * 0.5, y - RAIL_ABOVE - 10),
				{"anchor": &"top", "shadow": false})
		&"machines":
			for c in used:
				_bd.add_prop(_Plinth.new(slot_w - 40), Vector2(roundf(SHELF_X + slot_w * (c + 0.5)), y),
					{"anchor": &"top", "shadow": false, "drop": Vector2(6, 6)})
		_:
			_bd.add_prop(_Plank.new(shelf_w), Vector2(SHELF_X + shelf_w * 0.5, y), {"anchor": &"top",
				"shadow": false})


## Towar w slocie: ilustracja (Prop), metka pod linią stóp, niewidoczny przycisk na całym slocie (wybór).
func _place_item(it: Dictionary, foot: Vector2, slot_w: float) -> void:
	var key := str(it["key"])
	var h := float(ITEM_H.get(tab, 180.0))
	var p: TabBackdrop.Prop
	if tab == &"schematics":
		var art := SchemBits.node_art_px(it["node"], key == _sel_key, h)
		p = _bd.add_prop(art, foot - Vector2(0, RAIL_ABOVE - HOOK_TIP + 14), {"anchor": &"top", "shadow": false,
			"drop": Vector2(8, 10)})
		# wiszą krzywo na hakach: obrót o dowolny kąt tylko dla ilustracji liniowej (warstwy węzła v3 mają filtr
		# LINEAR – SchemBits._layer_px); filtr ustawiony też na Propie, żeby nic pod nim nie próbkowało Nearest
		UiAssets.linear(p)
		p.rotation_degrees = [-2.0, 1.5, -1.0, 2.5][absi(hash(key)) % 4]
		p.pivot_offset = Vector2(h * 0.5, 0)
	elif StringName(str(it["art"])) != &"":
		var id := StringName(str(it["art"]))
		var sink := roundf(_foot_margin(id) * h)  # puste pole pod rysunkiem – stopy na desce
		p = _bd.add_prop(id, foot + Vector2(0, sink), {"height": h, "shadow_w": 0.55})
	if p != null and (str(it["why"]) in ["legendary", "unknown", "locked"]):
		p.modulate = DIM  # zamknięte – przygaszone tokenem (kształt: kłódka na metce)
	var tag := _tag(it, slot_w - 28)
	tag.position = Vector2(roundf(foot.x - (slot_w - 28) * 0.5), foot.y + TAG_GAP)
	_slots.add_child(tag)
	_tags[key] = tag
	var hit := Button.new()
	hit.name = "Item_%s" % key.replace(":", "_")
	hit.flat = true
	hit.focus_mode = Control.FOCUS_NONE
	for s: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled", &"hover_pressed"]:
		hit.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	hit.position = Vector2(foot.x - slot_w * 0.5 + 6, foot.y - ITEM_TOP)
	hit.size = Vector2(slot_w - 12, ITEM_TOP + TAG_GAP + TAG_H)
	hit.tooltip_text = str(it["name"])
	hit.mouse_entered.connect(_on_hover.bind(key))
	hit.mouse_exited.connect(_on_hover.bind(""))
	hit.pressed.connect(select.bind(key))
	_slots.add_child(hit)


## Część wysokości pliku pod rysunkiem (przezroczysty margines) – żeby towar stał na desce, nie wisiał nad nią.
func _foot_margin(id: StringName) -> float:
	if _foot_cache.has(id):
		return float(_foot_cache[id])
	var m := 0.0
	var tex := UiAssets.texture(id)
	var img := tex.get_image() if tex != null else null
	if img != null and not img.is_compressed() and img.get_height() > 0:
		var used := img.get_used_rect()
		if used.size.y > 0:
			m = float(img.get_height() - used.end.y) / float(img.get_height())
	_foot_cache[id] = m
	return m


## Metka pod towarem (pikselowe UI): nazwa + cena ikonami i liczbami / OWNED / kłódka (cena ukryta).
func _tag(it: Dictionary, w: float) -> J4Box:
	var key := str(it["key"])
	var tag := J4Box.make(_tag_rings(key), Pal.VOID_2, 4, Vector4(10, 4, 10, 6))
	tag.name = "Tag_%s" % key.replace(":", "_")
	tag.custom_minimum_size = Vector2(w, TAG_H)
	tag.size = tag.custom_minimum_size
	var col := UiBits.vbox(2)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	tag.add_child(col)
	var row := UiBits.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	if str(it["fam"]) != "":
		row.add_child(SchemBits.fam_dot(str(it["fam"]), 12, 2))
	var name_l := UiBits.label(str(it["name"]), &"LabelLabel", Pal.BONE)
	name_l.uppercase = true
	name_l.clip_text = true
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_l)
	col.add_child(row)
	var why := str(it["why"])
	if bool(it["owned"]):
		col.add_child(UiBits.label(tr("UI_SHOP_OWNED"), &"LabelTitle", Pal.FLESH))
	elif why in ["legendary", "unknown"]:
		var lr := UiBits.hbox(8)
		lr.alignment = BoxContainer.ALIGNMENT_BEGIN
		lr.add_child(UiAssets.boxed(&"icon_lock_closed", Vector2(24, 28)))
		lr.add_child(UiBits.label(tr("UI_PRICE_HIDDEN"), &"LabelTitle", Pal.FLESH))
		col.add_child(lr)
	else:
		var pr := _price_row(it["cost"] as Dictionary, why, w - 26, true)
		if why != "" and not why.begins_with("no_"):
			pr.add_child(UiAssets.boxed(&"icon_lock_closed", Vector2(20, 24)))
		col.add_child(pr)
	return tag


func _tag_rings(key: String) -> Array:
	if key == _sold_key or key == _sel_key:
		return [[Pal.BONE, 3], [Pal.SCAB, 2]]
	if key == _hover_key:
		return [[Pal.BONE_SHADE, 3], [Pal.PANEL, 2]]
	return [[Pal.INK, 3], [Pal.PANEL, 2]]


func _on_hover(key: String) -> void:
	_hover_key = key
	for k: String in _tags:
		var t := _tags[k] as J4Box
		if is_instance_valid(t):
			t.rings = _tag_rings(k)
			t.restyle()
			t.queue_redraw()


## Wybór towaru (klik w slot) → karta na Ladzie.
func select(key: String) -> void:
	if _find(key).is_empty():
		return
	_sel_key = key
	_sig = ""
	refresh()


# --- demon: dymek + karta towaru na Ladzie -----------------------------------------------------------------------

func _say_bubble() -> Control:
	var holder := Control.new()
	holder.name = "Say"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.position = Vector2(MARGIN, SAY_Y)
	holder.size = Vector2(LEFT_W - MARGIN, SAY_H + 24)
	_say = J4Box.make([[Pal.INK, 3], [Pal.SCAB, 2]], Pal.VOID, 6, Vector4(16, 10, 16, 12))
	_say.custom_minimum_size = Vector2(LEFT_W - MARGIN, SAY_H)
	var col := UiBits.vbox(6)
	_say.add_child(col)
	_say_who = UiBits.label("", &"LabelLabel", Pal.FLESH)
	_say_who.uppercase = true
	col.add_child(_say_who)
	_say_text = UiBits.label("", &"LabelBody", Pal.BONE)
	_say_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_say_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_say_text.custom_minimum_size = Vector2(LEFT_W - MARGIN - 42, 0)
	_say_text.max_lines_visible = 3
	_say_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(_say_text)
	holder.add_child(_say)
	var tail := _Tail.new()
	tail.position = Vector2(roundf((LEFT_W - MARGIN) * 0.5) - 20, SAY_H - 3)
	tail.size = Vector2(40, 26)
	holder.add_child(tail)
	return holder


func _say_default() -> void:
	_say_who.text = tr("UI_SHOP_DEMON")
	if _sold_key != "":
		_say_text.text = tr("UI_SHOP_SOLD_FMT").format({"name": _sold_name})
		return
	_say_text.text = tr("UI_SHOP_SAY_%s" % String(tab).to_upper()) if not _items.is_empty() \
		else tr("UI_SHOP_EMPTY")


## Karta wybranego towaru na Ladzie: pasek rodziny, nazwa, linia, opis, stan/cel, powód blokady, cena + BUY.
func _fill_card() -> void:
	UiBits.clear(_card)
	var w := LEFT_W - MARGIN
	_card.position = Vector2(MARGIN, CARD_Y)
	_card.custom_minimum_size = Vector2(w, _full.size.y - CARD_Y - MARGIN)
	_card.size = _card.custom_minimum_size
	var inner := w - 46.0
	var col := UiBits.vbox(6)
	_card.add_child(col)
	var it := _find(_sel_key)
	if it.is_empty():
		var e := UiBits.label(tr("UI_SHOP_PICK"), &"LabelBody", Pal.FLESH)
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		e.custom_minimum_size = Vector2(inner, 0)
		col.add_child(e)
		return
	var strip := ColorRect.new()
	strip.color = Pal.FAMILY_FRAME.get(StringName(str(it["fam"])), Pal.PANEL)
	strip.custom_minimum_size = Vector2(inner, 6)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(strip)
	var name_l := UiBits.label(str(it["name"]), &"LabelTitle", Pal.BONE)
	name_l.name = "Name"
	name_l.uppercase = true
	name_l.clip_text = true
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_l.custom_minimum_size = Vector2(inner, 0)
	col.add_child(name_l)
	col.add_child(_small_line(str(it["line"]), Pal.FLESH, inner))
	var t := str(it["desc"])
	var desc := UiBits.label(t if t != "" else tr("UI_SHOP_UNKNOWN_DESC"), &"LabelBody", Pal.BONE_SHADE)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	desc.custom_minimum_size = Vector2(inner, 0)
	desc.max_lines_visible = 3
	desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(desc)
	if not (it["goal"] as Array).is_empty():
		var g: Array = (it["goal"] as Array)[0]
		col.add_child(SchemBits.goal_bar(int(g[1]), int(g[2])))
	elif str(it["status"]) != "":
		col.add_child(_small_line(str(it["status"]), Pal.FLESH, inner))
	var why := str(it["why"])
	if why != "" and why != "goal" and tr("WHY_%s" % why.to_upper()) != str(it["status"]):
		col.add_child(_small_line(tr("WHY_%s" % why.to_upper()), Pal.BONE, inner))
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(sp)
	var row := UiBits.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var pr: Control = Control.new() if _hidden(it) else _price_row(it["cost"] as Dictionary, why, inner - 196)
	pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(pr)
	row.add_child(_buy_button(it))
	col.add_child(row)


## Cena liczbami: [ikona, liczba] dla każdej waluty `cost`; brak środków tej waluty – liczba `alarm`.
## `small` – metka pod towarem: ikony 16 px i liczby Silkscreen 16 (kilka walut w dwóch linijkach).
func _price_row(cost: Dictionary, why: String, w: float, small := false) -> HFlowContainer:
	var row := HFlowContainer.new()  # kilka walut (schemat tier III) – zawija w szerokości
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"h_separation", 10)
	row.add_theme_constant_override(&"v_separation", 2)
	row.custom_minimum_size = Vector2(w, 0)
	var any := false
	for ci: Array in COST_ICONS:
		var k := str(ci[0])
		if not cost.has(k):
			continue
		var v := float(cost[k])
		if v <= 0.0:
			continue
		any = true
		var poor := why == "no_currency" or why == "no_%s" % k.trim_suffix("_s") \
			or (k == "crystals" and why == "no_crystal")
		var pair := UiBits.hbox(3 if small else 4)
		pair.add_child(UiAssets.boxed(ci[1], Vector2(18, 20)) if small else UiBits.icon(ci[1], 2))
		var txt := Hourglass.format_seconds(ceili(v)) if k == "sand_s" else str(int(v))
		pair.add_child(UiBits.label(txt, &"LabelLabel" if small else &"LabelTitle", Pal.ALARM if poor else Pal.BONE))
		row.add_child(pair)
	if not any:
		row.add_child(UiBits.label(tr("UI_PRICE_FREE"), &"LabelLabel" if small else &"LabelTitle", Pal.BONE))
	return row


func _buy_button(it: Dictionary) -> Control:
	var why := str(it["why"])
	var caption := tr("UI_SHOP_OWNED") if bool(it["owned"]) else tr(str(it["verb"]))
	var ok := why == "" and not bool(it["owned"])
	var b := PlaqueButton.make_plain(caption, Vector2(184, 64), ok)
	b.name = "Buy"
	b.disabled = not ok
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	if why != "":
		b.tooltip_text = tr("WHY_%s" % why.to_upper())
	b.pressed.connect(_buy.bind(str(it["key"])))
	return b


func _small_line(text: String, color: Color, w: float) -> Label:
	var l := UiBits.label(text, &"LabelLabel", color)
	l.uppercase = true
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.custom_minimum_size = Vector2(w, 0)
	return l


func _buy(key: String) -> void:
	var it := _find(key)
	if it.is_empty():
		return
	var a: Dictionary = it["act"]
	var params: Dictionary = (a.get("params", {}) as Dictionary).duplicate()
	var auto: Array = ((a.get("preview", {}) as Dictionary).get("crystals_auto", []) as Array)
	if a["id"] == &"buy_schematic" and not auto.is_empty():
		params["crystals"] = auto.duplicate()  # kryształy wybiera automat (jak Stół bez ręcznego wyboru)
	var res := GameAPI.decide({"id": String(a["id"]), "params": params})
	if bool(res.get("ok", false)):
		if a["id"] == &"build_machine":
			close_requested.emit()  # 18.12 (autor): Maszyna kupiona → ekran główny, promień przywołania
			return
		_sold_key = key
		_sold_name = str(it["name"])
		_sold_left = SOLD_S
	_sig = ""
	refresh()


# --- oprawy rysowane kodem (tokeny Pal; obrys, światło krawędzi i cień dodaje Prop) -------------------------------

## Deska półki: wierzch `flesh-dark` z blikiem, czoło `void-2` ze słojami, żelazne wsporniki, zacieki `scab`.
class _Plank:
	extends Control

	const THICK := 28.0
	const BRACKET := 44.0

	func _init(w: float) -> void:
		custom_minimum_size = Vector2(w, THICK + BRACKET)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		for bx: float in [w * 0.08, w * 0.5, w * 0.92]:
			var tri := PackedVector2Array([Vector2(bx - 18, THICK), Vector2(bx + 18, THICK),
				Vector2(bx + 4, THICK + BRACKET), Vector2(bx - 4, THICK + BRACKET)])
			draw_colored_polygon(tri, Pal.IRON_SHADOW)
			draw_line(Vector2(bx - 18, THICK), Vector2(bx - 4, THICK + BRACKET), Pal.ASH_LIGHT, 2.0, false)
		draw_rect(Rect2(0, 0, w, THICK), Pal.VOID_2)
		draw_rect(Rect2(0, 0, w, 9), Pal.FLESH_DARK)
		draw_rect(Rect2(0, 0, w, 2), Pal.BONE_SHADE)
		draw_rect(Rect2(0, THICK - 5, w, 5), Pal.VOID_DEEP)
		var x := 30.0
		var k := 0
		while x < w - 40.0:  # słoje i zacieki (deterministycznie)
			draw_rect(Rect2(x, 14 + (k % 3) * 3, 60 + (k * 37) % 50, 2), Pal.WALL_SEAM)
			if k % 3 == 1:
				var len := 10.0 + float((k * 13) % 22)
				draw_rect(Rect2(x + 20, THICK - 4, 4, len), Pal.SCAB)
				draw_rect(Rect2(x + 19, THICK - 4 + len, 6, 4), Pal.SCAB_DARK)
			x += 110.0 + float((k * 29) % 60)
			k += 1


## Kamienny postument pod Maszyną: wierzch `panel` z blikiem, czoło `wall-seam` ze spoinami, plama `scab`.
class _Plinth:
	extends Control

	const H := 36.0

	func _init(w: float) -> void:
		custom_minimum_size = Vector2(w, H)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		draw_rect(Rect2(0, 0, w, H), Pal.WALL_SEAM)
		draw_rect(Rect2(0, 0, w, 10), Pal.PANEL)
		draw_rect(Rect2(0, 0, w, 2), Pal.ASH_LIGHT)
		draw_rect(Rect2(0, H - 5, w, 5), Pal.VOID_DEEP)
		for i in 3:
			draw_rect(Rect2(w * (0.25 + 0.25 * i), 12, 2, H - 17), Pal.VOID_2)
		draw_rect(Rect2(w * 0.18, 3, w * 0.3, 5), Pal.SCAB_DARK)
		draw_rect(Rect2(w * 0.3, 8, 4, H - 8), Pal.SCAB)


## Żelazna szyna haków (schematy): belka z nitami, rdza spod nitów.
class _Rail:
	extends Control

	const H := 26.0

	func _init(w: float) -> void:
		custom_minimum_size = Vector2(w, H)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		draw_rect(Rect2(0, 0, w, H), Pal.VOID_2)
		draw_rect(Rect2(0, 0, w, 5), Pal.PANEL)
		draw_rect(Rect2(0, 0, w, 2), Pal.ASH_LIGHT)
		draw_rect(Rect2(0, H - 6, w, 6), Pal.VOID_DEEP)
		var n := int(w / 96.0)
		for i in n + 1:
			var p := Vector2(16 + (w - 32) * float(i) / float(maxi(1, n)), 12)
			draw_rect(Rect2(p + Vector2(-2, 5), Vector2(4, 14)), Pal.SCAB_DARK)
			draw_circle(p, 5.0, Pal.VOID_DEEP, true, -1.0, false)
			draw_circle(p + Vector2(-1, -1), 3.0, Pal.FLESH_DARK, true, -1.0, false)


## Rzeźnicki hak spod szyny: trzon, łuk w dół i czubek w górę (przebija pergamin), zaciek `scab` z czubka.
class _Hook:
	extends Control

	func _init() -> void:
		custom_minimum_size = Vector2(40, ShopScreen.HOOK_TIP + 26)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var cx := size.x * 0.5 - 8.0
		var low := ShopScreen.HOOK_TIP - 9.0  # środek łuku; dno haka = HOOK_TIP
		draw_rect(Rect2(cx - 7, 0, 14, 8), Pal.IRON_SHADOW)  # obejma na szynie
		draw_rect(Rect2(cx - 7, 0, 14, 2), Pal.ASH_LIGHT)
		draw_line(Vector2(cx, 8), Vector2(cx, low), Pal.IRON_SHADOW, 5.0, false)
		draw_line(Vector2(cx - 2, 8), Vector2(cx - 2, low), Pal.ASH_LIGHT, 1.5, false)
		draw_arc(Vector2(cx + 9, low), 9.0, PI, 0.0, 14, Pal.IRON_SHADOW, 5.0, false)
		draw_line(Vector2(cx + 18, low), Vector2(cx + 18, low - 14), Pal.IRON_SHADOW, 4.0, false)
		draw_line(Vector2(cx + 17, low - 4), Vector2(cx + 17, low - 14), Pal.BONE_SHADE, 1.5, false)
		draw_rect(Rect2(cx + 7, ShopScreen.HOOK_TIP - 2, 4, 16), Pal.SCAB)  # zaciek z przebicia
		draw_circle(Vector2(cx + 9, ShopScreen.HOOK_TIP + 18), 3.0, Pal.SCAB, true, -1.0, false)


## Ogonek dymku w dół, ku demonowi (pikselowy: wypełnienie `void`, krawędź `ink` + `scab`).
class _Tail:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w * 0.5, h)]), Pal.INK)
		draw_colored_polygon(PackedVector2Array([Vector2(5, 0), Vector2(w - 5, 0), Vector2(w * 0.5, h - 7)]),
			Pal.SCAB)
		draw_colored_polygon(PackedVector2Array([Vector2(9, 0), Vector2(w - 9, 0), Vector2(w * 0.5, h - 12)]),
			Pal.VOID)
