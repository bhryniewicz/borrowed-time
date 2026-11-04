# EffectChip + PenaltyBadge w prawym panelu pod klepsydrą (M4; system designu: .bt-chip / .bt-chip--bad, kary
# Kaplicy jako plakietki `scab`). Snapshot `run.chips` (EffectSystem.active_chips): żetony czasowe (Szał – z numerem
# Maszyny, Łaska) `NAME m:ss`, trwałe dobre (Warsztat `−15% SAND`), trwałe złe = kary części ciała – mała plakietka
# z ikoną i tooltipem (nazwa kary). Krew ograniczona → ikony `_reduced`. Pusty → ukryty. Nic nie liczy.
class_name EffectChips
extends PanelContainer

const REFRESH_S := 0.25

var _flow: HFlowContainer
var _clock := 0.0
var _sig := ""


func _ready() -> void:
	theme_type_variation = &"PanelSectionVoid"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flow = HFlowContainer.new()
	_flow.add_theme_constant_override(&"h_separation", 8)
	_flow.add_theme_constant_override(&"v_separation", 8)
	_flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flow)
	visible = false
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _sig = "")


func _process(delta: float) -> void:
	_clock += delta
	if _clock < REFRESH_S:
		return
	_clock = 0.0
	refresh()


func refresh() -> void:
	var chips: Array = Run.snapshot().get("chips", []) if Run.is_alive else []
	var sig := JSON.stringify(chips) + String(Settings.blood_mode) + TranslationServer.get_locale()
	if sig == _sig:
		return
	_sig = sig
	UiBits.clear(_flow)
	visible = not chips.is_empty()
	for c: Dictionary in chips:
		_flow.add_child(_penalty(c) if bool(c.get("permanent", false)) and str(c.get("kind", "")) == "bad" else _chip(c))


func _chip(c: Dictionary) -> Control:
	var p := UiBits.panel(&"PanelChipBad" if str(c.get("kind", "")) == "bad" else &"PanelChipGood")
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	var row := UiBits.hbox(6)
	row.add_child(UiBits.icon(UiAssets.blood_variant(StringName(str(c.get("icon_id", "")))), 1))
	var text := tr(str(c.get("label_key", ""))).format(c.get("args", {}))
	if int(c.get("machine", -1)) >= 0:
		text += " #%d" % int(c["machine"])
	row.add_child(UiBits.label(text))
	if not bool(c.get("permanent", false)):
		row.add_child(UiBits.label(RoomBits.mmss(float(c.get("remaining_s", 0.0))), &"LabelLabel", Pal.BONE_SHADE))
	p.add_child(row)
	p.tooltip_text = text
	return p


## PenaltyBadge: plakietka `scab` z ikoną części ciała (×2 = 32 px), tooltip = kara (np. `BUILD SAND ×1.25`).
func _penalty(c: Dictionary) -> Control:
	var p := UiBits.panel(&"PanelPenalty")
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.add_child(UiBits.icon(UiAssets.blood_variant(StringName(str(c.get("icon_id", "")))), 2))
	p.tooltip_text = tr(str(c.get("label_key", ""))).format(c.get("args", {}))
	return p
