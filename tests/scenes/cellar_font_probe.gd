# Zrzut kontrolny (Grafik): Piwnica z polskimi znakami w nagłówkach Silkscreen (fallback Pixelify, AC M0).
# Uruchom: godot --path . res://tests/scenes/cellar_font_probe.tscn
#   --write-movie <plik>.png --fixed-fps 5 --quit-after 3
extends Node

const PROBE := "ŻĄDŁO · ZAŻÓŁĆ GĘŚLĄ JAŹŃ"


func _ready() -> void:
	var cellar: Node = $Cellar
	var box := VBoxContainer.new()
	box.position = Vector2(1580, 330)  # na prawym panelu J4 (zasoby)
	cellar.add_child(box)
	var head := Label.new()  # Z06: tablicy stanu nie ma na planszy – nagłówek Silkscreen 32 tutaj
	head.theme_type_variation = &"LabelPlaque"
	head.uppercase = true
	head.text = PROBE
	box.add_child(head)
	var body := Label.new()
	body.theme_type_variation = &"LabelBody"
	body.text = "Zażółć gęślą jaźń 0123"
	box.add_child(body)
	var lbl := Label.new()
	lbl.theme_type_variation = &"LabelLabel"
	lbl.uppercase = true
	lbl.text = "hd-label 16: żądło łąka"
	box.add_child(lbl)
