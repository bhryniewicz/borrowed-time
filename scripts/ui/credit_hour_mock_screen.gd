# CreditHourMockScreen – makiety ekranu „Godzina na kredyt” (21.12.2026, DO DECYZJI AUTORA, niepodpięte do gry):
# `concept` a – kasa za kratą (weksle), b – dział kadr (wniosek o nadgodziny), c – wielka klepsydra (odważniki długu).
# Podgląd: tests/scenes/credit_hour_mock_probe.tscn. Po wyborze zostaje jedna, reszta do usunięcia.
class_name CreditHourMockScreen
extends Control

signal back_pressed

var args: Dictionary = {}
var view: CreditHourMockBase


func setup(p_args: Dictionary) -> void:
	args = p_args


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	match str(args.get("concept", "a")):
		"b":
			view = CreditHourMockB.new()
		"c":
			view = CreditHourMockC.new()
		_:
			view = CreditHourMockA.new()
	view.back_pressed.connect(func() -> void: back_pressed.emit())
	add_child(view)
