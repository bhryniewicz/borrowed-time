# KeyChoicePopup (D1; 03_ekrany §3, nowy komponent M4): okno 720×360 na środku pola Zaplecza – tytuł
# `USE A KEY · KEYS n`, rząd dużych opcji `OPEN · WORKSHOP` / `OPEN · CHAPEL` (tylko zamknięte) / `+1 SLOT`, pod nimi
# mniejszy `+1 YEAR`, `CANCEL` i `USE A KEY`. Opcje = akcje `use_key {target}` z available_actions (`enabled` /
# `why_disabled` – wyszarzona z powodem). Wybrana opcja: obrys `bone`; klucz zużywa się dopiero po potwierdzeniu
# (`decide(use_key)`); `CANCEL` nie woła decide. Czas płynie (Zaplecze). Nic nie liczy.
class_name KeyChoicePopup
extends PanelContainer

signal closed
signal used(target: String)

const SIZE := Vector2(720, 360)
const OPT_SIZE := Vector2(200, 112)
## cel → [ikona (assets.json), skala]
const ICONS := {
	"workshop": [&"icon_key_opt_workshop", 3], "chapel": [&"icon_key_opt_chapel", 3],
	"slot": [&"icon_key_opt_slot", 3], "year": [&"icon_key_opt_year", 2],
}

## Cel zaznaczony na starcie (klik kłódki pomieszczenia).
var preselect := ""

var _choice := ""
var _opts: HBoxContainer
var _small: HBoxContainer
var _title: Label
var _use: Button


func _ready() -> void:
	TutorialHint.tag(self, "key_choice")  # samouczek modalny (D240)
	theme_type_variation = &"PanelOffer"
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	var col := UiBits.vbox(14)
	add_child(col)
	var hd := UiBits.hbox(12)
	hd.alignment = BoxContainer.ALIGNMENT_BEGIN
	hd.add_child(UiAssets.sprite(&"icon_key", 3))
	_title = UiBits.label("", &"LabelTitle")
	hd.add_child(_title)
	col.add_child(hd)
	_opts = UiBits.hbox(16)
	_opts.mouse_filter = Control.MOUSE_FILTER_PASS
	col.add_child(_opts)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(sp)
	_small = UiBits.hbox(12)
	_small.mouse_filter = Control.MOUSE_FILTER_PASS
	col.add_child(_small)
	_choice = preselect
	for s: Signal in [EventBus.key_gained, EventBus.key_used, EventBus.machine_built, EventBus.machine_dismantled]:
		s.connect(func(_p: Dictionary) -> void: refresh())
	refresh()


func _actions() -> Array:
	var out: Array = []
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"use_key":
			out.append(a)
	return out


func refresh() -> void:
	_title.text = tr("UI_USE_A_KEY").format({"n": Run.keys})
	UiBits.clear(_opts)
	UiBits.clear(_small)
	var acts := _actions()
	var chosen: Dictionary = {}
	for a: Dictionary in acts:
		var t := str(a["params"]["target"])
		if t == _choice:
			chosen = a
		if t == "year":
			continue
		_opts.add_child(_option(a, t))
	for a: Dictionary in acts:
		if str(a["params"]["target"]) == "year":
			_small.add_child(_option(a, "year"))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_small.add_child(sp)
	var cancel := RoomBits.small_button(tr("UI_CANCEL"))
	cancel.pressed.connect(func() -> void: closed.emit())
	_small.add_child(cancel)
	_use = RoomBits.small_button(tr("UI_USE_KEY"), true)
	_use.disabled = chosen.is_empty() or not bool(chosen.get("enabled", false))
	if Run.keys <= 0:
		_use.text = tr("UI_NO_KEY")
	_use.pressed.connect(_on_use.bind(chosen))
	_small.add_child(_use)


## Opcja: ikona + napis (+ powód blokady). Duże (pomieszczenia, gniazdo) albo mała (`+1 YEAR`).
func _option(a: Dictionary, target: String) -> Button:
	var big := target != "year"
	var b := Button.new()
	b.theme_type_variation = &"ButtonSecondary"
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = false
	b.custom_minimum_size = OPT_SIZE if big else Vector2(0, 48)
	var ok := bool(a.get("enabled", false))
	b.disabled = not ok
	var why := str(a.get("why_disabled", ""))
	if not ok:
		b.tooltip_text = tr("WHY_%s" % why.to_upper())
	var box: BoxContainer = UiBits.vbox(6) if big else UiBits.hbox(8)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var ic: Array = ICONS.get(target, [&"icon_key", 2])
	var icon := UiAssets.sprite(UiAssets.base_of(ic[0]), ic[1] if big else 2)  # v3 (G5)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(icon)
	var l := UiBits.label(_text(target), &"LabelLabel", null if ok else Pal.FLESH_DARK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	if big and not ok:
		var w := UiBits.label(tr("WHY_%s" % why.to_upper()), &"LabelMuted")
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(w)
	elif big and target == "slot":
		var s := UiBits.label(tr("HUD_LIST_SLOTS").format({"used": Run.slots_used, "total": Run.slots_total}),
			&"LabelMuted")
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(s)
	b.add_child(box)
	if not big:
		b.custom_minimum_size.x = 180
	if target == _choice and ok:
		var sel := UiBits.panel(&"PanelSelect")
		sel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.add_child(sel)
	b.pressed.connect(func() -> void:
		_choice = target
		refresh())
	return b


func _text(target: String) -> String:
	match target:
		"slot":
			return tr("UI_KEY_SLOT")
		"year":
			return tr("UI_KEY_YEAR")
	var rd := DB.room(StringName(target))
	return tr("UI_KEY_OPEN_FMT").format({"room": tr(rd.get(&"name_key")) if rd != null else target.to_upper()})


func _on_use(a: Dictionary) -> void:
	if a.is_empty():
		return
	var r := GameAPI.decide({"id": "use_key", "params": a["params"]})
	if bool(r.get("ok", false)):
		used.emit(str(a["params"]["target"]))
		closed.emit()
	else:
		refresh()
