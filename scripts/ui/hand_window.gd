# Okno Ręki (Piwnica v4 §6, zrzut `piwnica_otwarta_reka_klik_w_karte_zagranie`; kamień M8 §5 `hand_window`): panel
# nad przyciskiem `HAND n/m` na dolnym pasku – nagłówek `HAND` + `n / m · CLICK A CARD TO PLAY IT`, sloty
# `HandSlot` (2 na start; 3. zablokowany `+1 SLOT · SCAR TREE PERK`, gdy perk Deeper Pockets jeszcze niewyryty –
# D18, max 3). Klik karty = zagranie (`decide(play_card {index})`, E4 – bez celowania), okno się zamyka; Esc / klik
# obok zamyka (`closed` → Piwnica woła `close_hand`). Czas płynie (okno nie pauzuje – `open_hand`/`close_hand` bez
# pauzy). Stan Ręki z `show_hand()` – snapshot `run.hand {cards, slots, max_slots, open}` (Piwnica). Nic nie liczy.
class_name HandWindow
extends PanelContainer

signal closed
signal played(index: int)

const AT := Vector2(44, 470)  # w PlayField (makieta v4: nad przyciskiem HAND (44, 974))

var _title_info: Label
var _slots: HBoxContainer
var _why: Label  # powód odrzucenia `play_card` (Q-163: card_not_ready / card_failed) – karta zostaje w Ręce


func _ready() -> void:
	position = AT
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override(&"panel", SchemBits.flat(Pal.VOID_2, 4, Vector4(20, 16, 20, 16)))
	var col := UiBits.vbox(14)
	var head := UiBits.hbox(16)
	var t := UiBits.label(tr("UI_HAND_TITLE"), &"LabelTitle")
	t.uppercase = true
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	_title_info = UiBits.label("", &"LabelLabel", Pal.BONE_SHADE)
	_title_info.uppercase = true
	head.add_child(_title_info)
	col.add_child(head)
	_slots = UiBits.hbox(24)
	_slots.alignment = BoxContainer.ALIGNMENT_BEGIN
	col.add_child(_slots)
	_why = UiBits.label("", &"LabelLabel", Pal.BONE)
	_why.uppercase = true
	_why.visible = false
	col.add_child(_why)
	add_child(col)
	visibility_changed.connect(func() -> void: _show_why(""))


## {cards: [karta…], slots: n, max_slots: m} – karty z kluczami nazw/opisów i `kind` (summon/pact).
func show_hand(h: Dictionary) -> void:
	var cards: Array = h.get("cards", [])
	var slots := int(h.get("slots", 2))
	var max_slots := maxi(int(h.get("max_slots", slots)), slots)
	_title_info.text = tr("UI_HAND_HINT_FMT").format({"n": cards.size(), "m": slots})
	UiBits.clear(_slots)
	var blocked := _blocked()
	for i in max_slots:
		var s := HandSlot.new()
		if i < cards.size():
			s.setup(i, &"card", cards[i], CardBits.why_text(str(blocked.get(i, ""))))
		elif i < slots:
			s.setup(i, &"empty")
		else:
			s.setup(i, &"locked")
		s.pressed.connect(func(idx: int) -> void:
			played.emit(idx)
			var r := GameAPI.decide({"id": "play_card", "params": {"index": idx}})
			if not bool(r.get("ok", false)):
				_show_why(_reject_why(r)))
		_slots.add_child(s)
	reset_size()


## {indeks: why_disabled} kart Ręki, których nie da się zagrać (available_actions – UI nie sprawdza reguł).
func _blocked() -> Dictionary:
	var out := {}
	for a: Dictionary in GameAPI.available_actions():
		if str(a.get("id", "")) == "play_card" and not bool(a.get("enabled", false)):
			out[int((a.get("params", {}) as Dictionary).get("index", -1))] = str(a.get("why_disabled", ""))
	return out


## Powód odrzucenia z wyniku decide: `why_disabled` (akcja niedostępna) albo `reason` (np. card_failed).
func _reject_why(r: Dictionary) -> String:
	var res: Variant = r.get("result", {})
	var why := str((res as Dictionary).get("why_disabled", "")) if res is Dictionary else ""
	return why if why != "" else str(r.get("reason", ""))


func _show_why(why: String) -> void:
	_why.text = CardBits.why_text(why)
	_why.visible = _why.text != ""
	reset_size()


func _unhandled_input(e: InputEvent) -> void:
	if not visible:
		return
	if e.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()
	elif e is InputEventMouseButton and (e as InputEventMouseButton).pressed \
			and not get_global_rect().has_point((e as InputEventMouseButton).global_position):
		closed.emit()
