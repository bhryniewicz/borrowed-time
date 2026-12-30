# Znak „list gończy czeka” na kapitelu filara obok przycisku PLAY (30.12.2026): ikona symbolu z bębna i liczba listów
# (`run.phase.wanted.waiting`), które przyprowadzą elitarnego stwora w najbliższej fali. Dziecko górnej ramy panelu,
# więc skóra bojowa i bonusowa zakrywają go razem z ramą. Nowy list widać dopiero, gdy bębny skończą pokaz.
extends Control

const ICON := &"reel_sym_wanted"
const AREA := Rect2(402, 596, 72, 48)  # px panelu
const ICON_PX := 42.0  # połowa rysunku 84 px
const NUM_X := 44.0

var reels: ReelGrid

var _n := 0
var _num: Label


func _init() -> void:
	name = "WantedSign"
	position = AREA.position
	size = AREA.size
	mouse_filter = Control.MOUSE_FILTER_PASS
	visible = false
	UiAssets.apply_filter(self, ICON)
	_num = UiBits.label("", &"LabelTitle", Pal.BONE)
	_num.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_num.add_theme_color_override(&"font_shadow_color", Pal.INK)
	_num.add_theme_constant_override(&"shadow_offset_x", 2)
	_num.add_theme_constant_override(&"shadow_offset_y", 2)
	add_child(_num)


func _process(_delta: float) -> void:
	if reels != null and reels.busy():
		return
	show_count(Run.phase.wanted.waiting if Run.is_alive else 0)


func show_count(n: int) -> void:
	if n == _n:
		return
	_n = n
	visible = n > 0
	_num.text = str(n)
	_num.reset_size()
	_num.position = Vector2(NUM_X, roundf((size.y - _num.size.y) * 0.5))
	queue_redraw()


func _get_tooltip(_at: Vector2) -> String:
	return tr("UI_WANTED_WAITING_FMT").format({"n": _n})


func _draw() -> void:
	draw_texture_rect(UiAssets.texture(ICON), Rect2(0, roundf((size.y - ICON_PX) * 0.5), ICON_PX, ICON_PX), false)
