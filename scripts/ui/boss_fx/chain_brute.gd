# Naczelnik pieczęci (boss losowy 10) – wygląd umiejętności. Logika i pola stanu:
# scripts/systems/boss_abilities/chain_brute.gd.
# Na razie wspólny prosty widok; efekty dokłada Grafik.
extends "res://scripts/ui/boss_fx/_basic.gd"


func _init() -> void:
	super()
	name = "BossFxChainBrute"
	reach = &"wave_px"
