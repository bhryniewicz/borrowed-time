# Piwnica 1920×1080 (M1: rama, tablica, prawy panel HUD, dymek demona, LAST CHANCE; M2: ściana z Zsypem
# i pierścieniami, posadzka z Maszynami, gra ręczna, plamy). Spec: docs/grafika/ekrany/cellar.md,
# makieta ScreenCellar.html (v4, wariant D – system designu, D56).
# Klik Maszyny zaznacza ją (obrys; stan UI), podwójny otwiera PANEL MASZYNY; Esc / PPM / klik w posadzkę odznacza.
# Maszyny (22.12.2026, decyzja autora): stary Warsztat (BuildScreen) usunięty – wejście tylko zębatką w prawym panelu
# (zakładka MASZYNY, PanelTabs). Akcja `open_build` logiki nie ma własnego ekranu → `_redirect_build`.
# M6: pomocnicy na posadzce; klik pomocnika → HelperPopup
# (Esc / klik obok zamyka).
# 22.12.2026: Koperty, karty, Ręka, Drobny Druk i samouczek usunięte z gry.
# M9: Wybór Kajdan (`shackle_pick` po ustalonej fali) – okno na polu gry. Ocalony z automatu bez wolnej opcji
# (`reels_spun.survivor_routed` = "souls") → toast „+n DUSZ” po pokazie wygranej.
# v3 J4 (09.11.2026, pakiety J4-F + J4-P; wzorzec `Screens/cellar-j4/*`): rama pola cienka z nitami (0,0) 1532×968,
# świat we wnętrzu (8,8) 1520×952 (skala tła WORLD_K = 1520 / 1425), tablica 424×48, NEXT WAVE w rogu pola,
# prawy panel SidePanelJ4 (1548…1920). Napis PAUZA na polu usunięty 24.12.2026 – pauzę widać tylko jako menu.
# 17.12.2026 (decyzja autora): na dole pola rząd kamiennych płytek ogólnych perków (PerkStrip: perki Blizn +
# Kajdany). 24.12.2026 (autor): bez perków pasek jest pusty – zostaje sama teczka przedmiotów (GearFolder).
# Piwnica v4 (przegląd 13.11 – Z05, Z06, Z10, Z14, Z22; Z07/Z09 – UI; D222, makieta ScreenCellar-v4 1:1): pole gry
# do dołu ekranu (0,0) 1532×1080 w ramie 4 px `ink`, bez dolnego paska, schodów `LEVEL 2` i tablicy strefy; tło świata
# `cellar_floor_v4` (skala świata ≈ 1 – pokrycie pola); słup 32 px z łańcuchem (J4Beam, x 1532) i panel-ściana 356 px;
# bez demona i jego dymków (autor 23.12.2026).
# Deszcz monet (25.12.2026): zabity stwór z premią (`enemy_killed.bounty`) – dymek „+N” z monetą nad nim, potem lot do
# licznika w panelu (przy „Ogranicz ruch” sam dymek).
# 22.12.2026 (decyzja autora): Zaplecze, Lombard, Klucze i Warsztat usunięte (z nakładkami pola).
# Komponenty same czytają stan (Run.snapshot(), Hourglass, Settings) i słuchają EventBus; nic tu nie liczy reguł.
extends Control

## v4 (Z05): tło świata = `cellar_floor_v4` 1548×1080 px pliku (× display_scale w układzie świata), lewy górny róg
## tła w ekranie (0,0) jak w makiecie – FieldClip leży w (FIELD_IN, FIELD_IN) pola, stąd przesunięcie.
## Układ paska ogólnych perków (17.12): `&"bottom"` – rząd na dole pola, `&"side"` – kolumna przy prawej krawędzi
## pola (obok automatu). Przełącznik do porównania wersji – zmiana tej stałej wystarcza.
const PERK_STRIP_LAYOUT := &"bottom"
## 18.12.2026 (decyzja autora: perki na dole HUD-u – wersja docelowa): pasek stoi zawsze (bez perków – pusty).
const WORLD_BG := Vector2(1548, 1080)
const FIELD_IN := 4.0
## Poprawka autora 19.11: lewy brzeg ramy panelu (od chipów w dół) jest przezroczysty – tło świata sięga tyle px
## pod panel (FieldClip szerszy od pola; skala świata liczona bez tego zapasu, mysz i układ pola bez zmian).
const UNDER_PANEL := 32.0
## M9: wybór Kajdan – okno na polu gry
const SHACKLE_SCREEN := "shackle_pick"
const SHACKLE_SCENE := "res://scenes/screens/shackles/shackle_pick.tscn"
const FIELD_TOAST_Y := 80  # toast pola (PlayField), wyśrodkowany
const FIELD_TOAST_S := 3.0
const PLAY_H := 1080.0  # Z01/Z05: wysokość PlayField w projekcie 1920×1080 (pole do dołu; rośnie przy wyższym ekranie)
## Premia za stwora: dymek stoi FLY_HOLD_S, potem leci do licznika – kroki całymi pikselami
const FLY_HOLD_S := 0.45
const FLY_STEPS := 8
const FLY_STEP_S := 0.05
const SPELL_FX := preload("res://scripts/ui/j4/spell_fx/_hub.gd")  # efekty zaklęć automatu bitewnego (25.12)
const ABILITY_FX := preload("res://scripts/ui/trap_abilities/_hub.gd")  # umiejętności pułapek (25.12)
const BOSS_FX := preload("res://scripts/ui/boss_fx/_hub.gd")  # umiejętności bossów (28.12)
const TRANSITIONS := preload("res://scripts/ui/transitions/_hub.gd")  # przejścia sal i pięter, tło piętra (25.12)
const CLOCK_START := preload("res://scripts/ui/clock_start.gd")  # czas piętra: środek pola → licznik (27.12)
const BOSS_CARD := preload("res://scripts/ui/boss_card.gd")
const SUSPICION := preload("res://scripts/ui/side_deal/side_deal_hud.gd")  # Podejrzenie (umowy na boku)
const NESTS := preload("res://scripts/ui/nests/_hub.gd")  # gniazda i wskazywanie miejsca pod Maszynę (27.12)
const ROADS := preload("res://scripts/ui/roads/_hub.gd")  # drogi, wyrwy i zapowiedź fali przy wejściach (27.12)
const TIME_LOSS := preload("res://scripts/ui/time_loss_fx.gd")  # zabrany czas leci do licznika (27.12)
const SCAR_POP := preload("res://scenes/ui/components/scar_pop.tscn")
const SCAR_POP_AT := Vector2(1640, 40)  # bez Maszyny: przy klepsydrze w prawym panelu (B4: bez licznika w HUD)
const POP_Y := -64  # `+n` Blizny nad Maszyną

@onready var _play: Control = $PlayField
@onready var _world: Control = %World
@onready var _floor: FloorView = %Floor
@onready var _wall: WallView = %Wall
@onready var _overlay: Control = %Overlay

var _trap_fx: TrapFx
var _ability_fx: Control  # ABILITY_FX
var _boss_fx: Control  # BOSS_FX
var _roads := ROADS.new()
var _nests := NESTS.new()
var _sel_machine := -1  # zaznaczona Maszyna (obrys)
var _toasts: Array[Dictionary] = []  # {node, t}
var _top_layer: Control  # ekrany pełnoekranowe nad prawym panelem (wybór Kajdan)
var _helper_popup: HelperPopup = null  # M6
var _phase_hud: PhaseHud  # pętla piętra: licznik fal, boss, start fali, „Co dalej?”
var _board: ReelWinBoard
var _credit_offer: CreditHourOffer  # weksel na ścianie (Godzina na kredyt, 22.12.2026)
var _perk_strip: PerkStrip
var _gear: GearFolder  # teczka przedmiotów z lewej strony paska perków
var _suspicion := SUSPICION.new()
var _perk_sig := ""
var _shackle_pick: Control = null  # M9: okno wyboru Kajdan
var _visit: ControllerVisitFlow  # Wizyta kontrolera: wejście i kartki na cały ekran
var _routed_souls := 0  # Dusze za Ocalonych bez wolnej opcji – toast po pokazie wygranej
var _pay: PhasePaySlip  # pętla piętra: zapłata za falę
var _flies: Array[Dictionary] = []  # premie za stwory: {node, from, to, i, t}


func _ready() -> void:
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
	_board = board
	add_child(UiTip.new())  # dymki silnika: wygląd druków, nie zasłaniają wskazanego elementu
	_credit_offer = CreditHourOffer.new()
	_play.add_child(_credit_offer)
	_play.move_child(_credit_offer, _overlay.get_index())  # pod dymkami i nakładkami pola
	var floor_sign := FloorSign.attach(_play)  # podpis lokacji przy wejściu na piętro
	_play.move_child(floor_sign, _overlay.get_index())
	_phase_hud = PhaseHud.new()
	_phase_hud.sign_view = floor_sign
	_play.add_child(_phase_hud)
	_play.move_child(_phase_hud, _credit_offer.get_index())  # nad światem, pod kwitem oferty, sztandarem i dymkami
	_pay = PhasePaySlip.new()
	_pay.hud = _phase_hud
	_phase_hud.pay = _pay
	_pay.res = %SidePanel.get_node_or_null("Resources") as ResourceRowJ4
	_overlay.add_child(_pay)
	_perk_strip = PerkStrip.new()
	_perk_strip.layout = PERK_STRIP_LAYOUT
	var bottom := $BottomLayer as Control
	bottom.add_child(_perk_strip)
	bottom.move_child(_perk_strip, 0)
	_gear = GearFolder.new()
	_gear.host = _top_layer
	bottom.add_child(_gear)
	bottom.add_child(_suspicion)
	_place_perk_strip()
	bottom.resized.connect(_place_perk_strip)
	MachineSummonFx.attach(_world, _floor)  # 18.12: promień przywołania kupionej Maszyny (nad ścianą)
	_trap_fx = TrapFx.attach(_world, _floor, _wall)  # 25.12: pioruny, wiązki i znaki pułapek na stworach
	_ability_fx = ABILITY_FX.attach(_world, _floor, _wall)
	_boss_fx = BOSS_FX.attach(_world, _floor, _wall, _phase_hud)
	SPELL_FX.attach(self, _phase_hud, %SidePanel, %SidePanel, _floor, _wall)
	add_child(_roads)
	_roads.setup(_play, _world, _floor, _phase_hud)
	add_child(_nests)
	_nests.setup(_world, _floor, _top_layer, (%SidePanel as SidePanelJ4).tabs())
	var clock := CLOCK_START.new()  # pod planszą piętra
	_top_layer.add_child(clock)
	clock.setup(_play, %SidePanel.get_node(^"HourglassNiche") as HourglassNiche)
	var loss := TIME_LOSS.new()
	_top_layer.add_child(loss)
	_top_layer.move_child(loss, 0)
	loss.setup(_wall, %SidePanel.get_node(^"HourglassNiche") as HourglassNiche)
	var moves := TRANSITIONS.new()
	add_child(moves)
	moves.setup($PlayField/FieldClip as Control, FIELD_IN, UNDER_PANEL, _top_layer, _phase_hud)
	clock.busy = func() -> bool:
		return moves.title.active() or moves.lift.active() or SceneTransition3D.covering(get_tree())
	BOSS_CARD.attach(_top_layer, _phase_hud.hold)  # plansza przed salą bossa kończącego piętro (26.12)
	_floor.helper_pressed.connect(_open_helper_popup)
	_floor.machine_pressed.connect(_on_machine_pressed)
	_floor.machine_double_pressed.connect(_open_detail)
	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.scar_found.connect(_on_scar_found)
	EventBus.screen_opened.connect(_on_screen_opened)
	EventBus.screen_closed.connect(_on_screen_closed)
	EventBus.life_started.connect(_on_life_started)
	EventBus.run_loaded.connect(_on_life_started)  # M12 CONTINUE: systemy są nowe – czyścimy nakładki jak przy starcie
	_bind_screen_fx()
	EventBus.reels_spun.connect(_on_reels_spun)
	var reels := (%SidePanel as SidePanelJ4).reels()
	if reels != null:
		reels.play_finished.connect(_on_reels_finished)
	_visit = ControllerVisitFlow.new()
	_visit.grid = reels
	add_child(_visit)


## Z01/Z05: skala świata = pokrycie całego pola (z ramą) tłem v4 (WORLD_BG × display_scale w układzie świata);
## w 1920×1080 ≈ 0,994 (makieta v4 1:1); wyższy ekran (16:10) – skala z wysokości, prawy brzeg tła przycina FieldClip.
func _fit_world() -> void:
	var clip := ($PlayField/FieldClip as Control).size - Vector2(UNDER_PANEL, 0)
	var bg := WORLD_BG * UiAssets.display_scale(&"cellar_floor_v4")
	var k := maxf((clip.x + FIELD_IN) / bg.x, (clip.y + 2.0 * FIELD_IN) / bg.y)
	_world.scale = Vector2(k, k)
	_world.position = (-Vector2(FIELD_IN, FIELD_IN) - FloorView.bg_origin() * k).round()


func _process(delta: float) -> void:
	if not Run.is_alive:
		_phase_hud.sync({}, delta)
		_roads.sync({}, delta)
	else:
		var snap := SurvivorBits.state()  # = Run.snapshot()
		_phase_hud.sync(snap, delta)
		_board.position.y = _phase_hud.top_keep()
		_floor.sync(snap.get("floor", {}), snap.get("machines", []), delta)
		_nests.mode.keep_clear = _roads.boards()
		_nests.sync(snap, delta)
		_roads.planning = _nests.mode.active()
		_roads.sync(snap, delta)
		_wall.sync(snap.get("chute", {}), delta)
		_trap_fx.sync(snap)
		_ability_fx.sync(snap)
		_boss_fx.sync(snap, delta)
		_sync_attackers((snap.get("phase", {}) as Dictionary).get("attackers", []))
		_sync_perks(snap)
		_credit_offer.sync(snap.get("credit", {}))
		_suspicion.sync(snap.get("side_deals", {}), delta)
	_tick_toasts(delta)
	_tick_flies(delta)


## Stwory bijące Maszyny (`run.phase.attackers`, `effect` = break): każdy zamachuje się w stronę swojej. Pozostałe
## działania to pojedyncze gesty ze zdarzeń (WallView).
func _sync_attackers(list: Array) -> void:
	var at := {}
	for a: Dictionary in list:
		var v := _floor.view(int(a["machine"]))
		if v != null and str(a.get("effect", "break")) == "break":
			at[int(a["victim"])] = (v.get_global_transform() * (MachineView.SIZE * 0.5)).x
	_wall.set_attackers(at)


# --- zaznaczenie Maszyny ------------------------------------------------------------------------------------------

func _cancel() -> void:
	_sel_machine = -1
	_floor.set_selected_machine(-1)


## Klik zaznacza Maszynę (obrys), ponowny odznacza.
func _on_machine_pressed(machine_id: int) -> void:
	_close_popup()
	_sel_machine = -1 if _sel_machine == machine_id else machine_id
	_floor.set_selected_machine(_sel_machine)


## Podwójny klik Maszyny (23.12.2026): PANEL MASZYNY w zakładce MASZYNY, bez pauzy (piasek leci). Zakładki zajęte
## (wybór w automacie, inny ekran) – tylko dźwięk odmowy. W walce (automat bitewny zasłania zakładki) – nic.
func _open_detail(machine_id: int) -> void:
	_cancel()
	_close_popup()
	if BattleReelSystem.active():
		return
	var v := _floor.view(machine_id)
	var tabs := (%SidePanel as SidePanelJ4).tabs()
	if v == null or tabs == null:
		return
	if PanelTabs.blocked() != "":
		AudioHub.play("ui_error")
		return
	tabs.open(&"machines", {"machine": str(v.machine.get("def", "")), "inst": machine_id})


# --- premia za zabite stwory ----------------------------------------------------------------------------------------

## Stwór stoi jeszcze na pierścieniu (Piwnica zdejmie go przy następnym `sync`) – stąd miejsce dymku. Zabity zaklęciem
## – dymek, gdy bębny staną.
func _on_enemy_killed(p: Dictionary) -> void:
	var n := int(p.get("bounty", 0))
	var box := _wall.victim_box(int(p.get("victim", -1)))
	if n <= 0 or not box.has_area():
		return
	var head := _wall.get_global_transform() * Vector2(box.get_center().x, box.position.y)
	var f := _pop_bounty.bind(n, str(Run.battle.bounty.currency), head)
	if not _phase_hud.hold.defer(f):
		f.call()


func _pop_bounty(n: int, cur: String, head: Vector2) -> void:
	var inv := _overlay.get_global_transform().affine_inverse()
	var row := PhasePaySlip.amount(cur, n)
	row.name = "BountyPop"
	_overlay.add_child(row)
	row.reset_size()
	row.position = (inv * head - Vector2(row.size.x * 0.5, row.size.y)).round()
	var res := %SidePanel.get_node_or_null("Resources") as ResourceRowJ4
	if Settings.reduce_motion or res == null or not res.is_visible_in_tree():
		_toasts.append({"node": row, "t": float(DB.balance.get_value("ui.loot_pop_s", 0.0))})
		return
	_flies.append({"node": row, "from": row.position, "to": inv * res.anchor(cur) - row.size * 0.5, "i": 0,
		"t": -FLY_HOLD_S})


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


# M3: `+n` Blizny przy źródle (nad Maszyną z payloadu albo przy klepsydrze) – ScarPop, bez licznika w HUD.
func _on_scar_found(p: Dictionary) -> void:
	var pop := SCAR_POP.instantiate() as ScarPop
	pop.amount = int(p.get("amount", 1))
	_overlay.add_child(pop)
	var v := _floor.view(int(p.get("machine", -1)))
	if v != null:
		var top := _overlay.get_global_transform().affine_inverse() * v.global_position
		pop.position = Vector2(roundf(top.x + MachineView.SIZE.x * 0.5 - 30), top.y + POP_Y)
	else:
		pop.position = _overlay.get_global_transform().affine_inverse() * SCAR_POP_AT


# --- pasek ogólnych perków (17.12.2026, zamiast Ręki) -------------------------------------------------------------

## Pasek na dole pola, wyśrodkowany w polu gry, ale nie na teczce.
func _place_perk_strip() -> void:
	var bottom := $BottomLayer as Control
	var w := bottom.size.x - SidePanelJ4.frame_width()
	_perk_strip.place(w, GearFolder.KEEP, GearFolder.KEEP_MIN)


## Płytki perków: perki biegu (`run.perks` → PerkDef) i noszone Kajdany (`run.years_state.shackles`); pusto – nic.
## Pasek tylko na samej Piwnicy (nakładki pola sięgają dołu).
func _sync_perks(snap: Dictionary) -> void:
	var shackles: Array = (snap.get("years_state", {}) as Dictionary).get("shackles", [])
	var sig := str(Run.perks) + JSON.stringify(shackles) + TranslationServer.get_locale()
	if sig == _perk_sig:
		return
	_perk_sig = sig
	var items: Array = []
	for pid: StringName in Run.perks:
		var d := DB.perk(pid)
		if d != null and str(d.get(&"icon_id")) != "":
			items.append(PerkStrip.perk_item(d))
	for sh: Variant in shackles:
		if sh is Dictionary and not PerkStrip.block_item(items, sh):
			items.append(PerkStrip.shackle_item(sh))
	_perk_strip.set_items(items)


# --- dymek pomocnika ----------------------------------------------------------------------------------------------

func _close_popup() -> void:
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


# --- ekrany gry --------------------------------------------------------------------------------------------------

func _on_screen_opened(p: Dictionary) -> void:
	var sid := str(p.get("id", ""))
	if sid == SHACKLE_SCREEN:
		_open_shackle_pick()
		return
	if sid == "build":
		_redirect_build.call_deferred(str(p.get("machine", "")))


## Ekran `build` logiki nie ma sceny (nic w UI go nie otwiera): zdejmujemy go ze stosu, żeby nie blokował zakładek,
## i otwieramy zakładkę MASZYNY.
func _redirect_build(machine: String) -> void:
	if Run.screen() != &"build":
		return
	GameAPI.decide({"id": "close_screen"})
	var tabs := (%SidePanel as SidePanelJ4).tabs()
	if tabs != null:
		tabs.open(&"machines", {"machine": machine})


func _on_screen_closed(p: Dictionary) -> void:
	var sid := str(p.get("id", ""))
	if sid == SHACKLE_SCREEN:
		_close_shackle_pick()


## M9: wybór Kajdan na TopLayer (nad każdą nakładką pola), w ramie pola gry (współrzędne PlayField).
func _open_shackle_pick() -> void:
	_cancel()
	_close_popup()
	_close_shackle_pick()
	if ControllerVisitFlow.owns_offer():
		_visit.open_cards()
		return
	_shackle_pick = Control.new()
	_shackle_pick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shackle_pick.position = _play.position
	_shackle_pick.size = _play.size
	var pick := (load(SHACKLE_SCENE) as PackedScene).instantiate() as ShacklePickScreen
	pick.setup({})
	_shackle_pick.add_child(pick)
	_top_layer.add_child(_shackle_pick)


func _close_shackle_pick() -> void:
	if _shackle_pick != null:
		_shackle_pick.queue_free()
		_shackle_pick = null


## Ocalony z automatu bez wolnej opcji (logika zamienia go na Dusze) – toast dopiero po pokazie wygranej.
func _on_reels_spun(p: Dictionary) -> void:
	_routed_souls = (p.get("survivor_routed", []) as Array).count("souls")
	if _routed_souls > 0 and Settings.reduce_motion:
		_on_reels_finished()


func _on_reels_finished() -> void:
	if _routed_souls <= 0:
		return
	var n := _routed_souls * int(DB.balance.get_value("reels.survivor.souls_value", 0))
	_routed_souls = 0
	_field_toast(tr(TextFmt.plural_key("HUD_REEL_SURVIVOR_SOULS", n)).format({"n": n}), &"icon_soul")


## Toast pola (PanelPull: ikona + tekst) u góry pola gry.
func _field_toast(text: String, icon_id: StringName) -> void:
	var pnl := UiBits.panel(&"PanelPull")
	var row := UiBits.hbox(8)
	row.add_child(UiAssets.sprite(CurrencySkin.icon(icon_id), 2))
	row.add_child(UiBits.label(text, &"LabelDark"))
	pnl.add_child(row)
	_overlay.add_child(pnl)
	pnl.reset_size()
	pnl.position = Vector2(roundf((_play.size.x - pnl.size.x) * 0.5), maxf(FIELD_TOAST_Y, _phase_hud.top_keep() + 8.0))
	_toasts.append({"node": pnl, "t": FIELD_TOAST_S})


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
	_credit_offer.reset()
	_place_perk_strip()
	_close_shackle_pick()
	_routed_souls = 0
	_close_popup()
	_cancel()
	for t in _toasts:
		(t["node"] as Node).queue_free()
	_toasts.clear()
	for f in _flies:
		(f["node"] as Node).queue_free()
	_flies.clear()


# --- anulowanie ---------------------------------------------------------------------------------------------------

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
		var b := (e as InputEventMouseButton).button_index
		if b == MOUSE_BUTTON_LEFT or b == MOUSE_BUTTON_RIGHT:
			_cancel()
			_close_popup()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed \
			and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
		_cancel()
		_close_popup()
	elif e.is_action_pressed(&"ui_cancel"):
		if _shackle_pick != null:
			pass  # wybór Kajdan zamyka tylko jego własny wybór (bez `close_screen`)
		elif _helper_popup != null:
			_close_popup()
		elif _sel_machine >= 0:
			_cancel()
		else:
			return
		get_viewport().set_input_as_handled()
