# Q-052 (3), uwaga 4 recenzji M2: część wizualna testu „Ogranicz ruch” w komponentach UI (D270: krew zawsze pełna).
# - FloorView: kafle `cellar_floor_v4`, bez warstwy plam (zabójstwo – ikona `icon_kill`, bez plamy),
# - UiAnim: przy reduce_motion pętla stoi na klatce 0.
# Uruchomienie (do czasu dopisania katalogu do tests/run.gd – Q-055):
#   godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/scenes -gprefix=test_ -gexit
extends GutTest

func before_all() -> void:
	Settings.set(&"persist", false)


func after_each() -> void:
	Settings.set_value(&"reduce_motion", false)


func test_floor_tiles_full_no_decals() -> void:
	var f := FloorView.new()
	add_child_autofree(f)
	var tiles := f.get_child(0) as TextureRect
	assert_eq(tiles.texture, UiAssets.texture(&"cellar_floor_v4"), "kafle zawsze pełne (D270)")
	# 18.12.2026: warstwa `Decals` wróciła jako znaki przywołania Maszyny (MachineSummonFx) – plam krwi nie ma (D270).
	var decals := f.get_node_or_null(^"Decals")
	assert_true(decals == null or decals.get_child_count() == 0, "bez plam krwi na posadzce (D270)")


func test_anim_loop_frozen_on_reduce_motion() -> void:
	var r := UiAssets.sprite(&"ui_hourglass")
	add_child_autofree(r)
	var a := UiAnim.new(r)
	r.add_child(a)
	if not a.play(&"hourglass_flow", &"flow"):
		pending("brak taśmy hourglass_flow")
		return
	a._process(0.3)
	assert_ne(int(a.get(&"_frame")), 0, "bez ograniczenia ruchu pętla idzie")
	Settings.set_value(&"reduce_motion", true)
	for i in 5:
		a._process(1.0)
	assert_eq(int(a.get(&"_frame")), 0, "reduce_motion: pętla stoi na klatce 0")


## Pomocnicy v5 (19.11): HelperView – pojedyncza klatka ze stopami w środku dolnej krawędzi; „Ogranicz ruch” →
## bez oddechu.
func _helper(cls: String) -> HelperView:
	var hv := (load("res://scenes/ui/components/helper_view.tscn") as PackedScene).instantiate() as HelperView
	hv.helper = {"id": 1, "class": cls, "machine": -1, "state": "idle", "families": []}
	add_child_autofree(hv)
	return hv


func _sprite_of(hv: HelperView) -> TextureRect:
	return hv.get(&"_sprite") as TextureRect


func test_helper_sprite_hd_feet() -> void:
	for cls: String in ["executioner", "confessor"]:
		var hv := _helper(cls)
		var r := _sprite_of(hv)
		assert_eq(hv.sprite_id(), StringName("helper_%s_small" % cls), "%s: przód w spoczynku (nowy styl)" % cls)
		assert_eq(r.size.y, hv.fig_h(), "%s: wysokość postaci = FIG_H" % cls)
		assert_eq(r.texture_filter, CanvasItem.TEXTURE_FILTER_LINEAR, "%s: liniowo (nowy styl)" % cls)
		assert_eq(r.position + r.pivot_offset, Vector2(HelperView.SIZE.x * 0.5, HelperView.SIZE.y),
			"%s: stopy w środku dolnej krawędzi" % cls)
	assert_gt(_helper("executioner").fig_h(), _helper("confessor").fig_h(), "Kat wyższy od Spowiednika")


func test_helper_breathes_unless_motion_reduced() -> void:
	var hv := _helper("executioner")
	hv._process(0.8)
	assert_gt(_sprite_of(hv).scale.y, 1.0, "oddech")
	Settings.set_value(&"reduce_motion", true)
	hv._process(0.8)
	assert_eq(_sprite_of(hv).scale, Vector2.ONE, "ogranicz ruch: bez oddechu")
