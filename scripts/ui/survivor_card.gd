# Karta Ocalonego przy Maszynie (M6 §2, §5 `survivor_card.tscn`; makieta ScreenCellar v4 – karta SURVIVOR, ramka
# `grace`; spec docs/grafika/ekrany/choir.md §Karta). Nad płytą Maszyny, przesunięta w prawo; nie blokuje Maszyny.
# Treść: ofiara z opaską ×2, rodzaj (`LIGHT` / `INNOCENT` / Szczególny), trzy przyciski z liczbami:
# `CHOIR +5/20S` (`preview.income`/`every_s` akcji), `ALEMBIC · 3:00` (`preview.time_s`; tooltip = tabela
# losowań rodzaju `preview.table`), `RECRUIT · 0:15` (cena z akcji, 0 → `FREE`) → ClassChoice; pasek
# `TO THE CHOIR IN 0:12` (`MeterGrace`, `left_s / total_s`). Rzadki: ramka `alarm` pulsuje 2 kl.
# (alarm ↔ scab co 0,5 s; „Ogranicz ruch” → stale alarm), `DECIDE · 0:27`, bez auto-Chóru.
# Zablokowane: `CHOIR FULL`, `NO FREE KETTLE`, powód rekrutacji (`why_disabled`). Nic nie liczy.
# Zwinięta (domyślnie, gdy kart jest kilka): ofiara, rodzaj, pasek i czas `0:12` – 150 px nad Maszyną, bez nakładania
# na sąsiednie kolumny (co 160); klik → rozwinięta (`expand_requested`; Posadzka rozwija jedną naraz).
class_name SurvivorCard
extends PanelContainer

signal expand_requested(survivor_id: int)

const WIDTH := 300
const WIDTH_SMALL := 150
const BTN_H := 36
const PULSE_S := 0.5
const VICTIM_SCALE := 2

var survivor: Dictionary = {}
var survivor_id := -1

var _title: Label
var _kind: Label
var _victim: Control
var _choir: Button
var _alembic: Button
var _recruit: Button
var _bar: ProgressBar
var _bar_label: Label
var _choice: ClassChoice = null
var _acts: Array = []
var _pulse_t := 0.0
var _pulse_on := true
var _victim_key := ""
var _right: VBoxContainer
var _buttons: Array[Button] = []
## Rozwinięta: trzy przyciski i pełny opis paska; zwinięta: tylko ofiara, rodzaj, pasek, czas.
var expanded := true:
	set(v):
		if expanded == v:
			return
		expanded = v
		if is_node_ready():
			_apply_expanded()
			if not survivor.is_empty():
				sync(survivor, _acts)


func _ready() -> void:
	TutorialHint.tag(self, "survivor_card")
	custom_minimum_size = Vector2(WIDTH, 0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var col := UiBits.vbox(6)
	var head := UiBits.hbox(10)  # ofiara ×2 po lewej, nazwa i trzy przyciski po prawej (karta niska – nie zasłania ściany)
	head.alignment = BoxContainer.ALIGNMENT_BEGIN
	_victim = Control.new()
	_victim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_victim.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(_victim)
	var right := UiBits.vbox(4)
	_right = right
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var names := UiBits.hbox(6)
	names.alignment = BoxContainer.ALIGNMENT_BEGIN
	_title = UiBits.label(tr("UI_SURVIVOR"), &"LabelLabel")
	names.add_child(_title)
	_kind = UiBits.label("", &"LabelLabel", Pal.BONE_SHADE)
	names.add_child(_kind)
	right.add_child(names)
	_choir = _button(func() -> void: _decide("choir"))
	right.add_child(_choir)
	_alembic = _button(func() -> void: _decide("alembic"))
	right.add_child(_alembic)
	_recruit = _button(_open_choice)
	right.add_child(_recruit)
	head.add_child(right)
	col.add_child(head)
	_bar = ProgressBar.new()
	_bar.theme_type_variation = &"MeterGrace"
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.custom_minimum_size = Vector2(0, 12)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_bar)
	_bar_label = UiBits.label("", &"LabelLabel", Pal.BONE_SHADE)
	col.add_child(_bar_label)
	add_child(col)
	_buttons = [_choir, _alembic, _recruit]
	gui_input.connect(func(e: InputEvent) -> void:
		if not expanded and e is InputEventMouseButton and (e as InputEventMouseButton).pressed \
				and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			expand_requested.emit(survivor_id))
	_apply_expanded()
	if not survivor.is_empty():
		sync(survivor, _acts)


func _apply_expanded() -> void:
	for b in _buttons:
		b.visible = expanded
	_title.visible = expanded
	custom_minimum_size = Vector2(WIDTH if expanded else WIDTH_SMALL, 0)
	mouse_default_cursor_shape = Control.CURSOR_ARROW if expanded else Control.CURSOR_POINTING_HAND
	tooltip_text = "" if expanded else tr("UI_SURVIVOR")
	if not expanded:
		_close_choice()
	reset_size()


func _button(cb: Callable) -> Button:
	var b := RoomBits.small_button("")
	b.custom_minimum_size = Vector2(0, BTN_H)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(cb)
	return b


## Dane Ocalonego (wpis `run.survivors[]`) i bieżące akcje (available_actions).
func sync(s: Dictionary, acts: Array) -> void:
	survivor = s
	survivor_id = int(s.get("id", -1))
	_acts = acts
	if not is_node_ready():
		return
	var rare := SurvivorBits.is_rare(s)
	_kind.text = ("· %s" if expanded else "%s") % SurvivorBits.kind_text(s)
	var vkey := "%s|%s" % [SurvivorBits.weight_of(s), s.get("kind", "")]
	if vkey != _victim_key:
		_victim_key = vkey
		UiBits.clear(_victim)
		var vv := SurvivorBits.victim_view(s, VICTIM_SCALE)
		_victim.add_child(vv)
		_victim.custom_minimum_size = vv.size
	var choir := SurvivorBits.survivor_action(acts, survivor_id, "choir")
	var alem := SurvivorBits.survivor_action(acts, survivor_id, "alembic")
	var rec := SurvivorBits.survivor_action(acts, survivor_id, "recruit")
	if rec.is_empty():
		rec = SurvivorBits.survivor_action(acts, survivor_id, "recruit", SurvivorBits.CLASSES[0])
	_set_btn(_choir, choir, _choir_text(s, choir), "UI_CHOIR_FULL")
	_set_btn(_alembic, alem, tr("UI_ALEMBIC_FMT").format({"t": SurvivorBits.mmss(_alembic_s(alem))}), "UI_NO_KETTLE")
	_alembic.tooltip_text = _table_tip(alem)
	_set_btn(_recruit, _any_recruit(), tr("UI_RECRUIT_FMT").format({"t": SurvivorBits.sand_text(rec)}), "")
	var total := float(s.get("total_s", 0.0))
	var left := float(s.get("left_s", 0.0))
	_bar.theme_type_variation = &"MeterStreak" if rare else &"MeterGrace"
	_bar.value = clampf(left / total, 0.0, 1.0) if total > 0.0 else 0.0
	if not expanded:
		_bar_label.text = SurvivorBits.mmss(left)
	elif rare:
		_bar_label.text = tr("UI_DECIDE_IN").format({"t": SurvivorBits.mmss(left)})
	else:
		_bar_label.text = tr(_route_key()).format({"t": SurvivorBits.mmss(left)})
	_apply_frame()


## `CHOIR +5/20S`: dochód tego Ocalonego z `preview.income` / `every_s` akcji `survivor_choir` (API §2.1).
func _choir_text(_s: Dictionary, a: Dictionary) -> String:
	var pv: Dictionary = a.get("preview", {})
	var n := int(pv.get("income", 0))
	var every := float(pv.get("every_s", SurvivorBits.choir().get("every_s", 0.0)))
	return tr("UI_CHOIR_PLUS_FMT").format({"n": n, "s": int(every)})


## Trasa po czasie karty z `surv.route` (Q-128): `TO THE CHOIR IN` / `TO THE ALEMBIC IN` / `TO THE THRESHOLD IN`.
func _route_key() -> String:
	match str(survivor.get("route", "choir")):
		"alembic":
			return "UI_TO_ALEMBIC_IN"
		"threshold":
			return "UI_TO_THRESHOLD_IN"
	return "UI_TO_CHOIR_IN"


func _alembic_s(a: Dictionary) -> float:
	var pv: Dictionary = a.get("preview", {})
	return float(pv.get("time_s", SurvivorBits.alembic().get("time_s", 0.0)))


func _any_recruit() -> Dictionary:
	for cls: StringName in SurvivorBits.CLASSES:
		var a := SurvivorBits.survivor_action(_acts, survivor_id, "recruit", cls)
		if bool(a.get("enabled", false)):
			return a
	var first := SurvivorBits.survivor_action(_acts, survivor_id, "recruit", SurvivorBits.CLASSES[0])
	return first if not first.is_empty() else SurvivorBits.survivor_action(_acts, survivor_id, "recruit")


func _set_btn(b: Button, a: Dictionary, text: String, blocked_key: String) -> void:
	var ok := bool(a.get("enabled", false))
	b.disabled = not ok
	if ok or a.is_empty():
		b.text = text
	else:
		b.text = tr(blocked_key) if blocked_key != "" and _why_is_full(a) else "%s · %s" % [text.get_slice(" ", 0),
			SurvivorBits.why(a)]


static func _why_is_full(a: Dictionary) -> bool:
	return str(a.get("why_disabled", "")) in ["choir_full", "no_cauldron", "alembic_full"]


## Tooltip ALEMBIC: tabela losowań rodzaju (`preview.table` akcji `survivor_alembic`, %) – Q-126:
## `SOULS ×3 45% · QUARTZ 30% · …` (`ALEMBIC_TABLE_ROW_FMT`, `ALEMBIC_TABLE_SEP`, wagi 0 pominięte).
func _table_tip(a: Dictionary) -> String:
	return SurvivorBits.table_text((a.get("preview", {}) as Dictionary).get("table", {}))


func _decide(what: String) -> void:
	SurvivorBits.decide(SurvivorBits.survivor_action(_acts, survivor_id, what))


func _open_choice() -> void:
	if _choice != null:
		_close_choice()
		return
	var opts := {}
	for cls: StringName in SurvivorBits.CLASSES:
		opts[cls] = SurvivorBits.survivor_action(_acts, survivor_id, "recruit", cls)
	_choice = ClassChoice.new()
	_choice.setup(opts)
	_choice.picked.connect(func(a: Dictionary) -> void:
		SurvivorBits.decide(a)
		_close_choice())
	_choice.cancelled.connect(_close_choice)
	add_child(_choice)
	_choice.top_level = true
	_choice.reset_size()
	var vp := get_viewport_rect().size
	var at := global_position + Vector2(0, -_choice.size.y - 8)
	if at.y < 0.0:  # brak miejsca nad kartą → pod nią
		at.y = global_position.y + size.y + 8
	_choice.global_position = Vector2(clampf(at.x, 0.0, vp.x - _choice.size.x),
		clampf(at.y, 0.0, vp.y - _choice.size.y)).round()


func _close_choice() -> void:
	if _choice != null:
		_choice.queue_free()
		_choice = null


func has_choice() -> bool:
	return _choice != null


func _process(delta: float) -> void:
	if not SurvivorBits.is_rare(survivor) or Settings.reduce_motion:
		if not _pulse_on:
			_pulse_on = true
			_apply_frame()
		return
	_pulse_t += delta
	if _pulse_t >= PULSE_S:
		_pulse_t = 0.0
		_pulse_on = not _pulse_on
		_apply_frame()


func _apply_frame() -> void:
	if SurvivorBits.is_rare(survivor):
		theme_type_variation = &"PanelSurvivorRare" if _pulse_on else &"PanelPermanent"
	else:
		theme_type_variation = &"PanelSurvivor"
