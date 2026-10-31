# Zrzut kontrolny (Grafik): kotwice Piwnicy przy innych proporcjach (aspect=expand, D27).
# Dwie ramki: 21:9 (2560×1080) i 16:10 (1728×1080), pomniejszone ×0.5 – sprawdzenie, że nie ma dziur.
extends Control

const CELLAR := preload("res://scenes/cellar/cellar.tscn")


func _ready() -> void:
	_add(Vector2(2560, 1080), Vector2(0, 0))
	_add(Vector2(1728, 1080), Vector2(0, 560))


func _add(size_px: Vector2, pos: Vector2) -> void:
	var holder := Control.new()
	holder.size = size_px
	holder.position = pos
	holder.scale = Vector2(0.5, 0.5)
	add_child(holder)
	var c := CELLAR.instantiate() as Control
	holder.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
