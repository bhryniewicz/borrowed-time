# SidePanelJ4 (Piwnica J4 – prawy panel, pakiet J4-P, 09.11.2026; autor: „cały boczny panel i layout dookoła Piwnicy
# jest do zmiany”, D175). Wzorzec 1:1: ~/Downloads/borrowed-time-v3-game/assets/Screens/cellar-j4/{cellar,build,
# helpers,alarm,paused}.webp, elementy assets/UI/ (side-panel, hourglass-time*, category-card-*), system designu
# (Ekrany – Piwnica v3 J4; Panel boczny: SidePanel, CategoryCard, ResourceTile).
#
# Panel 372 px (ekran x 1548…1920, pełna wysokość); pole gry kończy się na x 1532, między nimi ciemny pas 16 px (rama
# pola – pakiet J4-F). Rama panelu: ink 4, panel 4, ink 2, flesh-dark 3, ink 2, wnętrze void-2, nity ash-light w rogach
# i w połowie boków. Od góry: nisza z klepsydrą + tabliczka czasu (HourglassNiche, x 62 y 28), separator z rombem
# (y 319), zasoby (ResourceRowJ4: Krew | Waga | Dusze, Gniazda, Złom), separator (y 427), wnęki kategorii.
# 22.12.2026 (decyzja autora): lista kategorii BUILD / HELPERS / DEMON / ENVELOPES i stary Warsztat (BuildScreen)
# usunięte – do Maszyn wchodzi się tylko zębatką (zakładka MASZYNY, PanelTabs). Z wnęk zostały dwie karty-akcje:
# PERK TREE (w życiu drzewko Maszyny `open_upgrade_tree`, też klawisz M; między życiami Drzewo Blizn
# `open_scar_tree`) i BACKROOM (`open_backroom`, też Tab); przy automacie schowane pod bębnami.
# Liczby usunięte z panelu (KILLS, STREAK, CHOIR, numer życia, tempo, efekty, Trofea) – w podpowiedziach niszy
# i zasobów albo na liniach stanu kart (F9). UI tylko czyta stan (Run, Meta, snapshot, available_actions) i woła
# GameAPI.decide – nic nie liczy, nic nie zapisuje.
#
# Rama 19.11.2026 (paczka autora `borrowed-time-panel-boczny`, plan zaakceptowany 19.11): panel 413 px (ekran
# x 1507…1920) = grafika `side_panel_frame` (gotycka kamienna obudowa z łukiem, sztandarami i czaszką – pusta,
# nieprzezroczysta, Nearest, bez skalowania; ta sama w obu trybach krwi). Zawartość w slotach ramy
# (`assets/ui/side_panel/side-panel-slots.json`, SidePanelSlots): klepsydra + timer (HourglassNiche), Krew | Dusze
# i 4 małe waluty (ResourceRowJ4), karty wnęk. Elementy bez slotu (decyzja autora 19.11): kary części
# ciała (PenaltyStack, D249) – dwie kolumny we wnęce łuku po bokach
# klepsydry (poprawka autora 19.11: nie na sztandarach). Słup J4Beam, ściana
# `cellar_side_wall_v4`, nisza i ramki kart usunięte; pod ramą (ekran wyższy niż 1080) – przyciemniona posadzka.
#
# v5 (paczka autora `panel-boczny`, 27–30.11.2026, PANEL_BOCZNY_INSTRUKCJA.md – kanon panelu): rama `side_panel_v5_*`
# z `layout/panel-pusty-layout.png` (art/v3/gen_side_panel_v5.py; 385 px przy prawej krawędzi, lewe 28 px puste),
# waluty Krew · Dusze · Gniazda (ResourceRowJ4), 2×3 + 1 wnęk z samą ikoną (CategoryCard) –
# bez napisów, linii stanu i pinezek; nazwa i stan tylko w podpowiedzi. BACKROOM = wnęka z latarnią.
#
# v6 automat (decyzja autora 16.12.2026): gdy sloty mają `_reels: true`, wnęki 3×3 należą na stałe do bębnów
# (ReelGrid) – karty wnęk są ukryte (węzły istnieją), a wajcha
# (ReelLever) leży na ramie w miejscu wyciętym z grafiki. v3 (makieta automatu zatwierdzona 16.12.2026): pokaz
# wygranej rysują ReelGrid (taśmy, efekty linii, ramki pól) i ReelHud (plakietki, baner, nagrody lecące do liczników,
# reakcja maszyny, wstrząs panelu), dźwięki – ReelSfx. Wajcha zablokowana od pociągnięcia do końca pokazu
# (`play_finished`).
# 17.12.2026 (prośba autora): trzy łuki pod licznikami = zakładki MACHINES · SHOP · ALEMBIC (PanelTabs, sloty `tab_*`);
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
const STATUS_EVERY_S := 0.5  # odświeżanie stanu kart wnęk
const SURVIVOR_CHOICE_SCENE := preload("res://scenes/ui/reel_survivor_choice.tscn")

## Karta PERK TREE – cele samouczka modalnego (D250)
const PERK_TREE_HINTS: Array[String] = ["cat_perk_tree", "upgrade_button", "tab_perk_tree"]

var _frame: TextureRect  # góra ramy
var _fill: TextureRect
var _bottom: TextureRect
var _backroom: CategoryCard
var _niche: HourglassNiche
var _res: ResourceRowJ4
var _grid: Control
var _perk_tree: CategoryCard
var _status_t := 0.0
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
	_perk_tree = CategoryCard.new()
	_grid.add_child(_perk_tree)
	_perk_tree.setup(&"perk_tree", "HUD_J4_CAT_PERK_TREE", &"" if _baked else &"side_icon_gear", "perk_tree")
	_perk_tree.pressed.connect(_on_perk_tree)
	for h: String in PERK_TREE_HINTS:
		TutorialHint.tag(_perk_tree, h)
	if _reels_on:
		_make_reels()
	_make_backroom()
	if SidePanelSlots.has("tab_machines"):
		_tabs = PanelTabs.new()
		_tabs.name = "Tabs"
		add_child(_tabs)
	add_child(HudMenuCorner.new())  # 18.12.2026: menu w prawym górnym rogu (wariant R1) = ta sama pauza co Esc
	resized.connect(_fit)
	_fit()
	refresh_status()


func _fit() -> void:
	_place_frame()
	if _tabs != null:  # łuki zakładek w dolnym kawałku ramy – przesunięcie jak dół ramy
		_tabs.position = Vector2(0, _bottom.position.y - _frame.size.y)
	queue_redraw()


func _process(delta: float) -> void:
	_status_t -= delta
	if _status_t <= 0.0:
		_status_t = STATUS_EVERY_S
		refresh_status()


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


## W życiu: drzewko Maszyny (70 zębatek – dawny THE MACHINE · M); między życiami: Drzewo Blizn.
func _on_perk_tree(_id: StringName) -> void:
	if _enabled(&"open_upgrade_tree"):
		_decide(&"open_upgrade_tree")
	else:
		_decide(&"open_scar_tree")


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


## Stan i podpowiedzi kart wnęk – gotowe pola `run.cellar_panel` (API.md §4.11, CellarPanel); UI nic nie liczy.
func refresh_status() -> void:
	if _perk_tree == null:
		return
	var snap := Run.snapshot() if Run.is_alive else {}
	_status_perk_tree((snap.get("cellar_panel", {}) as Dictionary).get("scar_tree", {}))
	_refresh_backroom()


## PERK TREE: w życiu – drzewko Maszyny (`n COGS`, w podpowiedzi `n / 70`; `run.upgrades`; klik =
## `open_upgrade_tree`, klawisz M); między życiami – Drzewo Blizn (`n SCARS`, `open_scar_tree`).
func _status_perk_tree(t: Dictionary) -> void:
	var c := _perk_tree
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
		c.set_status(tr("HUD_J4_SCARS_FMT").format({"n": scars}), false, &"icon_shares")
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
	_grid.add_child(_backroom)  # siatka schowana, gdy wnęki należą do bębnów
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
