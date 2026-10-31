# Stawka piasku (plansza 08: „STAKE  - 0:30 +”): - / + o GambleMath.stake_step(), MAX = GambleMath.stake_max()
# (stawka moze zabic – D-065). Zakres zawsze z GambleMath.stake_min/max (UI nie zna limitow Balance).
# Panel InnerPanel 1 px, wysokosc 18 px.
class_name StakeStepper
extends Panel

signal changed(value: float)

var value: float = 0.0
var _caption: Label
var _value: Label
var _minus: Button
var _plus: Button
var _max: Button


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	custom_minimum_size = Vector2(150, 18)
	add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID_2, Pal.ASH, 1))
	_caption = UiUtil.caption(TranslationServer.translate("GAMBLE_STAKE"), Pal.SAND)
	add_child(_caption)
	_minus = _small("-")
	_plus = _small("+")
	_max = _small(TranslationServer.translate("GAMBLE_STAKE_MAX"))
	_value = UiUtil.caption("", Pal.BONE)
	_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_value)
	_minus.pressed.connect(func() -> void: set_value(value - GambleMath.stake_step()))
	_plus.pressed.connect(func() -> void: set_value(value + GambleMath.stake_step()))
	_max.pressed.connect(func() -> void: set_value(GambleMath.stake_max()))
	resized.connect(_layout)


func _small(t: String) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override(&"font", UiUtil.SILK)
	b.add_theme_font_size_override(&"font_size", 8)
	b.add_theme_stylebox_override(&"normal", UiUtil.box(Pal.ASH, Pal.VOID, 1))
	b.add_theme_stylebox_override(&"hover", UiUtil.box(Pal.ASH_LIGHT, Pal.VOID, 1))
	b.add_theme_stylebox_override(&"pressed", UiUtil.box(Pal.ASH, Pal.BONE, 1))
	b.add_theme_stylebox_override(&"disabled", UiUtil.box(Pal.VOID, Pal.VOID_2, 1))
	for st: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
		b.add_theme_color_override(st, Pal.BONE)
	b.add_theme_color_override(&"font_disabled_color", Pal.ASH_LIGHT)
	add_child(b)
	return b


func _layout() -> void:
	var w := size.x
	_caption.position = Vector2(5, 5)
	var mw := UiUtil.caption_width(_max.text) + 6
	_max.position = Vector2(w - mw - 2, 2)
	_max.size = Vector2(mw, 14)
	_plus.position = Vector2(_max.position.x - 15, 2)
	_plus.size = Vector2(13, 14)
	_value.position = Vector2(_plus.position.x - 34, 5)
	_value.size = Vector2(34, 8)
	_minus.position = Vector2(_value.position.x - 13, 2)
	_minus.size = Vector2(13, 14)


## Ustawia stawke (przycieta do zakresu z GambleMath, krok calkowity). Emituje changed przy zmianie.
func set_value(v: float) -> void:
	var old := value
	var hi := GambleMath.stake_max()
	var lo := GambleMath.stake_min()
	if hi < 1.0:
		value = 0.0
	else:
		value = clampf(floorf(v), maxf(lo, 1.0), hi)
	refresh()
	if not is_equal_approx(old, value):
		changed.emit(value)


## Odswiezenie po zmianie piasku (zakres sie przesuwa) albo zablokowaniu.
func refresh(enabled: bool = true) -> void:
	var hi := GambleMath.stake_max()
	if value > hi:
		value = maxf(hi, 0.0)
	_value.text = UiUtil.format_time(value)
	var can := enabled and hi >= 1.0
	_minus.disabled = not can or value <= maxf(GambleMath.stake_min(), 1.0)
	_plus.disabled = not can or value >= hi
	_max.disabled = not can or value >= hi
	_value.add_theme_color_override(&"font_color", Pal.BONE if enabled else Pal.ASH_LIGHT)
