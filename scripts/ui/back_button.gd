# BackButton – mały firmowy przycisk „wróć” (autor 23.12.2026): sama strzałka w lewo na emaliowanej tabliczce, bez
# napisu. Kształt: zaokrąglony kwadrat (domyślnie) albo kółko. Stany: spoczynek, najechanie / fokus, wciśnięcie –
# osobne klatki pixel art (`ui_back_<kształt>[_hover|_press]`, art/v3/gen_staff_file.py back). Nazwa w dymku obok.
# Zachowanie i dźwięki jak PlaqueButton. Użycie: `add_child(BackButton.create())` + sygnał `pressed`.
class_name BackButton
extends PlaqueButton

const SQUARE := &"square"
const CIRCLE := &"circle"
const FRAME := Vector2(80, 80)
const FACE := 72.0  # lico bez cienia (px)
const TIP_GAP := 12.0

var shape := SQUARE
var _tip: Control


static func create(kind := SQUARE) -> BackButton:
	var b := BackButton.new()
	b.name = "Back"
	b.shape = kind
	b.custom_minimum_size = FRAME
	b.size = FRAME
	return b


func _ready() -> void:
	super()
	_tip = CharBits.box(Pal.VOID, Pal.INK, 3, 12)
	_tip.name = "BackTip"
	_tip.visible = false
	_tip.add_child(StaffFileBits.silk(tr("UI_BACK"), 16, Pal.BONE))
	add_child(_tip)
	_tip.reset_size()
	_tip.position = Vector2(FRAME.x + TIP_GAP, (FACE - _tip.size.y) * 0.5).round()
	for sig: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		sig.connect(func() -> void: _tip.visible = _hovered())


func _fit() -> void:
	_fitted_text = text


func needed_width() -> float:
	return FRAME.x


func _process(delta: float) -> void:
	super(delta)
	queue_redraw()


func _draw() -> void:
	var st := "_press" if _sunk() else ("_hover" if _hovered() else "")
	draw_texture_rect(UiAssets.texture(StringName("ui_back_%s%s" % [shape, st])), Rect2(Vector2.ZERO, FRAME), false)
