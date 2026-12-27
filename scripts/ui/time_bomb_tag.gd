# Tykacz (26.12.2026, wstępna wersja): plakietka nad stworem z budzikiem – ile sekund zabiera jeden jego cios w Maszynę.
# Dziecko figury (Damned), stopy w (0,0). Dane: pole `bomb` wpisu stwora w snapshot. Zabrany czas: TimeLossFx.
extends Control

const GAP := 8.0

var _box: PanelContainer
var _label: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 1


func sync(v: Dictionary, fig_h: float) -> void:
	if _box == null:
		_build()
	var text := tr("UI_BOMB_LOSS").format({"n": roundi(float(v["bomb"]["steal_s"]))})
	if _label.text != text:
		_label.text = text
		_box.reset_size()
	var w := maxf(_box.size.x, fig_h * 0.5)
	size = Vector2(w, fig_h + _box.size.y + GAP)
	position = Vector2(-w * 0.5, -size.y).round()
	_box.position = Vector2((w - _box.size.x) * 0.5, 0).round()


func _build() -> void:
	_box = SchemBits.box(Pal.VOID_2, 3, Vector4(8, 2, 8, 2), Pal.ALARM)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = UiBits.label("", &"LabelLabel", Pal.BONE)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_label)
	add_child(_box)
