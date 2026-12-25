# Baza testow dawnych Maszyn (legacy_machines.gd). Wlasne before_all / after_all musza wolac super().
extends GutTest

const Legacy := preload("res://tests/fixtures/legacy_machines.gd")


func before_all() -> void:
	Legacy.on()


func after_all() -> void:
	Legacy.off()
