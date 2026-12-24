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


func test_each_skill_has_assets_name_and_length() -> void:
	for id: StringName in ReelSkillFx.SHOWS:
		var show: ReelSkillShow = ReelSkillFx.SHOWS[id].new()
		assert_true(UiAssets.has_file(StringName("reel_sym_" + show.sym)), "symbol: %s" % id)
		assert_ne(tr(show.name_key), show.name_key, "nazwa: %s" % id)
		for t in show.tape_ids():
			assert_true(UiAssets.has_file(t), String(t))
		if id != &"storm":  # Burza liczy długość z planu uderzeń
			assert_almost_eq(show.total(), 5.0, 0.01, "nowe umiejętności trwają 5 s: %s" % id)


func test_alarm_lamps_pass_slowly() -> void:  # snop w obie strony: przejść na sekundę = kąt / PI
	assert_lt(ReelSkillFx.SHOWS[&"overtime"].LAMP_TURN / PI, 3.0)


func test_headless_play_by_option() -> void:
	for id: StringName in ReelSkillFx.SHOWS:
		var fx := ReelSkillFx.new()
		add_child_autofree(fx)
		watch_signals(fx)
		var cells: Array[int] = [3, 4, 5]
		assert_true(fx.play(null, cells, "", {"skill": id}))
		assert_signal_emitted(fx, "finished")


func test_overtime_time_reaches_clock_with_last_token() -> void:
	var show: GDScript = ReelSkillFx.SHOWS[&"overtime"]
	var last: float = show.land_at(show.TOKENS - 1)
	assert_almost_eq(show._paid_at(show.land_at(0) - show.FLY_STEP), 0.0, 0.001, "nic przed dolotem")
	assert_almost_eq(show._paid_at(last), 1.0, 0.001, "całość z ostatnim zegarkiem")
	assert_eq(show.left_s(0.0), show.ADD_S)
	assert_eq(show.left_s(last), 0)
	assert_lt(last + show.LAST_S * 0.5, (show.new() as ReelSkillShow).map_s, "błysk przed wygaszeniem")


func test_time_paid_in_full() -> void:
	var fx := ReelSkillFx.new()
	add_child_autofree(fx)
	watch_signals(fx)
	fx.play(null, [3, 4, 5] as Array[int], "", {"skill": &"overtime"})
	assert_signal_emitted_with_parameters(fx, "time_paid", [1.0])
