extends GutTest
# Wygląd kolby bossa 5: dane miejsc kolby pasują do taśm postaci i do atlasu mapy; poziom liczy się ze stanu.

const Fx := preload("res://scripts/ui/boss_fx/distiller.gd")
const FIG := "boss_fig_distiller_%s"


func _data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(Fx.DATA))


func test_art_is_in_the_manifest() -> void:
	for id: StringName in [Fx.GLASS, Fx.MAP, Fx.CUP, Fx.HOSE, Fx.MOUNT, Fx.PUFF, Fx.BURST]:
		assert_true(UiAssets.has_file(id), String(id))


func test_map_covers_every_frame_with_a_flask() -> void:
	var map: Dictionary = _data()["map"]
	var n := 0
	for s: String in map["order"]:
		var spots: Array = map["spots"][s]
		var frames := int(UiAssets.entry(StringName(FIG % s))["frames"])
		if s == "die":  # tylko do pęknięcia kolby
			frames = int(UiAssets.entry(&"boss_fig_distiller_die")["hit_frame"])
		assert_eq(spots.size(), frames, s)
		n += spots.size()
	assert_eq((map["order"] as Array).back(), "die")
	var px := UiAssets.texture(Fx.MAP).get_size()
	assert_gte(int(px.x * px.y / pow(float(map["cell"]), 2.0)), n)


func test_flask_level_follows_the_state() -> void:
	var fx := Fx.new()
	fx._cfg = _data()
	fx._fight = true
	fx._s = {"flask": 6, "flask_max": 12}
	fx._step_level(10.0)
	assert_almost_eq(fx._level, 0.5, 0.001)
	fx._pending = 1  # skutek zaklęcia czeka na bębny
	fx._s = {"flask": 0, "flask_max": 12}
	fx._step_level(10.0)
	assert_almost_eq(fx._level, 0.5, 0.001)
	for c: Node in [fx._belly, fx._status, fx._top]:
		c.free()
	fx.free()
