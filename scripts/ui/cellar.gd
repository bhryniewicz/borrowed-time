# Piwnica – ekran glowny (plansza 06). UI tylko czyta stan i emituje intencje.
# Specyfikacje: docs/grafika/ekrany/cellar_hud.md (HUD, M1), cellar_nests.md (gniazda, kolejka,
# plamy, zakladki – M2), build_screen.md (nakladka Budowy), trial_screen.md (Proba – M3),
# survivors.md (Ocaleni, pomocnicy, wybor klasy – M3), cellar_demon.md (dymek i nastroj – M3),
# envelope_screen.md (Koperty, reka, Pakt, klatwa tempa, Kronika – M4), cellar_helpers.md i
# cellar_automation.md (pomocnicy przy gniazdach, utrzymanie, nierownowaga, NAPRAW, etapy, zsyp – M6),
# gamble.md (Ruletka, Gra z Demonem, Ostatnia Szansa, Czarna w zakladce KOPERTY, juice odbicia – M7),
# rooms.md (zakladka POMIESZCZENIA, Kaplica / Pokoj Ofiary, Sala Prob, Archiwum, plakietki kar w HUD – M8).
# M9: menu pauzy (Esc / przycisk MENU nad panelem automatyzacji), dymek samouczka (tutorial_bubble), powrot
# do menu glownego wg Events.flow_state_changed (FlowUi) – docs/grafika/ekrany/pause_menu.md, tutorial_bubble.md.
# Uklad cellar.tscn bez zmian – nowe elementy dokladane w kodzie jako dzieci istniejacych wezlow.
extends Control

## Tempo pulsu alarmu: 2 stany, zmiana co 0,25 s (~4 FPS), bez plynnych przejsc.
const ALARM_PULSE_STEP := 0.25
const BUILD_SCREEN := preload("res://scenes/build/build_screen.tscn")
const TRIAL_SCREEN := preload("res://scenes/trial/trial_screen.tscn")
const CLASS_CHOICE := preload("res://scenes/ui/class_choice.tscn")
const ENVELOPE_SCREEN := preload("res://scenes/envelope/envelope_screen.tscn")
const BETWEEN_LIVES := preload("res://scenes/between_lives/between_lives.tscn")
const PAUSE_MENU := preload("res://scenes/menu/pause_menu.tscn")
const TUTORIAL_BUBBLE := preload("res://scenes/ui/tutorial_bubble.tscn")
const GAMBLE_SCENES: Array[PackedScene] = [
	preload("res://scenes/gamble/roulette_screen.tscn"),
	preload("res://scenes/gamble/demon_game_screen.tscn"),
	preload("res://scenes/gamble/demon_offer.tscn"),
	preload("res://scenes/gamble/last_chance_screen.tscn"),
	preload("res://scenes/gamble/last_chance_button.tscn"),
]
## Powody add_sand z rozliczenia hazardu (GambleMath.settle / Ostatnia Szansa) – wygrana = „+X S”.
const GAMBLE_REASONS: Array[StringName] = [&"roulette", &"trial_bet", &"demon_game", &"last_chance"]
const BACKFIRE_SHAKE := 3
const BACKFIRE_BLINKS := 3
const TIGHT_FONT := preload("res://assets/fonts/silkscreen_tight.tres")
const BLOOD_ICON := preload("res://assets/sprites/board/blood.png")
const SAND_ICON := preload("res://assets/sprites/ui/ui_icon_sand_small.png")
const STAINS: Array[Texture2D] = [
	preload("res://assets/sprites/board/stain1.png"),
	preload("res://assets/sprites/board/stain2.png"),
	preload("res://assets/sprites/board/stain3.png"),
]
const STAIN_SCALE := 3
## Pas podlogi na plamy (miedzy gniazdami a dolnymi panelami), wsp. wezla Scene.
const STAIN_Y_MIN := 230
const STAIN_Y_MAX := 284
const VICTIM_SCALE := 2
const FLOAT_TIME := 0.6
const TAB_TRAPS := 0
const TAB_ENVELOPES := 1
const TAB_DEMON := 2
const TAB_HELPERS := 3
## M8: piata zakladka POMIESZCZENIA – nowy przycisk pod siatka 2×2 (Side y 120, pelna szerokosc 144 px),
## lista ofert przesunieta w dol o wysokosc zakladki (wezly cellar.tscn bez zmian).
const TAB_ROOMS := 4
const TAB_ROOMS_H := 15
## Pasek przewijania listy ofert (dol panelu Offers 228 px): przyciski 67×11 od y 214.
const SCROLL_Y := 214
const LOCK_CLOSED := preload("res://assets/sprites/ui/ui_icon_lock_closed.png")
const LOCK_OPEN := preload("res://assets/sprites/ui/ui_icon_lock_open.png")
const ROOM_ICONS := {
	&"workshop": preload("res://assets/sprites/ui/ui_icon_room_workshop.png"),
	&"chapel": preload("res://assets/sprites/ui/ui_icon_room_chapel.png"),
	&"trial_room": preload("res://assets/sprites/ui/ui_icon_room_trial.png"),
	&"archive": preload("res://assets/sprites/ui/ui_icon_room_archive.png"),
}
const SCAR_ICON := preload("res://assets/sprites/board/scar.png")
## Plakietki kar w HUD: mini ikony 8×8 bez krwi (te same w obu trybach krwi).
const WOUND_ICON_DIR := "res://assets/sprites/sacrifice/sacrifice_%s_mini.png"
## Dymek demona: znaki na sekunde (literka po literce, STYL §8 „06”).
const TYPE_CPS := 40.0
const QUEUE_SLOT_MIN := 32
const QUEUE_WIDTH := 140
const UPCOMING_WIDTH := 288   # pasek nad DOOR QUEUE i HELPERS (x 12..300)
const ENV_NAME_W := 100   # 136 - 32 - 4: miejsce na nazwe Koperty w wierszu oferty

@export var hourglass_alarm_texture: Texture2D

var _hourglass_texture: Texture2D
var _pulse_timer: Timer
var _pulse_on: bool = true
var _nest_views: Array[NestView] = []
## Plamy tego zycia: {"tex": int, "rot": int, "flip": bool, "pos": Vector2}. Wezly w Decals
## odtwarzane z tej listy – przy Settings.blood_full == false Decals jest puste.
var _stains: Array[Dictionary] = []
## Indeks ofiary z kolejki czekajacej na wskazanie gniazda (-1 = brak trybu wyboru).
var _pick_index: int = -1
var _tab: int = TAB_TRAPS
var _queue_box: HBoxContainer
var _queue_next: Label
var _queue_next_value: int = -2
var _upcoming: HBoxContainer
var _offer_list: VBoxContainer
var _offers_dirty: bool = false
var _blood_debug: Label
var _build_screen: CanvasLayer
var _trial_screen: CanvasLayer
var _class_choice: CanvasLayer
var _helpers_box: HBoxContainer
var _mood_marker: ColorRect
var _mood_label: Label
var _type_tween: Tween
var _envelope_screen: CanvasLayer
var _chronicle: ChroniclePanel
var _hand_view: HandView
var _pact_tag: PanelContainer
var _curse_tag: PanelContainer
var _curse_mult: float = 1.0
var _curse_text: String = ""
## Podpis blokad kupna Kopert (przebudowa listy tylko przy zmianie, np. piasek < cena Czarnej).
var _envelope_sig: String = ""
var _automation: AutomationPanel
var _helper_floor: HelperFloor
var _imbalance_tag: PanelContainer
var _upkeep_row: HBoxContainer
## M7: piasek przed ostatnia zmiana (kwota wygranej hazardu w „+X S”) i trwajace mruganie odbicia.
var _last_sand: float = -1.0
var _backfire_tween: Tween
var _shake_base: Array[Vector2] = []
## M8: pomieszczenia i kary.
var _chapel: ChapelPanel
var _trial_room: TrialRoomPanel
var _wounds: HBoxContainer
## M8: przewijanie listy ofert (lista dluzsza niz panel Offers – np. KOPERTY + Kronika) o cala pozycje,
## zeby gorna pozycja nigdy nie byla ucieta: przyciski gora/dol na dole panelu, kolko myszy, PageUp/PageDown.
var _offer_scroll: int = 0   # indeks pierwszej widocznej pozycji
var _scroll_bar: ColorRect
var _scroll_up: Button
var _scroll_down: Button
## M9: menu pauzy i przycisk MENU.
var _pause_menu: CanvasLayer
var _menu_button: Button

@onready var _hourglass_icon: TextureRect = %HourglassIcon
@onready var _hud_frame: ReferenceRect = %HudFrame
@onready var _sand_time: Label = %SandTime
@onready var _rate_life: Label = %RateLife
@onready var _door_title: Label = $Scene/DoorQueue/Title
@onready var _helpers_title: Label = $Scene/Helpers/Title
@onready var _hand_title: Label = $Scene/Hand/Title
@onready var _souls: Label = $Side/Souls/Value
@onready var _blood: Label = $Side/Blood/Value
@onready var _scars: Label = $Side/Scars/Value
@onready var _decals: Node2D = %Decals
@onready var _offers_empty: Label = $Side/Offers/Empty
@onready var _demon_text: Label = $Scene/Demon/Bubble/VBox/Text
@onready var _mood_bar: ProgressBar = $Scene/Demon/MoodBar


func _ready() -> void:
	# M9: menu pauzy jako PIERWSZA nakladka – Esc dostaja najpierw pozniejsze okna (Budowa, Proba, hazard).
	_pause_menu = PAUSE_MENU.instantiate()
	add_child(_pause_menu)
	FlowUi.follow_flow(self, FlowUi.CELLAR_SCENE)
	_hourglass_texture = _hourglass_icon.texture
	_pulse_timer = Timer.new()
	_pulse_timer.name = "AlarmPulse"
	_pulse_timer.wait_time = ALARM_PULSE_STEP
	_pulse_timer.timeout.connect(_on_pulse)
	add_child(_pulse_timer)

	Events.sand_changed.connect(_on_sand_changed)
	Events.pause_changed.connect(_on_pause_changed)
	Events.alarm_started.connect(_update_hud_state)
	Events.alarm_ended.connect(_update_hud_state)
	Settings.changed.connect(_update_hud_state)
	Settings.changed.connect(_on_settings_changed)
	Events.souls_changed.connect(_on_counter_changed)
	Events.blood_changed.connect(_on_counter_changed)
	Events.scars_changed.connect(_on_counter_changed)
	Events.nest_changed.connect(_on_nest_changed)
	Events.queue_changed.connect(_on_queue_changed)
	Events.parts_changed.connect(_refresh_offers)
	Events.victim_died.connect(_on_victim_died)
	Events.soul_sold.connect(_on_soul_sold)
	Events.trap_built.connect(_on_trap_built)
	Events.build_opened.connect(_on_build_toggled)
	Events.build_closed.connect(_on_build_toggled)
	Events.trial_opened.connect(_on_build_toggled)
	Events.trial_closed.connect(_on_build_toggled)
	Events.survivor_added.connect(_on_people_changed)
	Events.conversion_progressed.connect(func(id: StringName, _p: int, _r: int) -> void: _on_people_changed(id))
	Events.helper_joined.connect(func(id: StringName, _h: StringName) -> void: _on_people_changed(id))
	Events.life_started.connect(_on_people_changed)
	Events.demon_spoke.connect(_on_demon_spoke)
	Events.demon_mood_changed.connect(_on_mood_changed)
	Events.hand_changed.connect(_refresh_hand)
	Events.time_mult_changed.connect(_on_time_mult_changed)
	Events.pact_changed.connect(func(_n: int) -> void: _refresh_pact())
	Events.envelope_opened.connect(func(_id: StringName, _n: int) -> void: _refresh_offers())
	Events.envelope_closed.connect(func(_id: StringName) -> void: _refresh_offers())
	Events.chronicle_changed.connect(func(_id: StringName) -> void: _refresh_offers())
	Events.life_started.connect(_refresh_hand)
	Events.life_started.connect(_refresh_upcoming)
	# M6: pomocnicy i automatyzacja (docs/mechaniki/helpers.md, automation.md).
	Events.helper_state_changed.connect(func(_id: StringName, _st: StringName) -> void: _on_people_changed())
	Events.helper_acted.connect(_on_helper_acted)
	Events.imbalance_changed.connect(_on_imbalance_changed)
	Events.trap_hit.connect(_on_trap_hit)
	Events.auto_build_changed.connect(func(_n: int, _s: StringName) -> void: _refresh_nests())
	Events.automation_unlocked.connect(func(_s: int) -> void: _refresh_nests())
	Events.life_started.connect(_refresh_nests)
	Events.trap_repaired.connect(_on_nest_changed)
	# M8: klucze, Pokoj Ofiary (docs/mechaniki/rooms.md).
	Events.key_unlocked.connect(func(_k: StringName) -> void: _refresh_offers())
	Events.sacrifice_changed.connect(_refresh_wounds)
	Events.sacrifice_changed.connect(_refresh_offers)
	Events.part_sacrificed.connect(func(_id: StringName, sand: float) -> void: _float_text(GambleUi.sand(sand), Pal.BONE))
	Events.life_started.connect(_refresh_wounds)

	_setup_nests()
	_setup_queue()
	_setup_tabs()
	_setup_blood_debug()
	_setup_helpers()
	_setup_mood()
	_setup_automation()
	_build_screen = BUILD_SCREEN.instantiate()
	add_child(_build_screen)
	_trial_screen = TRIAL_SCREEN.instantiate()
	add_child(_trial_screen)
	_class_choice = CLASS_CHOICE.instantiate()
	add_child(_class_choice)
	_setup_hand()
	_envelope_screen = ENVELOPE_SCREEN.instantiate()
	add_child(_envelope_screen)
	add_child(BETWEEN_LIVES.instantiate())
	for scene in GAMBLE_SCENES:
		add_child(scene.instantiate())
	Events.backfire.connect(_on_backfire)
	_chronicle = ChroniclePanel.new()
	_chronicle.name = "Chronicle"
	add_child(_chronicle)
	_chapel = ChapelPanel.new()
	_chapel.name = "Chapel"
	add_child(_chapel)
	_trial_room = TrialRoomPanel.new()
	_trial_room.name = "TrialRoom"
	add_child(_trial_room)
	_setup_wounds()
	_setup_menu_button()
	add_child(TUTORIAL_BUBBLE.instantiate())
	_refresh()


func _refresh() -> void:
	_refresh_hand()
	_refresh_helpers()
	_on_mood_changed(DemonShop.mood())
	_on_imbalance_changed(HelperSystem.imbalance())
	_refresh_counters()
	_on_queue_changed()
	_refresh_nests()
	_refresh_offers()
	_on_sand_changed(Hourglass.sand)
	_update_hud_state()


## Liczniki Dusze/Krew/Blizny (Events.souls_changed / blood_changed / scars_changed).
func _refresh_counters() -> void:
	_souls.text = str(Run.souls)
	_blood.text = str(Run.blood)
	_scars.text = str(Meta.scars)


func _on_counter_changed(_value: int) -> void:
	_refresh_counters()
	_refresh_offers()


func _on_sand_changed(sand: float) -> void:
	if Hourglass.last_change_reason == &"start_life":
		_clear_stains()
	# M7: wygrana hazardu rozliczona przy zamknieciu okna – „+X S” (BONE); przegrana idzie przez backfire.
	if _last_sand >= 0.0 and GAMBLE_REASONS.has(Hourglass.last_change_reason) and sand > _last_sand + 0.05:
		_float_text(GambleUi.sand(sand - _last_sand), Pal.BONE)
	_last_sand = sand
	var total := int(ceil(maxf(sand, 0.0)))
	_sand_time.text = "%02d:%02d" % [floori(total / 60.0), total % 60]
	_refresh_rate_life()
	if _tab == TAB_ENVELOPES and _envelope_signature() != _envelope_sig:
		_refresh_offers()


func _on_pause_changed(_paused: bool) -> void:
	_update_hud_state()


func _refresh_rate_life() -> void:
	if Hourglass.is_paused():
		_rate_life.text = tr("HUD_PAUSED")
		return
	# W pauzie effective_rate() = 0, wiec poza pauza pokazujemy tempo efektywne,
	# a po koncu zycia (tez 0) – tempo bazowe x mnoznik czasowy.
	var rate := Hourglass.effective_rate()
	if Hourglass.is_life_over():
		rate = Run.stat(&"sand_rate") * Hourglass.time_mult()
	_rate_life.text = tr("SAND_RATE_LIFE") % [_format_rate(rate), Run.current_life()]


## 1.0 -> "1", 1.5 -> "1.5", 1.25 -> "1.25" (bez zbednych zer).
func _format_rate(rate: float) -> String:
	var text := "%.2f" % snappedf(rate, 0.01)
	text = text.rstrip("0").rstrip(".")
	return text


## Wspolny stan HUD: alarm (sprite, ramka, kolor czasu, puls) i pauza (czas SAND, napis).
func _update_hud_state() -> void:
	if not is_inside_tree():
		return
	var alarm := Hourglass.is_alarm()
	var paused := Hourglass.is_paused()

	_hourglass_icon.texture = hourglass_alarm_texture if alarm and hourglass_alarm_texture else _hourglass_texture
	_hud_frame.visible = alarm

	if paused:
		_sand_time.add_theme_color_override(&"font_color", Pal.SAND)
	elif alarm:
		_sand_time.add_theme_color_override(&"font_color", Pal.ALARM)
	else:
		_sand_time.remove_theme_color_override(&"font_color")

	# Puls tylko gdy piasek faktycznie leci i gracz nie wylaczyl ruchu.
	var pulse := alarm and not paused and not Settings.reduce_motion
	_pulse_on = true
	_apply_pulse()
	if pulse:
		if _pulse_timer.is_stopped():
			_pulse_timer.start()
	else:
		_pulse_timer.stop()

	_refresh_rate_life()
	_refresh_counters()


func _on_pulse() -> void:
	_pulse_on = not _pulse_on
	_apply_pulse()


## Stan A: ramka ALARM; stan B: ramka BLOOD. Czas zostaje ALARM (czytelnosc).
func _apply_pulse() -> void:
	_hud_frame.border_color = Pal.ALARM if _pulse_on else Pal.BLOOD


# --- Gniazda (Scene/Nests) ---

func _setup_nests() -> void:
	for i in 4:
		var panel := get_node_or_null("Scene/Nests/Nest%d" % i) as Panel
		if panel == null:
			continue
		var view := NestView.new()
		view.setup(panel, i)
		view.window_pressed.connect(_on_nest_window)
		view.action_pressed.connect(_on_nest_action)
		view.repair_pressed.connect(func(id: int) -> void: TrapSystem.repair(id))
		view.target_pressed.connect(_on_target_pressed)
		_nest_views.append(view)


func _refresh_nests() -> void:
	var pickable: Array[int] = []
	if _pick_index >= 0:
		pickable = VictimSystem.admittable_nests()
	var preview: Dictionary = {}
	if not Run.queue.is_empty():
		preview = Run.queue[clampi(_pick_index, 0, Run.queue.size() - 1)]
	for v in _nest_views:
		v.highlighted = pickable.has(v.nest_id)
		v.preview_victim = preview
		v.refresh()


func _on_nest_changed(_nest_id: int) -> void:
	_refresh_nests()
	_refresh_offers()


## Klik w okno gniazda: wybor gniazda dla ofiary / Budowa (puste) / dzwignia / wprowadzenie ofiary.
func _on_nest_window(nest_id: int) -> void:
	var n := Run.nest(nest_id)
	if n == null:
		return
	if _pick_index >= 0:
		var idx := _pick_index
		_end_pick()
		if VictimSystem.can_admit(nest_id, idx):
			VictimSystem.admit(nest_id, idx)
		return
	if not n.unlocked:
		return
	if not n.has_trap():
		TrapSystem.open_build(nest_id)
	elif ResolveSystem.can_pull(nest_id):
		ResolveSystem.pull_lever(nest_id)
	elif ResolveSystem.can_pull_trial(nest_id) and ResolveSystem.can_open_trial(nest_id):
		ResolveSystem.open_trial(nest_id)
	elif ResolveSystem.can_open_roulette(nest_id):
		# M7: Ruletka nie ma dzwigni (pull_lever = false) – okno gry z wyborem stawki.
		ResolveSystem.open_roulette(nest_id)
	elif n.can_admit() and not Run.queue.is_empty():
		VictimSystem.admit(nest_id, 0)


## Przycisk w oknie gniazda: POCIAGNIJ (Wyrok), OSADZ (Proba – ekran 08) albo ROZBIERZ.
func _on_nest_action(nest_id: int) -> void:
	if ResolveSystem.can_pull(nest_id):
		ResolveSystem.pull_lever(nest_id)
	elif ResolveSystem.can_pull_trial(nest_id) and ResolveSystem.can_open_trial(nest_id):
		ResolveSystem.open_trial(nest_id)
	elif ResolveSystem.can_open_roulette(nest_id):
		ResolveSystem.open_roulette(nest_id)
	elif TrapSystem.can_dismantle(nest_id):
		TrapSystem.dismantle(nest_id)


func _on_victim_died(_victim_id: StringName, nest_id: int) -> void:
	if nest_id >= 0 and nest_id < _nest_views.size():
		_nest_views[nest_id].play_death()
	_add_stain(nest_id)


# --- Plamy krwi (Scene/Decals) – STYL §3.6, D-004 ---

## Losuje plame pod gniazdem (kosmetyczny strumien Rng.fx_*, D-046 – nie zuzywa zapisywanego Rng:
## sprite, obrot 0/90/180/270, odbicie, miejsce). Zapisuje ja zawsze,
## ale wezel powstaje tylko przy krwi pelnej.
func _add_stain(nest_id: int) -> void:
	var nest_x := 4 + 120 * clampi(nest_id, 0, 3)
	var rec := {
		"tex": Rng.fx_randi_range(0, STAINS.size() - 1),
		"rot": Rng.fx_randi_range(0, 3),
		"flip": Rng.fx_randi_range(0, 1) == 1,
		"pos": Vector2(nest_x + Rng.fx_randi_range(16, 96), Rng.fx_randi_range(STAIN_Y_MIN, STAIN_Y_MAX)),
	}
	_stains.append(rec)
	if Settings.blood_full:
		_decals.add_child(_make_stain(rec))


func _make_stain(rec: Dictionary) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = STAINS[int(rec.tex)]
	s.centered = true
	s.scale = Vector2(STAIN_SCALE, STAIN_SCALE)
	s.rotation_degrees = 90.0 * int(rec.rot)
	s.flip_h = bool(rec.flip)
	s.position = rec.pos
	return s


func _rebuild_decals() -> void:
	for c in _decals.get_children():
		_decals.remove_child(c)
		c.queue_free()
	if not Settings.blood_full:
		return
	for rec in _stains:
		_decals.add_child(_make_stain(rec))


func _clear_stains() -> void:
	_stains.clear()
	if _decals != null:
		_rebuild_decals()


## Liczba plam na podlodze (wezlow w Decals) – do testow AC krwi.
func decal_count() -> int:
	return _decals.get_child_count()


func _on_settings_changed() -> void:
	_rebuild_decals()
	_refresh_nests()
	_update_blood_debug()


# --- Kolejka przy drzwiach (Scene/DoorQueue) ---

func _setup_queue() -> void:
	var panel := $Scene/DoorQueue as Panel
	_queue_box = HBoxContainer.new()
	_queue_box.name = "Victims"
	_queue_box.position = Vector2(6, 16)
	_queue_box.add_theme_constant_override(&"separation", 6)
	panel.add_child(_queue_box)
	_queue_next = UiUtil.caption("", Pal.FLESH_DARK)
	_queue_next.name = "Next"
	_queue_next.position = Vector2(60, 40)
	_queue_next.size = Vector2(86, 10)
	_queue_next.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	panel.add_child(_queue_next)
	# M5: podglad grzechow nastepnych ofiar (perk, Balance.sin_preview_count) – pasek nad panelem kolejki.
	_upcoming = HBoxContainer.new()
	_upcoming.name = "UpcomingSins"
	_upcoming.position = Vector2(12, 283)
	_upcoming.add_theme_constant_override(&"separation", 3)
	_upcoming.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Scene.add_child(_upcoming)


func _on_queue_changed() -> void:
	if _pick_index >= Run.queue.size():
		_end_pick()
	_door_title.text = tr("DOOR_QUEUE") % [Run.queue.size(), VictimSystem.queue_capacity()]
	for c in _queue_box.get_children():
		_queue_box.remove_child(c)
		c.queue_free()
	# Tabliczki grzechu (D-016): pelna nazwa, a gdy kolejka sie nie miesci – 3 litery + tooltip.
	var names: Array[String] = []
	var total := 0
	for v: Dictionary in Run.queue:
		var nm := UiUtil.sin_name(v)
		names.append(nm)
		total += maxi(QUEUE_SLOT_MIN, UiUtil.caption_width(nm) + 5)
	total += 6 * maxi(Run.queue.size() - 1, 0)
	var short := total > QUEUE_WIDTH
	for i in Run.queue.size():
		var look := clampi(int(Run.queue[i].get("look", 0)), 0, NestView.LOOK_TEXTURES.size() - 1)
		var b := TextureButton.new()
		b.texture_normal = NestView.LOOK_TEXTURES[look]
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_SCALE
		b.size = b.texture_normal.get_size() * VICTIM_SCALE
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.tooltip_text = names[i]
		b.pressed.connect(_on_victim_pressed.bind(i))
		var plate := UiUtil.sin_plate(names[i].left(3) if short else names[i], _queue_matches(Run.queue[i]))
		var slot := Control.new()
		slot.name = "Victim%d" % i
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var plate_w := plate.get_combined_minimum_size().x if plate != null else 0.0
		var slot_w := maxf(b.size.x, plate_w)
		slot.custom_minimum_size = Vector2(slot_w, 38)
		b.position = Vector2(floorf((slot_w - b.size.x) / 2.0), -2)
		slot.add_child(b)
		if plate != null:
			slot.add_child(plate)
			plate.position = Vector2(floorf((slot_w - plate_w) / 2.0), 26)
		_queue_box.add_child(slot)
	_queue_next_value = -2
	_update_queue_next()
	_refresh_upcoming()
	_refresh_nests()


## „ZA DRZWIAMI:” + tabliczki grzechow z VictimSystem.upcoming_sins() (puste bez perka -> ukryte).
## Ofiary jeszcze nie ma przy drzwiach, wiec tabliczki bez SIN MATCH.
func _refresh_upcoming() -> void:
	if _upcoming == null:
		return
	for c in _upcoming.get_children():
		_upcoming.remove_child(c)
		c.queue_free()
	var sins: Array[StringName] = []
	if Run.stat(&"sin_preview_count") > 0:
		sins = VictimSystem.upcoming_sins()
	_upcoming.visible = not sins.is_empty()
	if sins.is_empty():
		return
	var cap := UiUtil.caption(tr("QUEUE_UPCOMING"), Pal.FLESH_DARK)
	_upcoming.add_child(cap)
	var names: Array[String] = []
	var total := UiUtil.caption_width(cap.text)
	for sid in sins:
		var def := DB.get_def(&"sins", sid) as SinDef
		var nm := tr(def.name_key) if def != null else "?"
		names.append(nm)
		total += UiUtil.caption_width(nm) + 8
	var short := total > UPCOMING_WIDTH
	for nm in names:
		var plate := UiUtil.sin_plate(nm.left(3) if short else nm)
		if plate != null:
			plate.tooltip_text = nm
			_upcoming.add_child(plate)


## Klik w ofiare (Q1 B): jedyne wolne gniazdo – wchodzi od razu; kilka – gracz wskazuje gniazdo.
func _on_victim_pressed(index: int) -> void:
	if VictimSystem.admit_auto(index) >= 0:
		return
	if VictimSystem.admittable_nests().size() > 1:
		_pick_index = index
		_refresh_nests()


## Czy ofiara z kolejki pasuje grzechem do ktoregos gniazda, ktore moze ja przyjac (obrys ALARM).
func _queue_matches(victim: Dictionary) -> bool:
	for id in VictimSystem.admittable_nests():
		if ResolveSystem.would_sin_match(id, victim):
			return true
	return false


func _end_pick() -> void:
	_pick_index = -1
	_refresh_nests()


func _process(_delta: float) -> void:
	_update_queue_next()
	_update_curse_tag()


## „ZA n S” do nastepnej ofiary (odswiezane tylko przy zmianie pelnej sekundy).
func _update_queue_next() -> void:
	if _queue_next == null:
		return
	var secs := -1 if VictimSystem.is_queue_full() else int(ceil(VictimSystem.time_to_next()))
	if secs == _queue_next_value:
		return
	_queue_next_value = secs
	_queue_next.text = "" if secs < 0 else tr("QUEUE_NEXT") % secs


# --- Zakladki i oferty (Side/Tabs, Side/Offers) ---

func _setup_tabs() -> void:
	var tabs := [$Side/Tabs/Traps, $Side/Tabs/Envelopes, $Side/Tabs/Demon, $Side/Tabs/Helpers]
	for i in tabs.size():
		var b: Button = tabs[i]
		b.focus_mode = Control.FOCUS_NONE
		b.toggled.connect(func(on: bool) -> void:
			if on:
				_tab = i
				_offer_scroll = 0
				_refresh_offers())
	# M8: zakladka POMIESZCZENIA – w tej samej ButtonGroup, pod siatka (nachodzi na gorny pas Offers).
	var rooms := Button.new()
	rooms.name = "Rooms"
	rooms.theme_type_variation = &"Tab"
	rooms.toggle_mode = true
	rooms.button_group = ($Side/Tabs/Traps as Button).button_group
	rooms.text = "TAB_ROOMS"
	rooms.focus_mode = Control.FOCUS_NONE
	rooms.position = Vector2(8, 120)
	rooms.size = Vector2(144, TAB_ROOMS_H)
	rooms.toggled.connect(func(on: bool) -> void:
		if on:
			_tab = TAB_ROOMS
			_offer_scroll = 0
			_refresh_offers())
	$Side.add_child(rooms)
	($Side/Offers as Control).clip_contents = true
	_offers_empty.position.y += TAB_ROOMS_H - 4
	# Koperty odblokowane w M4 (oferty, szanse, Kronika). Pomocnicy od M3.
	_offer_list = VBoxContainer.new()
	_offer_list.name = "List"
	_offer_list.position = Vector2(4, TAB_ROOMS_H)
	_offer_list.size = Vector2(136, 0)
	_offer_list.add_theme_constant_override(&"separation", 4)
	$Side/Offers.add_child(_offer_list)
	_scroll_bar = ColorRect.new()
	_scroll_bar.name = "ScrollBar"
	_scroll_bar.color = Pal.SAND
	_scroll_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll_bar.visible = false
	$Side/Offers.add_child(_scroll_bar)
	($Side/Offers as Control).gui_input.connect(_on_offers_input)
	_scroll_up = _arrow_button(true)
	_scroll_up.position = Vector2(4, SCROLL_Y)
	_scroll_up.pressed.connect(func() -> void: _scroll_offers(-1))
	$Side/Offers.add_child(_scroll_up)
	_scroll_down = _arrow_button(false)
	_scroll_down.position = Vector2(73, SCROLL_Y)
	_scroll_down.pressed.connect(func() -> void: _scroll_offers(1))
	$Side/Offers.add_child(_scroll_down)


## Zbiera wiele zmian w jednej klatce (Dusze, czesci, gniazda) w jedno przebudowanie listy ofert.
func _refresh_offers() -> void:
	if _offers_dirty:
		return
	_offers_dirty = true
	_rebuild_offers.call_deferred()


func _rebuild_offers() -> void:
	_offers_dirty = false
	if _offer_list == null:
		return
	for c in _offer_list.get_children():
		_offer_list.remove_child(c)
		c.queue_free()
	match _tab:
		TAB_TRAPS:
			# Lista tylko do odczytu (Q13): przycisk otwiera Budowe dla pierwszego wolnego gniazda.
			var free_nest := TrapSystem.first_empty_nest()
			for s in TrapSystem.available_schematics():
				var row := _offer_row(s.trap.sprite_idle if s.trap != null else null, tr(s.name_key),
					UiUtil.format_time(TrapSystem.build_cost(s.id)), free_nest >= 0 and not TrapSystem.is_build_open(),
					func() -> void: TrapSystem.open_build(TrapSystem.first_empty_nest()))
				_add_part_icons(row, s.parts)
				_offer_list.add_child(row)
		TAB_DEMON:
			var row := _offer_row(preload("res://assets/sprites/board/soul.png"), tr("SELL_SOUL"),
				"+" + UiUtil.format_time(DemonShop.soul_price()), DemonShop.can_sell_soul(),
				func() -> void: DemonShop.sell_soul(), 44, Rect2(28, 27, 104, 13))
			var desc := UiUtil.body(tr("SELL_SOUL_PRICE") % int(DemonShop.soul_price()), Pal.SAND)
			desc.position = Vector2(28, 12)
			row.add_child(desc)
			_offer_list.add_child(row)
		TAB_ENVELOPES:
			_build_envelope_offers()
		TAB_HELPERS:
			_build_people_offers()
		TAB_ROOMS:
			for room_id: StringName in Rooms.ROOMS:
				_offer_list.add_child(_room_row(room_id))
	_offers_empty.visible = _offer_list.get_child_count() == 0
	_apply_offer_scroll.call_deferred()


## Wiersz oferty (plansza 06): ikona w slocie, nazwa, przycisk kosztu (BLOOD) po prawej.
func _offer_row(icon: Texture2D, title: String, cost: String, enabled: bool, action: Callable,
		height: int = 32, button_rect: Rect2 = Rect2(98, 15, 34, 13)) -> Panel:
	var row := Panel.new()
	row.custom_minimum_size = Vector2(136, height)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID, Pal.ASH, 1))
	var slot := Panel.new()
	slot.position = Vector2(4, 6 if height <= 32 else 4)
	slot.size = Vector2(20, 20)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID_2, Pal.ASH, 1))
	row.add_child(slot)
	if icon != null:
		var spr := UiUtil.sprite(icon, 1)
		spr.position = ((slot.size - icon.get_size()) / 2.0).floor()
		slot.add_child(spr)
	var name_label := UiUtil.caption(title, Pal.BONE)
	name_label.position = Vector2(28, 4)
	row.add_child(name_label)
	var b := Button.new()
	b.text = cost
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not enabled
	b.position = button_rect.position
	b.size = button_rect.size
	b.pressed.connect(action)
	row.add_child(b)
	return row


## Ikony czesci schematu z liczbami (zamiast dlugich nazw w waskim panelu).
func _add_part_icons(row: Panel, parts: Dictionary) -> void:
	var x := 28
	for part_id: StringName in parts:
		var p := DB.part(part_id)
		if p != null and p.icon != null:
			var spr := UiUtil.sprite(p.icon, 1)
			spr.position = Vector2(x, 16)
			row.add_child(spr)
			x += int(p.icon.get_size().x) + 1
		var have := Run.part_count(part_id)
		var need := int(parts[part_id])
		var n := UiUtil.caption("%d" % need, Pal.ALARM if have < need else Pal.SAND)
		n.position = Vector2(x, 17)
		row.add_child(n)
		x += 12


func _on_build_toggled(_nest_id: int = -1) -> void:
	_end_pick()
	_refresh_offers()


# --- Wyskakujace „+40 S” / „−20 S” przy HUD ---

func _on_soul_sold(sand_gained: float) -> void:
	_float_text("+%d S" % int(sand_gained), Pal.BONE)


func _on_trap_built(_nest_id: int, schematic_id: StringName) -> void:
	# Koszt z TrapSystem.build_cost (perk moze go obnizyc), nie z SchematicDef.sand_cost (Q-033).
	var cost := TrapSystem.build_cost(schematic_id)
	if cost > 0.0:
		_float_text("-%d S" % int(cost), Pal.ALARM)


## Napis idzie 1 px w gore co 0,05 s przez FLOAT_TIME (cale piksele), potem znika.
func _float_text(text: String, color: Color, big: bool = false) -> void:
	var l := UiUtil.caption(text, color)
	l.position = Vector2(594, 26)
	var node: Control = l
	if big:
		# Odbicie (M7): duze „-X S” Silkscreen 16 na plakietce VOID z ramka ALARM pod czasem w HUD
		# (przykrywa na chwile linie tempa – czas zostaje czytelny).
		l.theme_type_variation = &"Heading"
		l.add_theme_color_override(&"font_color", color)
		var chip := PanelContainer.new()
		chip.name = "BackfireChip"
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID, color, 1, 2))
		chip.add_child(l)
		chip.position = Vector2(632 - 4 - UiUtil.caption_width(text) * 2 - 8, 50)
		node = chip
	add_child(node)
	var tw := create_tween()
	for i in int(FLOAT_TIME / 0.05):
		tw.tween_interval(0.05)
		if not big or not Settings.reduce_motion:
			tw.tween_callback(func() -> void: node.position.y -= 1)
	if big:
		tw.tween_interval(FLOAT_TIME)
	tw.tween_callback(node.queue_free)


# --- M9: przycisk MENU (otwiera menu pauzy; to samo co Esc) ---

## Maly przycisk 30×10 w pasku nad panelem automatyzacji (x 324, y 1) – wolne miejsce, uklad bez zmian.
func _setup_menu_button() -> void:
	_menu_button = Button.new()
	_menu_button.name = "MenuButton"
	_menu_button.text = "CELLAR_MENU"
	_menu_button.focus_mode = Control.FOCUS_NONE
	_menu_button.tooltip_text = tr("CELLAR_MENU_TIP")
	MenuUi.style_secondary(_menu_button)
	for st: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var sb := _menu_button.get_theme_stylebox(st).duplicate() as StyleBoxFlat
		sb.content_margin_top = 0
		sb.content_margin_bottom = 0
		sb.content_margin_left = 3
		sb.content_margin_right = 3
		_menu_button.add_theme_stylebox_override(st, sb)
	_menu_button.position = Vector2(324, 1)
	_menu_button.custom_minimum_size = Vector2(0, 10)
	_menu_button.size = Vector2(0, 10)
	_menu_button.pressed.connect(func() -> void: _pause_menu.call(&"open"))
	FlowUi.wire_button(_menu_button)
	add_child(_menu_button)


# --- Debug: F4 przelacza krew pelna/ograniczona (Q12) ---

func _setup_blood_debug() -> void:
	_blood_debug = UiUtil.caption("", Pal.FLESH_DARK)
	_blood_debug.name = "BloodDebug"
	_blood_debug.position = Vector2(326, 2)
	_blood_debug.size = Vector2(150, 10)
	_blood_debug.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_blood_debug.visible = OS.is_debug_build()
	add_child(_blood_debug)
	_update_blood_debug()


func _update_blood_debug() -> void:
	if _blood_debug != null:
		_blood_debug.text = tr("DEBUG_BLOOD_FULL") if Settings.blood_full else tr("DEBUG_BLOOD_LIMITED")


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F4:
		Settings.blood_full = not Settings.blood_full
		Settings.save_settings()
		get_viewport().set_input_as_handled()


# --- Pomocnicy i Ocaleni (Scene/Helpers, zakladka POMOCNICY) – M3 ---

func _setup_helpers() -> void:
	_helpers_box = HBoxContainer.new()
	_helpers_box.name = "People"
	_helpers_box.position = Vector2(6, 16)
	_helpers_box.add_theme_constant_override(&"separation", 4)
	$Scene/Helpers.add_child(_helpers_box)


## HELPERS x / n (ConversionSystem.helper_capacity) + ikony pomocnikow (HelperDef.icon) i Ocalalych
## (sprite ofiary ×1 z paskiem nawrocenia 16×2 pod spodem). Klik w Ocalalego – zakladka POMOCNICY.
func _refresh_helpers() -> void:
	_helpers_title.text = tr("HELPERS") % [Run.helpers.size(), ConversionSystem.helper_capacity()]
	if _helpers_box == null:
		return
	for c in _helpers_box.get_children():
		_helpers_box.remove_child(c)
		c.queue_free()
	for h: Dictionary in Run.helpers:
		var hdef := DB.get_def(&"helpers", h.get("helper", &"")) as HelperDef
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(18, 34)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var idle := HelperSystem.helper_state(h.get("id", &"")) == HelperSystem.STATE_IDLE
		if hdef != null and hdef.icon != null:
			# M6: idle (D-053) – sylwetka ASH + ikona brakujacego zasobu nad glowa.
			var tex: Texture2D = UiUtil.silhouette(hdef.icon, Pal.ASH, Pal.VOID) if idle else hdef.icon
			var spr := UiUtil.sprite(tex, 1)
			# Stopy na wysokosci stop Ocalalych (sprite 18 px).
			spr.position = Vector2(floorf((18 - hdef.icon.get_size().x) / 2.0), 18 - hdef.icon.get_size().y)
			slot.add_child(spr)
			if idle:
				var lack := UiUtil.sprite(BLOOD_ICON if hdef.upkeep_type == HelperDef.Upkeep.BLOOD else SAND_ICON, 1)
				lack.position = Vector2(11, 10)
				slot.add_child(lack)
		slot.mouse_filter = Control.MOUSE_FILTER_PASS
		slot.tooltip_text = (tr(hdef.name_key) if hdef != null else "") + (" · " + HelperFloor.idle_text(hdef.id) if idle and hdef != null else "")
		_helpers_box.add_child(slot)
	if not Run.helpers.is_empty() and not Run.survivors.is_empty():
		var sep := ColorRect.new()
		sep.color = Pal.ASH
		sep.custom_minimum_size = Vector2(1, 34)
		sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_helpers_box.add_child(sep)
	for s: Dictionary in Run.survivors:
		var id: StringName = s.get("id", &"")
		var look := clampi(int(s.get("look", 0)), 0, NestView.LOOK_TEXTURES.size() - 1)
		var b := TextureButton.new()
		b.texture_normal = NestView.LOOK_TEXTURES[look]
		b.custom_minimum_size = Vector2(16, 34)
		b.stretch_mode = TextureButton.STRETCH_KEEP
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.tooltip_text = tr("SURVIVOR") + " · " + UiUtil.sin_name(s)
		b.pressed.connect(_on_survivor_pressed.bind(id))
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = 1.0
		bar.step = 0.0
		bar.value = float(ConversionSystem.progress(id)) / float(maxi(ConversionSystem.required_steps(id), 1))
		bar.position = Vector2(0, 22)
		bar.size = Vector2(16, 4)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(bar)
		if ConversionSystem.is_ready(id):
			# Pelny pasek: znacznik BONE nad glowa = mozna wybrac klase.
			var mark := ColorRect.new()
			mark.color = Pal.BONE
			mark.position = Vector2(7, 28)
			mark.size = Vector2(2, 2)
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(mark)
		_helpers_box.add_child(b)


func _on_people_changed(_id: Variant = null) -> void:
	_refresh_helpers()
	_refresh_upkeep()
	_refresh_offers()


func _on_survivor_pressed(survivor_id: StringName) -> void:
	if ConversionSystem.is_ready(survivor_id):
		ConversionSystem.open_choice(survivor_id)
		return
	($Side/Tabs/Helpers as Button).button_pressed = true


## Zakladka POMOCNICY: Ocaleni (pasek nawrocenia, ROZMOWA za piasek / WYBIERZ KLASE) i pomocnicy.
func _build_people_offers() -> void:
	for s: Dictionary in Run.survivors:
		_offer_list.add_child(_survivor_row(s))
	for h: Dictionary in Run.helpers:
		var hdef := DB.get_def(&"helpers", h.get("helper", &"")) as HelperDef
		var row := _offer_row(hdef.icon if hdef != null else null,
			tr(hdef.name_key) if hdef != null else String(h.get("helper", "")), "", false, func() -> void: pass)
		row.get_child(row.get_child_count() - 1).queue_free()  # bez przycisku: pomocnik dziala sam (M6)
		# M6: stan (pracuje / BRAK KRWI / BRAK PIASKU) i utrzymanie jednego pomocnika.
		var idle := HelperSystem.helper_state(h.get("id", &"")) == HelperSystem.STATE_IDLE
		var note: Label
		if idle:
			note = UiUtil.caption(HelperFloor.idle_text(hdef.id), Pal.BONE_SHADE)
			note.position = Vector2(28, 14)
		else:
			note = UiUtil.body(tr("HELPER_WORKING"), Pal.SAND)
			note.position = Vector2(28, 12)
		row.add_child(note)
		if hdef != null:
			var per := HelperSystem.upkeep_per_min(hdef.id)
			var up := UiUtil.caption(tr("UPKEEP_BLOOD_MIN") % _format_rate(per) if hdef.upkeep_type == HelperDef.Upkeep.BLOOD \
				else tr("UPKEEP_SAND_MIN") % _format_rate(per), Pal.FLESH_DARK)
			up.add_theme_font_override(&"font", TIGHT_FONT)
			up.position = Vector2(28, 22)
			row.add_child(up)
			if hdef.upkeep_type == HelperDef.Upkeep.BLOOD:
				var bi := UiUtil.sprite(BLOOD_ICON, 1)
				bi.position = Vector2(30 + UiUtil.caption_width(up.text), 22)
				row.add_child(bi)
		if idle and row.get_child_count() > 1:
			var slot := row.get_child(0) as Panel
			if slot.get_child_count() > 0 and hdef != null and hdef.icon != null:
				(slot.get_child(0) as TextureRect).texture = UiUtil.silhouette(hdef.icon, Pal.ASH, Pal.VOID)
		var plate := UiUtil.sin_plate(UiUtil.sin_name(h), false)
		if plate != null:
			row.add_child(plate)
			plate.position = Vector2(132 - plate.get_combined_minimum_size().x, 3)
		_offer_list.add_child(row)


func _survivor_row(s: Dictionary) -> Panel:
	var id: StringName = s.get("id", &"")
	var look := clampi(int(s.get("look", 0)), 0, NestView.LOOK_TEXTURES.size() - 1)
	var full := ConversionSystem.is_ready(id)
	var row := Panel.new()
	row.custom_minimum_size = Vector2(136, 48)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID, Pal.BONE if full else Pal.ASH, 1))
	var slot := Panel.new()
	slot.position = Vector2(4, 4)
	slot.size = Vector2(20, 22)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID_2, Pal.ASH, 1))
	row.add_child(slot)
	var spr := UiUtil.sprite(NestView.LOOK_TEXTURES[look], 1)
	spr.position = Vector2(2, 2)
	slot.add_child(spr)
	var title := UiUtil.caption(tr("SURVIVOR"), Pal.BONE)
	title.position = Vector2(28, 2)
	row.add_child(title)
	var steps := UiUtil.caption("%d / %d" % [ConversionSystem.progress(id), ConversionSystem.required_steps(id)], Pal.SAND)
	steps.position = Vector2(92, 2)
	steps.size = Vector2(40, 10)
	steps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(steps)
	var sin := UiUtil.caption(UiUtil.sin_name(s), Pal.SAND)
	sin.position = Vector2(28, 12)
	row.add_child(sin)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.0
	bar.value = float(ConversionSystem.progress(id)) / float(maxi(ConversionSystem.required_steps(id), 1))
	bar.position = Vector2(28, 23)
	bar.size = Vector2(104, 5)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.position = Vector2(4, 31)
	b.size = Vector2(128, 13)
	if full:
		b.text = tr("SURVIVOR_CHOOSE")
		b.disabled = not ConversionSystem.has_free_helper_slot()
		b.pressed.connect(func() -> void: ConversionSystem.open_choice(id))
	else:
		b.text = tr("SURVIVOR_TALK") % UiUtil.format_time(ConversionSystem.step_cost())
		b.disabled = not ConversionSystem.can_convert_step(id)
		b.pressed.connect(func() -> void: ConversionSystem.convert_step(id))
	row.add_child(b)
	return row


# --- Demon: dymek literka po literce i pasek nastroju (Scene/Demon) – M3 ---

func _setup_mood() -> void:
	_mood_marker = ColorRect.new()
	_mood_marker.name = "MoodMarker"
	_mood_marker.color = Pal.BONE
	_mood_marker.size = Vector2(2, 8)
	_mood_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Scene/Demon.add_child(_mood_marker)
	_mood_label = UiUtil.caption("", Pal.SAND)
	_mood_label.name = "MoodLabel"
	_mood_label.position = Vector2(0, 68)
	_mood_label.size = Vector2(56, 10)
	_mood_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	$Scene/Demon.add_child(_mood_label)


## Nastroj -1 (HUNGRY, lewo) … +1 (INTRIGUED, prawo): wypelnienie ALARM do znacznika BONE 2 px,
## pod paskiem nazwa stanu (DemonShop.mood_key; 0 = bez napisu).
func _on_mood_changed(mood: float) -> void:
	if _mood_marker == null:
		return
	var t := clampf((mood + 1.0) / 2.0, 0.0, 1.0)
	_mood_bar.value = t
	var w := _mood_bar.size.x
	_mood_marker.position = _mood_bar.position + Vector2(clampf(roundf(t * w) - 1.0, 0.0, w - 2.0), -1)
	var key := DemonShop.mood_key()
	_mood_label.text = tr(key) if not key.is_empty() else ""


func _on_demon_spoke(line_key: String) -> void:
	_demon_text.text = tr(line_key)
	if _type_tween != null:
		_type_tween.kill()
	if Settings.reduce_motion:
		_demon_text.visible_characters = -1
		return
	_demon_text.visible_characters = 0
	var count := _demon_text.get_total_character_count()
	_type_tween = create_tween()
	_type_tween.tween_property(_demon_text, "visible_characters", count, count / TYPE_CPS)


# --- Koperty, reka, Pakt, klatwa tempa, Kronika – M4 (docs/grafika/ekrany/envelope_screen.md) ---

## Zakladka KOPERTY: oferty z available_envelopes(), cena price(), kupno buy() wyszarzone wg
## buy_block_reason (tekst ENVELOPE_BLOCK_*), ZAWSZE widoczna tabela szans rarity_chances(); na dole Kronika.
func _build_envelope_offers() -> void:
	_envelope_sig = _envelope_signature()
	for env in EnvelopeSystem.available_envelopes():
		_offer_list.add_child(_envelope_row(env))
	var chron := Button.new()
	chron.name = "ChronicleButton"
	chron.text = tr("CHRONICLE_BUTTON") % [Meta.chronicle.size(), ChroniclePanel.sorted_cards().size()]
	chron.focus_mode = Control.FOCUS_NONE
	chron.custom_minimum_size = Vector2(136, 14)
	chron.add_theme_stylebox_override(&"normal", UiUtil.box(Pal.ASH, Pal.VOID, 1, 1))
	chron.add_theme_stylebox_override(&"hover", UiUtil.box(Pal.ASH_LIGHT, Pal.VOID, 1, 1))
	chron.add_theme_stylebox_override(&"pressed", UiUtil.box(Pal.ASH, Pal.BONE, 1, 1))
	for st: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
		chron.add_theme_color_override(st, Pal.BONE)
	chron.pressed.connect(func() -> void: _chronicle.toggle())
	# M8: Kronika lezy w Archiwum – bez klucza przycisk zablokowany: klodka + KLUCZ DO ARCHIWUM, tooltip skad klucz.
	if not Rooms.is_unlocked(Rooms.ARCHIVE):
		chron.text = tr("ARCHIVE_KEY_NEEDED")
		chron.icon = LOCK_CLOSED
		chron.disabled = true
		chron.mouse_filter = Control.MOUSE_FILTER_PASS
		chron.tooltip_text = tr("ARCHIVE_KEY_TIP")
		chron.custom_minimum_size.y = 18
		chron.add_theme_stylebox_override(&"disabled", UiUtil.box(Pal.VOID, Pal.ASH, 1, 1))
		chron.add_theme_color_override(&"font_disabled_color", Pal.FLESH_DARK)
	_offer_list.add_child(chron)


func _envelope_signature() -> String:
	var parts := PackedStringArray()
	for env in EnvelopeSystem.available_envelopes():
		parts.append(String(EnvelopeSystem.buy_block_reason(env.id)))
	return ",".join(parts)


func _envelope_row(env: EnvelopeDef) -> Panel:
	var row := Panel.new()
	row.name = "Env_%s" % env.id
	row.custom_minimum_size = Vector2(136, 62)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID, Pal.ASH, 1))
	row.tooltip_text = tr(env.desc_key)
	if env.sprite != null:
		var spr := UiUtil.sprite(env.sprite, 1)
		spr.position = Vector2(4, 5)
		row.add_child(spr)
	var name_label := UiUtil.caption(tr(env.name_key), Pal.BONE)
	name_label.position = Vector2(32, 3)
	# Dluga nazwa („CZERWONA KOPERTA”) wychodzila poza ramke – wtedy Silkscreen bez odstepu miedzy znakami.
	if UiUtil.caption_width(name_label.text) > ENV_NAME_W:
		name_label.add_theme_font_override(&"font", TIGHT_FONT)
	row.add_child(name_label)
	var reason := EnvelopeSystem.buy_block_reason(env.id)
	var info := UiUtil.caption(tr("ENVELOPE_CARDS") % env.card_count, Pal.SAND)
	info.position = Vector2(32, 15)
	row.add_child(info)
	# Wiersz 3: powod blokady kupna (BONE_SHADE) albo naglowek tabeli szans „SZANSE (%)”.
	var line3 := UiUtil.caption(tr("ENVELOPE_BLOCK_" + String(reason).to_upper()) if reason != &"" \
		else tr("ENVELOPE_ODDS_SHORT"), Pal.BONE_SHADE if reason != &"" else Pal.FLESH_DARK)
	line3.name = "Block" if reason != &"" else "OddsTitle"
	line3.position = Vector2(4, 27)
	row.add_child(line3)
	var b := Button.new()
	b.name = "Buy"
	b.focus_mode = Control.FOCUS_NONE
	var cost := EnvelopeSystem.price(env.id)
	if env.price_type == EnvelopeDef.PriceType.BLOOD:
		b.text = str(int(cost))
		b.icon = BLOOD_ICON
	else:
		b.text = UiUtil.format_time(cost)
	b.disabled = reason != &""
	b.position = Vector2(94, 14)
	b.size = Vector2(38, 13)
	b.pressed.connect(func() -> void: EnvelopeSystem.buy(env.id))
	row.add_child(b)
	var odds := RarityOdds.new()
	odds.name = "Odds"
	odds.position = Vector2(2, 38)
	odds.size = Vector2(132, 22)
	odds.set_chances(EnvelopeSystem.rarity_chances(env.id))
	row.add_child(odds)
	if env.gamble:
		# M7 Czarna: DOBRA / ZLA i sredni piasek z jednego losowania – te same liczby co w oknie Koperty.
		row.custom_minimum_size.y = 82
		var oc := EnvelopeSystem.outcome_chances(env.id)
		var g := UiUtil.caption(tr("ENVELOPE_GOOD") % GambleUi.pct(float(oc.get("good", 0.0))), Pal.BONE)
		g.name = "Good"
		g.add_theme_font_override(&"font", TIGHT_FONT)
		g.position = Vector2(4, 61)
		row.add_child(g)
		var b2 := UiUtil.caption(tr("ENVELOPE_BAD") % GambleUi.pct(float(oc.get("bad", 0.0))), Pal.ALARM)
		b2.name = "Bad"
		b2.add_theme_font_override(&"font", TIGHT_FONT)
		b2.position = Vector2(60, 61)
		row.add_child(b2)
		var ev := UiUtil.caption(tr("ENVELOPE_EV_SAND") % GambleUi.sand(EnvelopeSystem.expected_sand(env.id)), Pal.SAND)
		ev.name = "Ev"
		ev.position = Vector2(4, 71)
		row.add_child(ev)
	return row


## Reka w panelu HAND (sloty z HandView) + znacznik Paktu; znacznik klatwy tempa w HUD.
func _setup_hand() -> void:
	_hand_view = HandView.new()
	_hand_view.name = "Cards"
	_hand_view.position = Vector2(6, 16)
	_hand_view.size = Vector2(144, 34)
	_hand_view.popup_position = Vector2(216, 178)
	$Scene/Hand.add_child(_hand_view)
	_pact_tag = _tag(Pal.SCAB, Pal.BONE)
	_pact_tag.name = "PactTag"
	_pact_tag.position = Vector2(108, 3)
	$Scene/Hand.add_child(_pact_tag)
	_curse_tag = _tag(Pal.SCAB, Pal.ALARM)
	_curse_tag.name = "CurseTag"
	_curse_tag.position = Vector2(96, 18)
	$Side/Hud.add_child(_curse_tag)
	_refresh_pact()
	_on_time_mult_changed(Hourglass.time_mult())


func _tag(bg: Color, fg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := UiUtil.box(bg, Pal.VOID, 1)
	sb.content_margin_left = 2
	sb.content_margin_right = 1
	p.add_theme_stylebox_override(&"panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.add_child(UiUtil.caption("", fg))
	p.visible = false
	return p


func _refresh_hand() -> void:
	_hand_title.text = tr("HAND") % [Run.hand.size(), EnvelopeSystem.hand_capacity()]
	_refresh_pact()


## Pakt (NextTrialForceKill): Run.forced_trial_kills > 0 -> „PAKT ×n”.
func _refresh_pact() -> void:
	if _pact_tag == null:
		return
	var n := Run.forced_trial_kills
	_pact_tag.visible = n > 0
	(_pact_tag.get_child(0) as Label).text = tr("FATE_PACT_ACTIVE") % n
	_pact_tag.tooltip_text = tr("FATE_PACT_TIP") % n


## Klatwa przyspieszenia: Hourglass.time_mult() > 1 -> „×2” (ALARM na SCAB) obok czasu w HUD.
## Pokaz/ukryj na Events.time_mult_changed; odliczanie z Hourglass.active_time_mults() (tylko mult > 1,
## najdluzszy remaining) – „×2 0:14” (bez „·”, zeby zmiescic sie w HUD 144 px); mnoznik bez limitu albo remaining 0 – sam „×2” (Q-031).
func _on_time_mult_changed(mult: float) -> void:
	if _curse_tag == null:
		return
	_curse_mult = mult
	_curse_tag.visible = mult > 1.0
	_curse_text = ""
	if mult > 1.0:
		_rate_life.add_theme_color_override(&"font_color", Pal.ALARM)
	else:
		_rate_life.remove_theme_color_override(&"font_color")
	_update_curse_tag()


## Tekst znacznika (co klatke tylko gdy widoczny; przebudowa przy zmianie napisu).
func _update_curse_tag() -> void:
	if _curse_tag == null or not _curse_tag.visible:
		return
	var rate := _format_rate(_curse_mult)
	var remaining := 0.0
	var unlimited := false
	for e: Dictionary in Hourglass.active_time_mults():
		if float(e.mult) <= 1.0:
			continue
		if float(e.remaining) <= 0.0:
			unlimited = true
		remaining = maxf(remaining, float(e.remaining))
	var txt := tr("FATE_CURSE_ACTIVE") % rate
	if not unlimited and remaining > 0.0:
		txt = tr("FATE_CURSE_ACTIVE_TIMED") % [rate, UiUtil.format_time(remaining)]
	if txt == _curse_text:
		return
	_curse_text = txt
	(_curse_tag.get_child(0) as Label).text = txt
	_curse_tag.tooltip_text = tr("FATE_CURSE_TIP") % rate
	# Wyrownanie do prawej krawedzi HUD (144 px), nad tempem – nie wychodzi poza ramke.
	_curse_tag.reset_size()
	_curse_tag.position = Vector2(142 - _curse_tag.size.x, 20)


# --- M6: pomocnicy przy gniazdach, utrzymanie, nierownowaga, automatyzacja (cellar_helpers.md, cellar_automation.md) ---

func _setup_automation() -> void:
	_automation = AutomationPanel.new()
	$Scene.add_child(_automation)
	_helper_floor = HelperFloor.new()
	$Scene.add_child(_helper_floor)
	$Scene.move_child(_helper_floor, _decals.get_index() + 1)
	# Nierownowaga obok paska nastroju (pod dymkiem, Demon lokalnie x 64, y 56).
	_imbalance_tag = _tag(Pal.VOID_2, Pal.BONE_SHADE)
	_imbalance_tag.name = "ImbalanceTag"
	_imbalance_tag.position = Vector2(64, 56)
	$Scene/Demon.add_child(_imbalance_tag)
	# Utrzymanie w panelu POMOCNICY (dol panelu, y 44): [Krew] -n/MIN  [klepsydra] -n S/MIN.
	_upkeep_row = HBoxContainer.new()
	_upkeep_row.name = "Upkeep"
	_upkeep_row.position = Vector2(6, 43)
	_upkeep_row.add_theme_constant_override(&"separation", 2)
	_upkeep_row.mouse_filter = Control.MOUSE_FILTER_PASS
	_upkeep_row.tooltip_text = tr("UPKEEP_TIP")
	$Scene/Helpers.add_child(_upkeep_row)
	_refresh_upkeep()


## HelperSystem.total_upkeep() -> {"blood", "sand"} na minute; zero – bez napisu.
func _refresh_upkeep() -> void:
	if _upkeep_row == null:
		return
	for c in _upkeep_row.get_children():
		_upkeep_row.remove_child(c)
		c.queue_free()
	var up := HelperSystem.total_upkeep()
	var blood := float(up.get("blood", 0.0))
	var sand := float(up.get("sand", 0.0))
	var idle_blood := HelperSystem.class_state(HelperSystem.EXECUTIONER) == HelperSystem.STATE_IDLE
	var idle_sand := HelperSystem.class_state(HelperSystem.CONFESSOR) == HelperSystem.STATE_IDLE
	if blood > 0.0:
		_upkeep_row.add_child(UiUtil.sprite(BLOOD_ICON, 1))
		var l := UiUtil.caption(tr("UPKEEP_BLOOD_MIN") % _format_rate(blood), Pal.FLESH_DARK if idle_blood else Pal.BONE_SHADE)
		l.add_theme_font_override(&"font", TIGHT_FONT)
		_upkeep_row.add_child(l)
	if sand > 0.0:
		if blood > 0.0:
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(4, 1)
			_upkeep_row.add_child(gap)
		var hg := UiUtil.sprite(SAND_ICON, 1)
		_upkeep_row.add_child(hg)
		var l2 := UiUtil.caption(tr("UPKEEP_SAND_MIN") % _format_rate(sand), Pal.FLESH_DARK if idle_sand else Pal.SAND)
		l2.add_theme_font_override(&"font", TIGHT_FONT)
		_upkeep_row.add_child(l2)
	for c in _upkeep_row.get_children():
		(c as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER


## Znudzony (za duzo Katow): Dusze tansze o (1 - imbalance_bored_soul_mult); zly (za duzo Spowiednikow):
## Przeklenstwa x imbalance_angry_curse_mult – zagrozenie, wiec ALARM na SCAB. Skutek zawsze napisany.
func _on_imbalance_changed(state: StringName) -> void:
	if _imbalance_tag == null:
		return
	var label := _imbalance_tag.get_child(0) as Label
	var thr := int(Run.stat(&"imbalance_threshold"))
	match state:
		HelperSystem.IMBALANCE_BORED:
			label.text = tr("IMBALANCE_BORED") % roundi((1.0 - Run.stat(&"imbalance_bored_soul_mult")) * 100.0)
			label.add_theme_color_override(&"font_color", Pal.BONE_SHADE)
			_imbalance_tag.add_theme_stylebox_override(&"panel", _tag_box(Pal.VOID_2, Pal.SAND))
			_imbalance_tag.tooltip_text = tr("IMBALANCE_BORED_TIP") % thr
		HelperSystem.IMBALANCE_ANGRY:
			label.text = tr("IMBALANCE_ANGRY") % _format_rate(Run.stat(&"imbalance_angry_curse_mult")).replace(".", tr("DECIMAL_SEP"))
			label.add_theme_color_override(&"font_color", Pal.ALARM)
			_imbalance_tag.add_theme_stylebox_override(&"panel", _tag_box(Pal.SCAB, Pal.ALARM))
			_imbalance_tag.tooltip_text = tr("IMBALANCE_ANGRY_TIP") % thr
	_imbalance_tag.visible = state != HelperSystem.IMBALANCE_NONE


func _tag_box(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := UiUtil.box(bg, border, 1)
	sb.content_margin_left = 2
	sb.content_margin_right = 1
	return sb


## Pomocnik zadzialal przy gniezdzie: blysk ramki (figura podskakuje w HelperFloor) + odswiezenie okna.
func _on_helper_acted(_helper_id: StringName, _action: StringName, nest_id: int) -> void:
	if nest_id >= 0 and nest_id < _nest_views.size():
		_nest_views[nest_id].flash()
	_refresh_nests()
	if nest_id < 0:
		_on_people_changed()


func _on_trap_hit(nest_id: int) -> void:
	if nest_id >= 0 and nest_id < _nest_views.size():
		_nest_views[nest_id].play_hit()


## Cel Konstruktora: klik przechodzi BRAK -> schematy z available_schematics() -> BRAK (intencja set_auto_build).
func _on_target_pressed(nest_id: int) -> void:
	var ids: Array[StringName] = [&""]
	for sch in TrapSystem.available_schematics():
		ids.append(sch.id)
	var cur := ids.find(AutomationSystem.auto_build_target(nest_id))
	var next: StringName = ids[(maxi(cur, 0) + 1) % ids.size()]
	AutomationSystem.set_auto_build(nest_id, next)


# --- M7: juice odbicia (Events.backfire przy rozliczeniu przegranej) ---

## Odbicie: duze „-X S” (ALARM), klepsydra HUD mruga ALARM 3×, wstrzas 3 px sceny i panelu (cale piksele).
## reduce_motion: bez wstrzasu i bez mrugania – klepsydra ALARM przytrzymana 0,6 s.
func _on_backfire(amount: float) -> void:
	_float_text(GambleUi.sand(-amount), Pal.ALARM, true)
	if _backfire_tween != null and _backfire_tween.is_valid():
		_backfire_tween.kill()
	_backfire_tween = create_tween()
	if Settings.reduce_motion:
		_backfire_tween.tween_callback(_backfire_flash.bind(true))
		_backfire_tween.tween_interval(FLOAT_TIME)
		_backfire_tween.tween_callback(_backfire_flash.bind(false))
		return
	for i in BACKFIRE_BLINKS:
		_backfire_tween.tween_callback(_backfire_flash.bind(true))
		_backfire_tween.tween_interval(ALARM_PULSE_STEP / 2.0)
		_backfire_tween.tween_callback(_backfire_flash.bind(false))
		_backfire_tween.tween_interval(ALARM_PULSE_STEP / 2.0)
	var scene_node := $Scene as Control
	var side_node := $Side as Control
	if _shake_base.is_empty():
		_shake_base = [scene_node.position, side_node.position]
	var base_scene := _shake_base[0]
	var base_side := _shake_base[1]
	var shake := create_tween()
	for offset: Vector2 in [Vector2(BACKFIRE_SHAKE, 0), Vector2(-BACKFIRE_SHAKE, 0), Vector2(2, 1), Vector2(-1, -1), Vector2.ZERO]:
		shake.tween_callback(func() -> void:
			scene_node.position = base_scene + offset
			side_node.position = base_side + offset)
		shake.tween_interval(0.04)


## Mrugniecie: klepsydra i ramka HUD w ALARM (on) albo stan wynikajacy z alarmu (off).
func _backfire_flash(on: bool) -> void:
	if on:
		if hourglass_alarm_texture != null:
			_hourglass_icon.texture = hourglass_alarm_texture
		_hud_frame.visible = true
		_hud_frame.border_color = Pal.ALARM
	else:
		_update_hud_state()


# --- M8: zakladka POMIESZCZENIA, Kaplica, Sala Prob, Archiwum, plakietki kar (docs/grafika/ekrany/rooms.md) ---

## Wiersz pomieszczenia 136×40: ikona w slocie, nazwa, klodka (zamknieta/otwarta). Otwarte: stan + WEJDZ
## (klik w caly wiersz tez). Zamkniete: SKAD KLUCZ + zrodla (PERK n Blizn / KARTA), pelne nazwy w tooltipie.
func _room_row(room_id: StringName) -> Panel:
	var open := Rooms.is_unlocked(room_id)
	var row := Panel.new()
	row.name = "Room_%s" % room_id
	row.custom_minimum_size = Vector2(136, 40)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID, Pal.SAND if open else Pal.ASH, 1))
	var slot := Panel.new()
	slot.position = Vector2(4, 4)
	slot.size = Vector2(20, 20)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID_2, Pal.ASH, 1))
	row.add_child(slot)
	var tex: Texture2D = ROOM_ICONS.get(room_id, null)
	if tex != null:
		var spr := UiUtil.sprite(tex if open else UiUtil.silhouette(tex, Pal.ASH, Pal.VOID), 1)
		spr.position = Vector2(2, 2)
		slot.add_child(spr)
	var lock := UiUtil.sprite(LOCK_OPEN if open else LOCK_CLOSED, 1)
	lock.name = "Lock"
	lock.position = Vector2(116, 2)
	row.add_child(lock)
	var name_l := UiUtil.caption(tr(Rooms.name_key(room_id)), Pal.BONE if open else Pal.SAND)
	name_l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_l.position = Vector2(28, 3)
	row.add_child(name_l)
	var tip := tr(Rooms.desc_key(room_id))
	if open:
		var status := tr("ROOM_OPEN")
		if room_id == Rooms.CHAPEL:
			status = tr("ROOM_CHAPEL_TAKEN") % [SacrificeSystem.taken().size(), SacrificeSystem.parts().size()]
		elif room_id == Rooms.WORKSHOP:
			tip += "\n" + tr("ROOM_WORKSHOP_HINT")
		var st := UiUtil.caption(status, Pal.SAND)
		st.add_theme_font_override(&"font", TIGHT_FONT)
		st.position = Vector2(28, 13)
		row.add_child(st)
		var b := Button.new()
		b.name = "Enter"
		b.text = tr("ROOM_ENTER")
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(28, 24)
		b.size = Vector2(104, 13)
		b.disabled = room_id == Rooms.CHAPEL and Hourglass.is_life_over()
		b.pressed.connect(_enter_room.bind(room_id))
		row.add_child(b)
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		row.gui_input.connect(func(ev: InputEvent) -> void:
			var mb := ev as InputEventMouseButton
			if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_enter_room(room_id))
	else:
		var from := UiUtil.caption(tr("ROOM_KEY_FROM"), Pal.FLESH_DARK)
		from.add_theme_font_override(&"font", TIGHT_FONT)
		from.position = Vector2(28, 13)
		row.add_child(from)
		var src := HBoxContainer.new()
		src.name = "Sources"
		src.position = Vector2(28, 24)
		src.add_theme_constant_override(&"separation", 2)
		src.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(src)
		var tips := PackedStringArray()
		for e: Dictionary in Rooms.key_sources(room_id):
			if e.kind == &"perk":
				var pd := DB.perk(e.id)
				var cost := pd.cost_scars if pd != null else 0
				var l := UiUtil.caption("%s %d" % [tr("ROOM_SRC_PERK"), cost], Pal.BONE_SHADE)
				l.add_theme_font_override(&"font", TIGHT_FONT)
				src.add_child(l)
				src.add_child(UiUtil.sprite(SCAR_ICON, 1))
				tips.append(tr("ROOM_SRC_TIP_PERK") % [tr(String(e.name_key)), cost])
			else:
				var l2 := UiUtil.caption(tr("ROOM_SRC_CARD"), Pal.BONE_SHADE)
				l2.add_theme_font_override(&"font", TIGHT_FONT)
				src.add_child(l2)
				tips.append(tr("ROOM_SRC_TIP_CARD") % tr(String(e.name_key)))
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(3, 1)
			src.add_child(gap)
		for c in src.get_children():
			(c as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if not tips.is_empty():
			tip += "\n" + tr("ROOM_KEY_FROM") + ": " + " · ".join(tips)
	row.tooltip_text = tip
	return row


## Wejscie do pomieszczenia (tylko otwarte; Rooms.is_unlocked sprawdzaja tez panele).
func _enter_room(room_id: StringName) -> void:
	if not Rooms.is_unlocked(room_id):
		return
	match room_id:
		Rooms.WORKSHOP:
			_automation.focus_workshop()
		Rooms.CHAPEL:
			_chapel.show_panel()
		Rooms.TRIAL_ROOM:
			_trial_room.show_panel()
		Rooms.ARCHIVE:
			_chronicle.show_panel()


## Plakietki kar w HUD: rzad 12×10 pod tekstem HUD (Side x 48, y 56 – na dolnej krawedzi HUD), jedna na oddana
## czesc z Run.sacrificed; tooltip: nazwa, kara i stat teraz (przed oddaniem > teraz z penalty_of).
func _setup_wounds() -> void:
	_wounds = HBoxContainer.new()
	_wounds.name = "Wounds"
	_wounds.position = Vector2(48, 56)
	_wounds.add_theme_constant_override(&"separation", 1)
	_wounds.mouse_filter = Control.MOUSE_FILTER_PASS
	$Side.add_child(_wounds)
	_refresh_wounds()


func _refresh_wounds() -> void:
	if _wounds == null:
		return
	for c in _wounds.get_children():
		_wounds.remove_child(c)
		c.queue_free()
	for part_id: StringName in SacrificeSystem.taken():
		var d := SacrificeSystem.part(part_id)
		if d == null:
			continue
		var chip := Panel.new()
		chip.name = "Wound_%s" % part_id
		chip.custom_minimum_size = Vector2(12, 10)
		chip.mouse_filter = Control.MOUSE_FILTER_STOP
		chip.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.SCAB, Pal.VOID, 1))
		var path := WOUND_ICON_DIR % String(part_id)
		if ResourceLoader.exists(path):
			var ic := UiUtil.sprite(load(path) as Texture2D, 1)
			ic.position = Vector2(2, 1)
			chip.add_child(ic)
		var po := SacrificeSystem.penalty_of(part_id)
		var mult := float(po.get("mult", 1.0))
		var now := float(po.get("before", 0.0))
		var base := now / mult if mult != 0.0 else now
		base -= float(po.get("add", 0.0)) if is_equal_approx(mult, 1.0) else 0.0
		chip.tooltip_text = tr("HUD_WOUND_TIP") % [tr(d.name_key), tr(d.penalty_key), ChapelPanel.num(base), ChapelPanel.num(now)]
		_wounds.add_child(chip)


## Kolko nad lista ofert: o jedna pozycje.
func _on_offers_input(ev: InputEvent) -> void:
	var mb := ev as InputEventMouseButton
	if mb == null or not mb.pressed:
		return
	if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_scroll_offers(1)
	elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
		_scroll_offers(-1)
	else:
		return
	($Side/Offers as Control).accept_event()


func _scroll_offers(step: int) -> void:
	_offer_scroll += step
	_apply_offer_scroll()


## Najwiekszy indeks pierwszej pozycji: od niego reszta listy miesci sie w widoku (albo ostatnia pozycja).
func _offer_max_index(view: int) -> int:
	var n := _offer_list.get_child_count()
	var content := int(_offer_list.get_combined_minimum_size().y)
	for i in n:
		if content - int((_offer_list.get_child(i) as Control).position.y) <= view:
			return i
	return maxi(n - 1, 0)


## Lista od gornej krawedzi pozycji _offer_scroll (bez uciecia). Gdy sie nie miesci: przyciski gora/dol
## na dole panelu (widok krotszy o pasek) i pasek 2 px SAND przy prawej krawedzi.
func _apply_offer_scroll() -> void:
	if _offer_list == null:
		return
	var full := int(($Side/Offers as Control).size.y) - TAB_ROOMS_H - 4
	var content := int(_offer_list.get_combined_minimum_size().y)
	var overflow := content > full and _offer_list.get_child_count() > 1
	var view := SCROLL_Y - TAB_ROOMS_H - 2 if overflow else full
	var max_i := _offer_max_index(view) if overflow else 0
	_offer_scroll = clampi(_offer_scroll, 0, max_i)
	var top := int((_offer_list.get_child(_offer_scroll) as Control).position.y) if _offer_list.get_child_count() > 0 else 0
	_offer_list.position.y = TAB_ROOMS_H - top
	# Pozycje ponizej widoku (czesciowo widoczne) chowane – pasek przewijania ich nie zaslania.
	for c in _offer_list.get_children():
		var cc := c as Control
		var y := int(cc.position.y) - top
		cc.modulate.a = 1.0 if (not overflow or y + int(cc.size.y) <= view) else 0.0
	_scroll_bar.visible = overflow
	_scroll_up.visible = overflow
	_scroll_down.visible = overflow
	if overflow:
		_scroll_up.disabled = _offer_scroll <= 0
		_scroll_down.disabled = _offer_scroll >= max_i
		var h := maxi(floori(view * float(view) / content), 8)
		_scroll_bar.size = Vector2(2, h)
		_scroll_bar.position = Vector2(141, TAB_ROOMS_H + (roundi((view - h) * float(_offer_scroll) / max_i) if max_i > 0 else 0))


func _arrow_button(up: bool) -> Button:
	var b := ArrowButton.new()
	b.up = up
	b.name = "ScrollUp" if up else "ScrollDown"
	b.focus_mode = Control.FOCUS_NONE
	b.size = Vector2(67, 11)
	b.visible = false
	b.add_theme_stylebox_override(&"normal", UiUtil.box(Pal.ASH, Pal.VOID, 1))
	b.add_theme_stylebox_override(&"hover", UiUtil.box(Pal.ASH_LIGHT, Pal.VOID, 1))
	b.add_theme_stylebox_override(&"pressed", UiUtil.box(Pal.ASH, Pal.BONE, 1))
	b.add_theme_stylebox_override(&"disabled", UiUtil.box(Pal.VOID, Pal.ASH, 1))
	return b


## Przycisk z trojkatem 7×4 px (BONE; wylaczony ASH-LIGHT) – font nie ma strzalek.
class ArrowButton extends Button:
	var up: bool = true

	func _draw() -> void:
		var c := Pal.ASH_LIGHT if disabled else Pal.BONE
		var cx := floori(size.x / 2.0)
		for i in 4:
			var w := 1 + i * 2
			var y := 3 + (i if up else 3 - i)
			draw_rect(Rect2(cx - i, y, w, 1), c)
