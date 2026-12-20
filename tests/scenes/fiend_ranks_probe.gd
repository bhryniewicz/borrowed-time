# Zrzut kontrolny rang demonów (Grafik, 20.12.2026): 17 sprite'ów fiend_* z manifestu na posadzce Piwnicy
# (cellar_floor_v4), w grupach rang, obok ofiar Kapłana i „medium” dla skali. Bez logiki gry.
# Użycie: godot --path . res://tests/scenes/fiend_ranks_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 3
extends Node2D

const ROW_1: Array = [
	[&"victim_priest", &"victim_medium"],
	[&"fiend_imp_1", &"fiend_imp_2", &"fiend_imp_3", &"fiend_imp_4"],
	[&"fiend_demon_1", &"fiend_demon_2", &"fiend_demon_3"],
	[&"fiend_devil_1", &"fiend_devil_2", &"fiend_devil_3"],
]
const ROW_2: Array = [
	[&"fiend_archdevil_1", &"fiend_archdevil_2", &"fiend_archdevil_3"],
	[&"fiend_prince_1", &"fiend_prince_2", &"fiend_prince_3"],
	[&"fiend_lucifer"],
	[&"victim_priest", &"victim_medium"],
]
const FEET_Y := [560.0, 900.0]
const GAP := 6.0
const GROUP_GAP := 70.0


func _ready() -> void:
	var floor_spr := Sprite2D.new()
	floor_spr.texture = UiAssets.texture(&"cellar_floor_v4")
	floor_spr.centered = false
	floor_spr.scale = Vector2.ONE * UiAssets.display_scale(&"cellar_floor_v4")
	UiAssets.apply_filter(floor_spr, &"cellar_floor_v4")
	add_child(floor_spr)
	_row(ROW_1, FEET_Y[0])
	_row(ROW_2, FEET_Y[1])


func _row(groups: Array, feet_y: float) -> void:
	var x := 120.0
	for g: Array in groups:
		for id: StringName in g:
			var tex := UiAssets.texture(id)
			var s := UiAssets.display_scale(id)
			var spr := Sprite2D.new()
			spr.texture = tex
			spr.centered = false
			spr.scale = Vector2.ONE * s
			UiAssets.apply_filter(spr, id)
			var sz := tex.get_size() * s
			# stopy: wiersz H−5 płótna (jak ofiary 211/216)
			spr.position = Vector2(x, feet_y - (tex.get_size().y - 5.0) * s).round()
			add_child(spr)
			x += sz.x + GAP
		x += GROUP_GAP
