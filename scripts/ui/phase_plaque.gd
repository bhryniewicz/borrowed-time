# PhasePlaque – tabliczka licznika fal u góry pola gry (PhaseHud): „FALA 3/7”, obok odliczanie / HORDA / HORDA CZEKA,
# pod spodem znaczniki planu piętra (romb = mała fala, rogata czaszka = horda z bossem; miniona, bieżąca, przyszła).
# ROBOCZA – autor nie wybrał jeszcze wariantu licznika: podmiana = inny węzeł z `sync(phase)` i `SIZE` w PhaseHud albo
# inna grafika `phase_plaque` / `phase_marks` w tym samym rozmiarze. Tylko rysuje `snapshot.run.phase`, nic nie liczy.
class_name PhasePlaque
extends Control

const ART := &"phase_plaque"
const MARKS := &"phase_marks"
const SIZE := Vector2(480, 96)
const FACE := Rect2(0, 0, 476, 91)  # lico bez cienia
const TEXT_Y := 34.0
const MARK_Y := 66.0
const MARK_STEP := 44.0
const GAP := 18.0  # od tekstu do kreski
const LINE_H := 24.0
const TIMER_WIDE := "00:00"
const SHADOW := Vector2(2, 2)
const PAST := 0
const NOW := 1
const NEXT := 2
const HORDE_CELL := 3  # pierwsza klatka hordy

var _d: Dictionary = {}
var _sig := ""


func _init() -> void:
	name = "PhasePlaque"
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func sync(phase: Dictionary) -> void:
	_d = phase
	var sig := "%s|%s|%s" % [head_text(), side_text(), cells()]
	if sig != _sig:
		_sig = sig
		queue_redraw()


func head_text() -> String:
	return tr("UI_PHASE_WAVE_FMT").format({"n": int(_d.get("wave", 0)), "of": int(_d.get("waves", 0))})


## Prawa część wiersza; "" – sama fala.
func side_text() -> String:
	match StringName(str(_d.get("phase", ""))):
		PhaseSystem.PREP_START, PhaseSystem.BREAK:
			return Hourglass.format_seconds(ceili(float(_d.get("left_s", 0.0))))
		PhaseSystem.HORDE_READY:
			return tr("UI_PHASE_HORDE_WAITS")
		PhaseSystem.HORDE:
			return tr("UI_PHASE_HORDE")
	return ""


## Klatki `phase_marks` dla kolejnych wpisów planu.
func cells() -> Array[int]:
	var out: Array[int] = []
	var plan: Array = _d.get("plan", [])
	var now := int(_d.get("wave", 1)) - 1
	var done := StringName(str(_d.get("phase", ""))) == PhaseSystem.OFFER
	for i in plan.size():
		var st := PAST if i < now or (i == now and done) else (NOW if i == now else NEXT)
		out.append(st + (HORDE_CELL if str(plan[i]) == PhaseSystem.KIND_HORDE else 0))
	return out


func _draw() -> void:
	draw_texture(UiAssets.texture(ART, Vector2i(SIZE)), Vector2.ZERO)
	_draw_text()
	_draw_marks()


func _draw_text() -> void:
	var big := get_theme_font(&"font", &"LabelPlaque")
	var big_px := get_theme_font_size(&"font_size", &"LabelPlaque")
	var head := head_text().to_upper()
	var side := side_text().to_upper()
	var head_w := _w(big, head, big_px)
	if side == "":
		_say(big, big_px, head, (FACE.size.x - head_w) * 0.5, Pal.BONE)
		return
	var phase := StringName(str(_d.get("phase", "")))
	var timer := phase == PhaseSystem.PREP_START or phase == PhaseSystem.BREAK
	var f := big if timer else get_theme_font(&"font", &"LabelTitle")
	var px := big_px if timer else get_theme_font_size(&"font_size", &"LabelTitle")
	var side_w := maxf(_w(f, side, px), _w(f, TIMER_WIDE.right(4), px) if timer else 0.0)  # cyfry nie ruszają wiersza
	var x := roundf((FACE.size.x - head_w - GAP * 2.0 - side_w) * 0.5)
	_say(big, big_px, head, x, Pal.BONE)
	draw_rect(Rect2(x + head_w + GAP - 1.0, TEXT_Y - LINE_H * 0.5, 2, LINE_H), Pal.ASH_LIGHT)
	_say(f, px, side, x + head_w + GAP * 2.0, Pal.BONE if timer else Pal.ALARM)


func _say(f: Font, px: int, s: String, x: float, col: Color) -> void:
	var at := Vector2(x, TEXT_Y + (f.get_ascent(px) - f.get_descent(px)) * 0.5).round()
	draw_string(f, at + SHADOW, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Pal.INK)
	draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


static func _w(f: Font, s: String, px: int) -> float:
	return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


func _draw_marks() -> void:
	var list := cells()
	if list.is_empty():
		return
	var tex := UiAssets.texture(MARKS)
	var cell := Vector2(UiAssets.frame_size(MARKS))
	var to := cell * UiAssets.scale_of(MARKS)
	var step := minf(MARK_STEP, floorf((FACE.size.x - 60.0) / list.size()))
	var x0 := roundf((FACE.size.x - step * (list.size() - 1)) * 0.5)
	for i in range(1, list.size()):  # łańcuch między znacznikami
		var past := list[i - 1] % HORDE_CELL == PAST
		draw_rect(Rect2(x0 + step * (i - 1) + 15.0, MARK_Y, step - 30.0, 2), Pal.SCAB if past else Pal.ASH_LIGHT)
	for i in list.size():
		var at := Vector2(x0 + step * i, MARK_Y) - (to * 0.5).round()
		draw_texture_rect_region(tex, Rect2(at, to), Rect2(Vector2(cell.x * list[i], 0), cell))
