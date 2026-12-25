# PhaseTimer – drugi, mały zegarek pod paskiem fal (PhaseHud, uwaga autora 24.12.2026): odlicza przerwę między falami
# (`snapshot.run.phase.left_s`), a w przygotowaniu bez limitu (`untimed`) pokazuje napis „BEZ LIMITU”; poza nimi
# niewidoczny. Główny zegar piętra zostaje w panelu.
class_name PhaseTimer
extends Control

const SIZE := Vector2(108, 36)
const WATCH := &"reel_sym_hourglass"  # stoper z bębna: 28 komórek × 1 px
const WATCH_PX := 28.0
const WATCH_AT := Vector2(5, 4)
const TEXT_X := 68.0  # środek liczb
const FREE_W := 160.0  # szerokość z napisem „BEZ LIMITU”
const PHASES: Array[StringName] = [PhaseSystem.PREP_START, PhaseSystem.BREAK]

var _text := ""
var _free := false


func _init() -> void:
	name = "PhaseTimer"
	size = SIZE
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func sync(phase: Dictionary) -> void:
	var left := float(phase.get("left_s", 0.0))
	var here := StringName(str(phase.get("phase", ""))) in PHASES
	_free = here and bool(phase.get("untimed", false))
	visible = _free or here and left > 0.0
	var s := ""
	if visible:
		s = tr("UI_PHASE_UNTIMED").to_upper() if _free else Hourglass.format_seconds(ceili(left))
	if s != _text:
		_text = s
		var mid := position.x + size.x * 0.5
		size = Vector2(FREE_W if _free else SIZE.x, SIZE.y)
		position.x = roundf(mid - size.x * 0.5)
		queue_redraw()


func text() -> String:
	return _text


func _draw() -> void:
	PhaseBossBar.plate(self, Rect2(Vector2.ZERO, size))
	draw_texture_rect(UiAssets.texture(WATCH), Rect2(WATCH_AT, Vector2.ONE * WATCH_PX), false)
	var style := &"LabelLabel" if _free else &"LabelTitle"
	var x := (WATCH_AT.x + WATCH_PX + FREE_W) * 0.5 if _free else TEXT_X
	PhaseBossBar.say(self, get_theme_font(&"font", style), get_theme_font_size(&"font_size", style), _text,
		Vector2(x, SIZE.y * 0.5), Pal.BONE)
