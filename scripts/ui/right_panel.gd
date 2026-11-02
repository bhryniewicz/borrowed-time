# Prawy panel Piwnicy 372 px (makieta ScreenCellar .cl-side, Piwnica v4 §7): HourglassHud, kafle Krwi i Dusz,
# zasoby 3 kolumny (Gniazda, Złom, Trofea, Szczególni, Blizny), Waga, zakładki-ikony, nagłówek i lista.
# M2: Passa `STREAK ×m` (Q-037), Chór `+n / 20S`, Waga ze snapshotu `profile`, zakładka MACHINES (MachinesTab);
# zakładki poza MACHINES zablokowane (`NOT YET`). Trofea na Hakach (M7) – zaślepka.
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
## Zakładki dostępne w M1 (reszta: M4–M8).
const TABS_OPEN: Array[StringName] = [&"machines"]

var _tab_buttons: Dictionary = {}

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
	for s: Signal in [EventBus.sand_changed, EventBus.life_started, EventBus.life_settled, EventBus.currency_changed,
			EventBus.streak_changed, EventBus.scales_changed, EventBus.machine_built, EventBus.machine_dismantled,
			EventBus.survivor_appeared, EventBus.victim_died]:
		s.connect(_on_any)
	refresh()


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
	_choir_label.text = tr("HUD_CHOIR")
	_choir_value.text = tr("HUD_CHOIR_FMT").format({"n": int(choir.get("income", 0)),
		"s": int(DB.balance.get_value("survivors.choir_every_s", 0))})
	_slots.set_value("%d/%d" % [Run.slots_used, Run.slots_total])
	_scrap.set_value(str(Run.scrap))
	_trophies.set_value("0/0")  # TODO(M7): Trofea na Hakach / Haki – brak pól w Run
	_special.set_value("0/0")  # TODO(M7): Szczególni Potępieni / miejsca – brak pól w Run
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
	_list_title.text = tr("TAB_MACHINES")
	_list_info.text = tr("HUD_LIST_SLOTS").format({"used": Run.slots_used, "total": Run.slots_total})
	for id: StringName in _tab_buttons:
		var b: Button = _tab_buttons[id]
		var key: String = b.get_meta(&"key")
		b.tooltip_text = tr(key) if TABS_OPEN.has(id) else "%s · %s" % [tr(key), tr("UI_NOT_YET")]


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
		var c := CenterContainer.new()
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(UiAssets.sprite(t[1], t[2]))
		b.add_child(c)
		_tabs_row.add_child(b)
		_tab_buttons[t[0]] = b
