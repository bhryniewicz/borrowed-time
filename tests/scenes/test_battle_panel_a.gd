# Panel bojowy, wariant a (`ui.battle_panel.variant`): grafika wariantu zamiast ołtarza, lampki tarczy = życie bossa,
# zbiorniki = ładunek z Dusz, wskazówki = czas piętra; „old” zostaje dawnym ołtarzem.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const PANEL := preload("res://scripts/ui/battle_panel_a.gd")
const POLL := 0.2

var _skin: BattleSkin


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = true
	var cellar: Control = CELLAR.instantiate()
	add_child_autofree(cellar)
	_skin = cellar.find_child("BattleSkin", true, false) as BattleSkin


func after_each() -> void:
	FLOW.stop()
	Settings.reduce_motion = false


func _fight(id: String) -> PANEL:
	FLOW.start({"phase.boss.mini_hp": 4, "ui.battle_panel.variant": id, "battle_reels.fuel": "souls"})
	assert_true(FLOW.until(PhaseSystem.HORDE))
	await wait_seconds(POLL)
	return _skin.find_child("PanelA", true, false) as PANEL


func test_old_stays_the_altar() -> void:
	assert_null(await _fight("old"))
	assert_eq(BattleSkin._id("frame"), &"panel_battle_frame")


func test_variant_brings_its_art() -> void:
	assert_not_null(await _fight("a"))
	for part: String in ["frame", "altar", "fill", "light", "win", "niche"]:
		assert_eq(String(BattleSkin._id(part)), "battle_a_" + part)
	assert_eq(BattleSkin._id("flame"), &"panel_battle_flame", "czego wariant nie ma – z dawnej skóry")


func test_lamps_show_the_boss_life() -> void:
	var p := await _fight("a")
	assert_eq(_skin.runes(), Vector2i(p.ring_count(), 0))
	Run.phase.boss_hp = 1
	await wait_seconds(POLL)
	assert_eq(_skin.runes().x, ceili(p.ring_count() / 4.0))


func test_tanks_follow_the_souls() -> void:
	var p := await _fight("a")
	Run.souls = 0
	await wait_seconds(POLL)
	assert_almost_eq(p.charge(), 0.0, 0.001)
	Run.souls = 100000
	await wait_seconds(POLL)
	assert_almost_eq(p.charge(), 1.0, 0.001)


func test_hands_follow_the_floor_clock() -> void:
	var p := await _fight("a")
	Run.sand_ticks = roundi(Run.phase.floor_time_ticks * 0.5)
	assert_almost_eq(p.hand_turns().x, 0.5, 0.01)
