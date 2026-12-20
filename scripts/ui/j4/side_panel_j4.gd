# SidePanelJ4 (Piwnica J4 – prawy panel, pakiet J4-P, 09.11.2026; autor: „cały boczny panel i layout dookoła Piwnicy
# jest do zmiany”, D175). Wzorzec 1:1: ~/Downloads/borrowed-time-v3-game/assets/Screens/cellar-j4/{cellar,build,
# helpers,alarm,paused}.webp, elementy assets/UI/ (side-panel, hourglass-time*, category-card-*), system designu
# (Ekrany – Piwnica v3 J4; Panel boczny: SidePanel, CategoryCard, ResourceTile).
#
# Panel 372 px (ekran x 1548…1920, pełna wysokość); pole gry kończy się na x 1532, między nimi ciemny pas 16 px (rama
# pola – pakiet J4-F). Rama panelu: ink 4, panel 4, ink 2, flesh-dark 3, ink 2, wnętrze void-2, nity ash-light w rogach
# i w połowie boków. Od góry: nisza z klepsydrą + tabliczka czasu (HourglassNiche, x 62 y 28), separator z rombem
# (y 319), zasoby (ResourceRowJ4: Krew | Waga | Dusze, Gniazda, Złom), separator (y 427), siatka 2×3 kart kategorii
# (CategoryCard 156×196 w x 24 / 192, y 444 / 652 / 860): BUILD, SCHEMATICS, HELPERS, DEMON, ENVELOPES, PERK TREE.
# Klik w kartę → lista kategorii (CategoryListJ4: `‹ BACK` + tytuł + dotychczasowa zawartość zakładek); SCHEMATICS
# otwiera Stół kreślarski (`open_drafting`), PERK TREE w życiu – drzewko Maszyny (`open_upgrade_tree`, 70 zębatek,
# dawny THE MACHINE · M; linia `n / 70 COGS`), między życiami – Drzewo Blizn (`open_scar_tree`).
# Liczby usunięte z panelu (KILLS, STREAK, CHOIR, numer życia, tempo, Lata, efekty, Trofea) – w podpowiedziach niszy
# i zasobów albo na liniach stanu kart (F9). UI tylko czyta stan (Run, Meta, snapshot, available_actions) i woła
# GameAPI.decide – nic nie liczy, nic nie zapisuje.
#
# Rama 19.11.2026 (paczka autora `borrowed-time-panel-boczny`, plan zaakceptowany 19.11): panel 413 px (ekran
# x 1507…1920) = grafika `side_panel_frame` (gotycka kamienna obudowa z łukiem, sztandarami i czaszką – pusta,
# nieprzezroczysta, Nearest, bez skalowania; ta sama w obu trybach krwi). Zawartość w slotach ramy
# (`assets/ui/side_panel/side-panel-slots.json`, SidePanelSlots): klepsydra + timer (HourglassNiche), Krew | Dusze
# i 4 małe waluty (ResourceRowJ4), 6 kart kategorii (sloty build, schematics, helpers, demon, envelopes, machine –
# PERK TREE w slocie `machine`). Elementy bez slotu (decyzja autora 19.11): pasek Lat do Progu – w pasie między
# chipami a kartami (ResourceRowJ4), kary części ciała (PenaltyStack, D249) – dwie kolumny we wnęce łuku po bokach
# klepsydry (poprawka autora 19.11: nie na sztandarach). Lista kategorii w obszarze kart. Słup J4Beam, ściana
# `cellar_side_wall_v4`, nisza i ramki kart usunięte; pod ramą (ekran wyższy niż 1080) – przyciemniona posadzka.
# Z24 (Danina): spłata → `+2 YEARS` wylatuje pod slotem Lat, brak spłaty → `−0:20` (`alarm`) nad prawym rogiem
# timera (liczby z payloadów `tribute_paid.years` / `tribute_missed.sand_lost`); unoszą się skokami po 2 px co 0,2 s,
# „Ogranicz ruch” – stoją w miejscu.
#
# v5 (paczka autora `panel-boczny`, 27–30.11.2026, PANEL_BOCZNY_INSTRUKCJA.md – kanon panelu): rama `side_panel_v5_*`
# z `layout/panel-pusty-layout.png` (art/v3/gen_side_panel_v5.py; 385 px przy prawej krawędzi, lewe 28 px puste),
# waluty Krew · Dusze · Gniazda (ResourceRowJ4) + pasek Lat w gzymsie, 2×3 + 1 wnęk z samą ikoną (CategoryCard) –
# bez napisów, linii stanu i pinezek; nazwa i stan tylko w podpowiedzi. BACKROOM = wnęka z latarnią.
#
# v6 automat (decyzja autora 16.12.2026): gdy sloty mają `_reels: true`, wnęki 3×3 należą na stałe do bębnów
# (ReelGrid) – karty kategorii są ukryte (węzły istnieją: samouczek, linie stanu, open_category działają), a wajcha
# (ReelLever) leży na ramie w miejscu wyciętym z grafiki. v3 (makieta automatu zatwierdzona 16.12.2026): pokaz
# wygranej rysują ReelGrid (taśmy, efekty linii, ramki pól) i ReelHud (plakietki, baner, nagrody lecące do liczników,
# reakcja maszyny, wstrząs panelu), dźwięki – ReelSfx. Wajcha zablokowana od pociągnięcia do końca pokazu
# (`play_finished`). Gdzie trafią kategorie – decyzja autora później.
# 17.12.2026 (prośba autora): trzy łuki pod licznikami = zakładki MACHINES · SHOP · SOON (PanelTabs, sloty `tab_*`);
# trzymane przy dolnym kawałku ramy (łuki leżą głównie w nim), żeby na wyższym oknie nie rozjechały się z grafiką.
# 18.12.2026 (punkt C makiety panelu, autor chce zobaczyć – `LAYOUT_C`): ikona zakładki wyżej w łuku, tabliczka
# z napisem wpuszczona w podstawę łuku (PanelTabButton), pas ~42 px pod łukami wolny (rezerwa na rząd efektów),
# koszt pociągnięcia wajchy jako druga linia tabliczki timera (HourglassNiche) zamiast napisu przy krawędzi ekranu.
class_name SidePanelJ4
extends Control

## Układ C (18.12.2026): false – dawny układ (tabliczki pod łukami, koszt pod wajchą)
const LAYOUT_C := true

## v6 (14.12): szerokość ramy z JSON slotów (`_width`; v5 – 413)
var panel_w := frame_width()
## ikony kategorii wpieczone w ramę (`_baked_cat_icons`) – karty bez własnej grafiki (podświetlenie rysuje CategoryCard)
var _baked := bool(SidePanelSlots.meta("_baked_cat_icons", false))
## Rama na całą wysokość (poprawka autora 19.11, art/v3/gen_side_panel.py): góra (łuk, zasoby, karty, miejsce na
## BACKROOM) przypięta do góry, dół (łańcuchy, czaszka) do dołu, między nimi pas `fill` powtarzany w pionie
## (gdy okno wyższe niż 1080). Piksele 1:1, Nearest, bez skalowania.
## v5 (pakiet 2, 27.11.2026): gotycka kamienna wnęka – art/v3/gen_side_panel_v5.py
## v6 (14.12.2026, obraz autora art/boczny.png): automat z wnękami 3×3 – art/v3/gen_side_panel_v6.py
const FRAME_TOP := &"side_panel_v6_top"
const FRAME_FILL := &"side_panel_v6_fill"
const FRAME_BOTTOM := &"side_panel_v6_bottom"
## D249 + poprawka autora 19.11: kary w dwóch kolumnach we wnęce łuku po bokach klepsydry (nie na sztandarach ramy);
## szerokość kolumny i odsunięcie od rysunku klepsydry (rysunek zajmuje ok. 80 % szerokości slotu `hourglass`)
const PENALTY_COL_W := 40
const PENALTY_IN := 6  # kolumna wchodzi o tyle w slot klepsydry (pusty margines taśmy)
const PENALTY_PER_COL := 3
const LIST_OUT := 10  # lista kategorii szersza od slotów kart o tyle z obu stron (rama: kolumny od x ok. 62 / 392)
const LIST_BG_OUT := 4  # tło listy zakrywa puste ramki kart w grafice ramy
const POP_S := 1.4
const POP_STEP_S := 0.2
const POP_RISE := 2
const STATUS_EVERY_S := 0.5  # odświeżanie linii stanu (liczniki m:ss)
const SURVIVOR_CHOICE_SCENE := preload("res://scenes/ui/reel_survivor_choice.tscn")

## [id, klucz nazwy (podpowiedź), id ikony (assets.json; `_alert` = stan „wymaga uwagi”), slot ramy] – wnęki v5
## w kolejności czytania: korona | kaptur, młot | zwój, zębatka | czaszka, latarnia (pakiet 2 §5; przypisanie korony,
## zębatki i latarni – rekomendacja Reżysera 27.11: Koperty, drzewko Maszyny, Zaplecze)
const CATS := [
	[&"envelopes", "TAB_ENVELOPES", &"side_icon_crown", "envelopes"],
	[&"helpers", "TAB_HELPERS", &"side_icon_hood", "helpers"],
	[&"build", "HUD_J4_CAT_BUILD", &"side_icon_hammer", "build"],
	[&"schematics", "HUD_J4_CAT_SCHEMATICS", &"side_icon_scroll", "schematics"],
	[&"perk_tree", "HUD_J4_CAT_PERK_TREE", &"side_icon_gear", "perk_tree"],
	[&"demon", "TAB_DEMON", &"side_icon_skull", "demon"],
]
## sloty wnęk – obszar listy kategorii (otwartej kliknięciem wnęki)
const CARD_SLOTS := ["envelopes", "helpers", "build", "schematics", "perk_tree", "demon", "backroom"]
## kategorie z listą (pozostałe: akcja albo podgląd)
const LIST_TITLE := {&"build": "HUD_J4_CAT_BUILD", &"helpers": "TAB_HELPERS", &"demon": "TAB_DEMON",
	&"envelopes": "TAB_ENVELOPES"}
## BUILD – [rodzina, podpis, opis, ilustracja Maszyny v3] (wzorzec flow-02: Iron Maiden, Clock Collar, Glass Path)
const FAMILIES := [
	[&"verdict", "HUD_J4_FAM_VERDICT_SUB", "HUD_J4_FAM_VERDICT_DESC", &"machine_iron_maiden"],
	[&"trial", "UI_BRANCH_GAMBLE", "HUD_J4_FAM_TRIAL_DESC", &"machine_clock_collar"],
	[&"penance", "HUD_J4_FAM_PENANCE_SUB", "HUD_J4_FAM_PENANCE_DESC", &"machine_glass_path"],
]
## Samouczek modalny (D250): dodatkowe id celów kart kategorii (rejestr docs/grafika/hint_targets.md)
const CAT_HINTS := {
	&"build": ["build_button", "tab_build", "tab_crystals"],
	&"schematics": ["drafting_button", "schematics_button"],
	&"helpers": ["tab_helpers", "helpers_button"],
	&"demon": ["counter_button", "tab_demon"],
	&"envelopes": ["envelopes_button", "tab_envelopes"],
	&"perk_tree": ["upgrade_button", "tab_perk_tree"],
}
## ekran (screen_opened) → kategoria otwierana w panelu (Lada → DEMON)
const SCREEN_CAT := {"counter": &"demon"}

## Otwarta kategoria (&"" = siatka kart).
var category: StringName = &""

var _frame: TextureRect  # góra ramy
var _fill: TextureRect
var _bottom: TextureRect
var _backroom: CategoryCard
var _pops: Array[Dictionary] = []  # Z24: {node, t, y}
var _niche: HourglassNiche
var _res: ResourceRowJ4
var _grid: Control
var _cards: Dictionary = {}
var _list: CategoryListJ4
var _list_bg: Control  # tło listy (void-2, krawędź ink 3) nad pustymi ramkami kart
var _stash: Control  # nieużywane w tej chwili listy (ukryte)
var _lists: Dictionary = {}  # kategoria → [Control]
var _status_t := 0.0
var _family_rows: Dictionary = {}
var _family_sel: StringName = &"verdict"
## v6 automat: wnęki = bębny (`_reels` w JSON slotów)
var _reels_on := bool(SidePanelSlots.meta("_reels", false))
var _reels: ReelGrid
var _lever: ReelLever
var _reel_hud: ReelHud
var _survivor_choice: ReelSurvivorChoice
var _tabs: PanelTabs  # 3 zakładki w łukach pod licznikami (null bez slotów `tab_*`)
var _crest: PanelCrest  # czaszka ramy w łuku nad bębnami = przycisk mocy klasy (kropki ładunku)
var _power_fx: ReelPowerFx  # efekty mocy klasy na maszynie


func _init() -> void:
	custom_minimum_size = Vector2(panel_w, 0)
	mouse_filter = Control.MOUSE_FILTER_STOP  # panel nie przepuszcza kliknięć na pole


func _ready() -> void:
	_frame = _piece("Frame", FRAME_TOP)
	_fill = _piece("Fill", FRAME_FILL)
	_fill.stretch_mode = TextureRect.STRETCH_TILE
	_bottom = _piece("Bottom", FRAME_BOTTOM)
	_niche = HourglassNiche.new()
	_niche.name = "HourglassNiche"
	add_child(_niche)
	var hg := SidePanelSlots.rect("hourglass")
	_crest = PanelCrest.new()  # 18.12.2026: czaszka ramy = moc klasy (kropki ładunku, klik; PanelCrest)
	_crest.name = "Crest"
	add_child(_crest)
	_crest.place(hg)
	for k in 2:  # D249: kary części ciała – kolumna z prawej (pierwsze 3), potem z lewej strony klepsydry
		var pen := PenaltyStack.new()
		pen.first = k * PENALTY_PER_COL
		pen.limit = PENALTY_PER_COL
		pen.stacked = true
		pen.alignment = BoxContainer.ALIGNMENT_END
		var x := hg.end.x - PENALTY_IN if k == 0 else hg.position.x + PENALTY_IN - PENALTY_COL_W
		pen.position = Vector2(x, hg.position.y)
		pen.size = Vector2(PENALTY_COL_W, hg.size.y)
		add_child(pen)
		if k == 1:
			pen.name = "PenaltiesLeft"
	_res = ResourceRowJ4.new()
	_res.name = "Resources"
	add_child(_res)
	TutorialHint.tag(self, "side_panel")
	_grid = Control.new()
	_grid.name = "Cards"
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_grid)
	for i in CATS.size():
		var c: Array = CATS[i]
		var card := CategoryCard.new()
		_grid.add_child(card)
		card.setup(c[0], c[1], &"" if _baked else c[2], c[3])
		card.pressed.connect(_on_card)
		_cards[c[0]] = card
		TutorialHint.tag(card, "cat_%s" % String(c[0]))
		for h: String in CAT_HINTS.get(c[0], []):
			TutorialHint.tag(card, h)
	if _reels_on:
		_make_reels()
	_stash = Control.new()
	_stash.name = "Stash"
	_stash.visible = false
	add_child(_stash)
	_list_bg = Control.new()
	_list_bg.name = "ListBg"
	_list_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list_bg.visible = false
	_list_bg.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, _list_bg.size)
		_list_bg.draw_rect(r, Pal.INK)
		_list_bg.draw_rect(r.grow(-3), Pal.VOID_2))
	add_child(_list_bg)
	_list = CategoryListJ4.new()
	_list.name = "List"
	_list.visible = false
	TutorialHint.tag(_list, "category_list")
	_list.back_pressed.connect(func() -> void: open_category(&""))
	add_child(_list)
	_make_backroom()
	if SidePanelSlots.has("tab_machines"):
		_tabs = PanelTabs.new()
		_tabs.name = "Tabs"
		add_child(_tabs)
	add_child(HudMenuCorner.new())  # 18.12.2026: menu w prawym górnym rogu (wariant R1) = ta sama pauza co Esc
	resized.connect(_fit)
	_fit()
	EventBus.screen_opened.connect(func(p: Dictionary) -> void:
		var c: Variant = SCREEN_CAT.get(str(p.get("id", "")), null)
		if c != null:
			open_category(c))
	EventBus.life_started.connect(func(_p: Dictionary) -> void: open_category(&""))
	EventBus.tribute_paid.connect(func(p: Dictionary) -> void:
		var at := _res.years_anchor() - global_position
		_pop(tr("UI_TRIBUTE_YEARS_FMT").format({"n": TextFmt.fmt(p.get("years", 0), "num")}), Pal.BONE, at))
	EventBus.tribute_missed.connect(func(p: Dictionary) -> void:
		# nad prawym górnym rogiem slotu timera (obok klepsydry) – nie zasłania cyfr
		var tr_rect := _niche.timer_rect
		var at := _niche.position + Vector2(tr_rect.end.x - 34, tr_rect.position.y - 6)
		_pop(tr("HUD_SAND_LOST_FMT").format({"t": Hourglass.format_seconds(roundi(float(p.get("sand_lost", 0.0))))}),
			Pal.ALARM, at))
	refresh_status()


## Lista kategorii w obszarze slotów kart (x 79…379, y 441…984 ramy) poszerzonym o LIST_OUT, na własnym tle.
func _fit() -> void:
	_place_frame()
	var area := SidePanelSlots.union(CARD_SLOTS).grow_individual(LIST_OUT, 0, LIST_OUT, 0)
	_list.position = area.position
	_list.size = area.size
	var bg := area.grow(LIST_BG_OUT)
	_list_bg.position = bg.position
	_list_bg.size = bg.size
	if _tabs != null:  # łuki zakładek w dolnym kawałku ramy – przesunięcie jak dół ramy
		_tabs.position = Vector2(0, _bottom.position.y - _frame.size.y)
	queue_redraw()


## Z24: napis nad punktem `at` (układ panelu), cień `ink` 3.
func _pop(text: String, col: Color, at: Vector2) -> void:
	var l := UiBits.label(text, &"LabelTitle", col)
	l.add_theme_color_override(&"font_shadow_color", Pal.INK)
	l.add_theme_constant_override(&"shadow_offset_x", 3)
	l.add_theme_constant_override(&"shadow_offset_y", 3)
	l.z_index = 5
	add_child(l)
	l.reset_size()
	l.position = (at - Vector2(l.size.x * 0.5, l.size.y)).round()
	_pops.append({"node": l, "t": 0.0, "step": 0.0, "y": l.position.y})


func _tick_pops(delta: float) -> void:
	for p in _pops.duplicate():
		p["t"] = float(p["t"]) + delta
		var n := p["node"] as Label
		if float(p["t"]) >= POP_S:
			n.queue_free()
			_pops.erase(p)
			continue
		if not Settings.reduce_motion:
			n.position.y = float(p["y"]) - floorf(float(p["t"]) / POP_STEP_S) * POP_RISE


func _process(delta: float) -> void:
	_tick_pops(delta)
	_status_t -= delta
	if _status_t <= 0.0:
		_status_t = STATUS_EVERY_S
		refresh_status()


## Otwiera listę kategorii albo wraca do siatki (&"").
func open_category(id: StringName) -> void:
	if id != &"" and not LIST_TITLE.has(id):
		return
	category = id
	_grid.visible = id == &"" and not _reels_on
	_list.visible = id != &""
	_list_bg.visible = _list.visible
	if id != &"":
		_list.show_list(LIST_TITLE[id], _list_nodes(id), _stash)


## Bębny we wnękach + wajcha na ramie + reżyseria wygranej; wajcha zablokowana od pociągnięcia do końca pokazu.
func _make_reels() -> void:
	_grid.visible = false
	var sfx := ReelSfx.new()
	add_child(sfx)
	_reels = ReelGrid.new()
	add_child(_reels)
	_lever = ReelLever.new()
	_lever.sfx = sfx
	add_child(_lever)
	_reel_hud = ReelHud.new()
	_reel_hud.grid = _reels
	_reel_hud.res_row = _res
	_reel_hud.niche = _niche
	_reel_hud.sfx = sfx
	_reel_hud.shake_target = self
	add_child(_reel_hud)
	_power_fx = ReelPowerFx.new()  # moc klasy (czaszka ramy – PanelCrest): okrzyk i efekty na maszynie
	_power_fx.grid = _reels
	_power_fx.lever = _lever
	_power_fx.niche = _niche
	_power_fx.res_row = _res
	_power_fx.crest = _crest
	_power_fx.sfx = sfx
	_power_fx.shake_target = self
	add_child(_power_fx)
	var big_shot := ReelBigShot.new()  # WIELKI STRZAŁ (tier 3) – warstwy nad bębnami i w Piwnicy wokół panelu
	big_shot.grid = _reels
	big_shot.sfx = sfx
	big_shot.panel = self
	add_child(big_shot)
	if LAYOUT_C:  # koszt pociągnięcia na tabliczce timera – pod wajchą puste (węzeł zostaje, ReelLever bez zmian)
		var cost := _lever.get_node_or_null(^"Cost")
		if cost != null:
			for c: Node in cost.get_children():
				(c as CanvasItem).visible = false
	_lever.pulled.connect(func() -> void: _lever.busy = _reels.busy())
	_reels.spin_started.connect(func() -> void: _lever.busy = true)
	_reels.play_finished.connect(func() -> void: _lever.busy = false)
	# pomijanie pokazu zwykłej wygranej: wajcha czynna od pierwszego pokazu, pociągnięcie kończy pokaz (ReelGrid)
	_reels.cue.connect(func(n: StringName, _d: Dictionary) -> void:
		if n == &"show" and _reels.skippable():
			_lever.busy = false)
	_lever.pull_started.connect(func() -> void:
		if _reels.skippable():
			_reels.skip_play())
	# maszyna bonusowa – po sygnałach; jej komunikat przejmuje przyciemnienie Wielkiego Strzału
	big_shot.bonus = ReelBonus.attach(self, _reels, _lever, _reel_hud, sfx, _res, _niche)
	# wybór losu Ocalonego (linia symboli `survivor`) – papirusy na środku pola gry, po pokazie i po bonusie
	var choice_layer := CanvasLayer.new()
	choice_layer.name = "SurvivorChoiceLayer"
	choice_layer.layer = ReelSurvivorChoice.LAYER
	add_child(choice_layer)
	_survivor_choice = SURVIVOR_CHOICE_SCENE.instantiate() as ReelSurvivorChoice
	_survivor_choice.grid = _reels
	_survivor_choice.lever = _lever
	_survivor_choice.bonus = big_shot.bonus
	choice_layer.add_child(_survivor_choice)


## Bębny (null bez `_reels`) – dla sond i testów.
## Szerokość ramy panelu (px) z JSON slotów – dla testów i sond.
static func frame_width() -> int:
	return int(SidePanelSlots.meta("_width", 413))


func reels() -> ReelGrid:
	return _reels


func lever() -> ReelLever:
	return _lever


## Wybór losu Ocalonego (null bez `_reels`) – dla sond i testów.
func survivor_choice() -> ReelSurvivorChoice:
	return _survivor_choice


## Czaszka mocy klasy w łuku – dla sond i testów.
func crest() -> PanelCrest:
	return _crest


## Efekty mocy klasy na maszynie (null bez `_reels`) – dla sond i testów.
func power_fx() -> ReelPowerFx:
	return _power_fx


## Zakładki pod licznikami (null bez slotów `tab_*`) – dla sond i testów.
func tabs() -> PanelTabs:
	return _tabs


func _on_card(id: StringName) -> void:
	match id:
		&"schematics":
			_decide(&"open_drafting")
		&"perk_tree":
			# w życiu: drzewko Maszyny (70 zębatek – dawny THE MACHINE · M); między życiami: Drzewo Blizn
			if _enabled(&"open_upgrade_tree"):
				_decide(&"open_upgrade_tree")
			else:
				_decide(&"open_scar_tree")
		_:
			open_category(id)


func _enabled(action: StringName) -> bool:
	return bool(_action(action).get("enabled", false))


## Akcja z available_actions (tylko gdy dostępna) – UI nie zgaduje parametrów.
func _decide(action: StringName) -> void:
	var a := _action(action)
	if not a.is_empty() and bool(a.get("enabled", false)):
		GameAPI.decide({"id": action, "params": a.get("params", {})})


func _action(action: StringName) -> Dictionary:
	for a: Dictionary in GameAPI.available_actions():
		if StringName(str(a.get("id", ""))) == action:
			return a
	return {}


## Węzły listy kategorii – dotychczasowe zakładki prawego panelu, tworzone raz.
func _list_nodes(id: StringName) -> Array[Control]:
	if not _lists.has(id):
		var nodes: Array[Control] = []
		match id:
			&"build":
				nodes.append(_families())
				nodes.append(_machine_button())
				nodes.append(CrystalsTab.new())
			&"helpers":
				nodes.append(HelpersTab.new())
			&"demon":
				nodes.append(DemonTab.new())
			&"envelopes":
				nodes.append(EnvelopesTab.new())
		for n: Control in nodes:
			n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_lists[id] = nodes
	var out: Array[Control] = []
	out.assign(_lists[id])
	return out


## BUILD: trzy wiersze rodzin (wzorzec flow-02); klik → Warsztat (`open_build`) z podglądem pierwszej Maszyny rodziny.
func _families() -> Control:
	var box := UiBits.vbox(8)
	box.name = "Families"
	for f: Array in FAMILIES:
		var row := FamilyRowJ4.new()
		TutorialHint.tag(row, "build_family")  # samouczek modalny (D250): pierwszy wiersz rodziny + każdy osobno
		TutorialHint.tag(row, "build_family_%s" % String(f[0]))
		box.add_child(row)
		row.pressed.connect(_on_family)
		_family_rows[f[0]] = row
	_refresh_families()
	return box


func _refresh_families() -> void:
	if _family_rows.is_empty():
		return
	var built := {}
	for m: Dictionary in (Run.snapshot().get("machines", []) if Run.is_alive else []):
		built[str(m.get("family", ""))] = int(built.get(str(m.get("family", "")), 0)) + 1
	for f: Array in FAMILIES:
		(_family_rows[f[0]] as FamilyRowJ4).setup(f[0], tr("UI_FAMILY_%s" % String(f[0]).to_upper()), tr(f[1]),
			tr(f[2]), f[3], int(built.get(String(f[0]), 0)))
		(_family_rows[f[0]] as FamilyRowJ4).selected = f[0] == _family_sel


func _on_family(fam: StringName) -> void:
	_family_sel = fam
	_refresh_families()
	var params := {}
	for a: Dictionary in GameAPI.available_actions():
		if str(a.get("id", "")) != "build_machine":
			continue
		if str((a.get("preview", {}) as Dictionary).get("family", "")) == String(fam):
			params = {"machine": str((a.get("params", {}) as Dictionary).get("machine", ""))}
			if bool(a.get("enabled", false)):
				break
	var o := _action(&"open_build")
	if not o.is_empty() and bool(o.get("enabled", false)):
		GameAPI.decide({"id": "open_build", "params": params})


## THE MACHINE (drzewko Maszyny, M10) – w liście BUILD (w J4 nie ma go na panelu): ButtonSecondary 44 px.
func _machine_button() -> Control:
	var row := UiBits.hbox(4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(UiAssets.sprite(&"icon_cog_hub", 2))
	row.add_child(UiBits.label(tr("UI_UT_HUD_TIP"), &"LabelLabel"))
	var b := PlaqueButton.with_content(row, 64, false, false)
	b.name = "MachineButton"
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void: GameAPI.decide({"id": "open_upgrade_tree"}))
	TutorialHint.tag(b, "upgrade_button")  # samouczek modalny (D250)
	return b


## Linie stanu, znaczniki i podpowiedzi kart – gotowe pola `run.cellar_panel` (API.md §4.11, CellarPanel); UI nic nie
## liczy, tylko dobiera napis do pola `kind`.
func refresh_status() -> void:
	if _cards.is_empty():
		return
	var snap := Run.snapshot() if Run.is_alive else {}
	var cp: Dictionary = snap.get("cellar_panel", {})
	_status_build(cp.get("build", {}))
	_status_schematics(cp.get("schematics", {}))
	_status_helpers(cp.get("helpers", {}))
	_status_demon(cp.get("demon", {}))
	_status_envelopes(cp.get("envelopes", {}))
	_status_perk_tree(cp.get("scar_tree", {}))
	_refresh_backroom()
	if category == &"build":
		_refresh_families()


func _card(id: StringName) -> CategoryCard:
	return _cards[id] as CategoryCard


static func _t(s: Variant) -> String:
	return Hourglass.format_seconds(ceili(float(s)))


## BUILD: wolne miejsca; znacznik = jest Maszyna do zbudowania (`alert`).
func _status_build(b: Dictionary) -> void:
	var c := _card(&"build")
	c.set_status(tr("HUD_J4_FREE_FMT").format({"n": int(b.get("slots_free", 0))}) if not b.is_empty() else "", false)
	c.marked = bool(b.get("alert", false))
	c.tooltip_text = "%s · %s" % [tr("HUD_J4_CAT_BUILD"), tr("HUD_LIST_SLOTS").format(
		{"used": int(b.get("slots_used", 0)), "total": int(b.get("slots_total", 0))})]


## SCHEMATICS: `NEW · <Maszyna>` (ostatni schemat, który spełnił cel); bez nowych – pusta linia.
func _status_schematics(sc: Dictionary) -> void:
	var c := _card(&"schematics")
	var latest: Dictionary = sc.get("latest", {})
	var t := ""
	if int(sc.get("new_count", 0)) > 0 and not latest.is_empty():
		t = tr("HUD_J4_NEW_FMT").format({"name": tr(str(latest.get("name_key", "")))})
	c.set_status(t, t != "")
	c.marked = bool(sc.get("alert", false))
	c.tooltip_text = tr("HUD_J4_CAT_SCHEMATICS") + (" · " + t if t != "" else "")


## HELPERS: najbliższe utrzymanie `UPKEEP m:ss` (w mechanice nie ma rozmowy – makieta `TALK` nieaktualna);
## bez pomocników – `HIRED 0`.
func _status_helpers(h: Dictionary) -> void:
	var c := _card(&"helpers")
	var nx: Dictionary = h.get("next", {})
	if str(nx.get("kind", "")) == "upkeep":
		c.set_status(tr("HUD_J4_UPKEEP_FMT").format({"t": _t(nx.get("left_s", 0.0))}), true)
	else:
		c.set_status(tr("HUD_J4_HELPERS_FMT").format({"n": int(h.get("count", 0))}) if not h.is_empty() else "", false)
	c.marked = bool(h.get("alert", false))
	c.tooltip_text = "%s · %s" % [tr("TAB_HELPERS"), HelpersTab.header()] if Run.is_alive else tr("TAB_HELPERS")


## DEMON: oferta otwarta → `OFFER m:ss`; inaczej najbliższe zdarzenie demona wg `kind`.
const DEMON_NEXT_KEYS := {"fine_print": "HUD_J4_FINE_PRINT_FMT", "schematic_offer": "HUD_J4_OFFER_FMT",
	"counter_restock": "UI_RESTOCK_FMT"}


func _status_demon(d: Dictionary) -> void:
	var c := _card(&"demon")
	var offer: Dictionary = d.get("offer", {})
	var nx: Dictionary = d.get("next", {})
	if bool(d.get("offer_open", false)):
		c.set_status(tr("HUD_J4_OFFER_FMT").format({"t": _t(offer.get("left_s", 0.0))}), true)
		c.marked = true
	elif DEMON_NEXT_KEYS.has(str(nx.get("kind", ""))):
		c.set_status(tr(DEMON_NEXT_KEYS[str(nx["kind"])]).format({"t": _t(nx.get("left_s", 0.0))}), false)
		c.marked = false
	else:
		c.set_status("", false)
		c.marked = false
	c.tooltip_text = "%s · %s" % [tr("TAB_DEMON"), tr("UI_TIME_STOPS")]


## ENVELOPES: `RED · NO. 2` (Koperta i numer otwarcia/zakupu); darmowe → `FREE ×n`.
func _status_envelopes(e: Dictionary) -> void:
	var c := _card(&"envelopes")
	var env := str(e.get("envelope", ""))
	if int(e.get("free", 0)) > 0:
		c.set_status(tr("UI_FREE_FMT").format({"n": int(e.get("free", 0))}), true)
	elif env != "":
		c.set_status(tr("HUD_J4_ENV_FMT").format({"name": tr("ENV_%s_SHORT" % env.to_upper()),
			"n": int(e.get("n", 0))}), bool(e.get("open", false)))
	else:
		c.set_status("", false)
	c.marked = bool(e.get("alert", false))
	c.tooltip_text = "%s · %s" % [tr("TAB_ENVELOPES"), tr("UI_ENV_CLICK_BUY")]


## PERK TREE: w życiu – drzewko Maszyny (`n COGS`, w podpowiedzi `n / 70`; `run.upgrades`; klik =
## `open_upgrade_tree`, klawisz M); między życiami – Drzewo Blizn (`n SCARS`, `open_scar_tree`).
func _status_perk_tree(t: Dictionary) -> void:
	var c := _card(&"perk_tree")
	var scars := int(t.get("scars", Meta.scars))
	var up: Dictionary = (Run.snapshot().get("upgrades", {}) if Run.is_alive else {})
	var tree := _enabled(&"open_upgrade_tree")
	if Run.is_alive and not up.is_empty():
		c.set_name_key("ACTION_OPEN_UPGRADE_TREE")
		c.set_status(tr("UI_UT_COGS_N_FMT").format({"n": int(up.get("count", 0))}), false, &"icon_cog_hub")
		c.tooltip_text = "%s · %s" % [tr("UI_UT_HUD_TIP"), tr("UI_UT_COGS_FMT").format(
			{"n": int(up.get("count", 0)), "total": int(up.get("total", 0))})]
	else:
		c.set_name_key("HUD_J4_CAT_PERK_TREE")
		c.set_status(tr("HUD_J4_SCARS_FMT").format({"n": scars}), false, &"icon_scar")
		c.tooltip_text = "%s · %s" % [tr("HUD_J4_CAT_PERK_TREE"), tr("UI_SCARS_FMT").format({"n": scars})]
	c.clickable = tree or _enabled(&"open_scar_tree")
	c.marked = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh_status()


func _piece(n: String, id: StringName) -> TextureRect:
	var r := TextureRect.new()
	r.name = n
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.stretch_mode = TextureRect.STRETCH_KEEP
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.texture = UiAssets.texture(id, Vector2i(panel_w, 24))
	UiAssets.apply_filter(r, id)  # 30.11: rama z layoutu autora (ilustracja, filtr liniowy z manifestu)
	add_child(r)
	return r


## Góra przy y 0, dół przy dolnej krawędzi panelu, pas między nimi (wysokość ≥ 0).
func _place_frame() -> void:
	var th := float(_frame.texture.get_height())
	var bh := float(_bottom.texture.get_height())
	var h := maxf(size.y, th + bh)
	_frame.position = Vector2.ZERO
	_frame.size = Vector2(panel_w, th)
	_bottom.position = Vector2(0, h - bh)
	_bottom.size = Vector2(panel_w, bh)
	_fill.position = Vector2(0, th)
	_fill.size = Vector2(panel_w, maxf(0.0, h - bh - th))
	_fill.visible = _fill.size.y > 0.0


## BACKROOM – wnęka z latarnią (v5, pakiet 2; wcześniej tabliczka 19.11): `open_backroom` (to samo co dawne drzwi;
## Tab dalej w cellar.gd). Licznik `run.cellar_panel.backroom.count` (Ocaleni na Progu + nowe Trofea + gotowe kotły)
## > 0 → stan „wymaga uwagi” i liczba w podpowiedzi; zablokowana wg available_actions.
func _make_backroom() -> void:
	_backroom = CategoryCard.new()
	_grid.add_child(_backroom)  # chowa się razem z siatką, gdy otwarta jest lista kategorii
	_backroom.setup(&"backroom", "UI_J4_BACKROOM", &"" if _baked else &"side_icon_lantern", "backroom")
	_backroom.pressed.connect(func(_id: StringName) -> void: GameAPI.decide({"id": &"open_backroom", "params": {}}))
	for h: String in ["backroom_button", "tab_rooms", "keys", "cat_backroom"]:  # samouczek modalny (D250)
		TutorialHint.tag(_backroom, h)


func _refresh_backroom() -> void:
	if _backroom == null:
		return
	var br: Dictionary = ((Run.snapshot().get("cellar_panel", {}) as Dictionary).get("backroom", {})
		if Run.is_alive else {})
	var n := int(br.get("count", -1))
	_backroom.marked = n > 0
	var a := _action(&"open_backroom")
	var ok := not a.is_empty() and bool(a.get("enabled", false))
	_backroom.clickable = ok or a.is_empty()
	var t := tr("UI_J4_BACKROOM_FMT").format({"n": n}) if n > 0 else tr("UI_J4_BACKROOM")
	_backroom.tooltip_text = t if ok or a.is_empty() else "%s\n%s" % [t,
		tr("WHY_%s" % str(a.get("why_disabled", "unknown")).to_upper())]
