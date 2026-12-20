# Piwnica 1920×1080 (M1: rama, tablica, prawy panel HUD, dymek demona, LAST CHANCE, TIME PAUSED; M2: ściana z Zsypem
# i pierścieniami, posadzka z Maszynami, gra ręczna, ekran Budowy, plamy). Spec: docs/grafika/ekrany/cellar.md,
# makieta ScreenCellar.html (v4, wariant D – system designu, D56).
# Gra ręczna (M2 §7): klik ofiary → podświetlenie wolnych Maszyn (preview z available_actions) → klik Maszyny =
# `GameAPI.decide(place_victim)`; przeciąganie ofiary na Maszynę – ta sama akcja; Esc / PPM / klik w posadzkę
# anuluje. Zaznaczenie to stan UI, nie gry. Klik Maszyny bez zaznaczenia → dymek z `DISMANTLE`.
# Ekran Budowy: pauzę robi akcja `open_build` / `close_screen` (Q-043) – Piwnica pokazuje scenę po `screen_opened`.
# M4: ekrany-nakładki pola gry (RoomLayer 1416×960): Lada (`counter`, pauza w akcji), Zaplecze (`backroom`),
# Lombard Ciała (`pawnshop`, D249), Złomowisko (`scrapyard` – okno-stub) – stos jak Run.screens:
# `screen_opened` dokłada ekran,
# `screen_closed {id}` zdejmuje; `CLOSE`/`BACK`/Esc → `decide(close_screen)` (Esc najpierw zamyka okno Klucza).
# M5: Stół kreślarski (`drafting`, pełny ekran nad prawym panelem – warstwa TopLayer), oferta schematu (`offer`,
# okno na polu gry jak Budowa) i przycisk oferty na dolnym pasku (OfferButton obok dymka – W2); odbicie Słoja
# (`machine_backfired`) → `MachineView.show_backfire`; podesty bryl 2/4 Gniazd rysuje FloorView.
# M6: ekrany Chóru i Alembiku (`choir`, `alembic` – nakładki pola, czas płynie), karty Ocalonych przy Maszynach
# (warstwa Walkers nad ścianą), pomocnicy na posadzce; klik pomocnika → HelperPopup (Esc / klik obok zamyka).
# M8: stół Koperty (`envelope` – pełny ekran na warstwie TopLayer, pauza w akcji `buy_envelope`/`open_offer`),
# przycisk `HAND n/m` i okno Ręki (`run.hand.open` – akcje `open_hand`/`close_hand`/`play_card`, czas płynie),
# toast `NAME · PLAYED`, przycisk `FINE PRINT 0:20` na dolnym pasku (oferta demona `run.demon.offer`).
# M9: nakładki Lat (`screen_opened {id}` z YearsSystem – API.md §2.4): Wybór Kajdan (`shackle_pick` – okno na polu
# gry jak oferta schematu), Scena Demona (`demon_scene` – pole przygaszone, HUD odsłonięty; TopLayer), koniec gry
# (`game_end` – pełny ekran z payloadem `game_won`); toasty `SEAL HOLDS`, `+1 YEAR · BLOODY HOUR` (taśma
# `years_bloody_hour`), `<KAJDANY> · BROKEN`, `LAST CHANCE · +1:00`.
# M10: drzewko Maszyny (`upgrade_tree` – pełny ekran na TopLayer jak Stół kreślarski, pauza w akcji
# `open_upgrade_tree`), klawisz `M` (otwiera / zamyka przez GameAPI), toast `×2!` nad Maszyną (`cycle_doubled`).
# v3 J4 (09.11.2026, pakiety J4-F + J4-P; wzorzec `Screens/cellar-j4/*`): rama pola cienka z nitami (0,0) 1532×968,
# świat we wnętrzu (8,8) 1520×952 (skala tła WORLD_K = 1520 / 1425), tablica 424×48, NEXT WAVE w rogu pola, drzwi
# BACKROOM i zamknięte schody LEVEL 2 na polu, `PAUSED` na polu zamiast pasków; dolny pas (0,968): wachlarz Ręki,
# demon z dymkiem (klik = Lada), przyciski ofert (OfferSlot); prawy panel SidePanelJ4 (1548…1920); Ręka otwarta =
# pełnoekranowa nakładka YOUR HAND nad panelem. Stary panel, rury, okno Ręki i dolny pasek v4 odpięte.
# 17.12.2026 (decyzja autora): wachlarz Ręki i nakładka YOUR HAND zdjęte z Piwnicy (system kart w logice bez zmian) –
# w ich miejscu na dole pola rząd kamiennych płytek ogólnych perków (PerkStrip: perki Blizn + Kajdany; pusto → zestaw
# demonstracyjny). 18.12: pasek stoi zawsze, dymek demona nad nim (PERK_STRIP_DIP – dawne zjeżdżanie).
# Piwnica v4 (przegląd 13.11 – Z05, Z06, Z10, Z14, Z22; Z07/Z09 – UI; D222, makieta ScreenCellar-v4 1:1): pole gry
# do dołu ekranu (0,0) 1532×1080 w ramie 4 px `ink`, bez dolnego paska, schodów `LEVEL 2` i tablicy strefy; tło świata
# `cellar_floor_v4` (skala świata ≈ 1 – pokrycie pola); timer fali czerwony nad Zsypem + `−N` straconych
# (J4WaveBadge); słup 32 px z łańcuchem (J4Beam, x 1532) i panel-ściana 356 px; Ręka zawsze 3 rewersy – pusta
# tylko się trzęsie; demon: ikona + dymek na środku dołu tylko przy kwestii (J4DemonBar.v4); Zaplecze tylko przez
# przycisk BACKROOM w prawym panelu (19.11 – zamiast drzwi na polu) albo `Tab` (akcja InputMap
# `toggle_backroom`, Q-281); łup
# zabitej ofiary wylatuje do liczników Krwi/Dusz panelu (`machine_cycle_finished`, bez ruchu przy „Ogranicz ruch”).
# Komponenty same czytają stan (Run.snapshot(), Hourglass, Settings) i słuchają EventBus; nic tu nie liczy reguł.
extends Control

const BUILD := preload("res://scenes/screens/build/build_screen.tscn")
## id ekranu z `screen_opened` → scena nakładki pola gry (M4)
const ROOM_SCREENS := {
	"counter": "res://scenes/screens/counter/counter_screen.tscn",
	"backroom": "res://scenes/screens/backroom/backroom_screen.tscn",
	"pawnshop": "res://scenes/screens/pawnshop/pawnshop_screen.tscn",  # D249 (zastąpił Kaplicę)
	"scrapyard": "res://scenes/screens/backroom/room_stub.tscn",
	"choir": "res://scenes/screens/choir/choir_screen.tscn",
	"alembic": "res://scenes/screens/alembic/alembic_screen.tscn",
	"hooks": "res://scenes/screens/hooks/hooks_screen.tscn",
}
## M5: ekrany Schematów – id → scena; drafting na warstwie pełnoekranowej, offer na polu gry
const SCHEM_SCREENS := {
	"drafting": "res://scenes/screens/schematics/drafting_screen.tscn",
	"offer": "res://scenes/screens/schematics/offer_screen.tscn",
	"upgrade_tree": "res://scenes/screens/upgrade_tree/upgrade_tree.tscn",  # M10
}
## v4 (Z05): tło świata = `cellar_floor_v4` 1548×1080 px pliku (× display_scale w układzie świata), lewy górny róg
## tła w ekranie (0,0) jak w makiecie – FieldClip leży w (FIELD_IN, FIELD_IN) pola, stąd przesunięcie.
## Układ paska ogólnych perków (17.12): `&"bottom"` – rząd na dole pola, `&"side"` – kolumna przy prawej krawędzi
## pola (obok automatu). Przełącznik do porównania wersji – zmiana tej stałej wystarcza.
const PERK_STRIP_LAYOUT := &"bottom"
## 18.12.2026 (decyzja autora: perki na dole HUD-u – wersja docelowa): pasek stoi zawsze, dymek demona nad nim
## (o tyle px nad górną krawędzią płytek – z zapasem na uniesienie płytki pod myszą). true – dawne zjeżdżanie paska.
const PERK_STRIP_DIP := false
const DEMON_ABOVE_STRIP := 18.0
const WORLD_BG := Vector2(1548, 1080)
const FIELD_IN := 4.0
## Poprawka autora 19.11: lewy brzeg ramy panelu (od chipów w dół) jest przezroczysty – tło świata sięga tyle px
## pod panel (FieldClip szerszy od pola; skala świata liczona bez tego zapasu, mysz i układ pola bez zmian).
const UNDER_PANEL := 32.0
## M8: stół otwierania Koperty – pełny ekran nad prawym panelem (własny panel boczny)
const ENVELOPE_SCREEN := "res://scenes/screens/envelope/envelope_open_screen.tscn"
## M9: nakładki Lat – id ekranu → scena
const YEARS_SCREENS := {
	"shackle_pick": "res://scenes/screens/shackles/shackle_pick.tscn",
	"demon_scene": "res://scenes/screens/demon_scene/demon_scene.tscn",
	"game_end": "res://scenes/screens/game_end/game_end.tscn",
}
const YEARS_TOAST_Y := 80  # pod tablicą stanu J4 (PlayField), wyśrodkowany na polu
const YEARS_TOAST_S := 3.0
const PLAY_H := 1080.0  # Z01/Z05: wysokość PlayField w projekcie 1920×1080 (pole do dołu; rośnie przy wyższym ekranie)
## Z09: łup zabitej ofiary wylatuje do licznika w panelu – kroki całymi pikselami (ruch klatkami, bez interpolacji)
const FLY_STEPS := 8
const FLY_STEP_S := 0.05
## LAST CHANCE nad ramą Zaplecza (RoomFrameV3 jest `top_level` i przykrywa pole): prawy dolny róg pola treści ramy
const LAST_CHANCE_IN_ROOM := Vector2(1444, 886)
const OFFER_SLOT_AT := Vector2(1240, 984)  # przyciski ofert na dolnym pasie Piwnicy
const OFFER_SLOT_IN_ROOM := Vector2(1588, 800)  # nad ramą Zaplecza, nad LAST CHANCE
const YEARS_TOAST_ROOM_Y := 96  # toast Lat nad ramą Zaplecza (pod jej górnym paskiem)
const POPUP := preload("res://scenes/ui/components/machine_popup.tscn")
const DAMNED := preload("res://scenes/ui/components/damned.tscn")
const SCAR_POP := preload("res://scenes/ui/components/scar_pop.tscn")
const SCAR_POP_AT := Vector2(1640, 40)  # bez Maszyny: przy klepsydrze w prawym panelu (B4: bez licznika w HUD)
const DRAG_PX := 8.0  # próg przeciągania (px ekranu)
const TOAST_Y := -64  # dymki wyniku nad Maszyną (nad `+N`)
const TOAST_STEP := -36
const TROPHY_POP := preload("res://scenes/ui/components/trophy_pop.tscn")
const TROPHY_POP_S := 3.0  # plakietka `+1 TROPHY` nad Maszyną (s; klik → Hakownia)
const TROPHY_POP_GAP := 12  # obok Maszyny z prawej (nad nią stoją dymki wyniku i plakietki ofiar)
const TROPHY_POP_Y := 24
## Sprzątanie ekranu głównego (autor 19.12.2026): licznik do następnej fali nad Zsypem (bramą ofiar) ukryty –
## czas gry (klepsydra w prawym panelu) zostaje. Licznik straconych `−N` pod nim zostaje.
const SHOW_WAVE_TIMER := false
## Danina (TRIBUTE) zniknęła z ekranu głównego (autor 19.12.2026: „useless – z ekranu, nie z kodu”); kod Daniny
## zostaje – true przywraca plakietkę `TRIBUTE 1:27` w rogu pola. Okno żądania z PAY w dymku demona (J4DemonBar)
## zostaje, dopóki Danina jest włączona w logice (`tribute.enabled`) – inaczej kara za brak spłaty byłaby niewidoczna.
const SHOW_TRIBUTE := false

@onready var _play: Control = $PlayField
@onready var _world: Control = %World
@onready var _floor: FloorView = %Floor
@onready var _wall: WallView = %Wall
@onready var _walkers: Control = %Walkers
@onready var _overlay: Control = %Overlay
@onready var _build_layer: Control = %BuildLayer
@onready var _room_layer: Control = %RoomLayer

var _selected := -1
var _sel_machine := -1  # Z12: zaznaczona Maszyna (klik Maszyny → klik ofiary)
var _detail_id := -1  # Z12: Maszyna w panelu szczegółów
var _detail_t := 0.0
var _detail_sig := ""
var _press_victim := -1
var _press_pos := Vector2.ZERO
var _dragging := false
var _ghost: Damned = null
var _targets_dirty := false
var _popup: MachinePopup = null
var _build: BuildScreen = null
var _shake_t := 0.0
var _world_pos := Vector2.ZERO
var _toasts: Array[Dictionary] = []  # {node, t, machine, slot}
var _rooms: Array[Dictionary] = []  # stos nakładek M4: {id, node}
var _top_layer: Control  # M5: Stół kreślarski nad prawym panelem
var _helper_popup: HelperPopup = null  # M6
var _tray_full_msg := ""  # M7: auto-spalenie (przed `trophy_added` tego samego Trofeum) – dymek przy plakietce
var _rosary: RosaryPanel  # M7: wybór Różańca (członek Chóru + klasa)
@onready var _demon_bar: J4DemonBar = %DemonBar
@onready var _wave: J4WaveBadge = %WaveBadge
@onready var _tribute_badge: J4TributeBadge = %TributeBadge  # D246: licznik Daniny stale na polu
var _perk_strip: PerkStrip
var _perk_sig := ""
var _room_frame_shown := false
var _envelope: Control = null
var _years_screens: Dictionary = {}  # M9: id → węzeł nakładki Lat
var _game_won: Dictionary = {}  # payload `game_won` dla ekranu końca gry
var _flies: Array[Dictionary] = []  # Z09: {node, from, to, i, t}


func _ready() -> void:
	TutorialHint.tag(_play, "play_field")  # samouczek modalny (D250): całe pole gry
	($PlayField/FieldClip as Control).offset_right = UNDER_PANEL
	_fit_world()
	# Z01: pole rośnie z ekranem (aspect=expand) – tło świata je pokrywa
	($PlayField/FieldClip as Control).resized.connect(_fit_world)
	_top_layer = Control.new()
	_top_layer.name = "TopLayer"
	_top_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_top_layer)
	var board := ReelWinBoard.new()  # wygrane automatu v2 – pole u góry, na środku pola gry (pod TopLayer)
	board.panel = %SidePanel
	add_child(board)
	move_child(board, _top_layer.get_index())
	add_child(DebugKeys.new())  # M9: F10 +lata, Shift+F10 Krąg (tylko build debug)
	_rosary = RosaryPanel.new()
	_play.add_child(_rosary)
	var ob := OfferButton.new()
	%OfferSlot.add_child(ob)
	ob.position = Vector2.ZERO
	var fp := FinePrintButton.new()
	fp.live = true
	%OfferSlot.add_child(fp)
	fp.position = Vector2.ZERO
	_wave.show_timer = SHOW_WAVE_TIMER
	_tribute_badge.visible = SHOW_TRIBUTE
	_perk_strip = PerkStrip.new()
	_perk_strip.layout = PERK_STRIP_LAYOUT
	var bottom := $BottomLayer as Control
	bottom.add_child(_perk_strip)
	bottom.move_child(_perk_strip, _demon_bar.get_index())  # dymek demona nad paskiem
	_place_perk_strip()
	bottom.resized.connect(_place_perk_strip)
	EventBus.machine_backfired.connect(func(p: Dictionary) -> void:
		var v := _floor.view(int(p.get("machine", -1)))
		if v != null:
			v.show_backfire(float(p.get("removed_s", 0.0))))
	_floor.walk_layer = _walkers
	MachineSummonFx.attach(_world, _floor)  # 18.12: promień przywołania kupionej Maszyny (nad ścianą)
	_floor.card_layer = _walkers
	_floor.helper_pressed.connect(_open_helper_popup)
	_wall.victim_pressed.connect(_on_victim_pressed)
	_wall.victim_released.connect(_on_victim_released)
	_floor.machine_pressed.connect(_on_machine_pressed)
	_floor.machine_double_pressed.connect(_open_detail)
	EventBus.victim_placed.connect(_on_victim_placed)
	EventBus.machine_cycle_finished.connect(_on_cycle_finished)
	EventBus.trial_resolved.connect(_on_trial_resolved)
	EventBus.trophy_added.connect(_on_trophy_added)
	EventBus.cycle_doubled.connect(func(p: Dictionary) -> void:  # M10: DOUBLE – łup ofiary ×2
		_toast(int(p.get("machine", -1)), tr("UI_DOUBLE_TOAST"),
			&"icon_blood" if int(p.get("blood", 0)) > 0 else &"icon_soul"))
	EventBus.trophy_auto_burnt.connect(func(p: Dictionary) -> void:
		_tray_full_msg = tr("UI_TRAY_FULL_MSG").format({"name": TrophyBits.name_of({"kind": str(p.get("kind", ""))}),
			"effect": _burn_text(p)}))
	EventBus.rosary_offered.connect(func(_p: Dictionary) -> void: _rosary.refresh())
	EventBus.survivor_appeared.connect(func(p: Dictionary) -> void:
		# M6 (Q-121): `to: card` – Ocalony staje przy Maszynie z kartą (SurvivorCard), bez dymka `CHOIR FULL`;
		# dymek tylko, gdy system od razu wysłał go do Chóru (`to: choir`).
		if str(p.get("to", "")) == "choir":
			_toast(int(p.get("machine", -1)), tr("UI_SURVIVOR_CHOIR"), &"icon_soul"))
	EventBus.helper_fetching.connect(func(p: Dictionary) -> void:  # Q-123: `walk` po ofiarę i z powrotem
		_floor.helper_walk(int(p.get("helper", -1)), _wall.victim_feet(int(p.get("victim", -1))),
			float(p.get("fetch_s", 0.0))))
	EventBus.scar_found.connect(_on_scar_found)
	EventBus.screen_opened.connect(_on_screen_opened)
	EventBus.screen_closed.connect(_on_screen_closed)
	EventBus.life_started.connect(_on_life_started)
	EventBus.run_loaded.connect(_on_life_started)  # M12 CONTINUE: systemy są nowe – czyścimy nakładki jak przy starcie
	_bind_screen_fx()
	EventBus.game_won.connect(func(p: Dictionary) -> void: _game_won = p)
	EventBus.stage_sealed.connect(func(_p: Dictionary) -> void: _years_toast(tr("UI_SEAL_HOLDS"), &"counter_seal"))
	EventBus.bloody_hour.connect(func(_p: Dictionary) -> void:
		_years_toast(tr("UI_BLOODY_HOUR_FMT").format({"n": 1}), &"icon_years", &"years_bloody_hour"))
	EventBus.shackle_broken.connect(func(p: Dictionary) -> void:
		var sh := ShackleBits.find({}, str(p.get("shackle", "")))
		sh["is_final"] = false
		_years_toast(tr("UI_SHACKLE_BROKEN_FMT").format({"name": ShackleBits.shackle_name(sh)}),
			ShackleBits.icon_id(sh)))
	EventBus.last_chance_used.connect(func(p: Dictionary) -> void:
		_years_toast(tr("UI_LAST_CHANCE_FIRED_FMT").format({"t": TextFmt.fmt(p.get("sand_s", 0), "mmss")}),
			&"ui_hourglass_small"))
	for s: Signal in [EventBus.machine_state_changed, EventBus.streak_changed, EventBus.victims_revalued,
			EventBus.machine_built, EventBus.machine_dismantled]:
		s.connect(func(_p: Dictionary) -> void: _targets_dirty = true)


## Z01/Z05: skala świata = pokrycie całego pola (z ramą) tłem v4 (WORLD_BG × display_scale w układzie świata);
## w 1920×1080 ≈ 0,994 (makieta v4 1:1); wyższy ekran (16:10) – skala z wysokości, prawy brzeg tła przycina FieldClip.
func _fit_world() -> void:
	var clip := ($PlayField/FieldClip as Control).size - Vector2(UNDER_PANEL, 0)
	var bg := WORLD_BG * UiAssets.display_scale(&"cellar_floor_v4")
	var k := maxf((clip.x + FIELD_IN) / bg.x, (clip.y + 2.0 * FIELD_IN) / bg.y)
	_world.scale = Vector2(k, k)
	_world.position = (-Vector2(FIELD_IN, FIELD_IN) - FloorView.bg_origin() * k).round()
	_world_pos = _world.position


func _process(delta: float) -> void:
	if Run.is_alive:
		var snap := SurvivorBits.state()  # = Run.snapshot()
		_floor.sync(snap.get("floor", {}), snap.get("machines", []), delta)
		_wall.sync(snap.get("chute", {}), delta)
		_wave.anchor = _play.get_global_transform().affine_inverse() * _wall.chute_center_global()
		_wave.sync(snap, delta)
		if SHOW_TRIBUTE:
			_tribute_badge.sync(snap, delta)
		_demon_bar.sync(snap, delta)
		_sync_perks(snap)
		_sync_room_frame()
		if _selected >= 0 and _wall.victim_feet(_selected) == Vector2.INF:
			_cancel()
	if _targets_dirty and _selected >= 0:
		_targets_dirty = false
		_highlight()
	_tick_drag()
	_tick_shake(delta)
	_tick_toasts(delta)
	_tick_flies(delta)
	_tick_detail(delta)


# --- zaznaczenie i położenie ofiary ------------------------------------------------------------------------------

func _on_victim_pressed(victim_id: int) -> void:
	if _sel_machine >= 0:  # Z12 (D208): Maszyna zaznaczona → klik ofiary ją wkłada
		var mid := _sel_machine
		_cancel()
		_place(victim_id, mid)
		return
	_close_popup()
	_press_victim = victim_id
	_press_pos = get_global_mouse_position()
	_dragging = false
	if _selected == victim_id:
		return
	_select(victim_id)


func _on_victim_released(victim_id: int, global_pos: Vector2) -> void:
	var was_drag := _dragging
	_press_victim = -1
	_dragging = false
	_free_ghost()
	if not was_drag:
		return
	var m := _floor.machine_at(global_pos)
	if m >= 0:
		_place(victim_id, m)
	else:
		_cancel()


func _select(victim_id: int) -> void:
	_selected = victim_id
	_wall.set_selected(victim_id)
	_highlight()


func _highlight() -> void:
	var targets := {}
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"place_victim" and bool(a.get("enabled", false)) \
				and int(a["params"].get("victim", -1)) == _selected:
			targets[int(a["params"]["machine"])] = _with_victim_pts(a.get("preview", {}))
	_floor.set_targets(targets)


## M7: punkty Próby ofiary (`trial_points_add` – Szczególny −15) do dymka celu: `p_survive` z preview już je ma,
## dymek pokazuje tylko skąd (`−15` + znak zawodu) – wartości z wpisu ofiary, nic tu nie liczymy.
func _with_victim_pts(preview: Dictionary) -> Dictionary:
	var v := _wall.victim_data(_selected)
	var pts := int(v.get("trial_points_add", 0))
	if pts == 0 or str(preview.get("family", "")) != "trial":
		return preview
	var out := preview.duplicate()
	out["victim_pts"] = pts
	out["victim_special"] = str(v.get("special", ""))
	return out


func _cancel() -> void:
	_selected = -1
	_sel_machine = -1
	_floor.set_selected_machine(-1)
	_wall.set_eligible({})
	_press_victim = -1
	_dragging = false
	_free_ghost()
	_wall.set_selected(-1)
	_floor.set_targets({})


func _place(victim_id: int, machine_id: int) -> void:
	var r := GameAPI.decide({"id": "place_victim", "params": {"victim": victim_id, "machine": machine_id}})
	_cancel()
	if not bool(r.get("ok", false)):
		_toast(machine_id, SurvivorBits.why({"why_disabled": str(r.get("reason", ""))}), &"icon_blood_none")


## Z12 (D208): klik Maszyny zaznacza ją (obrys) i pokazuje strzałki nad ofiarami, które do niej pasują (akcje
## `place_victim` z available_actions); potem klik ofiary = `place_victim`. Ponowny klik – odznacza. Gdy wcześniej
## zaznaczono ofiarę (stara kolejność / przeciąganie) – wkłada ją od razu. Szczegóły – podwójny klik (_open_detail).
func _on_machine_pressed(machine_id: int) -> void:
	_close_popup()
	if _selected >= 0:
		var v := _floor.view(machine_id)
		if v != null and v.highlighted:
			_place(_selected, machine_id)
			return
		_cancel()
	if _sel_machine == machine_id:
		_cancel()
		return
	_cancel()
	_sel_machine = machine_id
	_floor.set_selected_machine(machine_id)
	var ids := {}
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"place_victim" and bool(a.get("enabled", false)) \
				and int(a["params"].get("machine", -1)) == machine_id:
			ids[int(a["params"]["victim"])] = true
	_wall.set_eligible(ids)


## Z12 (D221): podwójny klik Maszyny – panel szczegółów wysuwany na środku nad Piwnicą, bez pauzy (piasek leci):
## statystyki (cykl, tempo, cykle, łup, szanse, premia), gniazda kryształu (`insert_crystal`), `DISMANTLE` (zwrot
## jak dotąd). Wysuwa się skokami z góry (MachinePopup.slide_in; „Ogranicz ruch” – od razu). Esc / klik obok zamyka.
func _open_detail(machine_id: int) -> void:
	_cancel()
	_open_popup(machine_id)
	if _popup == null:
		return
	_detail_id = machine_id
	_detail_t = 0.0
	_detail_sig = ""
	_popup.panel_mode = true
	_popup.close_requested.connect(_close_popup)
	_popup.setup(_floor.view(machine_id).machine, _action_for(&"dismantle", machine_id), _inserts_for(machine_id))
	_popup.place_center.call_deferred(Rect2(%Field.position, %Field.size))


func _tick_drag() -> void:
	if _press_victim < 0:
		return
	var mp := get_global_mouse_position()
	if not _dragging and mp.distance_to(_press_pos) >= DRAG_PX:
		_dragging = true
		_ghost = DAMNED.instantiate() as Damned
		_ghost.show_plaques = false
		_ghost.set_victim(_wall.victim_data(_press_victim))
		_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_overlay.add_child(_ghost)
		_ghost.propagate_call(&"set_mouse_filter", [Control.MOUSE_FILTER_IGNORE])
	if _ghost != null:
		_ghost.global_position = UiBits.snap(mp + Vector2(0, 54), 3)


func _free_ghost() -> void:
	if _ghost != null:
		_ghost.queue_free()
		_ghost = null


func _on_victim_placed(p: Dictionary) -> void:
	var vid := int(p.get("victim", -1))
	_floor.walk(_wall.victim_data(vid), _wall.victim_feet(vid), int(p.get("machine", -1)))


# --- wynik cyklu: klatka wyniku, łup (D270: zabójstwo = ikona `icon_kill`, bez plamy), wstrząs --------------

func _on_cycle_finished(p: Dictionary) -> void:
	var mid := int(p.get("machine", -1))
	var v := _floor.view(mid)
	if v == null:
		return
	var outcomes: Array = p.get("outcomes", [])
	v.show_hit()
	v.show_loot(outcomes)
	var died := false
	for o: Dictionary in outcomes:
		if str(o.get("outcome", "")) == "died":
			died = true
	_fly_loot(v, outcomes)
	if died:
		# M12: wstrząs i hit-stop robi ScreenFX (main.gd, ui.fx_triggers); własny wstrząs świata tylko bez niego
		# (sceny testowe bez main.tscn).
		if ScreenFX.instance == null and not Settings.reduce_motion and Settings.screen_shake:
			_shake_t = float(DB.balance.get_value("ui.hit_stop_s", 0.0))


func _tick_shake(delta: float) -> void:
	if _shake_t > 0.0:
		_shake_t -= delta
		var px := float(DB.balance.get_value("ui.hit_shake_px", 0))
		_world.position = _world_pos + Vector2(px if int(_shake_t * 60.0) % 2 == 0 else -px, 0)
		if _shake_t <= 0.0:
			_world.position = _world_pos


func _on_trial_resolved(p: Dictionary) -> void:
	var pct := roundi(float(p.get("p_survive", 0.0)) * 100.0)
	_toast(int(p.get("machine", -1)), "%d%%" % pct, &"icon_soul" if bool(p.get("survived", false)) else &"icon_blood")


## Dymek nad Maszyną (Próba `50%`, `+1 TROPHY`, `SURVIVOR → CHOIR`) na `ui.loot_pop_s`.
func _toast(machine_id: int, text: String, icon_id: StringName) -> void:
	var v := _floor.view(machine_id)
	if v == null:
		return
	var slot := 0
	for t in _toasts:
		if int(t["machine"]) == machine_id:
			slot = maxi(slot, int(t["slot"]) + 1)
	var p := UiBits.panel(&"PanelPull")
	var row := UiBits.hbox(4)
	row.add_child(UiAssets.sprite(icon_id, 2))  # v3 (G7 Kajdany): rozmiar jak dawny pixel art ×2
	row.add_child(UiBits.label(text, &"LabelDark"))
	p.add_child(row)
	_overlay.add_child(p)
	p.reset_size()
	var top := _overlay.get_global_transform().affine_inverse() * v.global_position
	p.position = Vector2(roundf(top.x + (MachineView.SIZE.x - p.size.x) * 0.5), top.y + TOAST_Y + slot * TOAST_STEP)
	_toasts.append({"node": p, "t": float(DB.balance.get_value("ui.loot_pop_s", 0.0)), "machine": machine_id,
		"slot": slot})


## Z09: łup cyklu (`outcomes[].blood/.souls` + kryształ) wylatuje znad Maszyny do licznika Krwi/Dusz w panelu.
## „Ogranicz ruch” – bez lotu (liczniki i tak się zmieniają). Wartości z payloadu – nic tu nie liczymy.
func _fly_loot(v: MachineView, outcomes: Array) -> void:
	if Settings.reduce_motion:
		return
	var res := %SidePanel.get_node_or_null("Resources") as ResourceRowJ4
	if res == null or not res.is_visible_in_tree():
		return
	var inv := _overlay.get_global_transform().affine_inverse()
	var from := inv * (v.global_position + Vector2(MachineView.SIZE.x * 0.5, 0))
	var sums := {"blood": 0, "souls": 0}
	for o: Dictionary in outcomes:  # wypłacone (`blood` / `souls`) + kryształ (`crystal_blood` / `crystal_souls`)
		for cur: String in sums:
			sums[cur] = int(sums[cur]) + int(o.get(cur, 0)) + int(o.get("crystal_" + cur, 0))
	var k := 0
	for cur: String in sums:
		if int(sums[cur]) <= 0:
			continue
		var row := UiBits.hbox(4)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(UiAssets.boxed(&"icon_blood" if cur == "blood" else &"icon_soul", Vector2(24, 24)))
		var l := UiBits.label("+%d" % int(sums[cur]), &"LabelTitle", Pal.BONE)
		l.add_theme_color_override(&"font_shadow_color", Pal.INK)
		l.add_theme_constant_override(&"shadow_offset_x", 2)
		l.add_theme_constant_override(&"shadow_offset_y", 2)
		row.add_child(l)
		_overlay.add_child(row)
		row.reset_size()
		var a := from + Vector2(-row.size.x * 0.5, -40 - k * 30)
		var to := inv * (res.blood_anchor() if cur == "blood" else res.souls_anchor())
		row.position = a.round()
		_flies.append({"node": row, "from": a, "to": to - row.size * 0.5, "i": 0, "t": 0.0})
		k += 1


func _tick_flies(delta: float) -> void:
	for f in _flies.duplicate():
		f["t"] = float(f["t"]) + delta
		if float(f["t"]) < FLY_STEP_S:
			continue
		f["t"] = 0.0
		f["i"] = int(f["i"]) + 1
		var n := f["node"] as Control
		if int(f["i"]) >= FLY_STEPS:
			n.queue_free()
			_flies.erase(f)
			continue
		n.position = (f["from"] as Vector2).lerp(f["to"], float(f["i"]) / FLY_STEPS).round()


func _tick_toasts(delta: float) -> void:
	for t in _toasts.duplicate():
		t["t"] = float(t["t"]) - delta
		if float(t["t"]) <= 0.0:
			(t["node"] as Node).queue_free()
			_toasts.erase(t)


### M7: TrophyPop `+1 TROPHY` (ikona, nazwa; specjalne `!`) nad Maszyną; pełna taca → dymek `TRAY FULL · … BURNT`.
func _on_trophy_added(p: Dictionary) -> void:
	var mid := int(p.get("machine", -1))
	var v := _floor.view(mid)
	if _tray_full_msg != "":
		_toast(mid, _tray_full_msg, &"icon_trophy")
		_tray_full_msg = ""
	if v == null:
		return
	var pop := TROPHY_POP.instantiate() as TrophyPop
	pop.set_trophy(p.get("trophy", {}))
	_overlay.add_child(pop)
	var top := _overlay.get_global_transform().affine_inverse() * v.global_position
	pop.position = Vector2(top.x + MachineView.SIZE.x + TROPHY_POP_GAP, top.y + TROPHY_POP_Y)
	_toasts.append({"node": pop, "t": TROPHY_POP_S, "machine": -1, "slot": 0})


## Efekt spalenia słownie: specjalne – TROPHY_<KIND>_EFFECT, zwykłe – piasek PO limicie zabójstw z payloadu
## (`sand_s`, ` · CAP` przy `sand_capped` – P-050 A, F9).
static func _burn_text(p: Dictionary) -> String:
	if bool(p.get("special", false)):
		return TrophyBits.effect_of({"kind": str(p.get("kind", ""))}, p)
	if TrophyBits.has_sand(p):
		return TrophyBits.sand_text(p)
	return "+" + TextFmt.fmt(DB.balance.get_value("trophies.burn_sand_s", 0), "mmss")


# M3: `+n` Blizny przy źródle (nad Maszyną z payloadu albo przy klepsydrze) – ScarPop, bez licznika w HUD.
func _on_scar_found(p: Dictionary) -> void:
	var pop := SCAR_POP.instantiate() as ScarPop
	pop.amount = int(p.get("amount", 1))
	_overlay.add_child(pop)
	var v := _floor.view(int(p.get("machine", -1)))
	if v != null:
		var top := _overlay.get_global_transform().affine_inverse() * v.global_position
		pop.position = Vector2(roundf(top.x + MachineView.SIZE.x * 0.5 - 30), top.y + TOAST_Y)
	else:
		pop.position = _overlay.get_global_transform().affine_inverse() * SCAR_POP_AT


# --- pasek ogólnych perków (17.12.2026, zamiast Ręki) -------------------------------------------------------------

## Pasek na dole pola; dymek demona (v4) nad nim, gdy pasek nie zjeżdża (PERK_STRIP_DIP).
func _place_perk_strip() -> void:
	var bottom := $BottomLayer as Control
	_perk_strip.place(bottom.size.x - SidePanelJ4.frame_width())
	var top := _perk_strip.top_y()
	if not PERK_STRIP_DIP and top > 0.0:
		_demon_bar.v4_bottom = top - DEMON_ABOVE_STRIP
		_demon_bar.v4_center_x = roundf((bottom.size.x - SidePanelJ4.frame_width()) * 0.5)

## Płytki perków: perki Blizn (`Meta.perks_owned` → PerkDef) i noszone Kajdany (`run.years_state.shackles`); pusto →
## zestaw demonstracyjny. Pasek tylko na samej Piwnicy (nakładki pola sięgają dołu); dymek demona stoi nad nim.
func _sync_perks(snap: Dictionary) -> void:
	_perk_strip.visible = _rooms.is_empty() and _envelope == null
	_perk_strip.dip(PERK_STRIP_DIP and _demon_bar.visible and _demon_bar.speaking())
	var shackles: Array = (snap.get("years_state", {}) as Dictionary).get("shackles", [])
	var sig := str(Meta.perks_owned) + JSON.stringify(shackles) + TranslationServer.get_locale()
	if sig == _perk_sig:
		return
	_perk_sig = sig
	var items: Array = []
	for pid: StringName in Meta.perks_owned:
		var d := DB.perk(pid)
		if d != null and str(d.get(&"icon_id")) != "":
			items.append(PerkStrip.perk_item(d))
	for sh: Variant in shackles:
		if sh is Dictionary:
			items.append(PerkStrip.shackle_item(sh))
	_perk_strip.set_items(items if not items.is_empty() else PerkStrip.demo_items())


## E3: rama Zaplecza (RoomFrameV3, `top_level`) ma własny dolny pas z demonem i przykrywa Piwnicę. Gdy widoczna:
## pasek demona Piwnicy wyciszony i schowany (jeden dymek, jedne blipy), Ręka zamknięta (jej nakładka byłaby pod ramą),
## LAST CHANCE i przyciski ofert wyniesione nad ramę (`top_level`, prawy dolny róg pola treści ramy); toasty Lat
## też nad ramą (`_years_toast`). Oferta schematu i stół Koperty są na TopLayer – rama wtedy sama się chowa.
func _sync_room_frame() -> void:
	var shown := false
	for r: Dictionary in _rooms:
		var f: Variant = r.get("frame", null)
		if f != null and is_instance_valid(f) and (f as CanvasItem).is_visible_in_tree():
			shown = true
			break
	# v4 (Z05): pole do dołu ekranu – nakładka pola (Lada, Chór…) ma własnego demona; dymek Piwnicy pod nią schowany
	var rooms := not _rooms.is_empty()
	if not shown and _demon_bar.visible == rooms:
		_demon_bar.visible = not rooms
		_demon_bar.muted = rooms
	if shown == _room_frame_shown:
		return
	_room_frame_shown = shown
	_demon_bar.muted = shown
	_demon_bar.visible = not shown
	var slot := %OfferSlot as Control
	slot.top_level = shown
	var ex := Vector2(0, ScreenFit.extra(self).y)  # Z01: rama Zaplecza (top_level) ma dolny pas przy dole ekranu
	slot.position = OFFER_SLOT_IN_ROOM + ex if shown else OFFER_SLOT_AT
	var lc := $PlayField/LastChance as Control
	lc.top_level = shown
	if shown:
		lc.position = LAST_CHANCE_IN_ROOM + ex
	else:
		lc.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		lc.offset_left = -490.0
		lc.offset_top = -230.0
		lc.offset_right = -50.0
		lc.offset_bottom = -144.0


# --- dymek Maszyny ------------------------------------------------------------------------------------------------

func _open_popup(machine_id: int) -> void:
	_close_popup()
	var v := _floor.view(machine_id)
	if v == null:
		return
	var dis: Dictionary = {}
	var inserts: Array = []
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"dismantle" and int(a["params"].get("machine", -1)) == machine_id:
			dis = a
		elif a["id"] == &"insert_crystal" and int(a["params"].get("machine", -1)) == machine_id:
			inserts.append(a)
	_popup = POPUP.instantiate() as MachinePopup
	_overlay.add_child(_popup)
	_popup.setup(v.machine, dis, inserts)
	_popup.dismantle_requested.connect(_on_dismantle)
	_popup.insert_requested.connect(func(mid: int, c: String) -> void:
		GameAPI.decide({"id": "insert_crystal", "params": {"machine": mid, "crystal": c}})
		if _detail_id >= 0:  # Z12: panel szczegółów zostaje – odświeżenie gniazda
			_detail_sig = ""
			_detail_t = 1.0
		else:
			_close_popup())
	var inv := _overlay.get_global_transform().affine_inverse()
	var r := Rect2(inv * v.global_position, MachineView.SIZE)
	_popup.place_near.call_deferred(r, Rect2(%Field.position, %Field.size))


## Z12: panel szczegółów odświeża liczby co 0,5 s (cykle, ostatni łup, szanse); Maszyna rozebrana – zamyka.
func _tick_detail(delta: float) -> void:
	if _popup == null or _detail_id < 0:
		return
	_detail_t += delta
	if _detail_t < 0.5:
		return
	_detail_t = 0.0
	var v := _floor.view(_detail_id)
	if v == null:
		_close_popup()
		return
	var m: Dictionary = v.machine.duplicate()
	for k: String in ["progress", "work_left_ticks", "cooldown_left_ticks", "idle_ticks", "series_wait_left_s",
			"stalled_s", "idle_long", "pull"]:
		m.erase(k)
	var dis := _action_for(&"dismantle", _detail_id)
	var ins := _inserts_for(_detail_id)
	var sig := JSON.stringify([m, dis.get("enabled", false), ins.size(), TranslationServer.get_locale()])
	if sig == _detail_sig:
		return
	_detail_sig = sig
	_popup.setup(v.machine, dis, ins)


func _action_for(id: StringName, machine_id: int) -> Dictionary:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == id and int(a["params"].get("machine", -1)) == machine_id:
			return a
	return {}


func _inserts_for(machine_id: int) -> Array:
	var out: Array = []
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"insert_crystal" and int(a["params"].get("machine", -1)) == machine_id:
			out.append(a)
	return out


func _close_popup() -> void:
	_detail_id = -1
	if _popup != null:
		_popup.queue_free()
		_popup = null
	if _helper_popup != null:
		_helper_popup.queue_free()
		_helper_popup = null


## M6: dymek pomocnika obok HelperView (akcje helper_assign / unassign / dismiss z available_actions).
func _open_helper_popup(helper_id: int) -> void:
	_close_popup()
	var hv := _floor.helper_view(helper_id)
	if hv == null:
		return
	_helper_popup = HelperPopup.new()
	_overlay.add_child(_helper_popup)
	_helper_popup.setup(hv.helper, SurvivorBits.actions())
	_helper_popup.closed.connect(_close_popup)
	var inv := _overlay.get_global_transform().affine_inverse()
	_helper_popup.place_near.call_deferred(Rect2(inv * hv.global_position, HelperView.SIZE),
		Rect2(%Field.position, %Field.size))


func _on_dismantle(machine_id: int) -> void:
	GameAPI.decide({"id": "dismantle", "params": {"machine": machine_id}})
	_close_popup()


# --- ekran Budowy -------------------------------------------------------------------------------------------------

func _on_screen_opened(p: Dictionary) -> void:
	var sid := str(p.get("id", ""))
	if YEARS_SCREENS.has(sid):
		_open_years_screen(sid)
		return
	if sid == "envelope":
		_open_envelope()
		return
	if ROOM_SCREENS.has(sid) or SCHEM_SCREENS.has(sid):
		_open_room_screen(sid, {"schematic": str(p["schematic"])} if p.has("schematic") else {})
		return
	if sid != "build":
		return
	_close_build()
	_cancel()
	_close_popup()
	_build = BUILD.instantiate() as BuildScreen
	_build.setup({"machine": str(p.get("machine", ""))})
	_build.close_requested.connect(func() -> void: GameAPI.decide({"id": "close_screen"}))
	_build_layer.add_child(_build)


func _on_screen_closed(p: Dictionary) -> void:
	var sid := str(p.get("id", ""))
	if YEARS_SCREENS.has(sid):
		_close_years_screen(sid)
		return
	if sid == "envelope":
		_close_envelope()
		return
	if sid == "build":
		_close_build()
		return
	for i in range(_rooms.size() - 1, -1, -1):
		if str(_rooms[i]["id"]) == sid:
			(_rooms[i]["node"] as Node).queue_free()
			_rooms.remove_at(i)
			break
	if not _rooms.is_empty():
		(_rooms.back()["node"] as CanvasItem).visible = true


## Nakładka M4 na szczycie stosu; poprzednia (np. mapa pod Kaplicą) ukryta, Złomowisko-stub nad mapą.
func _open_room_screen(sid: String, args: Dictionary = {}) -> void:
	_cancel()
	_close_popup()
	var path: String = ROOM_SCREENS.get(sid, SCHEM_SCREENS.get(sid, ""))
	var node := (load(path) as PackedScene).instantiate() as Control
	if node.has_method(&"setup"):
		node.call(&"setup", {"room": sid}.merged(args))  # drafting: + schematic z screen_opened
	if node.has_signal(&"close_requested"):
		node.connect(&"close_requested", func() -> void: GameAPI.decide({"id": "close_screen"}))
	if not _rooms.is_empty() and sid != "scrapyard":
		(_rooms.back()["node"] as CanvasItem).visible = false
	var parent := _room_layer
	if sid == "drafting" or sid == "upgrade_tree":
		parent = _top_layer
	elif sid == "offer":
		parent = _top_layer  # v3 (D188): oferta pełnoekranowa – nad ramą Zaplecza (rama chowa się przy TopLayer)
	parent.add_child(node)
	var frames := node.find_children("*", "RoomFrameV3", true, false)
	_rooms.append({"id": sid, "node": node, "frame": frames[0] if not frames.is_empty() else null})


## M9: nakładka Lat na TopLayer (nad Ladą i innymi nakładkami). Wybór Kajdan – w ramie pola gry (współrzędne
## PlayField, jak oferta schematu); Scena i koniec gry – współrzędne ekranu. Ekrany czytają stan same (`live`);
## koniec gry dostaje payload `game_won`.
func _open_years_screen(sid: String) -> void:
	_cancel()
	_close_popup()
	_close_years_screen(sid)
	var node := (load(YEARS_SCREENS[sid]) as PackedScene).instantiate() as Control
	node.call(&"setup", _game_won if sid == "game_end" else {})
	if sid == "shackle_pick":  # nad każdą nakładką pola (np. Lada – Danina może przekroczyć próg), w ramie pola
		var hold := Control.new()
		hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hold.position = _play.position
		hold.size = _play.size
		hold.add_child(node)
		_top_layer.add_child(hold)
		_years_screens[sid] = hold
		return
	_top_layer.add_child(node)
	_years_screens[sid] = node


func _close_years_screen(sid: String) -> void:
	var n: Node = _years_screens.get(sid, null)
	if n != null:
		n.queue_free()
	_years_screens.erase(sid)


## Toast Lat pod tablicą stanu (PanelPull: ikona + tekst); `anim` – taśma Animatora zamiast ikony (jednorazowo).
func _years_toast(text: String, icon_id: StringName, anim := &"") -> void:
	var pnl := UiBits.panel(&"PanelPull")
	var row := UiBits.hbox(8)
	var ic := UiAssets.sprite(icon_id, 2)  # v3: rozmiar jak dawny pixel art ×2
	var hold := Control.new()
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold.custom_minimum_size = ic.custom_minimum_size
	hold.add_child(ic)
	row.add_child(hold)
	row.add_child(UiBits.label(text, &"LabelDark"))
	pnl.add_child(row)
	_overlay.add_child(pnl)
	pnl.reset_size()
	pnl.position = Vector2(roundf((_play.size.x - pnl.size.x) * 0.5), YEARS_TOAST_Y)
	if _room_frame_shown:  # E3: nad ramą Zaplecza, środek ekranu
		pnl.top_level = true
		pnl.position = Vector2(roundf((get_viewport_rect().size.x - pnl.size.x) * 0.5), YEARS_TOAST_ROOM_Y)
	if anim != &"":
		var a := ShackleBits.oneshot(hold, anim, Vector2.ZERO, 2, func() -> void: ic.visible = true)
		if a != null:
			ic.visible = false
	_toasts.append({"node": pnl, "t": YEARS_TOAST_S, "machine": -1, "slot": 0})


## M8: stół Koperty (pełny ekran, TopLayer) – otwiera go akcja `buy_envelope` / `open_offer` (`screen_opened`).
func _open_envelope() -> void:
	_cancel()
	_close_popup()
	_close_envelope()
	_envelope = (load(ENVELOPE_SCREEN) as PackedScene).instantiate() as Control
	_top_layer.add_child(_envelope)


func _close_envelope() -> void:
	if _envelope != null:
		_envelope.queue_free()
		_envelope = null


func _close_rooms() -> void:
	for r in _rooms:
		(r["node"] as Node).queue_free()
	_rooms.clear()


func _close_build() -> void:
	if _build != null:
		_build.queue_free()
		_build = null


## M12: cel wstrząsu ScreenFX = CanvasLayer z ekranami (całe piksele, max 2 px; off przy reduce_motion / shake off).
func _bind_screen_fx() -> void:
	if ScreenFX.instance == null:
		return
	var n: Node = get_parent()
	while n != null and not (n is CanvasLayer):
		n = n.get_parent()
	if n != null:
		ScreenFX.instance.target = n


func _on_life_started(_p: Dictionary) -> void:
	_close_build()  # Q-043 p. 8: nowe życie czyści stos ekranów bez screen_closed
	_close_rooms()
	_close_envelope()
	for sid: String in _years_screens.keys():
		_close_years_screen(sid)
	_close_popup()
	_cancel()
	for t in _toasts:
		(t["node"] as Node).queue_free()
	_toasts.clear()
	for f in _flies:
		(f["node"] as Node).queue_free()
	_flies.clear()


## M10: `M` – THE MACHINE: otwarte drzewko na szczycie → `close_screen`, inaczej `open_upgrade_tree` (gdy akcja
## dostępna – inny ekran na wierzchu blokuje).
func _toggle_machine() -> void:
	if not _rooms.is_empty() and str(_rooms.back()["id"]) == "upgrade_tree":
		GameAPI.decide({"id": "close_screen"})
		return
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"open_upgrade_tree" and bool(a.get("enabled", false)):
			GameAPI.decide({"id": "open_upgrade_tree"})
			return


# --- anulowanie ---------------------------------------------------------------------------------------------------

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
		var b := (e as InputEventMouseButton).button_index
		if b == MOUSE_BUTTON_LEFT or b == MOUSE_BUTTON_RIGHT:
			_cancel()
			_close_popup()


## Z14: `Tab` przełącza Piwnica / Zaplecze – mapa Zaplecza na szczycie stosu → `close_screen`, sama Piwnica →
## `open_backroom` (gdy akcja dostępna). Inne ekrany (Lada, Koperta, nakładki Lat…) – bez reakcji.
## Akcja InputMap `toggle_backroom` (Tab – Q-281). W `_input` (przed GUI): Tab to też `ui_focus_next`, więc gdy
## fokus ma przycisk (np. PlaqueButton), GUI zjadłoby zdarzenie – obsługujemy je tutaj (recenzja 13.11).
func _input(e: InputEvent) -> void:
	if not e.is_action_pressed(&"toggle_backroom") or e.is_echo() or not is_visible_in_tree():
		return
	if not Run.is_alive or _envelope != null or not _years_screens.is_empty() or _build != null:
		return
	if not _rooms.is_empty():
		if str(_rooms.back()["id"]) == "backroom":
			GameAPI.decide({"id": "close_screen"})
			get_viewport().set_input_as_handled()
		return
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"open_backroom" and bool(a.get("enabled", false)):
			GameAPI.decide({"id": "open_backroom"})
			get_viewport().set_input_as_handled()
			return


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and (e as InputEventKey).pressed and not (e as InputEventKey).echo \
			and (e as InputEventKey).keycode == KEY_M:
		_toggle_machine()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed \
			and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
		_cancel()
		_close_popup()
	elif e.is_action_pressed(&"ui_cancel"):
		var top: Node = _rooms.back()["node"] if not _rooms.is_empty() else null
		if _envelope != null or not _years_screens.is_empty():
			pass  # stół Koperty i nakładki Lat zamyka tylko ich własny wybór (bez `close_screen`)
		elif top is BackroomScreen and (top as BackroomScreen).has_popup():
			(top as BackroomScreen).close_key_popup()
		elif top != null and top.has_method(&"has_popup") and bool(top.call(&"has_popup")):
			top.call(&"close_popup")  # M6: wybór klasy w Chórze / Alembiku / na Progu
		elif _build != null or not _rooms.is_empty():
			GameAPI.decide({"id": "close_screen"})
		elif _popup != null or _helper_popup != null:
			_close_popup()
		elif _selected >= 0:
			_cancel()
		else:
			return
		get_viewport().set_input_as_handled()
