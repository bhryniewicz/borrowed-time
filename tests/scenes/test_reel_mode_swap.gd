# Wrota przejścia panelu (ReelModeSwap, `ui.reel_mode_swap`): wygląd zmienia się dopiero pod zamkniętymi skrzydłami, dla
# każdego wariantu panelu; przełącznik wraca do dawnej przemiany, „Ogranicz ruch” przenika.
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


func test_times_are_in_order() -> void:
	for enter: bool in [true, false]:
		var last := 0.0
		for what: String in ["shut", "swap", "open", "end"]:
			assert_gt(ReelModeSwap.at(enter, what), last, what)
			last = ReelModeSwap.at(enter, what)
		assert_lte(ReelModeSwap.at(enter, "free"), 0.77, "wajcha nie czeka dłużej niż przy dawnej rolecie")
	assert_lt(ReelModeSwap.at(false, "end"), ReelModeSwap.at(true, "end"), "powrót krótszy")


func test_doors_are_shut_at_the_swap() -> void:
	await get_tree().process_frame
	var s := ReelModeSwap.new()
	_panel.add_child(s)
	for enter: bool in [true, false]:
		s.pose(0.0, enter, false, false)
		assert_eq(s.gap(), ReelModeSwap.AWAY)
		s.pose(ReelModeSwap.at(enter, "swap"), enter, true, false)
		assert_lt(s.gap(), 1.0, "podmiana pod zamkniętymi skrzydłami")
		s.pose(ReelModeSwap.at(enter, "open"), enter, true, false)
		assert_almost_eq(s.charge(), 1.0 if enter else 0.0, 0.01)
		s.pose(-1.0, enter, true, false)
		assert_eq(s.gap(), ReelModeSwap.AWAY)
	s.free()


func test_every_variant_goes_there_and_back() -> void:
	for id: String in ["a", "b", "old"]:
		var cellar: Control = CELLAR.instantiate()
		add_child(cellar)
		var skin := cellar.find_child("BattleSkin", true, false) as BattleSkin
		FLOW.start({"ui.reel_mode_swap.on": true, "ui.battle_panel.variant": id})
		assert_true(FLOW.until(PhaseSystem.WAVE))
		await wait_seconds(ReelModeSwap.at(true, "end") + 0.4)
		assert_true(skin.shown() and not skin.morphing(), id)
		assert_false(skin.covered())
		assert_false(skin.tabs.visible)
		skin._begin(false)
		var guard := 0
		while skin.shows(true) and guard < 600:
			guard += 1
			await get_tree().process_frame
		assert_gte(skin._t, ReelModeSwap.at(false, "swap"))
		assert_true(skin.tabs.visible, "zakładki wracają pod wrotami")
		cellar.queue_free()
		FLOW.stop()
		await get_tree().process_frame


func test_look_changes_under_the_shut_doors() -> void:
	FLOW.start({"ui.reel_mode_swap.on": true})
	(_panel.get_tree().root.find_child("PhaseHud", true, false) as PhaseHud).sign_view.clear()
	await wait_seconds(POLL)
	assert_false(_swap().battle_badge())
	assert_true(FLOW.until(PhaseSystem.WAVE))
	var guard := 0
	while not _is_spell() and guard < 600:
		guard += 1
		await get_tree().process_frame
	assert_true(_skin.morphing(), "symbole zmieniają się w czasie przejścia")
	assert_gte(_skin._t, ReelModeSwap.at(true, "swap"))
	assert_true(_swap().battle_badge())
	assert_false(_swap().badge_shown(), "tabliczka trybu usunięta (autor 25.12)")
	assert_true(_panel.lever().busy, "wajcha czeka na wrota")
	await wait_seconds(1.4)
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
	FLOW.start({"ui.reel_mode_swap.on": false})
	assert_true(FLOW.until(PhaseSystem.WAVE))
	await wait_seconds(POLL)
	assert_null(_swap())
	assert_true(_skin.morphing())


func test_reduced_motion_fades() -> void:
	Settings.reduce_motion = true
	FLOW.start({"ui.reel_mode_swap.on": true})
	assert_true(FLOW.until(PhaseSystem.WAVE))
	await wait_seconds(POLL)
	assert_true(_skin.shown())
	assert_false(_skin.morphing())
	assert_true(_swap().battle_badge())
	assert_true(_is_spell())
	await wait_seconds(ReelModeSwap.fade_s() + 0.2)
	assert_eq(_skin.modulate.a, 1.0)
	_skin._begin(false)
	await wait_seconds(ReelModeSwap.fade_s() * 0.5)
	assert_false(_skin.morphing())
	assert_between(_skin.modulate.a, 0.0, 0.99, "przenikanie w toku")


func test_badge_text_fits_the_quiet_field() -> void:
	FLOW.start({"ui.reel_mode_swap.on": true})
	await wait_seconds(POLL)
	var s := _swap()
	var was := TranslationServer.get_locale()
	for lang: String in ["pl", "en"]:
		TranslationServer.set_locale(lang)
		for battle: bool in [true, false]:
			s.pose(-1.0, true, battle, true)
			var w := s.get_theme_font(&"font", &"LabelLabel").get_string_size(s.badge_text().to_upper(),
				HORIZONTAL_ALIGNMENT_LEFT, -1, s.get_theme_font_size(&"font_size", &"LabelLabel")).x
			assert_lte(w, 108.0, s.badge_text())
	TranslationServer.set_locale(was)
