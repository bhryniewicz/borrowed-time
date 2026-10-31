# M9: Ustawienia (docs/grafika/ekrany/settings_screen.md) – nakladka CanvasLayer, z menu glownego i z menu pauzy.
# Glosnosci Master/Muzyka/SFX (PixelSlider 0..1), krew pelna/ograniczona, ogranicz ruch, pelny ekran,
# pomin samouczki. UI tylko czyta Settings i wola Settings.set_value / TutorialSystem.set_skipped (przez FlowUi).
# Esc albo POWROT zamyka (sygnal closed). Krew ograniczona: ekran bez krwi w obu trybach.
extends CanvasLayer

signal closed

const PANEL := Vector2(320, 232)
const LABEL_X := 12
const CTRL_X := 156
const ROW_Y0 := 34
const ROW_H := 22

## Wiersze suwakow: klucz Settings -> klucz etykiety.
const VOLUMES: Array[Array] = [
	[&"master_volume", "SETTINGS_MASTER"],
	[&"music_volume", "SETTINGS_MUSIC"],
	[&"sfx_volume", "SETTINGS_SFX"],
]

var _sliders: Dictionary = {}   # key -> PixelSlider
var _pct: Dictionary = {}       # key -> Label
var _toggles: Dictionary = {}   # key -> [Button on, Button off]
var _back: Button
var _root: Control


func _ready() -> void:
	layer = 60
	visible = false
	_root = Control.new()
	_root.name = "Root"
	_root.size = Vector2(640, 360)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_root.add_child(MenuUi.backdrop())
	var panel := MenuUi.centered_panel(PANEL)
	panel.name = "Panel"
	_root.add_child(panel)
	var title := Label.new()
	title.name = "Title"
	title.theme_type_variation = &"Heading"
	title.text = "SETTINGS_TITLE"
	title.position = Vector2(LABEL_X, 8)
	panel.add_child(title)
	var y := ROW_Y0
	_section(panel, "SETTINGS_SOUND", y)
	y += 12
	for row: Array in VOLUMES:
		_slider_row(panel, row[0], row[1], y)
		y += 16
	y += 4
	_section(panel, "SETTINGS_GAME", y)
	y += 12
	_toggle_row(panel, &"blood_full", "SETTINGS_BLOOD", "SETTINGS_BLOOD_FULL", "SETTINGS_BLOOD_LIMITED", y)
	y += ROW_H
	_toggle_row(panel, &"reduce_motion", "SETTINGS_REDUCE_MOTION", "SETTINGS_ON", "SETTINGS_OFF", y)
	y += ROW_H
	_toggle_row(panel, &"fullscreen", "SETTINGS_FULLSCREEN", "SETTINGS_ON", "SETTINGS_OFF", y)
	y += ROW_H
	_toggle_row(panel, &"skip_tutorials", "SETTINGS_SKIP_TUTORIALS", "SETTINGS_ON", "SETTINGS_OFF", y)
	_back = MenuUi.button("MENU_BACK", &"primary", 96, 18)
	_back.name = "Back"
	_back.position = Vector2(PANEL.x - 96 - LABEL_X, PANEL.y - 18 - 10)
	_back.pressed.connect(close)
	FlowUi.wire_button(_back, true)
	panel.add_child(_back)
	var hint := UiUtil.caption(tr("SETTINGS_SAVED_HINT"), Pal.FLESH_DARK)
	hint.name = "Hint"
	hint.position = Vector2(LABEL_X, PANEL.y - 22)
	panel.add_child(hint)
	Settings.changed.connect(_refresh)


func open() -> void:
	_refresh()
	visible = true
	_back.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		FlowUi.sfx(&"ui_back")
		close()
		get_viewport().set_input_as_handled()


func _section(panel: Control, key: String, y: int) -> void:
	var l := UiUtil.caption(tr(key), Pal.FLESH_DARK)
	l.position = Vector2(LABEL_X, y)
	panel.add_child(l)
	var line := ColorRect.new()
	line.color = Pal.ASH_LIGHT
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var w := UiUtil.caption_width(tr(key))
	line.position = Vector2(LABEL_X + w + 6, y + 4)
	line.size = Vector2(PANEL.x - 2 * LABEL_X - w - 6, 1)
	panel.add_child(line)


func _slider_row(panel: Control, key: StringName, label_key: String, y: int) -> void:
	var l := UiUtil.caption(tr(label_key), Pal.BONE_SHADE)
	l.position = Vector2(LABEL_X, y)
	panel.add_child(l)
	var s := PixelSlider.new()
	s.name = String(key)
	s.position = Vector2(CTRL_X, y)
	s.value_changed.connect(func(v: float) -> void:
		FlowUi.set_setting(key, v)
		_pct[key].text = "%d%%" % roundi(v * 100.0))
	panel.add_child(s)
	_sliders[key] = s
	var p := UiUtil.caption("", Pal.BONE)
	p.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p.position = Vector2(PANEL.x - LABEL_X - 34, y)
	p.size = Vector2(34, 8)
	panel.add_child(p)
	_pct[key] = p


## Para przelacznikow (wariant Theme Tab + ButtonGroup): aktywny VOID-2, nieaktywny VOID.
func _toggle_row(panel: Control, key: StringName, label_key: String, on_key: String, off_key: String, y: int) -> void:
	var l := UiUtil.caption(tr(label_key), Pal.BONE_SHADE)
	l.position = Vector2(LABEL_X, y + 4)
	panel.add_child(l)
	var group := ButtonGroup.new()
	var buttons: Array[Button] = []
	var widths := [72, 76] if key == &"blood_full" else [48, 48]
	var x := CTRL_X
	for i in 2:
		var b := Button.new()
		b.name = "%s_%s" % [key, "on" if i == 0 else "off"]
		b.theme_type_variation = &"Tab"
		b.toggle_mode = true
		b.button_group = group
		b.text = on_key if i == 0 else off_key
		b.focus_mode = Control.FOCUS_ALL
		b.add_theme_stylebox_override(&"focus", UiUtil.frame(Pal.BONE, 1))
		b.position = Vector2(x, y)
		b.size = Vector2(widths[i], 16)
		b.custom_minimum_size = b.size
		var on := i == 0
		b.pressed.connect(func() -> void: _set_toggle(key, on))
		FlowUi.wire_button(b)
		panel.add_child(b)
		buttons.append(b)
		x += widths[i] + 2
	_toggles[key] = buttons


func _set_toggle(key: StringName, on: bool) -> void:
	if key == &"skip_tutorials":
		FlowUi.set_tutorials_skipped(on)
		return
	FlowUi.set_setting(key, on)


func _toggle_value(key: StringName) -> bool:
	if key == &"skip_tutorials":
		return FlowUi.tutorials_skipped()
	return bool(FlowUi.setting(key, false))


func _refresh() -> void:
	for key: StringName in _sliders:
		var v := float(FlowUi.setting(key, 1.0))
		(_sliders[key] as PixelSlider).set_value_no_signal(v)
		(_pct[key] as Label).text = "%d%%" % roundi(v * 100.0)
	for key: StringName in _toggles:
		var on := _toggle_value(key)
		var pair: Array = _toggles[key]
		(pair[0] as Button).set_pressed_no_signal(on)
		(pair[1] as Button).set_pressed_no_signal(not on)
