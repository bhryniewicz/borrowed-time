# Ustawienia HD (M12; 03_ekrany §16 „Ustawienia” 320×232 → HD 960×696 + „skala całkowita”, spec
# docs/grafika/ekrany/menu.md). Otwierane z menu głównego i z menu pauzy (`show_screen settings`, grupa `main`);
# Esc / BACK zamyka (router). Zakładki GAME / VIDEO / AUDIO / CONTROLS (TabButton). Każda kontrolka →
# Settings.set_value(key, v) – zapis od razu, `settings_changed` (komponenty krwi i ruchu reagują na żywo).
# Samouczek przez akcje `skip_tutorial` / `reset_tutorial` (zmieniają stan gry – kontrakt API §2.7).
# Klawisze (CONTROLS) tylko do odczytu – rebinding poza MVP.
# v3 (09.11.2026, rendery Menu/screens/m12-settings-*.png): nakładka = przyciemnienie półprzezroczystym `void`
# (menu/Piwnica widoczne pod spodem), okno 960×824, zakładki szerokie wg napisu (nie na całą szerokość).
class_name SettingsScreen
extends Control

const WIN_W := 960
const LABEL_W := 400
const TABS: Array[StringName] = [&"game", &"video", &"audio", &"controls"]
const VOLUMES: Array[StringName] = [&"volume_master", &"volume_music", &"volume_sfx", &"volume_voice"]
const LOCALE_NAMES := {"en": "ENGLISH", "pl": "POLSKI"}

static var last_tab: StringName = &"game"

var _tab: StringName = &"game"
var _tabs_row: HBoxContainer
var _body: VBoxContainer
var _col: VBoxContainer
var _busy := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	MenuBits.dim(self)
	_tab = last_tab
	_col = MenuBits.window(self, WIN_W, 18, 824)
	_rebuild()
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void:
		if not _busy:
			_rebuild.call_deferred())
	EventBus.tutorial_reset.connect(func(_p: Dictionary) -> void: _rebuild.call_deferred())


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_rebuild.call_deferred()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	UiBits.clear(_col)
	_col.add_child(MenuBits.title(tr("UI_SETTINGS_TITLE")))
	_tabs_row = UiBits.hbox(8)
	_tabs_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	for t: StringName in TABS:
		var b := Button.new()
		b.theme_type_variation = &"TabButton"
		b.toggle_mode = true
		b.button_pressed = t == _tab
		b.text = tr("UI_SETTINGS_TAB_%s" % String(t).to_upper())
		b.custom_minimum_size = Vector2(_tab_w(b), 56)
		b.pressed.connect(func() -> void:
			AudioHub.play("ui_click")
			_tab = t
			last_tab = t
			_rebuild())
		_tabs_row.add_child(b)
	_col.add_child(_tabs_row)
	_body = UiBits.vbox(14)
	_body.custom_minimum_size = Vector2(0, 430)
	_col.add_child(_body)
	match _tab:
		&"game": _build_game()
		&"video": _build_video()
		&"audio": _build_audio()
		_: _build_controls()
	var foot := UiBits.hbox(18)
	var note := UiBits.label(tr("UI_SETTINGS_SAVED_NOTE"), &"LabelLabel", Pal.FLESH)
	note.uppercase = true
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(note)
	var back := MenuBits.button(tr("UI_BACK"), &"ButtonPrimary", 220)
	back.pressed.connect(_close)
	foot.add_child(back)
	_col.add_child(foot)


## v3: zakładka szeroka wg napisu + 24 px z każdej strony (TabButton nie ma marginesów poziomych).
func _tab_w(b: Button) -> float:
	var f := b.get_theme_font(&"font")
	var fs := b.get_theme_font_size(&"font_size")
	return f.get_string_size(b.text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 48.0 if f != null else 0.0


func _close() -> void:
	AudioHub.play("ui_back")
	get_tree().call_group(&"main", &"close_screen")


# --- wiersze ------------------------------------------------------------------------------------------------------

func _row(label_key: String, ctrl: Control, hint_key := "") -> void:
	var row := UiBits.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var l := UiBits.label(tr(label_key), &"LabelTitle", Pal.BONE)
	l.uppercase = true
	l.custom_minimum_size = Vector2(LABEL_W, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(l)
	ctrl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ctrl)
	_body.add_child(row)
	if hint_key != "":
		var h := MenuBits.body(tr(hint_key), Pal.FLESH)
		h.custom_minimum_size = Vector2(WIN_W - 80, 0)
		_body.add_child(h)


func _apply_setting(key: StringName, v: Variant) -> void:
	_busy = true
	Settings.set_value(key, v)
	_busy = false


func _check(key: StringName, on_key := "UI_ON") -> CheckBox:
	var cb := CheckBox.new()
	cb.button_pressed = bool(Settings.get(key))
	cb.text = tr(on_key if cb.button_pressed else "UI_OFF")
	cb.toggled.connect(func(on: bool) -> void:
		AudioHub.play("ui_click")
		cb.text = tr(on_key if on else "UI_OFF")
		_apply_setting(key, on))
	return cb


func _pair(key: StringName, values: Array, labels: Array) -> HBoxContainer:
	var row := UiBits.hbox(8)
	var cur: Variant = Settings.get(key)
	for i in values.size():
		var b := Button.new()
		b.theme_type_variation = &"TabButton"
		b.toggle_mode = true
		b.button_pressed = str(cur) == str(values[i])
		b.text = tr(labels[i])
		b.custom_minimum_size = Vector2(220, 56)
		var v: Variant = values[i]
		b.pressed.connect(func() -> void:
			AudioHub.play("ui_click")
			_apply_setting(key, v)
			_rebuild.call_deferred())
		row.add_child(b)
	return row


func _option(key: StringName, values: Array, labels: Array) -> OptionButton:
	var o := OptionButton.new()
	o.custom_minimum_size = Vector2(320, 56)
	o.focus_mode = Control.FOCUS_ALL
	var cur := str(Settings.get(key))
	for i in values.size():
		o.add_item(str(labels[i]), i)
		if str(values[i]) == cur:
			o.select(i)
	o.item_selected.connect(func(i: int) -> void:
		AudioHub.play("ui_click")
		_apply_setting(key, values[i]))
	return o


func _slider(key: StringName) -> HBoxContainer:
	var row := UiBits.hbox(16)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.1
	s.value = float(Settings.get(key))
	s.custom_minimum_size = Vector2(360, 32)
	s.focus_mode = Control.FOCUS_ALL
	var pct := UiBits.label("%d%%" % roundi(s.value * 100.0), &"LabelTitle", Pal.BONE_SHADE)
	pct.custom_minimum_size = Vector2(96, 0)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s.value_changed.connect(func(v: float) -> void:
		pct.text = "%d%%" % roundi(v * 100.0)
		_apply_setting(key, v))
	s.drag_ended.connect(func(_c: bool) -> void: AudioHub.play("ui_click"))
	row.add_child(s)
	row.add_child(pct)
	return row


# --- zakładki -----------------------------------------------------------------------------------------------------

func _build_game() -> void:
	_row("UI_SETTINGS_BLOOD", _pair(&"blood_mode", [&"full", &"reduced"], ["UI_BLOOD_FULL", "UI_BLOOD_REDUCED"]),
		"UI_SETTINGS_BLOOD_HINT")
	_row("UI_SETTINGS_REDUCE_MOTION", _check(&"reduce_motion"))
	_row("UI_SETTINGS_SCREEN_SHAKE", _check(&"screen_shake"))
	var langs: Array = []
	var names: Array = []
	for l: String in Settings.LOCALES:
		langs.append(l)
		names.append(LOCALE_NAMES.get(l, l.to_upper()))
	_row("UI_SETTINGS_LANGUAGE", _option(&"locale", langs, names))
	var tut := UiBits.hbox(12)
	var state := UiBits.label(tr("UI_OFF") if Settings.tutorial_skip else tr("UI_ON"), &"LabelTitle",
		Pal.FLESH if Settings.tutorial_skip else Pal.BONE)
	state.custom_minimum_size = Vector2(72, 0)
	tut.add_child(state)
	tut.add_child(MenuBits.action_button(&"skip_tutorial", "UI_SETTINGS_TUTORIAL_OFF", &"ButtonMenu", {}, 220))
	tut.add_child(MenuBits.action_button(&"reset_tutorial", "UI_SETTINGS_TUTORIAL_RESET", &"ButtonMenu", {}, 220))
	_row("UI_SETTINGS_TUTORIAL", tut)


func _build_video() -> void:
	_row("UI_SETTINGS_FULLSCREEN", _check(&"fullscreen"))
	var sizes: Array = []
	for w: String in Settings.WINDOW_SIZES:
		sizes.append(w)
	var o := _option(&"window_size", sizes, sizes.map(func(x: String) -> String: return x.replace("x", " × ")))
	o.disabled = Settings.fullscreen
	o.tooltip_text = tr("UI_SETTINGS_WINDOW_FS") if Settings.fullscreen else ""
	_row("UI_SETTINGS_WINDOW_SIZE", o)
	_row("UI_SETTINGS_VSYNC", _check(&"vsync"))
	var cb := CheckBox.new()
	cb.button_pressed = Settings.scale_mode == &"integer"
	cb.text = tr("UI_ON" if cb.button_pressed else "UI_OFF")
	cb.toggled.connect(func(on: bool) -> void:
		AudioHub.play("ui_click")
		cb.text = tr("UI_ON" if on else "UI_OFF")
		_apply_setting(&"scale_mode", &"integer" if on else &"fractional"))
	_row("UI_SETTINGS_INTEGER_SCALE", cb, "UI_SETTINGS_INTEGER_SCALE_HINT")


func _build_audio() -> void:
	for k: StringName in VOLUMES:
		_row("UI_SETTINGS_%s" % String(k).to_upper(), _slider(k))


func _build_controls() -> void:
	for it: Array in [[["ESC"], "UI_KEY_ESC"], [["F11"], "UI_KEY_F11"], [["M"], "UI_KEY_M"],
			[["LMB"], "UI_KEY_LMB"], [["RMB"], "UI_KEY_RMB"], [["ENTER"], "UI_KEY_CONFIRM"],
			[["<", ">"], "UI_KEY_ARROWS"]]:
		var row := UiBits.hbox(16)
		row.alignment = BoxContainer.ALIGNMENT_BEGIN
		var keys := UiBits.hbox(6)
		keys.alignment = BoxContainer.ALIGNMENT_BEGIN
		keys.custom_minimum_size = Vector2(200, 0)
		for k: String in it[0]:
			var kc := UiBits.panel(&"PanelKeycap")
			kc.custom_minimum_size = Vector2(44, 40)
			var l := UiBits.label(tr("UI_KEYCAP_" + k) if k in ["LMB", "RMB"] else k, &"LabelTitle", Pal.BONE)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			kc.add_child(l)
			keys.add_child(kc)
		row.add_child(keys)
		row.add_child(UiBits.label(tr(it[1]), &"LabelBody", Pal.BONE_SHADE))
		_body.add_child(row)
	_body.add_child(MenuBits.body(tr("UI_SETTINGS_CONTROLS_NOTE"), Pal.FLESH))
