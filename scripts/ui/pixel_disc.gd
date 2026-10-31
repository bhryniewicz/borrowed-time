# Kolo rysowane pikselowo (tlo „TRIAL” na ekranie 08, plansza 08): jedna linia poziomych prostokatow
# na wiersz, bez antyaliasingu i bez wygladzania krawedzi. Kolor tylko z Pal.
class_name PixelDisc
extends Control

@export var color: Color = Pal.ASH
@export var radius: int = 90


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(disc_color: Color, disc_radius: int) -> PixelDisc:
	color = disc_color
	radius = maxi(disc_radius, 1)
	custom_minimum_size = Vector2(radius * 2, radius * 2)
	size = custom_minimum_size
	queue_redraw()
	return self


func _draw() -> void:
	# Wiersz y (srodek piksela) -> polowa szerokosci zaokraglona w dol: krawedz schodkowa, cale piksele.
	for row in radius * 2:
		var dy := float(row) + 0.5 - float(radius)
		var half := floori(sqrt(maxf(float(radius * radius) - dy * dy, 0.0)))
		if half <= 0:
			continue
		draw_rect(Rect2(radius - half, row, half * 2, 1), color, true)
