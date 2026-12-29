# Ustawienia (23.12.2026, autor: „tak jak główne menu – nie batony, tylko teksty”). Otwierane z ekranu startowego
# i z menu pauzy (`show_screen settings`, grupa `main`); Esc / okrągły „wróć” zamyka (router).
# Wygląd jak menu główne i pauza: na środku mniejszy sztandar SETTINGS, pod nim rząd zakładek (SettingsTab –
# same napisy) i wiersze tekstu (SettingsRow), bez okna i tabliczek. Kroje: Grenze Gotisch + BT Elite.
# Tło zależy od tego, skąd wejście: z menu głównego – to samo biuro (MenuBackdrop) przyciemnione; z pauzy – gra
# przyciemniona dokładnie jak w pauzie (menu pauzy pod spodem chowa na ten czas swoje napisy).
#   AUDIO    – suwaki MASTER / MUSIC / EFFECTS / CLOCK (SettingsSlider),
#   VIDEO    – FULLSCREEN, WINDOW SIZE (tylko w oknie), VSYNC, INTEGER SCALE, REDUCE MOTION, SCREEN SHAKE; krew
#              zawsze pełna (D270 – bez ustawienia),
#   CONTROLS – LANGUAGE, PRZEJŚCIE DALEJ (30.12.2026: klik w pasek trasy albo strzałka przy zegarze, `next_room`),
#              POWTÓRZ SZKOLENIE (27.12.2026; akcja `tutorial_replay` – następna nowa gra od razu
#              zaczyna szkolenie; wiersza nie ma, gdy samouczek jest wyłączony) i klawisze (tylko odczyt),
#   CREDITS  – lista twórców (CreditsScreen.entries).
# Na dole numer buildu (`application/config/version`, brak → WORKING BUILD; D211 – jedyne miejsce buildu).
# Każda kontrolka → Settings.set_value(key, v) – zapis od razu, `settings_changed` (ruch reaguje na żywo).
# Klawiatura / pad: ← → w zakładkach je zmienia, w wierszu – wartość; ↑ ↓ chodzi w kółko zakładki → wiersze → „wróć”.
# „Ogranicz ruch”: samo pojawienie się, bez zjazdu.
class_name SettingsScreen
extends Control

const TABS: Array[StringName] = [&"audio", &"video", &"controls", &"credits"]
const VOLUMES: Array[StringName] = [&"volume_master", &"volume_music", &"volume_sfx", &"volume_clock"]
const LOCALE_NAMES := {"en": "ENGLISH", "pl": "POLSKI"}
## Klawisze: [napis klawisza (klucz albo tekst), opis].
const KEYS: Array = [["ESC", "UI_KEY_ESC"], ["F11", "UI_KEY_F11"], ["UI_KEYCAP_LMB", "UI_KEY_LMB"],
	["UI_KEYCAP_RMB", "UI_KEY_RMB"], ["ENTER", "UI_KEY_CONFIRM"], ["< >", "UI_KEY_ARROWS"]]

const DESIGN := ScreenFit.DESIGN
# Pion: sztandar + zakładki + treść (LIST_H) razem na środku ekranu; miejsce wspólne dla wszystkich zakładek, żeby
# nagłówek nie skakał przy przełączaniu.
const BANNER_Y := 205.0
const TABS_Y := 348.0
const TAB_GAP := 26
const BODY_Y := 444.0
const LIST_H := SettingsRow.H * 6.0  # najdłuższa zakładka (OBRAZ)
const AUDIO_TOP := 12.0
const AUDIO_STEP := 108.0  # cztery suwaki rozstawione na wysokość LIST_H
const HINT_GAP := 16.0
const KEY_H := 44.0
const KEY_PX := 32
const REPLAY := &"tutorial_replay"
const CREDIT_TITLE_PX := 40
const CREDITS_H := 510.0
## Okrągły „wróć” w lewym dolnym rogu ekranu – to samo miejsce co na Kursie udziałów.
const BACK_AT := Vector2(44, 964)
const FOOT_Y := 1022.0
const IN_S := 0.25
const TAB_S := 0.15

static var last_tab: StringName = &"audio"

var _tab: StringName = &"audio"
var _dim: ColorRect
var _dim_a := 0.0
var _plate: Control
var _banner: ScreenBannerCenter
var _tabs_row: HBoxContainer
var _tabs: Array[SettingsTab] = []
var _body: Control
var _rows: Array[SettingsRow] = []
var _hint: Label
var _back: ArrowButton
var _t := 0.0  # wejście ekranu 0…1
var _tab_t := 1.0  # wejście zakładki 0…1
var _busy := false
var _return_to := NodePath()  # fokus sprzed otwarcia


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var had := get_viewport().gui_get_focus_owner()
	if had != null:
		_return_to = had.get_path()
	_tab = last_tab if last_tab in TABS else &"audio"
	z_index = PauseMenuScreen.Z_TOP + 1
	_dim_a = 0.0  # z gry: Piwnicę widać tak jak w pauzie – przyciemnia ją menu pauzy pod spodem
	if not GameAPI.menu_open:
		add_child(MenuBackdrop.new())
		_dim_a = MenuBits.DIM_ALPHA
	_dim = MenuBits.dim(self)
	_plate = Control.new()
	_plate.name = "Plate"
	_plate.size = DESIGN
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plate)
	_banner = ScreenBannerCenter.attach_center(_plate, "UI_SETTINGS_TITLE")
	_tabs_row = UiBits.hbox(TAB_GAP)
	_tabs_row.name = "Tabs"
	_tabs_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_tabs_row.position = Vector2(0, TABS_Y)
	_tabs_row.size = Vector2(DESIGN.x, SettingsTab.H)
	_plate.add_child(_tabs_row)
	_body = Control.new()
	_body.name = "Body"
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.position = Vector2(roundf((DESIGN.x - SettingsRow.W) * 0.5), BODY_Y)
	_body.size = Vector2(SettingsRow.W, CREDITS_H)
	_plate.add_child(_body)
	_back = ArrowButton.back()
	_back.pressed.connect(_close)
	_plate.add_child(_back)
	_rebuild()
	resized.connect(_place)
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void:
		if not _busy:
			_sync())


## Fokus wraca tam, gdzie był (pozycja SETTINGS menu; po zmianie języka menu ma nowe przyciski o tych samych nazwach).
func _exit_tree() -> void:
	var c := get_tree().root.get_node_or_null(_return_to) as Control if not _return_to.is_empty() else null
	if c != null and c.is_visible_in_tree():
		c.grab_focus.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_rebuild.call_deferred()


## Całość od nowa (start, zmiana języka) – fokus zostaje na tym samym wierszu.
func _rebuild() -> void:
	if not is_inside_tree():
		return
	var had := ""
	for r in _rows:
		if r.has_focus():
			had = r.name
	UiBits.clear(_tabs_row)
	_tabs.clear()
	for t: StringName in TABS:
		var b := SettingsTab.new()
		b.name = "Tab_%s" % t
		b.text = tr("UI_SETTINGS_TAB_%s" % String(t).to_upper())
		b.active = t == _tab
		b.pressed.connect(_show_tab.bind(t))
		b.focus_entered.connect(_show_tab.bind(t))
		_tabs_row.add_child(b)
		_tabs.append(b)
	for i in _tabs.size():
		_tabs[i].focus_neighbor_left = _tabs[i].get_path_to(_tabs[posmod(i - 1, _tabs.size())])
		_tabs[i].focus_neighbor_right = _tabs[i].get_path_to(_tabs[(i + 1) % _tabs.size()])
	_build_body()
	_tab_t = 1.0
	_place()
	var row := _body.get_node_or_null(NodePath(had)) as Control if had != "" else null
	(row if row != null else _tabs[TABS.find(_tab)]).grab_focus()


func _show_tab(t: StringName) -> void:
	if t == _tab:
		return
	_tab = t
	last_tab = t
	for i in _tabs.size():
		_tabs[i].active = TABS[i] == t
	_build_body()
	_tab_t = 0.0
	_place()


func _build_body() -> void:
	UiBits.clear(_body)
	_rows.clear()
	var y := 0.0
	match _tab:
		&"audio":
			y = _build_audio()
		&"video":
			y = _build_video()
		&"controls":
			y = _build_controls()
		_:
			_build_credits()
	_hint = _print("", SettingsRow.NOTE_PX, Pal.FLESH)
	_hint.name = "Hint"
	_hint.position = Vector2(0, y + HINT_GAP)
	_hint.size = Vector2(SettingsRow.W, 0)
	_body.add_child(_hint)
	if _tab == &"controls":
		_hint.text = tr("UI_SETTINGS_CONTROLS_NOTE")
	_foot()
	_sync()


func _foot() -> void:
	var l := _plate.get_node_or_null(^"Build") as Label
	if l == null:
		l = _print("", SettingsRow.NOTE_PX, Pal.FLESH_DARK)
		l.name = "Build"
		l.position = Vector2(0, FOOT_Y)
		l.size = Vector2(DESIGN.x, 0)
		_plate.add_child(l)
	l.text = "%s · %s" % [tr("UI_SETTINGS_SAVED_NOTE"), build_text()]


## Numer buildu (D211: tylko na dole Ustawień): `application/config/version` z projektu, brak – WORKING BUILD.
static func build_text() -> String:
	var v := str(ProjectSettings.get_setting("application/config/version", ""))
	return TranslationServer.translate("UI_SETTINGS_BUILD_DEV") if v == "" else \
		TranslationServer.translate("UI_SETTINGS_BUILD_FMT").format({"v": v})


func _close() -> void:
	AudioHub.play("ui_back")
	get_tree().call_group(&"main", &"close_screen")


# --- wartości -----------------------------------------------------------------------------------------------------

func _apply_setting(key: StringName, v: Variant) -> void:
	_busy = true
	Settings.set_value(key, v)
	_busy = false
	_sync()


## Wartości wierszy z `Settings`, blokada rozmiaru okna na pełnym ekranie, kolejność fokusu góra / dół w kółko.
func _sync() -> void:
	var stops: Array[Control] = [_tabs[TABS.find(_tab)]]
	for r in _rows:
		r.show_value(Meta.tutorial_replay if r.key == REPLAY else Settings.get(r.key))
		if r.key == &"window_size":
			r.set_locked(Settings.fullscreen)
		if not r.disabled:
			stops.append(r)
	stops.append(_back)
	for i in stops.size():
		var up := stops[posmod(i - 1, stops.size())]
		var down := stops[(i + 1) % stops.size()]
		stops[i].focus_neighbor_top = stops[i].get_path_to(up)
		stops[i].focus_neighbor_bottom = stops[i].get_path_to(down)
		stops[i].focus_previous = stops[i].focus_neighbor_top
		stops[i].focus_next = stops[i].focus_neighbor_bottom
	_back.focus_neighbor_left = ^"."
	_back.focus_neighbor_right = ^"."


# --- zakładki -----------------------------------------------------------------------------------------------------

func _row(kind: SettingsRow.Kind, key: StringName, y: float) -> SettingsRow:
	var r := SettingsRow.of(kind, key, tr("UI_SETTINGS_%s" % _label_key(key)))
	r.position = Vector2(0, y)
	r.value = Settings.get(key)
	if kind == SettingsRow.Kind.TOGGLE:
		r.labels = [tr("UI_ON"), tr("UI_OFF")]
	r.picked.connect(func(v: Variant) -> void: _apply_setting(key, v))
	_rows.append(r)
	return r


static func _label_key(key: StringName) -> String:
	return {&"scale_mode": "INTEGER_SCALE", &"locale": "LANGUAGE"}.get(key, String(key).to_upper())


func _build_audio() -> float:
	for i in VOLUMES.size():
		_body.add_child(_row(SettingsRow.Kind.SLIDER, VOLUMES[i], AUDIO_TOP + i * AUDIO_STEP))
	return LIST_H


func _build_video() -> float:
	var y := 0.0
	for key: StringName in [&"fullscreen", &"window_size", &"vsync", &"scale_mode", &"reduce_motion", &"screen_shake"]:
		var size_row := key == &"window_size"
		var r := _row(SettingsRow.Kind.CHOICE if size_row else SettingsRow.Kind.TOGGLE, key, y)
		if size_row:
			r.values = Array(Settings.WINDOW_SIZES)
			for w: String in Settings.WINDOW_SIZES:
				r.labels.append(w.replace("x", " × "))
			r.note = tr("UI_SETTINGS_WINDOW_FS")
		elif key == &"scale_mode":
			r.values = [&"integer", &"fractional"]
			r.hint = tr("UI_SETTINGS_INTEGER_SCALE_HINT")
		_body.add_child(r)
		y += SettingsRow.H
	return y


func _build_controls() -> float:
	var lang := _row(SettingsRow.Kind.CHOICE, &"locale", 0.0)
	lang.values = Array(Settings.LOCALES)
	for l: String in Settings.LOCALES:
		lang.labels.append(LOCALE_NAMES.get(l, l.to_upper()))
	_body.add_child(lang)
	var y := SettingsRow.H
	var way := _row(SettingsRow.Kind.CHOICE, &"next_room", y)
	way.values = Array(Settings.NEXT_ROOM_WAYS)
	way.labels = [tr("UI_SETTINGS_NEXT_ROOM_ROUTE"), tr("UI_SETTINGS_NEXT_ROOM_ARROW")]
	way.hint = tr("UI_SETTINGS_NEXT_ROOM_HINT")
	_body.add_child(way)
	y += SettingsRow.H
	if not MenuBits.find(REPLAY).is_empty():
		_body.add_child(_replay_row(y))
		y += SettingsRow.H
	y += 14.0
	for it: Array in KEYS:
		var what := _gothic(tr(it[1]), KEY_PX, Pal.BONE_SHADE)
		what.position = Vector2(SettingsRow.LABEL_X, y)
		what.size.y = KEY_H
		_body.add_child(what)
		var k := _print(tr(it[0]), SettingsRow.VALUE_PX, Pal.BONE)
		k.position = Vector2(SettingsRow.ZONE_X, y)
		k.size = Vector2(SettingsRow.W - SettingsRow.ZONE_X, KEY_H)
		_body.add_child(k)
		y += KEY_H
	return y


## Powtórka samouczka: przełącznik woła `tutorial_replay` (GameAPI), stan czyta z Meta.
func _replay_row(y: float) -> SettingsRow:
	var r := SettingsRow.of(SettingsRow.Kind.TOGGLE, REPLAY, tr("UI_SETTINGS_TUTORIAL_REPLAY"))
	r.position = Vector2(0, y)
	r.value = Meta.tutorial_replay
	r.labels = [tr("UI_ON"), tr("UI_OFF")]
	r.hint = tr("UI_SETTINGS_TUTORIAL_REPLAY_HINT")
	r.picked.connect(func(_v: Variant) -> void:
		var a := MenuBits.find(REPLAY)
		if not a.is_empty() and bool(a.get("enabled", false)):
			GameAPI.decide({"id": String(REPLAY), "params": a.get("params", {})})
		_sync())
	_rows.append(r)
	return r


func _build_credits() -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "Credits"
	scroll.size = Vector2(SettingsRow.W, CREDITS_H)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := UiBits.vbox(18)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for e: Array in CreditsScreen.entries():
		if e[0] != "":
			var title := _gothic(ScreenBanner.title_case(e[0]), CREDIT_TITLE_PX, Pal.BONE)
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			list.add_child(title)
		for ln: String in e[1]:
			var l := _print(ln, SettingsRow.VALUE_PX, Pal.BONE_SHADE)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			list.add_child(l)
	_body.add_child(scroll)


## Napis krojem menu (Grenze Gotisch) z obrysem i cieniem jak pozycje menu.
static func _gothic(t: String, px: int, col: Color) -> Label:
	var l := UiBits.label(t, &"LabelPlaque", col)
	l.add_theme_font_override(&"font", ScreenBanner.title_font())
	l.add_theme_font_size_override(&"font_size", px)
	l.add_theme_color_override(&"font_outline_color", Pal.INK)
	l.add_theme_constant_override(&"outline_size", 8)
	return l


## Drobny druk: BT Elite, wyśrodkowany, z cieniem.
static func _print(t: String, px: int, col: Color) -> Label:
	var l := UiBits.label(t, &"LabelLabel", col)
	l.add_theme_font_override(&"font", SettingsRow.caps())
	l.add_theme_font_size_override(&"font_size", px)
	l.add_theme_color_override(&"font_shadow_color", Pal.INK)
	l.add_theme_constant_override(&"shadow_offset_x", 2)
	l.add_theme_constant_override(&"shadow_offset_y", 2)
	l.uppercase = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Miejsce „wróć” w układzie płyty 1920×1080 – przy rogu ekranu także na szerszym / wyższym (aspect expand).
static func back_at(screen: Vector2) -> Vector2:
	var out := (screen - DESIGN) * 0.5
	return Vector2(BACK_AT.x - out.x, BACK_AT.y + out.y).round()


# --- ruch i wejście -----------------------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	for a: StringName in [&"ui_left", &"ui_right"]:
		if event.is_action_pressed(a):
			MenuItemButton.by_keys = true  # działa na tym, co ma fokus – więc go pokaż
	if MenuItemButton.track_device(event, true):
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	# przebudowa ekranu pod spodem (język, „Ogranicz ruch”) zabiera fokus – wraca tutaj
	var f := get_viewport().gui_get_focus_owner()
	if f == null or not is_ancestor_of(f):
		_tabs[TABS.find(_tab)].grab_focus()
	_hint.text = tr("UI_SETTINGS_CONTROLS_NOTE") if _tab == &"controls" else ""
	for r in _rows:
		if r.pointed() and r.hint != "":
			_hint.text = r.hint
	if _t < 1.0 or _tab_t < 1.0:
		_t = minf(1.0, _t + delta / IN_S)
		_tab_t = minf(1.0, _tab_t + delta / TAB_S)
		_place()


## Układ 1920×1080 na środku ekranu (aspect expand); wejście: zanik + zjazd jak w menu pauzy.
func _place() -> void:
	if _plate == null:
		return
	var e := 1.0 - pow(1.0 - _t, 3.0)
	var drop := 0.0 if Settings.reduce_motion else roundf(MainMenuScreen.BTN_DROP * (1.0 - e))
	_dim.color.a = _dim_a * e
	_plate.position = ((size - DESIGN) * 0.5).floor() - Vector2(0, drop)
	_plate.modulate.a = e
	_back.position = back_at(size)
	_banner.position = Vector2(roundf((DESIGN.x - _banner.size.x) * 0.5), BANNER_Y)
	_body.modulate.a = _tab_t
