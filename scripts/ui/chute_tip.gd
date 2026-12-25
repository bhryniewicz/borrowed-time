# Tooltip Zsypu (M7 §8; brak makiety – styl UiTip): `THE CHUTE` i Tłum `CROWD 1 / 4` – tylko poziom (Z08, D220:
# kucie kupuje się w Ladzie – `buy_counter {item: crowd}`). Rzadkich i Naznaczonych nie ma w grze (autor 25.12).
# Dane: snapshot `chute` (M7); brak pola → wiersz ukryty. Nic nie liczy.
class_name ChuteTip
extends PanelContainer

const W := 380

var _col: VBoxContainer
var _key := ""


func _ready() -> void:
	theme_type_variation = &"PanelTooltip"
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
	_col.add_child(UiTip.head(tr("UI_THE_CHUTE")))
	if ch.has("crowd_level"):
		_col.add_child(_level_row(&"icon_crowd", tr("UI_CROWD_LEVEL_FMT").format({"n": int(ch["crowd_level"]),
			"max": int(ch.get("crowd_max", 0))})))


func _level_row(icon: StringName, text: String) -> HBoxContainer:
	var row := UiBits.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(UiAssets.sprite(icon, 2))  # v3 (G5): ikona v3 w 32 px
	var l := UiTip.text(text)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	return row
