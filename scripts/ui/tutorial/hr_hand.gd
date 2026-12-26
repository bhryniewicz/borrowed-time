# Dłoń pani z Kadr (grafiki `tut_point_a_*`): wsuwa się zza krawędzi pola, prowadzi palec za kreską, staje przy celu
# i stuka. Tylko rysuje: miejsce palca i kierunek ręki podaje pointer.gd. Nie łapie myszy.
extends Control

const ART := preload("res://scripts/ui/tutorial/tut_art.gd")
const ARM := &"tut_point_a_hand_bare"
const TAP := &"tut_point_a_tap_bare"
const BADGE := &"tut_point_a_badge"
const SC := 0.8
const SEAM := 2  # px zakładki dłoni i rękawa
const HIT := 4  # klatka stuknięcia
const TAP_EVERY_S := 1.6
const REACH := 1176.0 * SC  # od czubka palca do końca rękawa
const HIDE := 620.0  # o tyle cofa się przy wjeździe

## Czubek palca (px ekranu), kąt od palca do łokcia, 0 – schowana, 1 – na miejscu.
var tip := Vector2.ZERO
var angle := 0.0
var out := 0.0
var tapping := false:
	set(v):
		if v != tapping:
			tapping = v
			_t = 0.0
var _t := 0.0
var _frame := 0
var _tips: Array = []


func _init() -> void:
	name = "Hand"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_tips = UiAssets.entry(TAP)["tips"]


## Stuknięcie od razu (inna czynność niż trzeba).
func nudge() -> void:
	_t = TAP_EVERY_S


func advance(delta: float) -> void:
	_frame = 0
	if tapping and not Settings.reduce_motion:
		_t += delta
		var fps := float(UiAssets.entry(TAP)["fps"])
		var n := int(UiAssets.entry(TAP)["frames"])
		var i := int((_t - TAP_EVERY_S * 0.5) * fps)
		if i >= n:
			_t = fmod(_t, TAP_EVERY_S * 0.5) if _t > TAP_EVERY_S * 1.5 else _t
			i = -1
		_frame = clampi(i, 0, n - 1)
	queue_redraw()


static func _v(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


func _draw() -> void:
	if out <= 0.0:
		return
	var flip := -1.0 if cos(angle) < 0.0 else 1.0
	var anchor := _v(_tips[HIT if tapping and not Settings.reduce_motion else 0])
	var at := tip + Vector2.from_angle(angle) * HIDE * (1.0 - out) - get_global_rect().position
	var m := Transform2D(angle, Vector2(SC, SC * flip), 0.0, at) * Transform2D(0.0, -anchor)
	draw_set_transform_matrix(m)
	var cell := ART.cell(TAP, _frame)
	draw_texture(cell, Vector2.ZERO)
	var arm := UiAssets.texture(ARM)
	var w := cell.get_width() - SEAM
	draw_texture_rect_region(arm, Rect2(w, 0, arm.get_width() - w, arm.get_height()),
		Rect2(w, 0, arm.get_width() - w, arm.get_height()))
	var e := UiAssets.entry(TAP)
	var hang := m * (_v(UiAssets.entry(ARM)["badge_pivot"]) + _v(e["badge_offset"][_frame]))
	var swing := -deg_to_rad(float(e["badge_angle_deg"][_frame]))
	draw_set_transform_matrix(Transform2D(swing, Vector2(SC, SC), 0.0, hang))
	draw_texture(UiAssets.texture(BADGE), -_v(UiAssets.entry(BADGE)["pivot"]))
	draw_set_transform_matrix(Transform2D.IDENTITY)
