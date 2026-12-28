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


func _fight(id: String, stakes := false) -> PANEL:
	FLOW.start({"phase.boss.mini_hp": 4, "ui.battle_panel.variant": id, "battle_reels.fuel": "souls",
		BattleStakes.VISIBLE_KEY: stakes})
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


## Autor 29.12.2026: licznik Dusz w walce bez dymka; w zwykłym panelu dymki zostają.
func test_souls_have_no_tooltip_in_battle() -> void:
	await _fight("a")
	var row := get_tree().root.find_children("*", "ResourceRowJ4", true, false)[0] as ResourceRowJ4
	var box := row._cols[&"souls"]["box"] as Control
	row.solo(&"souls")
	row.refresh()
	assert_eq(box.tooltip_text, "")
	row.solo(&"")
	assert_ne(box.tooltip_text, "")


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
	await _fight("a", true)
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


## Autor 29.12.2026: na razie bez stawek – ani po najechaniu, ani po klawiszu; kręcenie na stawce 1.
func test_hidden_stakes_never_come_out() -> void:
	assert_false(bool(DB.balance.get_value(BattleStakes.VISIBLE_KEY)), "tak jest w grze")
	await _fight("a")
	var stakes := _skin.panel.find_child("Stakes", true, false) as BattleStakes
	stakes.wake()
	var k := InputEventKey.new()
	k.keycode = KEY_3
	k.pressed = true
	stakes._unhandled_input(k)
	await wait_seconds(0.4)
	assert_false(stakes.visible or stakes.any())
	assert_eq(stakes.shown(), 0.0, "duch na srodku kieszeni")
	assert_eq(Run.battle.stake, BattleStakes.BASE_LEVEL)
	Run.battle.stake = 3  # stary zapis
	await wait_seconds(POLL)
	assert_eq(Run.battle.stake, BattleStakes.BASE_LEVEL)
	assert_true((_skin.panel.get_node("Resources").find_child("Cur_souls", true, false) as Control).visible)


## Osiem jednakowych kamieni w dwóch rzędach po cztery, od brzegu do brzegu, jeden pod drugim.
func test_eight_equal_stones_four_over_four() -> void:
	var all := STONES.box(0)
	for i in STONES.COUNT:
		assert_eq(STONES.box(i).size, STONES.box(0).size)
		assert_eq(STONES.box(i).position.x, STONES.box(i % 4).position.x)
		all = all.merge(STONES.box(i))
	assert_eq(all, STONES.AREA)


## Ósmy kamień: zablokowany z dymkiem, po odblokowaniu pusty; lot, samouczek i boss celują w kamień zaklęcia.
func test_eighth_stone_is_locked_until_unlocked() -> void:
	await _fight("a")
	var seat := _skin.panel.find_child("Seat_7", true, false) as Control
	assert_eq(_skin._spells.size(), STONES.COUNT - 1)
	assert_eq(_skin._stones.why(7), "spell_slot_locked")
	assert_eq(_skin._stones.why(6), "")
	assert_eq(seat.mouse_filter, Control.MOUSE_FILTER_STOP)
	assert_eq(seat.tooltip_text, tr("WHY_SPELL_SLOT_LOCKED"))
	for i in _skin._spells.size():
		var id: String = _skin._spells[i]["id"]
		var cut := Vector2(0, float(UiAssets.entry(BattleSkin._id("altar"))["cut"]))
		assert_eq(_skin.niche_box(id), Rect2(STONES.box(i).position + cut, STONES.box(i).size), id)
	Run.effects.apply_effect({"type": "battle_slot_unlock"}, &"test:slot")
	await wait_seconds(POLL)
	assert_eq(_skin._stones.why(7), "")
	assert_eq(seat.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(seat.tooltip_text, "")
