# Zrzut kontrolny (Grafik): Piwnica z polskimi znakami w nagłówkach Silkscreen (fallback Pixelify, AC M0).
# Uruchom: godot --path . res://tests/scenes/cellar_font_probe.tscn
#   --write-movie <plik>.png --fixed-fps 5 --quit-after 3
extends Node

const PROBE := "ŻĄDŁO · ZAŻÓŁĆ GĘŚLĄ JAŹŃ"


func _ready() -> void:
	var cellar: Node = $Cellar
	(cellar.get_node("%PlaqueLabel") as Label).text = PROBE
	(cellar.get_node("%SandHeader") as Label).text = "ŻĄDŁO"
	var body := Label.new()
	body.theme_type_variation = &"LabelBody"
	body.text = "Zażółć gęślą jaźń 0123"
	(cellar.get_node("RightPanel/VBox") as VBoxContainer).add_child(body)
	var lbl := Label.new()
	lbl.theme_type_variation = &"LabelLabel"
	lbl.uppercase = true
	lbl.text = "hd-label 16: żądło łąka"
	(cellar.get_node("RightPanel/VBox") as VBoxContainer).add_child(lbl)
