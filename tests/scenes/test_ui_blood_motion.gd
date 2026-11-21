# Q-052 (3), uwaga 4 recenzji M2: część wizualna testu krwi ograniczonej i „Ogranicz ruch” w komponentach UI.
# - BloodStain: widoczna tylko przy blood_mode == full, zmiana działa natychmiast (settings_changed),
# - FloorView: krew ograniczona → kafle `cellar_floor_v4_reduced`, warstwa rozbryzgów `Fx` ukryta; add_splash nic nie
#   tworzy przy reduced albo reduce_motion,
# - UiAnim: przy reduce_motion pętla stoi na klatce 0.
# Uruchomienie (do czasu dopisania katalogu do tests/run.gd – Q-055):
#   godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/scenes -gprefix=test_ -gexit
extends GutTest

const STAIN := preload("res://scenes/ui/components/blood_stain.tscn")


func before_all() -> void:
	Settings.set(&"persist", false)


func after_each() -> void:
	Settings.set_value(&"blood_mode", &"full")
	Settings.set_value(&"reduce_motion", false)


func test_blood_stain_hidden_when_reduced() -> void:
	Settings.set_value(&"blood_mode", &"full")
	var s := STAIN.instantiate() as BloodStain
	add_child_autofree(s)
	s.setup(7, Vector2(300, 300))
	assert_true(s.visible, "krew pełna: plama widoczna")
	Settings.set_value(&"blood_mode", &"reduced")
	assert_false(s.visible, "krew ograniczona: plama ukryta natychmiast")
	Settings.set_value(&"blood_mode", &"full")
	assert_true(s.visible, "powrót do pełnej: plama wraca")


func test_blood_stain_created_while_reduced_stays_hidden() -> void:
	Settings.set_value(&"blood_mode", &"reduced")
	var s := STAIN.instantiate() as BloodStain
	add_child_autofree(s)
	s.setup(11, Vector2(100, 100))
	assert_false(s.visible)


func test_floor_reduced_tiles_and_fx() -> void:
	var f := FloorView.new()
	add_child_autofree(f)
	Settings.set_value(&"blood_mode", &"reduced")
	var tiles := f.get_child(0) as TextureRect
	assert_eq(tiles.texture, UiAssets.texture(&"cellar_floor_v4_reduced"), "kafle bez krwi")  # v3 (G5): nakładka
	assert_false((f.get_node(^"Fx") as Control).visible, "rozbryzgi ukryte")
	assert_true((f.get_node(^"Decals") as Control).visible, "warstwa plam zostaje – plamy chowają się same")
	Settings.set_value(&"blood_mode", &"full")
	assert_eq(tiles.texture, UiAssets.texture(&"cellar_floor_v4"))
	assert_true((f.get_node(^"Fx") as Control).visible)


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
## ruchu w górę ekranu, krew ograniczona → Kat `_reduced`, efekty akcji w kodzie; „Ogranicz ruch” → bez akcji i drogi.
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
		assert_eq(hv.sprite_id(), StringName("helper_%s_small_hd" % cls), "%s: przód w spoczynku (HD)" % cls)
		assert_eq(r.size.y, hv.fig_h(), "%s: wysokość postaci = FIG_H" % cls)
		assert_eq(r.texture_filter, CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "%s: liniowo z mipmapami" % cls)
		assert_eq(r.position + r.pivot_offset, Vector2(HelperView.SIZE.x * 0.5, HelperView.SIZE.y),
			"%s: stopy w środku dolnej krawędzi" % cls)
	assert_gt(_helper("executioner").fig_h(), _helper("confessor").fig_h(), "Kat wyższy od Spowiednika")


func test_helper_walk_back_pose() -> void:
	var hv := _helper("confessor")
	hv.walk(Vector2(-40, -120), 2.0)
	assert_eq(hv.sprite_id(), &"helper_confessor_back_hd", "w górę ekranu: tył")
	assert_true(_sprite_of(hv).flip_h, "w lewo: flip_h")
	hv._process(1.5)  # powrót – w dół i w prawo
	assert_eq(hv.sprite_id(), &"helper_confessor_small_hd", "powrót w dół: przód")
	assert_false(_sprite_of(hv).flip_h, "powrót w prawo: bez lustra")


func test_helper_hit_time_from_effects() -> void:
	var hv := _helper("executioner")
	assert_almost_eq(hv.hit_time(&"execute"), hv.action_time(&"execute") * 0.5, 0.001, "uderzenie w połowie efektu")
	assert_gt(_helper("confessor").action_time(&"spare"), 0.0, "spare ma czas efektu")


func test_helper_action_reduced_and_motion() -> void:
	Settings.set_value(&"blood_mode", &"reduced")
	var hv := _helper("executioner")
	assert_eq(hv.sprite_id(), &"helper_executioner_small_hd_reduced", "krew ograniczona → Kat _reduced")
	hv.play_action(&"execute")
	assert_true(hv.is_acting(), "execute: efekt w kodzie")
	var mat := _sprite_of(hv).material as ShaderMaterial
	assert_eq(mat.get_shader_parameter(&"flash_color"), Pal.BONE_SHADE, "krew ograniczona: błysk bone-shade")
	assert_eq(_helper("confessor").sprite_id(), &"helper_confessor_small_hd", "Spowiednik bez _reduced")
	Settings.set_value(&"reduce_motion", true)
	var hv2 := _helper("confessor")
	hv2.play_action(&"spare")
	assert_false(hv2.is_acting(), "ogranicz ruch: bez akcji")
	hv2.walk(Vector2(-200, -100), 2.0)
	assert_true((hv2.get(&"_walk") as Dictionary).is_empty(), "ogranicz ruch: bez drogi")
	hv2._process(0.8)
	assert_eq(_sprite_of(hv2).scale, Vector2.ONE, "ogranicz ruch: bez oddechu")
