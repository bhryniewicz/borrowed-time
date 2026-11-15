# Ustawienia (Z17, D211; plan przeglądu §2 „Ustawienia i Credits”, spec docs/grafika/ekrany/menu.md §5). Otwierane
# z ekranu startowego i z menu pauzy (`show_screen settings`, grupa `main`); Esc / BACK zamyka (router). Nakładka na
# przyciemnieniu `void`, okno 1040×960. Zakładki-tabliczki (PlaqueButton w toggle_mode, Z15):
#   SOUND (AUDIO)   – suwaki-łańcuchy z ciężarkiem (ChainSlider) MASTER / MUSIC / EFFECTS / CLOCK (Z18) /
#                     DEMON'S VOICE,
#   VIDEO           – dźwignie (LeverToggle): FULLSCREEN, VSYNC, INTEGER SCALE, REDUCE MOTION, SCREEN SHAKE; WINDOW SIZE
#                     (lista), BLOOD – para tabliczek FULL / REDUCED,
#   CONTROLS        – klawisze (tylko odczyt), LANGUAGE (lista), TUTORIAL (`skip_tutorial` / `reset_tutorial`),
#   CREDITS         – lista twórców (CreditsScreen.fill – ta sama co napisy końcowe po NEW CIRCLE UNLOCKED).
# Na dole: numer buildu (`application/config/version`, brak → WORKING BUILD; D211 – jedyne miejsce buildu) i BACK.
# Każda kontrolka → Settings.set_value(key, v) – zapis od razu, `settings_changed` (krew i ruch reagują na żywo).
# Samouczek przez akcje `skip_tutorial` / `reset_tutorial` (zmieniają stan gry – kontrakt API §2.7).
class_name SettingsScreen
extends Control

const WIN_W := 1040
const WIN_H := 960
const LABEL_W := 400
const ROW_H := 64
const TABS: Array[StringName] = [&"audio", &"video", &"controls", &"credits"]
const VOLUMES: Array[StringName] = [&"volume_master", &"volume_music", &"volume_sfx", &"volume_clock",
	&"volume_voice"]
const LOCALE_NAMES := {"en": "ENGLISH", "pl": "POLSKI"}

static var last_tab: StringName = &"audio"

var _tab: StringName = &"audio"
var _tabs_row: HBoxContainer
var _body: VBoxContainer
var _col: VBoxContainer
var _busy := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	MenuBits.dim(self)
	_tab = last_tab if last_tab in TABS else &"audio"
	_col = MenuBits.window(self, WIN_W, 18, WIN_H)
	_rebuild()
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void:
		if not _busy:
			_rebuild.call_deferred())
	EventBus.tutorial_reset.connect(func(_p: Dictionary) -> void: _rebuild.call_deferred())
	ScreenFit.attach(self)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_rebuild.call_deferred()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	UiBits.clear(_col)
	_col.add_child(MenuBits.title(tr("UI_SETTINGS_TITLE")))
	_tabs_row = UiBits.hbox(16)
	_tabs_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	for t: StringName in TABS:
		var b := PlaqueButton.make(tr("UI_SETTINGS_TAB_%s" % String(t).to_upper()), Vector2(222, 64))
		b.name = "Tab_%s" % t
		b.seal = false
		b.toggle_mode = true
		b.button_pressed = t == _tab
		b.pressed.connect(func() -> void:
			_tab = t
			last_tab = t
			_rebuild.call_deferred())
		_tabs_row.add_child(b)
	_col.add_child(_tabs_row)
	_body = UiBits.vbox(12)
	_body.custom_minimum_size = Vector2(0, 600)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_col.add_child(_body)
	match _tab:
		&"audio": _build_audio()
		&"video": _build_video()
		&"controls": _build_controls()
		_: _build_credits()
	var foot := UiBits.hbox(18)
	var info := UiBits.vbox(4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var note := UiBits.label(tr("UI_SETTINGS_SAVED_NOTE"), &"LabelLabel", Pal.FLESH)
	note.uppercase = true
	info.add_child(note)
	var build := UiBits.label(build_text(), &"LabelLabel", Pal.FLESH_DARK)
	build.name = "Build"
	build.uppercase = true
	info.add_child(build)
	foot.add_child(info)
	var back := PlaqueButton.make(tr("UI_BACK"), Vector2(240, 64), true)
	back.name = "Back"
	back.pressed.connect(_close)
	foot.add_child(back)
	_col.add_child(foot)


## Numer buildu (D211: tylko na dole Ustawień): `application/config/version` z projektu, brak – WORKING BUILD.
static func build_text() -> String:
	var v := str(ProjectSettings.get_setting("application/config/version", ""))
	return TranslationServer.translate("UI_SETTINGS_BUILD_DEV") if v == "" else \
		TranslationServer.translate("UI_SETTINGS_BUILD_FMT").format({"v": v})


func _close() -> void:
	AudioHub.play("ui_back")
	get_tree().call_group(&"main", &"close_screen")


# --- wiersze ------------------------------------------------------------------------------------------------------

func _row(label_key: String, ctrl: Control, hint_key := "") -> void:
	var row := UiBits.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.custom_minimum_size = Vector2(0, ROW_H)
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
		h.custom_minimum_size = Vector2(WIN_W - 96, 0)
		_body.add_child(h)


func _apply_setting(key: StringName, v: Variant) -> void:
	_busy = true
	Settings.set_value(key, v)
	_busy = false


## Przełącznik-dźwignia (LeverToggle) dla klucza bool `Settings`.
func _lever(key: StringName, on_key := "UI_ON") -> LeverToggle:
	var lv := LeverToggle.new()
	lv.name = "Lever_%s" % key
	lv.on_text = tr(on_key)
	lv.off_text = tr("UI_OFF")
	lv.set_pressed_no_signal(bool(Settings.get(key)))
	lv.toggled.connect(func(on: bool) -> void: _apply_setting(key, on))
	return lv


## Para tabliczek (np. krew FULL / REDUCED): wybrana – wciśnięta z obwódką `blood`.
func _pair(key: StringName, values: Array, labels: Array) -> HBoxContainer:
	var row := UiBits.hbox(16)
	var cur: Variant = Settings.get(key)
	for i in values.size():
		var b := PlaqueButton.make(tr(labels[i]), Vector2(240, 64))
		b.seal = false
		b.toggle_mode = true
		b.button_pressed = str(cur) == str(values[i])
		var v: Variant = values[i]
		b.pressed.connect(func() -> void:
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


## Suwak głośności – łańcuch z ciężarkiem (ChainSlider) + procent.
func _slider(key: StringName) -> HBoxContainer:
	var row := UiBits.hbox(16)
	var s := ChainSlider.new()
	s.name = "Chain_%s" % key
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.1
	s.value = float(Settings.get(key))
	s.custom_minimum_size = Vector2(400, 56)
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

func _build_audio() -> void:
	# Z18: suwak „Zegar” (volume_clock, szyna Clock – tykanie w ostatnich 30 s) obok Muzyki i Efektów.
	for k: StringName in VOLUMES:
		_row("UI_SETTINGS_%s" % String(k).to_upper(), _slider(k))


func _build_video() -> void:
	_row("UI_SETTINGS_FULLSCREEN", _lever(&"fullscreen"))
	var sizes: Array = []
	for w: String in Settings.WINDOW_SIZES:
		sizes.append(w)
	var o := _option(&"window_size", sizes, sizes.map(func(x: String) -> String: return x.replace("x", " × ")))
	o.disabled = Settings.fullscreen
	o.tooltip_text = tr("UI_SETTINGS_WINDOW_FS") if Settings.fullscreen else ""
	_row("UI_SETTINGS_WINDOW_SIZE", o)
	_row("UI_SETTINGS_VSYNC", _lever(&"vsync"))
	var lv := LeverToggle.new()
	lv.name = "Lever_scale_mode"
	lv.on_text = tr("UI_ON")
	lv.off_text = tr("UI_OFF")
	lv.set_pressed_no_signal(Settings.scale_mode == &"integer")
	lv.toggled.connect(func(on: bool) -> void: _apply_setting(&"scale_mode", &"integer" if on else &"fractional"))
	lv.tooltip_text = tr("UI_SETTINGS_INTEGER_SCALE_HINT")
	_row("UI_SETTINGS_INTEGER_SCALE", lv)
	_row("UI_SETTINGS_BLOOD", _pair(&"blood_mode", [&"full", &"reduced"], ["UI_BLOOD_FULL", "UI_BLOOD_REDUCED"]),
		"UI_SETTINGS_BLOOD_HINT")
	_row("UI_SETTINGS_REDUCE_MOTION", _lever(&"reduce_motion"))
	_row("UI_SETTINGS_SCREEN_SHAKE", _lever(&"screen_shake"))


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
	var langs: Array = []
	var names: Array = []
	for l2: String in Settings.LOCALES:
		langs.append(l2)
		names.append(LOCALE_NAMES.get(l2, l2.to_upper()))
	_row("UI_SETTINGS_LANGUAGE", _option(&"locale", langs, names))
	var tut := UiBits.hbox(12)
	var state := UiBits.label(tr("UI_OFF") if Settings.tutorial_skip else tr("UI_ON"), &"LabelTitle",
		Pal.FLESH if Settings.tutorial_skip else Pal.BONE)
	state.custom_minimum_size = Vector2(72, 0)
	tut.add_child(state)
	tut.add_child(_action_plaque(&"skip_tutorial", "UI_SETTINGS_TUTORIAL_OFF"))
	tut.add_child(_action_plaque(&"reset_tutorial", "UI_SETTINGS_TUTORIAL_RESET"))
	_row("UI_SETTINGS_TUTORIAL", tut)


## Tabliczka akcji GameAPI (enabled / why_disabled z listy akcji; brak akcji – ukryta).
func _action_plaque(id: StringName, key: String) -> PlaqueButton:
	var a := MenuBits.find(id)
	var b := PlaqueButton.make(tr(key), Vector2(220, 64))
	b.seal = false
	b.visible = not a.is_empty()
	b.disabled = a.is_empty() or not bool(a.get("enabled", false))
	b.tooltip_text = MenuBits.why_text(a)
	b.pressed.connect(func() -> void:
		var act := MenuBits.find(id)
		if not act.is_empty() and bool(act.get("enabled", false)):
			GameAPI.decide({"id": id, "params": act.get("params", {})}))
	return b


func _build_credits() -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "Credits"
	scroll.custom_minimum_size = Vector2(WIN_W - 96, 600)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := UiBits.vbox(12)
	list.custom_minimum_size = Vector2(WIN_W - 112, 0)
	scroll.add_child(list)
	CreditsScreen.fill(list)
	_body.add_child(scroll)
