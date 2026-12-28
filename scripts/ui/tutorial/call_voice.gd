# Podpis rozmówczyni na obrazie w oknie rozmowy (samouczek, 27.12.2026):
# ciemna tabliczka, słupki głosu, dział i pod nim stanowisko.
# „Ogranicz ruch”: słupki stoją. Tylko wygląd.
extends Control

const ART := preload("res://scripts/ui/tutorial/tut_art.gd")
const H := 72.0
const PAD := 14.0
const PX := 24
const PX_ROLE := 18
const BARS := 5
const BAR_W := 4.0
const BAR_STEP := 8.0
const FPS := 9.0
const LEVELS: Array[float] = [0.35, 0.8, 0.5, 1.0, 0.6, 0.25, 0.9]
const QUIET := 0.2

var talking := false:
	set(v):
		if v != talking:
			talking = v
			queue_redraw()
var _t := 0.0


func _init(who: String, role: String) -> void:
	name = "Voice"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var x := PAD * 2.0 + BARS * BAR_STEP
	var w := maxf(DocFont.BOLD.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x,
		DocFont.REGULAR.get_string_size(role, HORIZONTAL_ALIGNMENT_LEFT, -1, PX_ROLE).x)
	size = Vector2(x + ceilf(w) + PAD, H)
	for it: Array in [[who, PX, Pal.BONE, 8.0, 32.0], [role, PX_ROLE, Pal.FLESH, 38.0, 26.0]]:
		var l := ART.typed(it[0], it[1], it[2], Rect2(x, it[3], ceilf(w) + 2.0, it[4]), it[1] == PX)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(l)


func _process(delta: float) -> void:
	if not talking or Settings.reduce_motion:
		return
	var was := int(_t * FPS)
	_t += delta
	if int(_t * FPS) != was:
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Pal.VOID)
	for i in BARS:
		var k := LEVELS[(int(_t * FPS) * 3 + i * 2) % LEVELS.size()] if talking else QUIET
		var h := roundf((H - 40.0) * k)
		draw_rect(Rect2(PAD + i * BAR_STEP, roundf((H - h) * 0.5), BAR_W, h), Pal.BONE if talking else Pal.FLESH_DARK)
