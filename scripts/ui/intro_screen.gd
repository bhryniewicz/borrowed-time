# Intro HD (M12; 03_ekrany §16 „Intro – plansze” 560×200 → HD 1680×600, spec docs/grafika/ekrany/menu.md).
# Raz na instalację po ostrzeżeniu (main.gd: !Settings.intro_seen). Plansze z DB.intro (data/intro.json, Q-217):
# ilustracja `art_id` ×3 (krew ograniczona + `reduced` → `<art_id>_reduced`), awatar demona i dymek `bone` z tekstem
# `text_key` pisanym literka po literce (blipy demona przez AudioHub), `n / 5`, SKIP / NEXT. Enter/klik: najpierw
# dopisuje tekst, potem następna plansza; Esc = SKIP. Koniec/SKIP → Settings.set_value(intro_seen, true) – main.gd
# idzie dalej. reduce_motion: tekst od razu.
class_name IntroScreen
extends Control

const ART_POS := Vector2(120, 72)
const ART_SCALE := 3

var _slides: Array = []
var _i := 0
var _art: TextureRect
var _who: Label
var _line: Label
var _count: Label
var _next: Button
var _skip: Button
var _hint: HBoxContainer
var _t := 0.0
var _char_s := 0.03


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	MenuBits.backdrop(self)
	_slides = DB.intro if DB.intro is Array else []
	var cps := float(DB.balance.get_value("tutorial.blip_chars_per_s", 33.0))
	_char_s = 1.0 / cps if cps > 0.0 else 0.03
	_build()
	_show(0)
	EventBus.settings_changed.connect(func(p: Dictionary) -> void:
		if str(p.get("key", "")) == "blood_mode":
			_show_art())


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_relabel()
		_show(_i)


func _build() -> void:
	var border := ColorRect.new()
	border.color = Pal.INK
	border.position = ART_POS - Vector2(4, 4)
	border.size = Vector2(560 * ART_SCALE + 8, 200 * ART_SCALE + 8)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(border)
	_art = TextureRect.new()
	_art.position = ART_POS
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)
	_count = UiBits.label("", &"LabelTitle", Pal.FLESH)
	_count.position = Vector2(1680, 24)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count.custom_minimum_size = Vector2(120, 0)
	add_child(_count)
	var av := UiBits.panel(&"PanelAvatar")
	av.position = Vector2(120, 716)
	av.custom_minimum_size = Vector2(120, 120)
	var face := UiAssets.sprite(&"demon_portrait", 4)
	var cc := CenterContainer.new()
	cc.add_child(face)
	av.add_child(cc)
	add_child(av)
	var bubble := UiBits.panel(&"PanelSpeech")
	bubble.position = Vector2(272, 716)
	bubble.custom_minimum_size = Vector2(1528, 188)
	bubble.mouse_filter = Control.MOUSE_FILTER_STOP
	bubble.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_advance())
	var bc := UiBits.vbox(8)
	_who = UiBits.label("", &"LabelSpeechWho")
	_who.uppercase = true
	bc.add_child(_who)
	_line = UiBits.label("", &"LabelSpeech")
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size = Vector2(1480, 0)
	_line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	bc.add_child(_line)
	bubble.add_child(bc)
	add_child(bubble)
	_skip = MenuBits.button("", &"ButtonMenu", 300)
	_skip.position = Vector2(120, 960)
	_skip.pressed.connect(_finish)
	add_child(_skip)
	_next = MenuBits.button("", &"ButtonPrimary", 300)
	_next.position = Vector2(1500, 960)
	_next.pressed.connect(_advance)
	add_child(_next)
	_relabel()


func _relabel() -> void:
	_who.text = tr("HUD_SPEECH_WHO")
	_skip.text = tr("UI_INTRO_SKIP")
	_next.text = tr("UI_INTRO_NEXT")
	if _hint != null:
		_hint.queue_free()
	_hint = CharBits.key_hints([[["ENTER"], tr("UI_INTRO_NEXT")], [["ESC"], tr("UI_INTRO_SKIP")]])
	_hint.position = Vector2(760, 980)
	add_child(_hint)


func _show(i: int) -> void:
	if _slides.is_empty():
		_finish()
		return
	_i = clampi(i, 0, _slides.size() - 1)
	var s: Dictionary = _slides[_i]
	_count.text = "%d / %d" % [_i + 1, _slides.size()]
	_line.text = tr(str(s.get("text_key", "")))
	_show_art()
	_t = 0.0
	_line.visible_characters = -1 if Settings.reduce_motion else 0
	_next.text = tr("UI_INTRO_BEGIN") if _i == _slides.size() - 1 else tr("UI_INTRO_NEXT")
	_next.grab_focus.call_deferred()


func _show_art() -> void:
	if _slides.is_empty():
		return
	var s: Dictionary = _slides[_i]
	var id := StringName(str(s.get("art_id", "")))
	if bool(s.get("reduced", false)) and Settings.blood_mode == &"reduced" and UiAssets.has(StringName("%s_reduced" % id)):
		id = StringName("%s_reduced" % id)
	UiAssets.set_sprite(_art, id, ART_SCALE)


func _process(delta: float) -> void:
	if _line.visible_characters < 0:
		return
	_t += delta
	while _t >= _char_s and _line.visible_characters >= 0:
		_t -= _char_s
		MenuBits.blip(_line.text, _line.visible_characters)
		_line.visible_characters += 1
		if _line.visible_characters >= _line.get_total_character_count():
			_line.visible_characters = -1


func _advance() -> void:
	if _line.visible_characters >= 0:
		_line.visible_characters = -1
		return
	AudioHub.play("ui_click")
	if _i + 1 >= _slides.size():
		_finish()
	else:
		_show(_i + 1)


func _finish() -> void:
	set_process(false)
	Settings.set_value(&"intro_seen", true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		AudioHub.play("ui_back")
		_finish()
		get_viewport().set_input_as_handled()
