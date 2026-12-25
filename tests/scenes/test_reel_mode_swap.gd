# Roleta przemiany automatu (ReelModeSwap, `ui.reel_mode_swap`): wygląd zmienia się dopiero pod zakrytym oknem,
# przełącznik wraca do dawnej przemiany, „Ogranicz ruch” podmienia od razu.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const POLL := 0.25

var _panel: SidePanelJ4
var _skin: BattleSkin


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = false
	var cellar: Control = CELLAR.instantiate()
	add_child_autofree(cellar)
	_panel = cellar.find_child("SidePanel", true, false) as SidePanelJ4
	_skin = _panel.find_child("BattleSkin", true, false) as BattleSkin


func after_each() -> void:
	FLOW.stop()
	Settings.reduce_motion = false


func _swap() -> ReelModeSwap:
	return _panel.find_child("ModeSwap", true, false) as ReelModeSwap


func _is_spell() -> bool:
	return _panel.reels().symbol_at(0) in (Run.battle.to_json()["symbols"] as Array)


func test_frames_follow_the_readme() -> void:
	assert_eq(ReelModeSwap.frame_at(-1.0), -1)
	assert_eq(ReelModeSwap.frame_at(0.0), 0)
	assert_eq(ReelModeSwap.frame_at(ReelModeSwap.SHUT_AT), 2)
	assert_eq(ReelModeSwap.frame_at(ReelModeSwap.SWAP_AT), 4)
	assert_eq(ReelModeSwap.frame_at(ReelModeSwap.OPEN_AT), 5)
	assert_eq(ReelModeSwap.frame_at(ReelModeSwap.LENGTH_S), -1)


func test_look_changes_under_the_shut_shutter() -> void:
	FLOW.start({"ui.reel_mode_swap": true})
	(_panel.get_tree().root.find_child("PhaseHud", true, false) as PhaseHud).sign_view.clear()
	await wait_seconds(POLL)
	assert_false(_swap().battle_badge())
	assert_true(FLOW.until(PhaseSystem.WAVE))
	var guard := 0
	while not _is_spell() and guard < 600:
		guard += 1
		await get_tree().process_frame
	assert_true(_skin.morphing(), "symbole zmieniają się w czasie rolety")
	assert_gte(_skin._t, ReelModeSwap.SWAP_AT)
	assert_true(_swap().battle_badge())
	assert_false(_swap().badge_shown(), "tabliczka trybu usunięta (autor 25.12)")
	assert_true(_panel.lever().busy, "wajcha czeka na roletę")
	await wait_seconds(1.0)
	assert_false(_skin.morphing())
	assert_false(_panel.lever().busy)
	while Run.phase.phase == PhaseSystem.WAVE and guard < 2000:
		guard += 1
		if guard % 60 == 0:
			await get_tree().process_frame  # sztandar zdejmuje pauzę
		FLOW.act(PhaseSystem.ACTION_DEBUG_SKIP)
		GameAPI.advance(1)
	assert_false(BattleReelSystem.active(), "po fali automat zwykły")
	await wait_seconds(1.4)
	assert_false(_skin.shown())
	assert_false(_is_spell())
	assert_false(_swap().battle_badge())


func test_switch_off_keeps_the_old_morph() -> void:
	FLOW.start({"ui.reel_mode_swap": false})
	assert_true(FLOW.until(PhaseSystem.WAVE))
	await wait_seconds(POLL)
	assert_null(_swap())
	assert_true(_skin.morphing())


func test_reduced_motion_has_no_shutter() -> void:
	Settings.reduce_motion = true
	FLOW.start({"ui.reel_mode_swap": true})
	assert_true(FLOW.until(PhaseSystem.WAVE))
	await wait_seconds(POLL)
	assert_true(_skin.shown())
	assert_false(_skin.morphing())
	assert_true(_swap().battle_badge())
	assert_true(_is_spell())


func test_badge_text_fits_the_quiet_field() -> void:
	FLOW.start({"ui.reel_mode_swap": true})
	await wait_seconds(POLL)
	var s := _swap()
	var was := TranslationServer.get_locale()
	for lang: String in ["pl", "en"]:
		TranslationServer.set_locale(lang)
		for battle: bool in [true, false]:
			s.pose(-1.0, battle, true)
			var w := s.get_theme_font(&"font", &"LabelLabel").get_string_size(s.badge_text().to_upper(),
				HORIZONTAL_ALIGNMENT_LEFT, -1, s.get_theme_font_size(&"font_size", &"LabelLabel")).x
			assert_lte(w, 108.0, s.badge_text())
	TranslationServer.set_locale(was)
