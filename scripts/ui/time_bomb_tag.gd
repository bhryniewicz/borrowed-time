# Tykacz (26.12.2026, wstępna wersja): plakietka pod stopami stwora z budzikiem – ile sekund zabiera jeden jego cios
# w Maszynę. Nad głową zasłaniała stwory idące dalej (28.12.2026); bliższy stwór i Maszyna rysują się na niej.
# Dziecko figury (Damned), stopy w (0,0). Dane: pole `bomb` wpisu stwora w snapshot. Zabrany czas: TimeLossFx.
extends Control

const GAP := 5.0  # pod stopami

var _box: PanelContainer
var _label: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func sync(v: Dictionary) -> void:
	if _box == null:
		_build()
	var text := tr("UI_BOMB_LOSS").format({"n": roundi(float(v["bomb"]["steal_s"]))})
	if _label.text != text:
		_label.text = text
		_box.reset_size()
	size = _box.size
	position = Vector2(-_box.size.x * 0.5, GAP).round()


func _build() -> void:
	_box = SchemBits.box(Pal.VOID_2, 3, Vector4(6, 3, 6, 3), Pal.ALARM)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = UiBits.label("", &"LabelLabel", Pal.BONE)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_label)
	add_child(_box)
