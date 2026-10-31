extends GutTest
# AC M9 #4: kazdy SFX z listy grany przez Audio na wlasciwym sygnale (atrapa: sygnal Audio.sfx_played),
# wariant *_reduced przy krwi ograniczonej, muzyka wg stanu gry; brak pliku = cisza bez bledu.

const M5 := preload("res://tests/fixtures/m5_world.gd")
const M9 := preload("res://tests/fixtures/m9.gd")

var audio: Node
var played: Array[StringName] = []
var _interval: float
var _blood: bool


func before_each() -> void:
	M5.reset()
	_blood = Settings.blood_full
	Settings.blood_full = true
	audio = M9.audio(self)
	_interval = audio.map.sfx_min_interval
	audio.map.sfx_min_interval = 0.0
	audio._last_played.clear()
	played.clear()
	audio.sfx_played.connect(_on_played)


func after_each() -> void:
	audio.sfx_played.disconnect(_on_played)
	audio.map.sfx_min_interval = _interval
	audio.stop_loop()
	Settings.blood_full = _blood
	M5.restore()


func _on_played(id: StringName, _has: bool) -> void:
	played.append(id)


func _last() -> StringName:
	return played.back() if not played.is_empty() else &""


func test_simple_signal_map() -> void:
	var cases := [
		[func() -> void: Events.alarm_started.emit(), &"alarm"],
		[func() -> void: Events.victim_survived.emit(&"v", 0), &"survive"],
		[func() -> void: Events.soul_sold.emit(40.0), &"soul_sell"],
		[func() -> void: Events.envelope_opened.emit(&"e", 3), &"envelope_open"],
		[func() -> void: Events.backfire.emit(5.0), &"backfire"],
		[func() -> void: Events.conversion_progressed.emit(&"s", 1, 3), &"convert"],
		[func() -> void: Events.trap_repaired.emit(0), &"repair"],
		[func() -> void: Events.perk_bought.emit(&"p"), &"perk_buy"],
		[func() -> void: Events.key_unlocked.emit(&"k"), &"key_unlock"],
		[func() -> void: Events.tutorial_shown.emit(&"t", "TUT_ALARM"), &"tutorial_pop"],
		[func() -> void: Events.victim_died.emit(&"v", 0), &"kill"],
		[func() -> void: Events.part_sacrificed.emit(&"eye", 30.0), &"sacrifice"],
		[func() -> void: Events.bet_placed.emit(&"roulette", 10.0, 0, 0.5, 2.0), &"drum_spin"],
		[func() -> void: Events.bet_placed.emit(&"demon_game", 10.0, 0, 0.5, 2.0), &"wheel_tick"],
		[func() -> void: Events.bet_placed.emit(&"trial_bet", 10.0, 0, 0.5, 2.0), &"dice_roll"],
		[func() -> void: Events.bet_resolved.emit(&"roulette", false, {}), &"gunshot"],
		[func() -> void: Events.bet_resolved.emit(&"roulette", true, {}), &"drum_click"],
		[func() -> void: Events.bet_resolved.emit(&"demon_game", true, {}), &"win"],
		[func() -> void: Events.bet_resolved.emit(&"demon_game", false, {}), &"lose"],
	]
	for c: Array in cases:
		(c[0] as Callable).call()
		assert_eq(_last(), c[1])


func test_data_map_covers_system_signals() -> void:
	# Sygnaly, ktorych test nie emituje (sluchaja ich systemy) – sprawdzone w danych.
	assert_eq(audio.map.signal_sfx[&"trap_built"], &"build")
	assert_eq(audio.map.signal_sfx[&"helper_joined"], &"helper_join")
	assert_eq(audio.map.signal_sfx[&"life_ended"], &"death")


func test_death_sound_on_life_end() -> void:
	M5.drain_to_death()
	assert_has(played, &"death")
	assert_has(played, &"tick", "tykanie w alarmie")
	assert_eq(audio.looping_sfx(), &"", "alarm w petli gasnie po smierci")


func test_trap_hit_uses_trap_sound() -> void:
	var n: NestState = TrapSystem.nest(0)
	n.schematic = DB.schematic(&"pendulum_1")
	Events.trap_hit.emit(0)
	var want := &"trap_pendulum" if ResourceLoader.exists(audio.map.sfx_path(&"trap_pendulum")) else &"build"
	assert_eq(_last(), want)
	n.schematic = null


func test_card_rarity_sound() -> void:
	var common := FateCardDef.new()
	common.id = &"test_audio_common"
	common.rarity = 1
	var rare := FateCardDef.new()
	rare.id = &"test_audio_rare"
	rare.rarity = audio.map.card_rare_min
	DB.register(&"cards", common)
	DB.register(&"cards", rare)
	Events.card_drawn.emit(&"test_audio_common", 0)
	assert_eq(_last(), &"card_flip")
	Events.card_drawn.emit(&"test_audio_rare", 1)
	assert_eq(_last(), &"card_rare")


func test_demon_voice_variants() -> void:
	for i in 20:
		Events.demon_spoke.emit("DEMON_KILL_%d" % i)
		assert_string_starts_with(String(_last()), "demon_speak_")
		var n := String(_last()).trim_prefix("demon_speak_").to_int()
		assert_between(n, 1, audio.map.demon_speak_count)


func test_sand_gain_and_loss() -> void:
	Hourglass.add_sand(audio.map.sand_sfx_min_delta, &"soul")
	assert_eq(_last(), &"sand_gain")
	assert_true(Hourglass.spend_sand(audio.map.sand_sfx_min_delta, &"build"))
	assert_eq(_last(), &"sand_loss")
	played.clear()
	Hourglass._process(1.0)
	assert_does_not_have(played, &"sand_loss", "odplyw bez dzwieku")


func test_reduced_blood_variants() -> void:
	Settings.blood_full = false
	Events.victim_died.emit(&"v", 0)
	assert_eq(_last(), &"kill_reduced")
	Events.part_sacrificed.emit(&"eye", 30.0)
	assert_eq(_last(), &"sacrifice_reduced")
	assert_eq(audio.play_sfx(&"ui_click"), &"ui_click", "nie-gore bez zmian")


func test_missing_file_is_silent() -> void:
	watch_signals(audio)
	assert_eq(audio.play_sfx(&"no_such_sound_m9"), &"no_such_sound_m9")
	assert_signal_emitted_with_parameters(audio, "sfx_played", [&"no_such_sound_m9", false])


func test_throttle_same_id() -> void:
	audio.map.sfx_min_interval = 10.0
	audio.play_sfx(&"ui_hover")
	assert_eq(audio.play_sfx(&"ui_hover"), &"")
	assert_eq(audio.play_sfx(&"ui_click"), &"ui_click")


func test_alarm_loops_until_alarm_ended() -> void:
	Events.alarm_started.emit()
	if ResourceLoader.exists(audio.map.sfx_path(&"alarm")):
		assert_eq(audio.looping_sfx(), &"alarm")
	Events.alarm_ended.emit()
	assert_eq(audio.looping_sfx(), &"")


func test_music_follows_game_state() -> void:
	Events.flow_state_changed.emit(&"menu")
	assert_eq(audio.current_music, &"menu")
	Events.flow_state_changed.emit(&"intro")
	assert_eq(audio.current_music, &"intro")
	Events.flow_state_changed.emit(&"life")
	assert_eq(audio.current_music, &"cellar")
	Events.alarm_started.emit()
	assert_eq(audio.current_music, &"tension")
	Events.gamble_opened.emit(&"roulette", {})
	assert_eq(audio.current_music, &"gamble", "hazard przed alarmem")
	Events.gamble_closed.emit(&"roulette")
	assert_eq(audio.current_music, &"tension")
	Events.alarm_ended.emit()
	assert_eq(audio.current_music, &"cellar")
	Events.life_settled.emit({})
	assert_eq(audio.current_music, &"between_lives")
	Events.flow_state_changed.emit(&"life")


func test_music_loop_settings_from_map() -> void:
	audio.play_music(&"cellar", 0.0)
	var path: String = audio.map.music_path(&"cellar")
	if not ResourceLoader.exists(path):
		pass_test("brak pliku muzyki – cisza")
		return
	var s := load(path) as AudioStreamOggVorbis
	assert_true(s.loop)
	assert_almost_eq(s.loop_offset, 4.8, 0.001)
	audio.play_music(&"intro", 0.0)
	var intro := load(audio.map.music_path(&"intro")) as AudioStreamOggVorbis
	if intro != null:
		assert_false(intro.loop)
