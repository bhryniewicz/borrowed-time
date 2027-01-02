# Inkasent prądu (boss losowy 9) – wygląd umiejętności. Logika i pola stanu:
# scripts/systems/boss_abilities/storm_wraith.gd.
# Na razie wspólny prosty widok; efekty dokłada Grafik.
extends "res://scripts/ui/boss_fx/_basic.gd"


func _init() -> void:
	super()
	name = "BossFxStormWraith"
	icon = &"icon_state_off"
