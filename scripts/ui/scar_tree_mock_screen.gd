# ScarTreeMockScreen – makiety nowego ekranu trwałych ulepszeń (21.12.2026, DO DECYZJI AUTORA, niepodpięte do gry):
# `concept` a – ciało z bliznami, b – akta pracownika, c – zejście po Kręgach. Podgląd: tests/scenes/
# scar_tree_mock_probe.tscn. Po wyborze: zwycięzca zastąpi scar_tree_screen.gd, reszta do usunięcia.
class_name ScarTreeMockScreen
extends Control

signal back_pressed

var args: Dictionary = {}
var view: ScarTreeMockBase


func setup(p_args: Dictionary) -> void:
	args = p_args


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	match str(args.get("concept", "a")):
		"b":
			view = ScarTreeMockB.new()
		"c":
			view = ScarTreeMockC.new()
		_:
			view = ScarTreeMockA.new()
	view.setup(args)
	view.back_pressed.connect(func() -> void: back_pressed.emit())
	add_child(view)
