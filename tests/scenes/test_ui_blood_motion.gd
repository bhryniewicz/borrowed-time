# Q-052 (3), uwaga 4 recenzji M2: część wizualna testu krwi ograniczonej i „Ogranicz ruch” w komponentach UI.
# - BloodStain: widoczna tylko przy blood_mode == full, zmiana działa natychmiast (settings_changed),
# - FloorView: krew ograniczona → kafle `cellar_floor_reduced`, warstwa rozbryzgów `Fx` ukryta; add_splash nic nie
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
	assert_eq(tiles.texture, UiAssets.texture(&"cellar_floor_reduced"), "kafle bez krwi")
	assert_false((f.get_node(^"Fx") as Control).visible, "rozbryzgi ukryte")
	assert_true((f.get_node(^"Decals") as Control).visible, "warstwa plam zostaje – plamy chowają się same")
	Settings.set_value(&"blood_mode", &"full")
	assert_eq(tiles.texture, UiAssets.texture(&"cellar_floor"))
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
