extends GutTest
# Pokoj Ofiary (SacrificeSystem, M8, D-084). AC M8 #2: tryb krwi nie zmienia piasku ani kary.
# docs/mechaniki/rooms.md.

const M5 := preload("res://tests/fixtures/m5_world.gd")

var _blood_full: bool


func before_each() -> void:
	_blood_full = Settings.blood_full
	M5.reset()
	Meta.add_key(Rooms.CHAPEL)
	watch_signals(Events)


func after_each() -> void:
	Settings.blood_full = _blood_full
	SacrificeSystem.close_room()
	Run.remove_source(&"perk:test_sac")
	M5.restore()


func test_data_parts_valid() -> void:
	var parts := SacrificeSystem.parts()
	assert_eq(parts.size(), 4, "palec, ucho, oko, dlon")
	var ids: Array[StringName] = []
	for d in parts:
		ids.append(d.id)
		for msg in d._validate():
			assert_true(msg.begins_with("UWAGA:"), "%s: %s" % [d.id, msg])
	assert_eq(ids, [&"finger", &"ear", &"eye", &"hand"] as Array[StringName])


func test_sacrifice_gives_shown_sand_and_penalty() -> void:
	for d in SacrificeSystem.parts():
		var shown := SacrificeSystem.sand_for(d.id)
		var pen := SacrificeSystem.penalty_of(d.id)
		assert_gt(shown, 0.0)
		assert_ne(pen.before, pen.after, "%s: kara cos zmienia" % d.id)
		var before := Hourglass.sand
		assert_true(SacrificeSystem.sacrifice(d.id))
		assert_almost_eq(Hourglass.sand, before + shown, 0.0001, "%s: piasek = liczba z UI" % d.id)
		assert_almost_eq(Run.stat(pen.stat), float(pen.after), 0.0001, "%s: kara = podglad" % d.id)
		assert_signal_emitted_with_parameters(Events, "part_sacrificed", [d.id, shown])
	assert_eq(Run.sacrificed.size(), 4)


func test_sand_scaled_to_start_sand() -> void:
	var d := SacrificeSystem.part(&"hand")
	assert_almost_eq(SacrificeSystem.sand_for(&"hand"), roundf(d.sand_ratio * Run.stat(&"start_sand")), 0.0001)


func test_each_part_once_per_life_and_penalty_cleared() -> void:
	var pen := SacrificeSystem.penalty_of(&"hand")
	assert_true(SacrificeSystem.sacrifice(&"hand"))
	assert_eq(SacrificeSystem.block_reason(&"hand"), SacrificeSystem.BLOCK_TAKEN)
	var sand := Hourglass.sand
	assert_false(SacrificeSystem.sacrifice(&"hand"))
	assert_eq(Hourglass.sand, sand)
	assert_almost_eq(Run.stat(pen.stat), float(pen.after), 0.0001)
	LifeSystem.start_new_life()
	assert_true(Run.sacrificed.is_empty())
	assert_almost_eq(Run.stat(pen.stat), float(pen.before), 0.0001, "kara do konca zycia, nie dluzej")
	assert_true(SacrificeSystem.can_sacrifice(&"hand"))


func test_per_part_bonus_grows() -> void:
	Run.add_modifier(&"perk:test_sac", &"sacrifice_sand_per_part", 0.5)
	var base := SacrificeSystem.part(&"eye").sand_ratio * Run.stat(&"start_sand")
	assert_almost_eq(SacrificeSystem.sand_for(&"eye"), roundf(base * 1.0), 0.0001)
	assert_true(SacrificeSystem.sacrifice(&"finger"))
	assert_almost_eq(SacrificeSystem.sand_for(&"eye"), roundf(base * 1.5), 0.0001, "+50% za 1 oddana czesc")
	assert_true(SacrificeSystem.sacrifice(&"ear"))
	assert_almost_eq(SacrificeSystem.sand_for(&"eye"), roundf(base * 2.0), 0.0001)


func test_blood_mode_does_not_change_sand_or_penalty() -> void:
	var results := []
	for full in [true, false]:
		M5.reset()
		Meta.add_key(Rooms.CHAPEL)
		Settings.blood_full = full
		var before := Hourglass.sand
		assert_true(SacrificeSystem.sacrifice(&"eye"))
		results.append([Hourglass.sand - before, Run.stat(&"soul_sand_value"), Run.stat(&"sand_rate")])
	assert_eq(results[0], results[1], "krew pelna = ograniczona (piasek, kara)")


func test_room_pauses_sand() -> void:
	assert_true(SacrificeSystem.open_room())
	assert_true(Hourglass.has_pause(SacrificeSystem.PAUSE))
	assert_signal_emitted_with_parameters(Events, "sacrifice_room_toggled", [true])
	var sand := Hourglass.sand
	Hourglass._process(5.0)
	assert_eq(Hourglass.sand, sand)
	assert_true(SacrificeSystem.sacrifice(&"finger"), "oddanie w pauzie okna")
	SacrificeSystem.open_room()
	SacrificeSystem.close_room()
	assert_false(Hourglass.is_paused(), "jedna pauza na okno")
	assert_signal_emitted_with_parameters(Events, "sacrifice_room_toggled", [false])


func test_blocked_during_gamble_and_after_death() -> void:
	Hourglass.push_pause(GambleMath.PAUSE)
	assert_eq(SacrificeSystem.block_reason(&"finger"), SacrificeSystem.BLOCK_BUSY)
	Hourglass.pop_pause(GambleMath.PAUSE)
	assert_true(Hourglass.spend_sand(Hourglass.sand, &"test"))
	assert_eq(SacrificeSystem.block_reason(&"finger"), SacrificeSystem.BLOCK_LIFE_OVER)
	assert_false(SacrificeSystem.sacrifice(&"finger"))
	assert_false(SacrificeSystem.open_room())
	assert_eq(SacrificeSystem.block_reason(&"nope"), SacrificeSystem.BLOCK_UNKNOWN)


func test_does_not_touch_last_chance() -> void:
	assert_true(SacrificeSystem.sacrifice(&"hand"))
	assert_true(Run.last_chance.is_empty(), "Ostatnia Szansa nadal nieuzyta")


func test_validate_catches_bad_def() -> void:
	var d := SacrificeDef.new()
	d.id = &"x"
	d.sand_ratio = 0.5
	d.penalty_stat = &"no_such_stat"
	var msgs := "\n".join(d._validate())
	assert_string_contains(msgs, "nie jest polem Balance")
	assert_string_contains(msgs, "brak name_key")
	assert_string_contains(msgs, "kara nic nie zmienia")


func test_icons_for_both_blood_modes() -> void:
	for d in SacrificeSystem.parts():
		assert_not_null(d.icon, "%s: icon" % d.id)
		assert_not_null(d.icon_reduced, "%s: icon_reduced" % d.id)
		assert_eq(d.icon_for(true), d.icon)
		assert_eq(d.icon_for(false), d.icon_reduced, "krew ograniczona = opatrunek")
