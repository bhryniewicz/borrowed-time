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


## M6 (Q-123): HelperView – kadr taśmy ×2 ze stopami w miejscu sprite'a, czas do uderzenia z SpriteFrames,
## krew ograniczona → `_reduced`, „Ogranicz ruch” → bez akcji i bez drogi.
func _helper(cls: String) -> HelperView:
	var hv := (load("res://scenes/ui/components/helper_view.tscn") as PackedScene).instantiate() as HelperView
	hv.helper = {"id": 1, "class": cls, "machine": -1, "state": "idle", "families": []}
	add_child_autofree(hv)
	return hv


func _sprite_of(hv: HelperView) -> TextureRect:
	return hv.get(&"_sprite") as TextureRect


func test_helper_frame_feet_stay() -> void:
	# v3 (G5): kadr taśmy skalowany do wysokości postaci FIG_H (proporcje kadru bez zgniatania), stopy postaci
	# (dół obrysu alfa klatki 0) w środku dolnej krawędzi kontrolki
	for cls: String in ["executioner", "confessor"]:
		var hv := _helper(cls)
		var r := _sprite_of(hv)
		var f0 := CellarArt.frame0(StringName("helper_%s_idle" % cls))
		if f0 == null:
			pending("brak taśmy helper_%s_idle" % cls)
			continue
		var fs := Vector2(f0.get_size())
		assert_almost_eq(r.size.x / r.size.y, fs.x / fs.y, 0.02, "%s: proporcje kadru zachowane" % cls)
		var box := CellarArt.bbox(f0, "helper_%s_idle" % cls)
		var k := r.size.y / fs.y
		var want := float(HelperView.FIG_H_BY_CLASS.get(StringName(cls), HelperView.FIG_H))
		assert_almost_eq(box.size.y * k, want, 1.5, "%s: wysokość postaci (Kat 104, Spowiednik 92)" % cls)
		assert_almost_eq(r.position.y + box.end.y * k, HelperView.SIZE.y, 1.5, "%s: stopy na dole kontrolki" % cls)


func test_helper_hit_time_from_frames() -> void:
	assert_almost_eq(_helper("executioner").hit_time(&"execute"), 1.0, 0.01, "execute: 12 tików do uderzenia")
	assert_almost_eq(_helper("confessor").hit_time(&"spare"), 0.75, 0.01, "spare: 9 tików do uderzenia")


func test_helper_action_reduced_and_motion() -> void:
	Settings.set_value(&"blood_mode", &"reduced")
	var hv := _helper("executioner")
	hv.play_action(&"execute")
	var anim := hv.get(&"_anim") as UiAnim
	assert_eq(anim.get(&"_id"), &"helper_executioner_execute_reduced", "krew ograniczona → execute_reduced")
	Settings.set_value(&"reduce_motion", true)
	var hv2 := _helper("confessor")
	hv2.play_action(&"spare")
	assert_false((hv2.get(&"_anim") as UiAnim).is_playing(&"spare"), "ogranicz ruch: bez akcji")
	hv2.walk(Vector2(-200, -100), 2.0)
	assert_true((hv2.get(&"_walk") as Dictionary).is_empty(), "ogranicz ruch: bez drogi")
