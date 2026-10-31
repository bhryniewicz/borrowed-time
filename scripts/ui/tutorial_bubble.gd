# M9: Dymek samouczka w glosie demona (docs/grafika/ekrany/tutorial_bubble.md) – CanvasLayer nad Piwnica
# i ekranem 09 (layer 50 > 30 ekranu 09, < 55 menu pauzy). Events.tutorial_shown(id, text_key) -> portret demona
# ×2 + dymek (DemonBubble/DemonName/DemonText, jak dymek w Piwnicy) + OK; tekst literka po literce
# (reduce_motion = od razu). OK: pierwszy klik dokancza tekst, drugi = TutorialSystem.dismiss();
# POMIN WSZYSTKIE = TutorialSystem.skip_all(). Events.tutorial_closed chowa dymek. Pauze robi TutorialSystem.
# Pod dymkiem szachownica VOID (dithering, MenuUi.backdrop) lapie mysz – gra stoi, uwaga na dymku. Krew: dymek bez krwi w obu trybach.
extends CanvasLayer

const WIDTH := 360
const PORTRAIT := 42
## Pozycja w Piwnicy: srodek sceny 480 px; na ekranie 09 (zycie skonczone): srodek ekranu.
const CELLAR_X := 60
const SCREEN_X := 140
const Y := 138

var tutorial_id: StringName = &""
var _type_tween: Tween
var _blocker: Control
var _box: Control
var _text: Label
var _ok: Button
var _skip_all: Button


func _ready() -> void:
	layer = 50
	visible = false
	_blocker = MenuUi.backdrop()
	_blocker.name = "Blocker"
	add_child(_blocker)
	_box = Control.new()
	_box.name = "Box"
	_box.size = Vector2(WIDTH, 90)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	var portrait := MenuUi.demon_portrait(2)
	portrait.position = Vector2.ZERO
	_box.add_child(portrait)
	var bubble := PanelContainer.new()
	bubble.name = "Bubble"
	bubble.theme_type_variation = &"DemonBubble"
	bubble.position = Vector2(PORTRAIT + 4, 0)
	bubble.custom_minimum_size = Vector2(WIDTH - PORTRAIT - 4, 0)
	_box.add_child(bubble)
	var vb := VBoxContainer.new()
	vb.name = "VBox"
	vb.add_theme_constant_override(&"separation", 2)
	bubble.add_child(vb)
	var nm := Label.new()
	nm.name = "Name"
	nm.theme_type_variation = &"DemonName"
	nm.text = "DEMON_NAME"
	vb.add_child(nm)
	_text = Label.new()
	_text.name = "Text"
	_text.theme_type_variation = &"DemonText"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(WIDTH - PORTRAIT - 4 - 12, 0)
	vb.add_child(_text)
	var row := HBoxContainer.new()
	row.name = "Buttons"
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override(&"separation", 4)
	vb.add_child(row)
	_skip_all = MenuUi.button("TUT_SKIP_ALL", &"secondary", 104, 16)
	_skip_all.name = "SkipAll"
	_skip_all.pressed.connect(_on_skip_all)
	FlowUi.wire_button(_skip_all, true)
	row.add_child(_skip_all)
	_ok = MenuUi.button("TUT_OK", &"primary", 48, 16)
	_ok.name = "Ok"
	_ok.pressed.connect(_on_ok)
	FlowUi.wire_button(_ok)
	row.add_child(_ok)
	if Events.has_signal(&"tutorial_shown"):
		Events.connect(&"tutorial_shown", show_tutorial)
	if Events.has_signal(&"tutorial_closed"):
		Events.connect(&"tutorial_closed", _on_closed)


func show_tutorial(id: StringName, text_key: String) -> void:
	tutorial_id = id
	_box.position = Vector2(SCREEN_X if Hourglass.is_life_over() else CELLAR_X, Y)
	visible = true
	if _type_tween != null:
		_type_tween.kill()
	_type_tween = MenuUi.type_text(self, _text, tr(text_key))
	_ok.grab_focus()


func _on_ok() -> void:
	if _type_tween != null and _type_tween.is_running():
		_type_tween.kill()
		_text.visible_characters = -1
		return
	if FlowUi.tutorials() != null:
		FlowUi.dismiss_tutorial()
	else:
		_on_closed(tutorial_id)


func _on_skip_all() -> void:
	var t := FlowUi.tutorials()
	if t != null and t.has_method(&"skip_all"):
		t.call(&"skip_all")
	else:
		_on_closed(tutorial_id)


func _on_closed(id: StringName) -> void:
	if id != tutorial_id and tutorial_id != &"":
		return
	tutorial_id = &""
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"ui_accept"):
		_on_ok()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_cancel"):
		# Esc nie otwiera menu pauzy pod dymkiem – zamyka dymek jak OK.
		FlowUi.sfx(&"ui_back")
		if _type_tween != null:
			_type_tween.kill()
		_text.visible_characters = -1
		_on_ok()
		get_viewport().set_input_as_handled()
