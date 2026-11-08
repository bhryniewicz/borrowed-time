# Prawy panel Piwnicy 372 px (makieta ScreenCellar .cl-side, Piwnica v4 §7): HourglassHud, kafle Krwi i Dusz,
# zasoby 3 kolumny (Gniazda, Złom, Trofea, Szczególni, Blizny), Waga, zakładki-ikony, nagłówek i lista.
# M2: Passa `STREAK ×m` (Q-037), Chór `+n / 20S`, Waga ze snapshotu `profile`, zakładka MACHINES (MachinesTab);
# zakładki poza MACHINES zablokowane (`NOT YET`).
# M4: zakładki CRYSTALS (CrystalsTab), ROOMS (RoomsTab), DEMON (DemonTab) otwarte; żetony EffectChip i plakietki
# kar pod klepsydrą (EffectChips); otwarcie Lady → DEMON, Zaplecza → ROOMS.
# M8: zakładka ENVELOPES (EnvelopesTab – sklep Kopert, `FREE ×n`, następny Drobny Druk).
# M10: przycisk `THE MACHINE · M` (zębatka napędu + napis) na całą szerokość pod siatką zasobów – ROBOCZE miejsce
# (kamień M10 §2: „pod klepsydrą”, propozycja Grafika) → `GameAPI.decide(open_upgrade_tree)`.
# UI tylko czyta stan i słucha EventBus – nic nie liczy, nic nie zapisuje.
extends PanelContainer

## [id, ikona (assets.json), skala ikony, klucz napisu] – kolejność i ikony z makiety (TABS)
const TABS := [
	[&"machines", &"icon_slot", 3, "TAB_MACHINES"],
	[&"crystals", &"icon_crystal_garnet", 2, "TAB_CRYSTALS"],
	[&"helpers", &"icon_helper", 2, "TAB_HELPERS"],
	[&"envelopes", &"icon_envelope_red", 2, "TAB_ENVELOPES"],
	[&"rooms", &"icon_key", 2, "TAB_ROOMS"],
	[&"demon", &"icon_pact", 2, "TAB_DEMON"],
]
const TAB_SIZE := Vector2(50, 50)
## Zakładki dostępne (M4: + CRYSTALS, ROOMS, DEMON; M6: + HELPERS; M8: + ENVELOPES).
const TABS_OPEN: Array[StringName] = [&"machines", &"crystals", &"helpers", &"envelopes", &"rooms", &"demon"]
## ekran (screen_opened) → zakładka
const SCREEN_TAB := {"counter": &"demon", "backroom": &"rooms", "chapel": &"rooms", "scrapyard": &"rooms",
	"choir": &"rooms", "alembic": &"rooms", "hooks": &"rooms"}

var tab := &"machines"
var _lists: Dictionary = {}  # zakładka → węzeł listy

var _tab_buttons: Dictionary = {}
var _machine_pulse: Panel  # M10: puls przycisku THE MACHINE do pierwszego otwarcia
var _pulse_t := 0.0
const MACHINE_TUT_FLAG := "FIRST_UPGRADE_TREE"
const MACHINE_PULSE_S := 0.5  # ROBOCZE – półokres pulsu
var _rooms_badge: PanelContainer  # M6: `!n` na zakładce ROOMS – Ocaleni na Progu czekają na decyzję

@onready var _blood_icon: TextureRect = %BloodIcon
@onready var _souls_icon: TextureRect = %SoulsIcon
@onready var _blood_value: Label = %BloodValue
@onready var _streak_label: Label = %StreakLabel
@onready var _streak_value: Label = %StreakValue
@onready var _souls_value: Label = %SoulsValue
@onready var _choir_label: Label = %ChoirLabel
@onready var _choir_value: Label = %ChoirValue
@onready var _slots: ResourceCounter = %Slots
@onready var _scrap: ResourceCounter = %Scrap
@onready var _trophies: ResourceCounter = %Trophies
@onready var _special: ResourceCounter = %Special
@onready var _scars: ResourceCounter = %Scars
@onready var _scales_label: Label = %ScalesLabel
@onready var _swatch: Panel = %Swatch
@onready var _zone_label: Label = %ZoneLabel
@onready var _tabs_row: HBoxContainer = %TabsRow
@onready var _list_title: Label = %ListTitle
@onready var _list_info: Label = %ListInfo
@onready var _streak_bar: ProgressBar = %StreakBar
@onready var _scales_bar: ScalesBar = %Bar


func _ready() -> void:
	UiAssets.set_sprite(_blood_icon, &"icon_blood")
	UiAssets.set_sprite(_souls_icon, &"icon_soul")
	_streak_label.add_theme_color_override(&"font_color", Pal.BONE_SHADE)
	_choir_label.add_theme_color_override(&"font_color", Pal.BONE_SHADE)
	var sw := StyleBoxFlat.new()
	sw.bg_color = Pal.PANEL  # strefa 50/50 (M1: zaślepka)
	sw.border_color = Pal.INK
	sw.set_border_width_all(2)
	sw.anti_aliasing = false
	_swatch.add_theme_stylebox_override(&"panel", sw)
	_build_tabs()
	_build_lists()
	_build_machine_button()
	var chips := EffectChips.new()
	$VBox/HourglassHud.add_sibling(chips)
	EventBus.screen_opened.connect(func(p: Dictionary) -> void:
		var t: Variant = SCREEN_TAB.get(str(p.get("id", "")), null)
		if t != null:
			select_tab(t))
	for s: Signal in [EventBus.sand_changed, EventBus.life_started, EventBus.life_settled, EventBus.currency_changed,
			EventBus.streak_changed, EventBus.scales_changed, EventBus.machine_built, EventBus.machine_dismantled,
			EventBus.survivor_appeared, EventBus.victim_died, EventBus.survivor_decided, EventBus.survivor_auto_routed,
			EventBus.survivor_to_threshold, EventBus.choir_joined, EventBus.choir_left, EventBus.choir_seat_bought,
			EventBus.helper_added, EventBus.helper_dismissed,  # M6: kafel Chóru, `!n` Progu, `HELPERS n/max`
			EventBus.trophy_hung, EventBus.trophy_burnt, EventBus.hook_bought]:  # M7: kafel Trofeów/Haków
		s.connect(_on_any)
	refresh()


## M10: THE MACHINE – wiersz pod siatką zasobów (ButtonSecondary 44 px, ikona napędu ×2 + `THE MACHINE · M` 16).
func _build_machine_button() -> void:
	var b := Button.new()
	b.name = "MachineButton"
	b.theme_type_variation = &"ButtonSecondary"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 44)
	var row := UiBits.hbox(4)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_child(UiBits.icon(&"icon_cog_hub", 2))
	var l := UiBits.label(tr("UI_UT_HUD_TIP"), &"LabelLabel")
	l.name = "Label"
	row.add_child(l)
	b.add_child(row)
	b.pressed.connect(func() -> void: GameAPI.decide({"id": "open_upgrade_tree"}))
	$VBox/Currency/VBox.add_child(b)
	# Kamień M10 §10: do pierwszego otwarcia (flaga samouczka `FIRST_UPGRADE_TREE` w Meta) ramka 3 px `bone` miga
	# co MACHINE_PULSE_S; „Ogranicz ruch” – ramka stała. Ramka jak fokus Theme (bez przezroczystości).
	_machine_pulse = Panel.new()
	_machine_pulse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_machine_pulse.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fr := StyleBoxFlat.new()
	fr.draw_center = false
	fr.border_color = Pal.BONE
	fr.set_border_width_all(3)
	fr.anti_aliasing = false
	_machine_pulse.add_theme_stylebox_override(&"panel", fr)
	_machine_pulse.visible = false
	b.add_child(_machine_pulse)


func _process(delta: float) -> void:
	if _machine_pulse == null:
		return
	var waiting := Run.is_alive and not bool(Meta.tutorial_flags.get(MACHINE_TUT_FLAG, false))
	if not waiting:
		_machine_pulse.visible = false
		return
	if Settings.reduce_motion:
		_machine_pulse.visible = true
		return
	_pulse_t = fmod(_pulse_t + delta, MACHINE_PULSE_S * 2.0)
	_machine_pulse.visible = _pulse_t < MACHINE_PULSE_S


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


func _on_any(_payload: Dictionary) -> void:
	refresh()


func refresh() -> void:
	var snap := Run.snapshot() if Run.is_alive else {}
	_blood_value.text = str(Run.blood)
	_souls_value.text = str(Run.souls)
	var streak: Dictionary = snap.get("streak", {})
	# Q-037: Passa przez tr() i dane – `STREAK ×{m}` (mnożnik ze snapshotu, 1 + 0,05 × stopień)
	_streak_label.text = tr("HUD_STREAK_FMT").format({"m": "%.2f" % float(streak.get("mult", 1.0))})
	_streak_value.text = ""
	var window := float(DB.balance.get_value("streak.window_s", 0.0))
	var on := window > 0.0 and int(streak.get("level", 0)) > 0
	_streak_bar.value = float(streak.get("left_s", 0.0)) / window if on else 0.0
	var choir: Dictionary = snap.get("choir", {})
	# M6: `CHOIR 4/3+1 · +20/20S` – głosy / miejsca + miejsce Szczególnego (snapshot `choir`; M2: choir_count/slots)
	var ch := choir
	var voices := int(ch.get("count", ch.get("choir_count", 0)))
	_choir_label.text = tr("HUD_CHOIR_SEATS_FMT").format({"n": voices,
		"seats": int(ch.get("seats", ch.get("choir_slots", 0))), "sp": int(ch.get("special_seats", 0))})
	_choir_value.text = tr("HUD_CHOIR_FMT").format({"n": int(ch.get("income", 0)),
		"s": int(ch.get("every_s", DB.balance.get_value("survivors.choir_every_s", 0)))})
	_slots.set_value("%d/%d" % [Run.slots_used, Run.slots_total])
	_scrap.set_value(str(Run.scrap))
	var tro: Dictionary = snap.get("trophies", {})  # M7: Trofea na Hakach / Haki
	_trophies.set_value("%d/%d" % [(tro.get("hung_list", []) as Array).size(), int(tro.get("hooks", 0))])
	# M7: Szczególny w Chórze / miejsca Szczególnego (snapshot `choir.special_member`, `special_seats`)
	var sp_in := 0 if (ch.get("special_member", {}) as Dictionary).is_empty() else 1
	_special.set_value("%d/%d" % [sp_in, int(ch.get("special_seats", 0))])
	_scars.set_value(str(Meta.scars))
	_scales_label.text = tr("HUD_SCALES")
	var prof: Dictionary = snap.get("profile", {})
	var blood_share := float(prof.get("blood_share", 0.5))
	var scales := str(prof.get("scales", "even"))
	match scales:
		"bloody":
			_zone_label.text = tr("HUD_SCALES_BLOODY").format({"pct": roundi(blood_share * 100.0)})
			_scales_bar.zone = 1
		"soulful":
			_zone_label.text = tr("HUD_SCALES_SOULFUL").format({"pct": roundi((1.0 - blood_share) * 100.0)})
			_scales_bar.zone = 3
		_:
			_zone_label.text = tr("HUD_SCALES_EVEN")
			_scales_bar.zone = 2
	_scales_bar.share = 1.0 - blood_share
	_swatch_color(scales)
	_list_title.text = tr(_tab_key(tab))
	match tab:
		&"crystals":
			_list_info.text = tr("UI_OWNED_FMT").format({"n": CrystalsTab.owned()})
		&"rooms":
			_list_info.text = tr("UI_KEYS_FMT").format({"n": Run.keys})
		&"demon":
			_list_info.text = tr("UI_TIME_STOPS")
		&"helpers":
			_list_info.text = HelpersTab.header()
		&"envelopes":
			_list_info.text = tr("UI_ENV_CLICK_BUY")
		_:
			_list_info.text = tr("HUD_LIST_SLOTS").format({"used": Run.slots_used, "total": Run.slots_total})
	for id: StringName in _tab_buttons:
		var b: Button = _tab_buttons[id]
		var key: String = b.get_meta(&"key")
		b.tooltip_text = tr(key) if TABS_OPEN.has(id) else "%s · %s" % [tr(key), tr("UI_NOT_YET")]
	_sync_rooms_badge(SurvivorBits.threshold().size())


func _swatch_color(scales: String) -> void:
	var sb := _swatch.get_theme_stylebox(&"panel") as StyleBoxFlat
	if sb != null:
		sb.bg_color = Pal.BLOOD if scales == "bloody" else (Pal.BONE if scales == "soulful" else Pal.PANEL)


func _build_tabs() -> void:
	var group := ButtonGroup.new()
	for t: Array in TABS:
		var b := Button.new()
		b.theme_type_variation = &"TabButton"
		b.custom_minimum_size = TAB_SIZE
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.set_meta(&"key", t[3])
		var open := TABS_OPEN.has(t[0])
		b.disabled = not open
		b.button_pressed = t[0] == &"machines"
		var tid: StringName = t[0]
		b.pressed.connect(func() -> void: select_tab(tid))
		var c := CenterContainer.new()
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(UiAssets.sprite(t[1], t[2]))
		b.add_child(c)
		_tabs_row.add_child(b)
		_tab_buttons[t[0]] = b
		TutorialHint.tag(b, "tab_%s" % String(t[0]))


func _tab_key(id: StringName) -> String:
	for t: Array in TABS:
		if t[0] == id:
			return t[3]
	return "TAB_MACHINES"


## Listy zakładek w jednym przewijanym kontenerze (MachinesTab ze sceny + M4 z kodu); widoczna tylko bieżąca.
func _build_lists() -> void:
	var scroll := $VBox/List/Scroll as ScrollContainer
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mt: Control = $VBox/List/Scroll/MachinesTab
	scroll.remove_child(mt)
	scroll.add_child(box)
	box.add_child(mt)
	_lists[&"machines"] = mt
	for pair: Array in [[&"crystals", CrystalsTab.new()], [&"helpers", HelpersTab.new()],
			[&"envelopes", EnvelopesTab.new()], [&"rooms", RoomsTab.new()], [&"demon", DemonTab.new()]]:
		var n: Control = pair[1]
		n.name = "%sTab" % String(pair[0]).capitalize()
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.visible = false
		box.add_child(n)
		_lists[pair[0]] = n
	for s: Signal in [EventBus.key_gained, EventBus.key_used, EventBus.crystal_gained, EventBus.crystal_inserted,
			EventBus.screen_opened, EventBus.screen_closed]:
		s.connect(_on_any)


## Przełącza zakładkę (klik ikony albo otwarcie Lady / Zaplecza).
func select_tab(id: StringName) -> void:
	if not TABS_OPEN.has(id):
		return
	tab = id
	for k: StringName in _lists:
		(_lists[k] as Control).visible = k == id
	var b: Button = _tab_buttons.get(id)
	if b != null and not b.button_pressed:
		b.set_pressed_no_signal(true)
	refresh()


## Plakietka `!n` w rogu zakładki ROOMS (03_ekrany §3: czerwony wykrzyknik = czeka decyzja) – n Ocalonych na Progu.
## `PanelTagSinMatch` (blood, obrys alarm) – decyzja gracza, nie kolor jedynym nośnikiem (tekst `!n`).
func _sync_rooms_badge(n: int) -> void:
	var b: Button = _tab_buttons.get(&"rooms")
	if b == null:
		return
	if _rooms_badge == null:
		_rooms_badge = UiBits.panel(&"PanelTagSinMatch")
		_rooms_badge.add_child(UiBits.label("", &"LabelLabel", Pal.BONE))
		b.add_child(_rooms_badge)
	_rooms_badge.visible = n > 0
	(_rooms_badge.get_child(0) as Label).text = "!%d" % n
	_rooms_badge.reset_size()
	_rooms_badge.position = Vector2(TAB_SIZE.x - _rooms_badge.size.x + 6, -8)
	b.tooltip_text = "%s · %s" % [tr("TAB_ROOMS"), tr("UI_AT_THRESHOLD_FMT").format({"n": n})] if n > 0 \
		else tr("TAB_ROOMS")
