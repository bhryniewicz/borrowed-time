# Ręka otwarta – pełnoekranowa nakładka Piwnicy v3 J4 (pakiet J4-F; wzór `Screens/cellar-j4/hand` i `flow/12`,
# `assets/UI/hand-open.png`): przyciemnienie (półprzezroczysty `void`, jak nakładki menu v3), `YOUR HAND` (Silkscreen
# 64), `n / m · PICK ONE TO PLAY · TIME KEEPS RUNNING` (16), karty Ręki `FateCard` 240×344 co 356 px wyśrodkowane
# na ekranie, pod każdą `PLAY` (najechana karta – obrys `bone` 4 i `PLAY` główny `blood`, pozostałe drugorzędne).
# Klik w kartę albo `PLAY` = zagranie: `decide(play_card {index})` (te same akcje co dawne okno Ręki, E4 – bez
# celowania). Niegrywalna karta (available_actions `play_card` enabled=false) – przygaszona, `PLAY` wyłączony,
# powód w podpowiedzi. Zamknięcie: karta z X w miejscu wachlarza, Esc, klik obok kart → `closed` (warstwa woła
# `close_hand`). Czas płynie (bez pauzy). Stan z `show_hand(run.hand)`. Nic nie liczy.
class_name J4HandOverlay
extends Control

signal closed
signal played(index: int)

const TITLE_Y := 140.0
const SUB_Y := 212.0
const CARD_TOP := 311.0
const STEP := 356.0
const BTN := Vector2(192, 48)
const BTN_Y := 730.0
const WHY_Y := 800.0
const CLOSE_AT := Vector2(66, 958)
const CLOSE := Vector2(64, 86)

var _title: Label
var _sub: Label
var _row: Control
var _why: Label
var _close: TextureRect
var _hover := -1
var _buttons: Array[Button] = []
var _outlines: Array[Control] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	MenuBits.dim(self).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = J4Bits.label(tr("UI_J4_HAND_TITLE"), &"LabelTimer")
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_title.position.y = TITLE_Y
	add_child(_title)
	_sub = J4Bits.label("", &"LabelLabel", Pal.BONE_SHADE)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_sub.position.y = SUB_Y
	add_child(_sub)
	_row = Control.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_row)
	_why = J4Bits.label("", &"LabelLabel", Pal.BONE)
	_why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_why.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_why.position.y = WHY_Y
	_why.visible = false
	add_child(_why)
	_close = UiAssets.boxed(&"j4f_hand_close_card", CLOSE)
	# Z01: karta zamknięcia na miejscu wachlarza Ręki – przy dolnej krawędzi także na wyższym ekranie (aspect expand)
	CharBits.pin(_close, Vector2(0, 1), CLOSE_AT - Vector2(0, 1080))
	_close.size = CLOSE
	_close.tooltip_text = tr("UI_J4_HAND_CLOSE")
	J4Bits.clickable(_close, func() -> void: closed.emit())
	add_child(_close)
	gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			accept_event()
			closed.emit())
	visibility_changed.connect(func() -> void: _show_why(""))


## {cards: [karta…], slots: n, max_slots: m} – snapshot `run.hand`.
func show_hand(h: Dictionary) -> void:
	var cards: Array = h.get("cards", [])
	var slots := int(h.get("slots", 2))
	_sub.text = tr("UI_J4_HAND_SUB_FMT").format({"n": cards.size(), "m": slots}) if not cards.is_empty() \
		else tr("UI_J4_HAND_NONE")
	UiBits.clear(_row)
	_buttons.clear()
	_outlines.clear()
	_hover = -1
	var blocked := _blocked()
	var n := cards.size()
	for i in n:
		var cx := 960.0 + (i - (n - 1) * 0.5) * STEP
		var x := roundf(cx - CardBits.CARD.x * 0.5)
		var why := CardBits.why_text(str(blocked.get(i, "")))
		var hl := Control.new()  # obrys `bone` najechanej karty
		hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hl.position = Vector2(x, CARD_TOP)
		CardBits.outline(hl, CardBits.CARD, Pal.BONE, 4, 8)
		hl.visible = false
		_row.add_child(hl)
		_outlines.append(hl)
		var fc := FateCard.new()
		var c: Dictionary = (cards[i] as Dictionary).duplicate()
		c["revealed"] = true
		fc.position = Vector2(x, CARD_TOP)
		TutorialHint.tag(fc, "hand_card")  # samouczek modalny (D250): karta Ręki (pierwsza widoczna)
		_row.add_child(fc)
		fc.set_card(c)
		if why != "":
			fc.set_state(false, false, true)
			fc.tooltip_text += "\n" + why
		else:
			fc.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		fc.pressed.connect(_play.bind(i))
		fc.mouse_entered.connect(_set_hover.bind(i))
		var b := Button.new()
		b.text = tr("UI_J4_HAND_PLAY")
		b.theme_type_variation = &"ButtonSecondary"
		b.custom_minimum_size = BTN
		b.size = BTN
		b.position = Vector2(roundf(cx - BTN.x * 0.5), BTN_Y)
		b.disabled = why != ""
		b.tooltip_text = why
		b.pressed.connect(_play.bind(i))
		b.mouse_entered.connect(_set_hover.bind(i))
		_row.add_child(b)
		_buttons.append(b)
	var first := -1  # domyślnie podświetlona pierwsza grywalna karta
	for k in _buttons.size():
		if not _buttons[k].disabled:
			first = k
			break
	_set_hover(first)


func _set_hover(i: int) -> void:
	_hover = i
	for k in _buttons.size():
		var on := k == i
		_buttons[k].theme_type_variation = &"ButtonPrimary" if on else &"ButtonSecondary"
		_outlines[k].visible = on and not _buttons[k].disabled


func _play(i: int) -> void:
	played.emit(i)
	var r := GameAPI.decide({"id": "play_card", "params": {"index": i}})
	if not bool(r.get("ok", false)):
		_show_why(_reject_why(r))


## {indeks: why_disabled} kart, których nie da się zagrać (available_actions – UI nie sprawdza reguł).
func _blocked() -> Dictionary:
	var out := {}
	for a: Dictionary in GameAPI.available_actions():
		if str(a.get("id", "")) == "play_card" and not bool(a.get("enabled", false)):
			out[int((a.get("params", {}) as Dictionary).get("index", -1))] = str(a.get("why_disabled", ""))
	return out


func _reject_why(r: Dictionary) -> String:
	var res: Variant = r.get("result", {})
	var why := str((res as Dictionary).get("why_disabled", "")) if res is Dictionary else ""
	return why if why != "" else str(r.get("reason", ""))


func _show_why(why: String) -> void:
	_why.text = CardBits.why_text(why)
	_why.visible = _why.text != ""


func _unhandled_input(e: InputEvent) -> void:
	if visible and e.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()
