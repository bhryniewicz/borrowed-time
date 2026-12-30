# Plansza odblokowania postaci (ScreenCharacterUnlock) – układ z 21.12.2026 (życzenie autora): ilustracja nowej
# postaci na cały ekran (`char_screen_<id>`), malowana na oczach gracza przez niewidzialną rękę pędzlem
# (CharPaintStage; „Ogranicz ruch” – przenikanie z gruntu). Pod koniec malowania pojawiają się na dole, na jednej
# osi pionowej (środek ekranu, autor 30.12.2026): napis `NEW CHARACTER UNLOCKED` – ten sam nagłówek co „Co dalej?”
# (ChoiceFullscreen.head_label), łagodnie pulsujący (`ui.unlock_caption`; „Ogranicz ruch” – stoi) – a pod nim jeden
# przycisk dalej (bez „zagraj jako”). Klik / Enter / Esc / Spacja w trakcie malowania – obraz od razu gotowy;
# dopiero następne naciśnięcie przechodzi dalej.
# Dopiero gdy obraz jest gotowy, z lewej wsuwa się karta pracownika nowej postaci – ten sam druk co na wyborze postaci
# (CharInfoBody.card, ruch CharEnterPanel; „Ogranicz ruch” – od razu).
# Pokazywana po rozliczeniu, przed podsumowaniem (kolejka `start_flow.unlocks_pending`). Bez demona.
# Akcja: `continue_unlock`.
class_name CharacterUnlockScreen
extends Control

const MARGIN := 32
const AXIS_X := 960.0  # wspólna oś napisu i przycisku
const CAPTION_GAP := 16.0  # dół napisu nad przyciskiem
const UI_FADE_S := 0.4

var args: Dictionary = {}
var _c: Dictionary = {}
var _art: CharPaintStage
var _info: Control
var _ui: Array[CanvasItem] = []


func setup(p_args: Dictionary) -> void:
	args = p_args


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var snap := GameAPI.snapshot()
	var chars := CharBits.characters(snap)
	var id := str(args.get("character", ""))
	if id == "":
		var pend: Array = (snap.get("start_flow", {}) as Dictionary).get("unlocks_pending", [])
		id = str(pend[0]) if not pend.is_empty() else ""
	_c = chars[CharBits.find(chars, id)] if not chars.is_empty() else {}
	var under := ColorRect.new()
	under.color = Pal.INK
	under.size = Vector2(1920, 1080)
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(under)
	_art = CharPaintStage.new()
	_art.size = Vector2(1920, 1080)
	add_child(_art)
	_info = CharInfoBody.card()
	_info.position = CharInfoBody.CARD_POS
	_info.visible = false
	ScreenFit.mark(_info, &"start", &"start")
	add_child(_info)
	CharInfoBody.fill(CharInfoBody.body_of(_info), _c)
	var caption := _caption()
	add_child(caption)
	var b := ArrowButton.forward("UI_CONTINUE_CAPS")
	b.name = "Continue"
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(_continue)
	ScreenFit.mark(b, &"center", &"end")
	add_child(b)
	b.position = Vector2(AXIS_X - b.size.x * 0.5, 1080.0 - MARGIN - b.size.y)
	caption.size = caption.get_combined_minimum_size()
	caption.position = Vector2(AXIS_X - caption.size.x * 0.5, b.position.y - CAPTION_GAP - caption.size.y)
	_ui = [caption, b]
	for c in _ui:
		c.visible = false
	_art.ui_cue.connect(_show_ui)
	_art.finished.connect(_show_info)
	_art.paint(str(_c.get("id", "")))  # niewidzialna ręka maluje postać
	ScreenFit.attach(self)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


## Napis tym samym krojem, rozmiarem i kolorem co tytuł „Co dalej?”.
func _caption() -> Label:
	var l := ChoiceFullscreen.head_label(tr("UI_NEW_CHARACTER_UNLOCKED"), ChoiceFullscreen.TITLE_PX, Pal.BONE)
	l.name = "Caption"
	ScreenFit.mark(l, &"center", &"end")
	return l


## Łagodny puls napisu: przygasa do `alpha_min` i wraca, w kółko.
func _pulse(caption: CanvasItem) -> void:
	var half := _pulse_num("period_s") * 0.5
	var tw := create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(caption, "modulate:a", _pulse_num("alpha_min"), half)
	tw.tween_property(caption, "modulate:a", 1.0, half)


static func _pulse_num(key: String) -> float:
	return float(DB.balance.get_value("ui.unlock_caption." + key, 1.0))


## Pod koniec malowania: napis i przycisk wyłaniają się, napis zaczyna pulsować.
func _show_ui() -> void:
	for c in _ui:
		c.visible = true
		if Settings.reduce_motion:
			continue
		c.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(c, "modulate:a", 1.0, UI_FADE_S)
		if c.name == &"Caption":
			tw.tween_callback(_pulse.bind(c))


## Obraz gotowy – karta pracownika.
func _show_info() -> void:
	_info.visible = true
	CharEnterPanel.new(_info).enter()


## W trakcie malowania – najpierw dokończ obraz; potem dalej.
func _continue() -> void:
	if _art.busy():
		_art.skip()
		return
	GameAPI.decide({"id": "play_as", "params": {"character": str(args.get("character", ""))}})  # zaznacza nową postać


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and _art.busy():
		accept_event()
		_art.skip()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or event.is_echo():
		return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_continue()
