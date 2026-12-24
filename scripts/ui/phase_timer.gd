# PhaseTimer – drugi, mały zegarek pod paskiem fal (PhaseHud, uwaga autora 24.12.2026): odlicza przygotowanie albo
# przerwę między falami (`snapshot.run.phase.left_s`); widoczny tylko wtedy. Główny zegar piętra zostaje w panelu.
class_name PhaseTimer
extends Control

const SIZE := Vector2(108, 36)
const WATCH := &"reel_sym_hourglass"  # stoper z bębna: 28 komórek × 1 px
const WATCH_PX := 28.0
const WATCH_AT := Vector2(5, 4)
const TEXT_X := 68.0  # środek liczb
const PHASES: Array[StringName] = [PhaseSystem.PREP_START, PhaseSystem.BREAK]

var _text := ""


func _init() -> void:
	name = "PhaseTimer"
	size = SIZE
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func sync(phase: Dictionary) -> void:
	var left := float(phase.get("left_s", 0.0))
	visible = left > 0.0 and StringName(str(phase.get("phase", ""))) in PHASES
	var s := Hourglass.format_seconds(ceili(left)) if visible else ""
	if s != _text:
		_text = s
		queue_redraw()


func text() -> String:
	return _text


func _draw() -> void:
	PhaseBossBar.plate(self, Rect2(Vector2.ZERO, SIZE))
	draw_texture_rect(UiAssets.texture(WATCH), Rect2(WATCH_AT, Vector2.ONE * WATCH_PX), false)
	PhaseBossBar.say(self, get_theme_font(&"font", &"LabelTitle"), get_theme_font_size(&"font_size", &"LabelTitle"),
		_text, Vector2(TEXT_X, SIZE.y * 0.5), Pal.BONE)
