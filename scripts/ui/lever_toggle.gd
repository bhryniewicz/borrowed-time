# LeverToggle – przełącznik Ustawień jako dźwignia (Z17, D211). Button w toggle_mode, rysowany sam: żelazna płytka
# z prorezem (`panel`/`void`, krawędź `ink`), drążek schodkami z osi u dołu – w lewo = OFF (gałka `panel`), w prawo =
# ON (gałka woskowa `blood` z blikiem `flesh`); obok napis ON/OFF (Theme `LabelTitle`). Najechanie / fokus – krawędź
# płytki `bone`. Zmiana stanu = zwykły sygnał `toggled`. „Ogranicz ruch” nie dotyczy (bez animacji – dźwignia
# przeskakuje). Tylko Pal, bez AA.
class_name LeverToggle
extends Button

const PLATE := Vector2(96, 30)
const STICK := 7  # liczba stopni drążka (po STEP px)
const STEP := 5.0

var on_text := "ON"
var off_text := "OFF"
var _hover := false


func _init() -> void:
	toggle_mode = true
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(240, 72)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	for st: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(st, empty)
	mouse_entered.connect(func() -> void:
		_hover = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_hover = false
		queue_redraw())
	toggled.connect(func(_b: bool) -> void:
		AudioHub.play("ui_click")
		queue_redraw())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _draw() -> void:
	var on := button_pressed
	var lit := (_hover or has_focus()) and not disabled
	var py := roundf((size.y - PLATE.y) * 0.5 + 8.0)  # płytka nisko – nad nią miejsce na drążek
	var plate := Rect2(4, py, PLATE.x, PLATE.y)
	draw_rect(Rect2(plate.position + Vector2(4, 4), plate.size), Pal.INK)
	draw_rect(plate, Pal.BONE if lit else Pal.INK)
	draw_rect(plate.grow(-3), Pal.VOID_2 if disabled else Pal.PANEL)
	draw_rect(Rect2(plate.position.x + 3, plate.position.y + 3, plate.size.x - 6, 3),
		Pal.PANEL if disabled else Pal.ASH_LIGHT)
	var slot := Rect2(plate.position.x + 16, plate.position.y + 12, plate.size.x - 32, 8)
	draw_rect(slot, Pal.VOID)
	# drążek: z osi na środku prorezu, schodkami po STEP px w górę i w bok
	var pivot := Vector2(roundf(plate.get_center().x), slot.position.y + 4)
	var dir := 1.0 if on else -1.0
	var stick := Pal.PANEL if disabled else Pal.ASH_LIGHT
	var p := pivot
	for i in STICK:
		draw_rect(Rect2(p.x - 4, p.y - 6, 8, 8), Pal.INK)
		p += Vector2(dir * STEP, -STEP)
	p = pivot
	for i in STICK:
		draw_rect(Rect2(p.x - 2, p.y - 4, 4, 4), stick)
		p += Vector2(dir * STEP, -STEP)
	# gałka
	var k := Rect2(p.x - 10, p.y - 14, 20, 20)
	draw_rect(k, Pal.INK)
	var knob := Pal.PANEL if disabled or not on else Pal.BLOOD
	draw_rect(k.grow(-3), knob)
	draw_rect(Rect2(k.position + Vector2(5, 5), Vector2(6, 3)), Pal.ASH_LIGHT if not on or disabled else Pal.FLESH)
	draw_rect(Rect2(pivot.x - 6, pivot.y - 4, 12, 8), Pal.INK)  # oś
	draw_rect(Rect2(pivot.x - 2, pivot.y - 2, 4, 4), Pal.FLESH_DARK)
	# napis ON/OFF
	var f := get_theme_font(&"font", &"LabelTitle")
	var fs := get_theme_font_size(&"font_size", &"LabelTitle")
	if f == null:
		return
	var t := (on_text if on else off_text).to_upper()
	var base := Vector2(plate.end.x + 20, roundf(size.y * 0.5 + (f.get_ascent(fs) - f.get_descent(fs)) * 0.5))
	draw_string(f, base + Vector2(2, 2), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Pal.INK)
	draw_string(f, base, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
		Pal.FLESH_DARK if disabled else (Pal.BONE if on else Pal.BONE_SHADE))
