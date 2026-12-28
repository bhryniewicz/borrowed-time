# Panel bojowy, wariant a (`ui.battle_panel.variant`): grafika wariantu zamiast ołtarza, lampki tarczy = życie bossa,
# zbiorniki = ładunek z Dusz, wskazówki = czas piętra; „old” zostaje dawnym ołtarzem.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const PANEL := preload("res://scripts/ui/battle_panel_a.gd")
const STONES := preload("res://scripts/ui/battle_spell_stones.gd")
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


func test_ghosts_swim_with_the_charge() -> void:
	var p := await _fight("a")
	Run.souls = 0
	await wait_seconds(POLL)
	assert_eq(p.ghost_goal(), 0)
	Run.souls = 100000
	await wait_seconds(POLL)
	assert_eq(p.ghost_goal(), PANEL.GHOSTS)


## Pod zegarem tylko duch z wartością; po walce wracają wszystkie waluty.
func test_only_the_ghost_under_the_clock() -> void:
	await _fight("a")
	var row := _skin.panel.get_node("Resources") as ResourceRowJ4
	assert_true((row.find_child("Cur_souls", true, false) as Control).visible)
	assert_false((row.find_child("Cur_blood", true, false) as Control).visible)
	assert_false((row.find_child("Cur_scrap", true, false) as Control).visible)
	var stakes := _skin.panel.find_child("Stakes", true, false) as BattleStakes
	assert_almost_eq(stakes.modulate.a, 0.0, 0.01, "stawki schowane")
	stakes.wake()
	await wait_seconds(0.4)
	assert_gt(stakes.modulate.a, 0.9, "stawki wychodzą na żądanie")
	assert_false((_skin.panel.find_child("Plaque", true, false) as Control).visible, "bez tabliczki firmy")
	_skin._snap(false)
	assert_true((row.find_child("Cur_blood", true, false) as Control).visible)
	assert_true((row.find_child("Cur_scrap", true, false) as Control).visible)


## Rząd kamieni sięga od brzegu do brzegu, dwa rzędy przy większej liczbie.
func test_stones_fill_the_width() -> void:
	for n: int in [3, 4, 5, 7, 8]:
		var rows := {}
		for i in n:
			var b := STONES.box(i, n)
			rows[b.position.y] = (rows.get(b.position.y, b) as Rect2).merge(b)
		assert_eq(rows.size(), 1 if n <= STONES.ONE_ROW else 2)
		for r: Rect2 in rows.values():
			assert_eq([r.position.x, r.end.x], [STONES.AREA.position.x, STONES.AREA.end.x])
