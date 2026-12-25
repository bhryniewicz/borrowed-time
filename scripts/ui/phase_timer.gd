# PhaseTimer – płytka pod paskiem fal (PhaseHud): w przygotowaniu bez limitu (`untimed`) napis „BEZ LIMITU”, poza nim
# niewidoczna. Przerwę między falami odlicza główny zegar w panelu (HourglassNiche; autor 25.12.2026).
class_name PhaseTimer
extends Control

const SIZE := Vector2(160, 36)
const WATCH := &"reel_sym_hourglass"  # stoper z bębna: 28 komórek × 1 px
const WATCH_PX := 28.0
const WATCH_AT := Vector2(5, 4)

var _text := ""


func _init() -> void:
	name = "PhaseTimer"
	size = SIZE
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func sync(phase: Dictionary) -> void:
	visible = str(phase.get("phase", "")) == String(PhaseSystem.PREP_START) and bool(phase.get("untimed", false))
	var s := tr("UI_PHASE_UNTIMED").to_upper() if visible else ""
	if s != _text:
		_text = s
		queue_redraw()


func text() -> String:
	return _text


func _draw() -> void:
	PhaseBossBar.plate(self, Rect2(Vector2.ZERO, size))
	draw_texture_rect(UiAssets.texture(WATCH), Rect2(WATCH_AT, Vector2.ONE * WATCH_PX), false)
	var style := &"LabelLabel"
	PhaseBossBar.say(self, get_theme_font(&"font", style), get_theme_font_size(&"font_size", style), _text,
		Vector2((WATCH_AT.x + WATCH_PX + SIZE.x) * 0.5, SIZE.y * 0.5), Pal.BONE)
