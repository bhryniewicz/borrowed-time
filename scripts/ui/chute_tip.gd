# Tooltip Zsypu (M7 §8; brak makiety – styl PanelTooltip jak `.cl-tip` systemu): `THE CHUTE`, fala
# `2 EVERY 0:12`, Tłum `CROWD 1 / 4` i Sito `SIEVE 0 / 4` – tylko poziomy (Z08, D220: kucie i Sito kupuje się
# w Ladzie – `buy_counter {item: crowd|sieve}`), `RARE 5%`, Naznaczeni `MARKED 9%`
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
	var key := "%s|%s" % [JSON.stringify(ch), TranslationServer.get_locale()]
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
			"max": int(ch.get("sieve_max", 0))}), null))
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
