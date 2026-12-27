# Flamaster prowadzącej (`tut_marker`): leci z rynienki pod drukiem, filcem idzie po rysowanej pętli.
# Tylko rysuje: miejsce, kierunek i uniesienie podaje pointer.gd. Nie łapie myszy.
extends Control

const ART := preload("res://scripts/ui/tutorial/tut_art.gd")
const PEN := &"tut_marker"
const TAP_EVERY_S := 1.6
const TAP_S := 0.28
const TAP_PX := 16.0
const SHADOW := Vector2(8, 12)
const LIFT_PX := 22.0  # o tyle cień odchodzi od uniesionego flamastra
const LENGTH := 330.0  # od filcu do końca skuwki

## Koniec filcu (px ekranu), kąt od filcu do skuwki, krycie, uniesienie nad kartkę (0…1).
var tip := Vector2.ZERO
var angle := 0.0
var out := 0.0
var lift := 0.0
var tapping := false:
	set(v):
		if v != tapping:
			tapping = v
			_t = 0.0
var _t := 0.0
var _tap := 0.0


func _init() -> void:
	name = "Marker"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


## Stuknięcie od razu (inna czynność niż trzeba).
func nudge() -> void:
	_t = TAP_EVERY_S


func advance(delta: float) -> void:
	_tap = 0.0
	if tapping and not Settings.reduce_motion:
		_t += delta
		if _t >= TAP_EVERY_S + TAP_S:
			_t = 0.0
		_tap = sin(clampf((_t - TAP_EVERY_S) / TAP_S, 0.0, 1.0) * PI)
	queue_redraw()


func _draw() -> void:
	if out <= 0.0:
		return
	var flip := -1.0 if cos(angle) < -0.01 else 1.0  # światło zawsze od góry
	var dir := Vector2.from_angle(angle)
	var at := tip + dir * TAP_PX * _tap - get_global_rect().position
	var nib := ART.vec(UiAssets.entry(PEN)["nib"])
	var tex := UiAssets.texture(PEN)
	var up := lift * LIFT_PX
	for shade: bool in [true, false]:
		var p := at + SHADOW + Vector2(0.4, 1.0) * up if shade else at
		draw_set_transform_matrix(Transform2D(angle, Vector2(1.0, flip), 0.0, p) * Transform2D(0.0, -nib))
		draw_texture(tex, Vector2.ZERO, Color(Pal.VOID_DEEP, 0.55 * out) if shade else Color(Color.WHITE, out))
	draw_set_transform_matrix(Transform2D.IDENTITY)
