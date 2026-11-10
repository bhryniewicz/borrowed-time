# Tooltip Zsypu z zakupami (M7 §8; brak makiety – styl PanelTooltip jak `.cl-tip` systemu): `THE CHUTE`, fala
# `2 EVERY 0:12`, `NEXT WAVE 0:06`, Tłum `CROWD 1 / 4` (zakup na ścianie – mocowanie `RING 80`), Sito
# `SIEVE 0 / 4` z przyciskiem `SIEVE · 50` (Dusze, akcja `buy_sieve`), `RARE 5%`, Naznaczeni `MARKED 9%`
# (klepsydra; szansa dla następnej zwykłej ofiary – rośnie z pity). Dane: snapshot `chute` (M7); brak pola → wiersz
# ukryty. Nic nie liczy.
class_name ChuteTip
extends PanelContainer

const W := 380

var _col: VBoxContainer
var _key := ""


func _ready() -> void:
	theme_type_variation = &"PanelContainer"
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(W, 0)
	_col = UiBits.vbox(8)
	add_child(_col)
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_key = ""


func refresh() -> void:
	var ch: Dictionary = Run.snapshot().get("chute", {}) if Run.is_alive else {}
	var acts: Array = SurvivorBits.actions()
	var sieve := SurvivorBits.find(acts, ["buy_sieve"])
	var key := "%s|%s|%s" % [JSON.stringify(ch), JSON.stringify(sieve), TranslationServer.get_locale()]
	if key == _key:
		return
	_key = key
	UiBits.clear(_col)
	_col.add_child(UiBits.label(tr("UI_THE_CHUTE"), &"LabelTitle"))
	var wave := HBoxContainer.new()
	wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wl := UiBits.label(tr("UI_NEXT_WAVE"), &"LabelLabel", Pal.BONE_SHADE)
	wl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wave.add_child(wl)
	wave.add_child(UiBits.label(tr("UI_WAVE_EVERY_FMT").format({"n": int(ch.get("wave_size", 0)),
		"t": Hourglass.format_seconds(roundi(float(ch.get("wave_interval_s", 0.0))))})))
	_col.add_child(wave)
	if ch.has("crowd_level"):
		_col.add_child(_level_row(&"icon_crowd", tr("UI_CROWD_LEVEL_FMT").format({"n": int(ch["crowd_level"]),
			"max": int(ch.get("crowd_max", 0))}), null))
	if ch.has("sieve_level"):
		_col.add_child(_level_row(&"icon_sieve", tr("UI_SIEVE_LEVEL_FMT").format({"n": int(ch["sieve_level"]),
			"max": int(ch.get("sieve_max", 0))}), _sieve_button(sieve) if not sieve.is_empty() else null))
	if ch.has("rare_pct"):
		_col.add_child(_level_row(&"icon_weight_innocent", tr("UI_RARE_FMT").format(
			{"p": TextFmt.fmt(ch["rare_pct"], "num")}), null))
	if ch.has("marked_pct"):
		_col.add_child(_level_row(&"icon_marked", tr("UI_MARKED_FMT").format(
			{"p": TextFmt.fmt(ch["marked_pct"], "num")}), null))


func _level_row(icon: StringName, text: String, right: Control) -> HBoxContainer:
	var row := UiBits.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(UiAssets.sprite(icon, 2))  # v3 (G5): ikony Ciężaru/Naznaczonego v3 w 32 px
	var l := UiBits.label(text)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	if right != null:
		row.add_child(right)
	return row


## `SIEVE · 50` (ikona Dusz): `buy_sieve`; brak Dusz → cena `alarm` + przycisk void-2; MAX → napis.
func _sieve_button(a: Dictionary) -> Control:
	var cost: Dictionary = a.get("cost", {})
	if cost.is_empty() and str(a.get("why_disabled", "")) == "max":
		return UiBits.label(tr("UI_MAX"), &"LabelLabel", Pal.FLESH_DARK)
	var b := RoomBits.small_button("")
	var ok := bool(a.get("enabled", false))
	b.disabled = not ok
	var row := UiBits.hbox(6)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_child(UiBits.label(tr("ACTION_BUY_SIEVE"), &"LabelLabel", null if ok else Pal.FLESH_DARK))
	row.add_child(RoomBits.price_row("souls", int(cost.get("souls", 0)), &"LabelLabel",
		not ok and str(a.get("why_disabled", "")) == "no_souls"))
	b.add_child(row)
	var fit := func() -> void: b.custom_minimum_size = row.get_combined_minimum_size() + Vector2(24, 16)
	row.minimum_size_changed.connect(fit)
	fit.call()
	if not ok:
		b.tooltip_text = SurvivorBits.why(a)
	b.pressed.connect(func() -> void:
		SurvivorBits.decide(a)
		_key = "")
	return b
