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
	assert_true((f.get_node(^"Fx") as Control).visible)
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


## Pomocnicy v5 (19.11): HelperView – pojedyncze klatki ×1 (Nearest) ze stopami w środku dolnej krawędzi, tył przy
## ruchu w górę ekranu, efekty akcji w kodzie; „Ogranicz ruch” → bez akcji i drogi.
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


func test_helper_walk_back_pose() -> void:
	var hv := _helper("confessor")
	hv.walk(Vector2(-40, -120), 2.0)
	assert_eq(hv.sprite_id(), &"helper_confessor_small", "w górę ekranu: przodem (nowy styl bez _back)")
	assert_true(_sprite_of(hv).flip_h, "w lewo: flip_h")
	hv._process(1.5)  # powrót – w dół i w prawo
	assert_eq(hv.sprite_id(), &"helper_confessor_small", "powrót w dół: przód")
	assert_false(_sprite_of(hv).flip_h, "powrót w prawo: bez lustra")


func test_helper_hit_time_from_effects() -> void:
	var hv := _helper("executioner")
	assert_almost_eq(hv.hit_time(&"execute"), hv.action_time(&"execute") * 0.5, 0.001, "uderzenie w połowie efektu")
	assert_gt(_helper("confessor").action_time(&"spare"), 0.0, "spare ma czas efektu")


func test_helper_action_and_motion() -> void:
	var hv := _helper("executioner")
	assert_eq(hv.sprite_id(), &"helper_executioner_small", "Kat zawsze pełny (D270)")
	hv.play_action(&"execute")
	assert_true(hv.is_acting(), "execute: efekt w kodzie")
	var mat := _sprite_of(hv).material as ShaderMaterial
	assert_eq(mat.get_shader_parameter(&"flash_color"), Pal.ALARM, "błysk alarm")
	Settings.set_value(&"reduce_motion", true)
	var hv2 := _helper("confessor")
	hv2.play_action(&"spare")
	assert_false(hv2.is_acting(), "ogranicz ruch: bez akcji")
	hv2.walk(Vector2(-200, -100), 2.0)
	assert_true((hv2.get(&"_walk") as Dictionary).is_empty(), "ogranicz ruch: bez drogi")
	hv2._process(0.8)
	assert_eq(_sprite_of(hv2).scale, Vector2.ONE, "ogranicz ruch: bez oddechu")
