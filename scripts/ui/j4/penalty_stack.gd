# PenaltyStack – kary części ciała w prawym panelu Piwnicy v4 (D247): kolumna plakietek przy niszy klepsydry (wolne
# pole z prawej strony niszy). Jedna plakietka na rodzaj części (żetony `run.chips` zgrupowane po `id` –
# EffectChips.group_penalties): ramka `ink` 2 + `scab` 2 (minus postaci – zasada 8), ikona `icon_<id>_mini` 8×8 ×2
# (bez krwi – oba tryby; brak – ikona żetonu) i `×n`; podpowiedź = tekst kary. Pusta – ukryta. Nic nie liczy.
class_name PenaltyStack
extends VBoxContainer

const REFRESH_S := 0.5
const ICON := Vector2(16, 16)

var _clock := REFRESH_S
var _sig := ""


func _ready() -> void:
	name = "Penalties"
	add_theme_constant_override(&"separation", 4)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	TutorialHint.tag(self, "penalties")
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _sig = "")


func _process(delta: float) -> void:
	_clock += delta
	if _clock < REFRESH_S:
		return
	_clock = 0.0
	render(Run.snapshot().get("chips", []) if Run.is_alive else [])


func render(chips: Array) -> void:
	var list: Array = EffectChips.group_penalties(chips).filter(func(c: Dictionary) -> bool:
		return EffectChips.is_penalty(c))
	var sig := JSON.stringify(list) + TranslationServer.get_locale()
	if sig == _sig:
		return
	_sig = sig
	UiBits.clear(self)
	visible = not list.is_empty()
	for c: Dictionary in list:
		var b := J4Box.make([[Pal.INK, 2], [Pal.SCAB, 2]], Pal.VOID, 0, Vector4(4, 3, 6, 3))
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		var row := UiBits.hbox(4)
		var mini := StringName("icon_%s_mini" % str(c.get("id", "")))
		if UiAssets.has(mini):
			row.add_child(UiAssets.boxed(mini, ICON))
		else:
			row.add_child(CardBits.sprite(StringName(str(c.get("icon_id", ""))), ICON))
		row.add_child(UiBits.label("×%d" % int(c.get("n", 1)), &"LabelLabel", Pal.BONE))
		b.add_child(row)
		b.tooltip_text = EffectChips.penalty_tip(c)
		add_child(b)
