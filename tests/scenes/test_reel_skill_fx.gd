# Testy „umiejętności z automatu” (ReelSkillFx / ReelSkillStorm): plan uderzeń powtarzalny i w polu, pokaz headless
# oddaje sygnały i nie rusza stanu, taśmy są w manifeście.
extends GutTest

const FIELD := Rect2(70, 420, 1240, 480)


func _plan(avoid: Array[Rect2] = [], salt := 3) -> Array[Dictionary]:
	var s := ReelSkillStorm.new()
	s.plan(FIELD, avoid, salt)
	return s.strikes


func test_plan_is_deterministic_and_inside_field() -> void:
	assert_eq(str(_plan()), str(_plan()), "to samo ziarno – ten sam rozkład")
	assert_ne(str(_plan()), str(_plan([], 4)), "inne ziarno – inny rozkład")
	for s in _plan():
		assert_true(FIELD.grow(1.0).has_point(s["pos"]), "uderzenie w polu: %s" % s["pos"])


func test_plan_avoids_machines() -> void:
	var avoid: Array[Rect2] = [Rect2(450, 440, 100, 120), Rect2(650, 440, 100, 120)]
	for s in _plan(avoid):
		for r in avoid:
			assert_false(r.has_point(s["pos"]), "obok Maszyny: %s" % s["pos"])


func test_scene_light_flashes_stay_slow() -> void:  # bezpieczeństwo fotowrażliwych: ≤ 3 rozbłyski całej sceny na s
	var last := -1.0
	for i in range(0, ReelSkillStorm.VOLLEYS.size(), 2):
		var at := float(ReelSkillStorm.VOLLEYS[i][0])
		assert_true(last < 0.0 or at - last >= 1.0 / 3.0, "seria %d" % i)
		last = at


func test_tapes_in_manifest() -> void:
	for id in ReelSkillTape.IDS:
		assert_true(UiAssets.has_file(id), String(id))
	assert_true(UiAssets.has_file(&"reel_sym_bolt"))


func test_headless_play_signals() -> void:
	var fx := ReelSkillFx.new()
	add_child_autofree(fx)
	watch_signals(fx)
	var cells: Array[int] = [3, 4, 5]
	assert_true(fx.play(null, cells, "UI_SKILL_STORM"))
	assert_signal_emitted(fx, "cast")
	assert_signal_emitted(fx, "finished")
	assert_false(fx.active())
