# Kapelan zakładowy (boss losowy 11) – wygląd umiejętności. Logika i pola stanu:
# scripts/systems/boss_abilities/censer_priest.gd.
# Na razie wspólny prosty widok; efekty dokłada Grafik.
extends "res://scripts/ui/boss_fx/_basic.gd"


func _init() -> void:
	super()
	name = "BossFxCenserPriest"
	reach = &"smoke_px"
	icon = &"icon_repair"
	always = true
