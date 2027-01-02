# Wbudowanie Maszyny (machine_build_fx.gd): kończy się jednym sygnałem i znika, ruch i „Ogranicz ruch”.
extends GutTest

const FX := preload("res://scripts/ui/machine_build_fx.gd")
const BACK := &"machine_build_back"
const FRONT := &"machine_build_front"


func after_each() -> void:
	Settings.reduce_motion = false


func _play(id := "salt_pump") -> FX:
	var fx := FX.new()
	add_child(fx)
	watch_signals(fx)
	fx.set_process(false)
	fx.play(Vector2(400, 300), id)
	return fx


func _finish(fx: FX) -> void:
	for i in 60:
		fx._process(1.0 / 30.0)
	assert_signal_emit_count(fx, "finished", 1)
	assert_true(fx.is_queued_for_deletion())


func test_tapes_match_each_other() -> void:
	var back := UiAssets.entry(BACK)
	assert_eq((back["lift"] as Array).size(), int(back["frames"]))
	for id: StringName in [BACK, FRONT]:
		var fr := UiAssets.sprite_frames(id)
		assert_eq(fr.get_frame_count(UiAssets.anim_name(id)), int(back["frames"]), id)
		assert_eq(UiAssets.entry(id)["anchor"], back["anchor"], id)


func test_machine_rises_between_the_layers_and_lands() -> void:
	var fx := _play()
	assert_lt(fx._tape[BACK].get_index(), fx._body.get_index())
	assert_gt(fx._tape[FRONT].get_index(), fx._body.get_index())
	fx._process(fx._len * 0.1)
	assert_gt(fx._body.position.y, fx._rest.y + 100.0, "jeszcze w szybie")
	fx._process(fx._len * (float(fx._hit) + 0.5) / fx._count - fx._t)
	assert_eq(fx.frame, fx._hit)
	assert_eq(fx._body.position, fx._rest)
	assert_true(fx._outline.visible, "błysk")
	_finish(fx)


func test_lands_where_the_real_machine_stands() -> void:
	for id: String in ["salt_pump", "exorcism_bell", "sigil_projector", "fear_condenser"]:
		var v: MachineView = preload("res://scenes/ui/components/machine_view.tscn").instantiate()
		add_child_autofree(v)
		v.setup({"id": 1, "def": id})
		v.position = Vector2(400, 300) - Vector2(MachineView.SIZE.x * 0.5, MachineView.SIZE.y)
		var fx := _play(id)
		assert_eq(fx.position + fx._rest, v.position + v.art_node().position, id)
		assert_eq(fx._body.size, v.art_node().size, id)
		_finish(fx)


func test_reduced_motion_is_a_still_machine_with_a_flash() -> void:
	Settings.reduce_motion = true
	var fx := _play()
	assert_true(fx._tape.is_empty())
	assert_eq(fx._body.position, fx._rest)
	assert_true(fx._ring.visible and fx._outline.visible)
	_finish(fx)


func test_unknown_machine_still_finishes() -> void:
	_finish(_play("no_such_machine"))


## Dźwięki wbudowania: wpis i plik, klatki w taśmie, osiadanie gra dokładnie w klatce `hit_frame`.
func test_cues_have_files_and_fit_the_tape() -> void:
	var back := UiAssets.entry(BACK)
	var list := FX.cues(false, int(back["hit_frame"]))
	assert_gte(list.size(), 3)
	var sounds: Dictionary = DB.audio["sounds"]
	var last := -1
	for c: Array in list + FX.cues(true, 0):
		assert_true(sounds.has(c[1]), "%s: brak wpisu w audio.json" % c[1])
		assert_true(sounds.has(c[1]) and ResourceLoader.exists(str(sounds[c[1]]["file"])), "%s: brak pliku" % c[1])
		assert_between(int(c[0]), 0, int(back["frames"]) - 1, str(c[1]))
	for c: Array in list:
		assert_gte(int(c[0]), last, "rosnąco")
		last = int(c[0])
	assert_eq(list.filter(func(c: Array) -> bool: return int(c[0]) == int(back["hit_frame"])).size(), 1)
	assert_eq(FX.cues(true, 0).size(), 1, "Ogranicz ruch: jeden dźwięk")


func test_every_cue_is_played_once() -> void:
	var fx := _play()
	assert_lt(fx._cues.size(), FX.cues(false, fx._hit).size(), "pierwszy dźwięk od klatki 0")
	_finish(fx)
	assert_eq(fx._cues.size(), 0)
