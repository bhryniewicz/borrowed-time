# Ostrzeżenie o treściach HD (M12; 03_ekrany §16 „Intro – ostrzeżenie” w HD, spec docs/grafika/ekrany/menu.md).
# Raz na instalację, przed intro (main.gd: !Settings.content_warning_seen). Znak „18” w ramce `alarm` (utrata /
# zagrożenie – treści dla dorosłych), PEGI 18, akapit, wybór krwi na dwóch kartach z podglądem (Łoże + ofiara,
# plamy tylko na karcie FULL). CONTINUE wyłączone do wyboru; wybór → Settings.set_value(blood_mode) od razu,
# CONTINUE → Settings.set_value(content_warning_seen, true) – main.gd idzie dalej. Ekran sam nie pokazuje krwi poza
# podglądem karty FULL (świadomy wybór gracza).
class_name ContentWarningScreen
extends Control

const WIN_W := 1320

var _chosen := false
var _cards: Dictionary = {}
var _continue: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	MenuBits.backdrop(self)
	_build()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		for c in get_children():
			c.queue_free()
		MenuBits.backdrop.call_deferred(self)
		_build.call_deferred()


func _build() -> void:
	var col := MenuBits.window(self, WIN_W, 24)
	var head := UiBits.hbox(24)
	head.alignment = BoxContainer.ALIGNMENT_BEGIN
	var badge := UiBits.panel(&"PanelMenuAlarm")
	badge.custom_minimum_size = Vector2(96, 96)
	var n := UiBits.label("18", &"LabelPlaque", Pal.ALARM)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_child(n)
	head.add_child(badge)
	var tc := UiBits.vbox(8)
	tc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var t := UiBits.label(tr("UI_WARN_TITLE"), &"LabelPlaque", Pal.BONE)
	t.uppercase = true
	tc.add_child(t)
	tc.add_child(UiBits.label("PEGI 18", &"LabelTitle", Pal.FLESH))
	head.add_child(tc)
	col.add_child(head)
	col.add_child(MenuBits.body(tr("UI_WARN_BODY")))
	var q := UiBits.label(tr("UI_WARN_CHOOSE"), &"LabelTitle", Pal.BONE)
	q.uppercase = true
	col.add_child(q)
	var cards := UiBits.hbox(24)
	cards.add_child(_card(&"full", "UI_WARN_FULL", "UI_WARN_FULL_DESC"))
	cards.add_child(_card(&"reduced", "UI_WARN_REDUCED", "UI_WARN_REDUCED_DESC"))
	col.add_child(cards)
	var foot := UiBits.hbox(18)
	var note := UiBits.label(tr("UI_WARN_LATER"), &"LabelLabel", Pal.FLESH)
	note.uppercase = true
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(note)
	_continue = MenuBits.button(tr("UI_CONTINUE_CAPS"), &"ButtonPrimary", 320)
	_continue.disabled = not _chosen
	_continue.tooltip_text = "" if _chosen else tr("UI_WARN_PICK_FIRST")
	_continue.pressed.connect(func() -> void:
		AudioHub.play("ui_click")
		Settings.set_value(&"content_warning_seen", true))
	foot.add_child(_continue)
	col.add_child(foot)
	_refresh()


func _card(mode: StringName, title_key: String, desc_key: String) -> PanelContainer:
	var p := UiBits.panel(&"PanelChoice")
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.custom_minimum_size = Vector2((WIN_W - 80 - 24) / 2, 0)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var c := UiBits.vbox(14)
	p.add_child(c)
	var t := UiBits.label(tr(title_key), &"LabelTitle", Pal.BONE)
	t.uppercase = true
	c.add_child(t)
	c.add_child(MenuBits.body(tr(desc_key)))
	c.add_child(_preview(mode))
	p.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_pick(mode))
	_cards[mode] = p
	return p


## Podgląd 528×180: posadzka `void-2`, Łoże ×2 i ofiara ×3; FULL – plamy `stain_*` ×3, REDUCED – `_reduced`, bez plam.
func _preview(mode: StringName) -> Control:
	var box := UiBits.panel(&"PanelSlotDark")
	box.custom_minimum_size = Vector2(0, 186)
	var art := Control.new()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.clip_contents = true
	box.add_child(art)
	var red := mode == &"reduced"
	var m := UiAssets.sprite(&"machine_rack_reduced" if red else &"machine_rack", 2)
	m.position = Vector2(210, 30)
	art.add_child(m)
	var v := UiAssets.sprite(&"victim_light", 3)
	v.position = Vector2(60, 66)
	art.add_child(v)
	if not red:
		for s: Array in [[&"stain_2", Vector2(330, 132)], [&"stain_1", Vector2(180, 150)], [&"stain_3", Vector2(400, 150)]]:
			var st := UiAssets.sprite(s[0], 3)
			st.position = s[1]
			art.add_child(st)
	return box


func _pick(mode: StringName) -> void:
	AudioHub.play("ui_click")
	_chosen = true
	Settings.set_value(&"blood_mode", mode)
	_refresh()


func _refresh() -> void:
	for mode: StringName in _cards:
		(_cards[mode] as PanelContainer).theme_type_variation = &"PanelChoiceOn" \
			if _chosen and Settings.blood_mode == mode else &"PanelChoice"
	if _continue != null:
		_continue.disabled = not _chosen
		_continue.tooltip_text = "" if _chosen else tr("UI_WARN_PICK_FIRST")
		if _chosen:
			_continue.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_left"):
		_pick(&"full")
	elif event.is_action_pressed(&"ui_right"):
		_pick(&"reduced")
	else:
		return
	get_viewport().set_input_as_handled()
