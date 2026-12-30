# SidePanelJ4 (Piwnica J4 – prawy panel, pakiet J4-P, 09.11.2026; autor: „cały boczny panel i layout dookoła Piwnicy
# jest do zmiany”, D175). Wzorzec 1:1: ~/Downloads/borrowed-time-v3-game/assets/Screens/cellar-j4/{cellar,build,
# helpers,alarm,paused}.webp, elementy assets/UI/ (side-panel, hourglass-time*, category-card-*), system designu
# (Ekrany – Piwnica v3 J4; Panel boczny: SidePanel, CategoryCard, ResourceTile).
#
# Panel 372 px (ekran x 1548…1920, pełna wysokość); pole gry kończy się na x 1532, między nimi ciemny pas 16 px (rama
# pola – pakiet J4-F). Rama panelu: ink 4, panel 4, ink 2, flesh-dark 3, ink 2, wnętrze void-2, nity ash-light w rogach
# i w połowie boków. Od góry: nisza z klepsydrą + tabliczka czasu (HourglassNiche, x 62 y 28), separator z rombem
# (y 319), zasoby (ResourceRowJ4: Krew | Waga | Dusze, Gniazda, Złom), separator (y 427), wnęki kategorii.
# 22.12.2026 (decyzja autora): lista kategorii BUILD / HELPERS / DEMON i stary Warsztat (BuildScreen)
# usunięte – do Maszyn wchodzi się tylko zębatką (zakładka MASZYNY, PanelTabs). Karty PERK TREE
# i BACKROOM oraz kary części ciała (PenaltyStack) usunięte 22.12.2026 razem z drzewkiem Maszyny, Zapleczem
# i Lombardem.
# Liczby usunięte z panelu (KILLS, STREAK, CHOIR, numer życia, tempo, efekty) – w podpowiedziach niszy
# i zasobów albo na liniach stanu kart (F9). UI tylko czyta stan (Run, Meta, snapshot, available_actions) i woła
# GameAPI.decide – nic nie liczy, nic nie zapisuje.
#
# Rama 19.11.2026 (paczka autora `borrowed-time-panel-boczny`, plan zaakceptowany 19.11): panel 413 px (ekran
# x 1507…1920) = grafika `side_panel_frame` (gotycka kamienna obudowa z łukiem, sztandarami i czaszką – pusta,
# nieprzezroczysta, Nearest, bez skalowania; ta sama w obu trybach krwi). Zawartość w slotach ramy
# (`assets/ui/side_panel/side-panel-slots.json`, SidePanelSlots): klepsydra + timer (HourglassNiche), Krew | Dusze
# i 4 małe waluty (ResourceRowJ4). Słup J4Beam, ściana
# `cellar_side_wall_v4`, nisza i ramki kart usunięte; pod ramą (ekran wyższy niż 1080) – przyciemniona posadzka.
#
# v5 (paczka autora `panel-boczny`, 27–30.11.2026, PANEL_BOCZNY_INSTRUKCJA.md – kanon panelu): rama `side_panel_v5_*`
# z `layout/panel-pusty-layout.png` (art/v3/gen_side_panel_v5.py; 385 px przy prawej krawędzi, lewe 28 px puste),
# waluty Krew · Dusze · Gniazda (ResourceRowJ4).
#
# v6 automat (decyzja autora 16.12.2026): gdy sloty mają `_reels: true`, wnęki 3×3 należą na stałe do bębnów
# (ReelGrid), a wajcha
# (ReelLever) leży na ramie w miejscu wyciętym z grafiki. v3 (makieta automatu zatwierdzona 16.12.2026): pokaz
# wygranej rysują ReelGrid (taśmy, efekty linii, ramki pól) i ReelHud (plakietki, baner, nagrody lecące do liczników,
# reakcja maszyny, wstrząs panelu), dźwięki – ReelSfx. Wajcha zablokowana od pociągnięcia do końca pokazu
# (`play_finished`).
# 17.12.2026 (prośba autora): trzy łuki pod licznikami = zakładki MACHINES · SHOP · ALEMBIC (PanelTabs, sloty `tab_*`);
# trzymane przy dolnym kawałku ramy (łuki leżą głównie w nim), żeby na wyższym oknie nie rozjechały się z grafiką.
# 24.12.2026 (autor): zamiast łuków trzy kamienne tabliczki we wnęce między dwiema rozsuniętymi kolumnami (PanelTabs,
# art/v3/gen_side_panel_tabs.py); sama rama ma w tym miejscu gładki mur (`side_panel_v6_*` → pliki `*-wall.png`).
# 18.12.2026 (`LAYOUT_C`): koszt pociągnięcia tylko w dymku wajchy (linia pod timerem usunięta 24.12.2026 – autor:
# „zwykły timer i nic więcej”).
class_name SidePanelJ4
extends Control

## Układ C (18.12.2026): false – dawny układ (koszt pod wajchą)
const LAYOUT_C := true

## v6 (14.12): szerokość ramy z JSON slotów (`_width`; v5 – 413)
var panel_w := frame_width()
## Rama na całą wysokość (poprawka autora 19.11, art/v3/gen_side_panel.py): góra (łuk, zasoby, wnęki)
## przypięta do góry, dół (łańcuchy, czaszka) do dołu, między nimi pas `fill` powtarzany w pionie
## (gdy okno wyższe niż 1080). Piksele 1:1, Nearest, bez skalowania.
## v5 (pakiet 2, 27.11.2026): gotycka kamienna wnęka – art/v3/gen_side_panel_v5.py
## v6 (14.12.2026, obraz autora art/boczny.png): automat z wnękami 3×3 – art/v3/gen_side_panel_v6.py
const FRAME_TOP := &"side_panel_v6_top"
const FRAME_FILL := &"side_panel_v6_fill"
const FRAME_BOTTOM := &"side_panel_v6_bottom"
const PLAY_BUTTON := preload("res://scripts/ui/j4/play_button.gd")
const WANTED_SIGN := preload("res://scripts/ui/j4/wanted_sign.gd")
const LEFT_PIPES := preload("res://scripts/ui/j4/reel_left_pipes.gd")
const SURVIVOR_CHOICE_SCENE := preload("res://scenes/ui/reel_survivor_choice.tscn")

var _frame: TextureRect  # góra ramy
var _fill: TextureRect
var _bottom: TextureRect
var _niche: HourglassNiche
var _play: PLAY_BUTTON
var _wanted: WANTED_SIGN
var _res: ResourceRowJ4
## v6 automat: wnęki = bębny (`_reels` w JSON slotów)
var _reels_on := bool(SidePanelSlots.meta("_reels", false))
var _reels: ReelGrid
var _lever: ReelLever
var _reel_hud: ReelHud
var _survivor_choice: ReelSurvivorChoice
var _tabs: PanelTabs  # 3 zakładki (tabliczki) pod licznikami (null bez slotów `tab_*`)
var _crest: PanelCrest  # kaptur w łuku nad bębnami = przycisk mocy klasy (lampki ładunku)
var _hot: ReelHotView  # „Gorąca seria” (tylko postać z tą cechą)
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
	_play = PLAY_BUTTON.new()  # start fali obok tabliczki czasu – na murze, więc w górnej ramie
	_play.panel = self
	_play.niche = _niche
	_frame.add_child(_play)
	_wanted = WANTED_SIGN.new()  # listy gończe czekające na najbliższą falę
	_frame.add_child(_wanted)
	var hg := SidePanelSlots.rect("hourglass")
	_crest = PanelCrest.new()
	_crest.name = "Crest"
	add_child(_crest)
	_crest.place(hg)
	_res = ResourceRowJ4.new()
	_res.name = "Resources"
	add_child(_res)
	if _reels_on:
		_make_reels()
	if SidePanelSlots.has("tab_machines"):
		_tabs = PanelTabs.new()
		_tabs.name = "Tabs"
		add_child(_tabs)
	if _reels_on:
		BattleSkin.attach(self, _bottom)  # skóra bojowa pętli piętra (24.12.2026; bez flagi nic nie buduje)
	add_child(HudMenuCorner.new())  # 18.12.2026: menu w prawym górnym rogu (wariant R1) = ta sama pauza co Esc
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	_place_frame()
	if _tabs != null:  # wnęka zakładek stoi na cokole – przesunięcie jak dół ramy
		_tabs.position = Vector2(0, _bottom.position.y - _frame.size.y)
	queue_redraw()


## Bębny we wnękach + wajcha na ramie + reżyseria wygranej; wajcha zablokowana od pociągnięcia do końca pokazu.
func _make_reels() -> void:
	var sfx := ReelSfx.new()
	add_child(sfx)
	_reels = ReelGrid.new()
	add_child(_reels)
	_wanted.reels = _reels
	var pipes := LEFT_PIPES.new()  # skrzynia z rurami po lewej (26.12.2026) – na murze, więc w górnej ramie
	pipes.grid = _reels
	_frame.add_child(pipes)
	_lever = ReelLever.new()
	_lever.sfx = sfx
	add_child(_lever)
	_hot = ReelHotView.new()  # „Gorąca seria” (Hazardzista) – pod przyciemnieniem „prawie trafione” i pokazami
	_hot.grid = _reels
	add_child(_hot)
	var battle := BattleReelView.new()  # automat bitewny pętli piętra (24.12.2026; poza trybem walki nic nie robi)
	battle.grid = _reels
	battle.res_row = _res
	battle.niche = _niche
	add_child(battle)
	var near := ReelNearMiss.new()  # „prawie trafione” bonusu – nad bębnami i wajchą, pod okrzykami
	near.grid = _reels
	near.sfx = sfx
	near.hood = _crest.hood()
	add_child(near)
	_reel_hud = ReelHud.new()
	_reel_hud.grid = _reels
	_reel_hud.res_row = _res
	_reel_hud.niche = _niche
	_reel_hud.sfx = sfx
	_reel_hud.hood = _crest.hood()
	_reel_hud.shake_target = self
	add_child(_reel_hud)
	# kolejność zamiast z_index: z_index działa na całe płótno i kaptur wychodził na menu, druk porzucenia i raport
	move_child(_crest, -1)
	_power_fx = ReelPowerFx.new()  # moc klasy (kaptur w łuku – PanelCrest): okrzyk i efekty na maszynie
	_power_fx.grid = _reels
	_power_fx.lever = _lever
	_power_fx.niche = _niche
	_power_fx.res_row = _res
	_power_fx.crest = _crest
	_power_fx.sfx = sfx
	_power_fx.shake_target = self
	add_child(_power_fx)
	var big_shot := ReelBigShot.new()  # uderzenie wejścia w bonus – warstwy nad bębnami
	big_shot.grid = _reels
	big_shot.panel = self
	add_child(big_shot)
	if LAYOUT_C:  # koszt pociągnięcia tylko w dymku wajchy – pod wajchą puste (węzeł zostaje, ReelLever bez zmian)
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
	# maszyna bonusowa – po sygnałach
	big_shot.bonus = ReelBonus.attach(self, _reels, _lever, _reel_hud, sfx, _res, _niche)
	_hot.bonus = big_shot.bonus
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


## Kaptur mocy klasy w łuku – dla sond i testów.
func crest() -> PanelCrest:
	return _crest


## „Gorąca seria” na maszynie (null bez `_reels`) – dla sond i testów.
func hot_view() -> ReelHotView:
	return _hot


## Efekty mocy klasy na maszynie (null bez `_reels`) – dla sond i testów.
func power_fx() -> ReelPowerFx:
	return _power_fx


## Przycisk startu fali – dla samouczka, sond i testów.
func play_button() -> PLAY_BUTTON:
	return _play


## Znak czekających listów gończych – dla sond i testów.
func wanted_sign() -> WANTED_SIGN:
	return _wanted


## Zakładki pod licznikami (null bez slotów `tab_*`) – dla sond i testów.
func tabs() -> PanelTabs:
	return _tabs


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
