# ClockArrow – zegar ze strzałką „dalej” na ekranach, które zasłaniają prawy panel (oferta obcej firmy): ten sam mur,
# tabliczka czasu i przycisk co obok zegara na panelu (PlayButton). Zegar tu stoi, więc cyfry są przygaszone.
# Tylko pokazuje czas i zgłasza `button.pressed`.
extends Control

const Play := preload("res://scripts/ui/j4/play_button.gd")

var button := Button.new()


func _init() -> void:
	name = "ClockArrow"
	size = UiAssets.texture(Play.WALL).get_size()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiAssets.apply_filter(self, Play.NEXT)
	button.name = "Next"
	button.flat = true
	button.size = Play.cell_size()
	button.position = Play.at(Play.BUTTON) - Play.at(Play.WALL)
	for st: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled", &"hover_pressed"]:
		button.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	for s: Signal in [button.mouse_entered, button.mouse_exited, button.focus_entered, button.focus_exited,
			button.button_down, button.button_up]:
		s.connect(queue_redraw)
	button.mouse_entered.connect(func() -> void: AudioHub.play("ui_hover"))
	button.button_down.connect(func() -> void: AudioHub.play("stone_press"))
	add_child(button)


func cell() -> Play.Cell:
	if button.disabled:
		return Play.Cell.OFF
	if button.button_pressed:
		return Play.Cell.DOWN
	return Play.Cell.HOVER if button.is_hovered() or button.has_focus() else Play.Cell.REST


func _draw() -> void:
	draw_texture(UiAssets.texture(Play.WALL), Vector2.ZERO)
	var off := Play.squeeze()
	var plate := Play.paint_plate(self, off)
	HourglassNiche.paint_time(self, Hourglass.format_mmss(Run.sand_ticks), plate.get_center(), 1.0,
		Pal.BONE_SHADE.darkened(HourglassNiche.PAUSED_DIM))
	Play.paint_cell(self, Play.NEXT, button.position, cell(), 1.0)
