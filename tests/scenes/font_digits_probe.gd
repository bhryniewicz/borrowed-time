# Próbka cyfr w tekście ciągłym (F9 – cyfry jednoznaczne): `hd-body` z Theme (cyfry Silkscreen – BTBodyDigits)
# obok samego Pixelify Sans, tekst `0123456789 +25% +15 S +28% +18 S`. Użycie:
#   godot --path . res://tests/scenes/font_digits_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 3
extends Control

const BASE := preload("res://assets/fonts/PixelifySans-Variable.ttf")
const TEXT := "0123456789  +25% +15 s  +28% +18 s  358 853 538"


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Pal.VOID_2
	bg.size = Vector2(1920, 1080)
	add_child(bg)
	var y := 8
	var raw := FontVariation.new()  # sam Pixelify Sans (stan przed F9-fix): „5” jak „S”/„8”
	raw.base_font = BASE
	var rows: Array = [["hd-body (theme)", load("res://assets/fonts/pixelify.tres"), 22], ["Pixelify only", raw, 22]]
	for r: Array in rows:
		var l := Label.new()
		l.text = "%-22s %s" % [r[0], TEXT]
		l.add_theme_font_override(&"font", r[1])
		l.add_theme_font_size_override(&"font_size", r[2])
		l.add_theme_color_override(&"font_color", Pal.BONE)
		l.position = Vector2(8, y)
		add_child(l)
		y += 36
