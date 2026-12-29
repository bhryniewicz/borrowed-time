# Próbka krojów napisów gry (elite_*.tres – krój licznika czasu): cyfry, znaki i polskie litery. Użycie:
#   godot --path . res://tests/scenes/font_digits_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 3
extends Control

const TEXT := "0123456789 +25% −15 s ×3 13:49 3/4 · ĄĆĘŁŃÓŚŹŻ ąćęłńóśźż"
const ROWS: Array[StringName] = [&"LabelLabel", &"LabelTitle", &"LabelPlaque", &"LabelBody"]


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Pal.VOID_2
	bg.size = Vector2(1920, 1080)
	add_child(bg)
	var y := 8
	for r in ROWS:
		var l := UiBits.label("%s: %s" % [r, TEXT], r, Pal.BONE)
		l.position = Vector2(8, y)
		add_child(l)
		y += 48
