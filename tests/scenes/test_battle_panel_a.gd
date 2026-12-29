# Panel bojowy, wariant a (`ui.battle_panel.variant`): grafika wariantu zamiast ołtarza, tarcza z jedną wskazówką bez
# lampek, zbiorniki = ładunek z Dusz, obwódka kamieni tylko przy ręcznym rzucaniu; „old” zostaje dawnym ołtarzem.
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
	for part: String in ["frame", "altar", "fill", "light", "win", "niche", "hood"]:
		assert_eq(String(BattleSkin._id(part)), "battle_a_" + part)
	assert_eq(BattleSkin._id("flame"), &"panel_battle_flame", "czego wariant nie ma – z dawnej skóry")


## Autor 31.12.2026: na tarczy tylko kamień, godziny i mechanizm.
func test_dial_has_no_lamps_nor_floor_arrow() -> void:
	var p := await _fight("a")
	assert_eq(p.ring_count(), 0)
	assert_eq(_skin.runes(), Vector2i.ZERO)
	for gone: StringName in [&"battle_a_lamp", &"battle_a_hand_floor"]:
		assert_false(UiAssets.has(gone), gone)


## Kaptur z niszy tarczy tylko w walce; potem wraca zwykły.
func test_hood_sits_in_the_dial_niche_only_in_battle() -> void:
	await _fight("a")
	var hood := (_skin.panel.get_node("Crest") as PanelCrest).hood()
	assert_eq(hood._cloth.texture, UiAssets.texture(&"battle_a_hood"))
	assert_eq(hood._light.texture, UiAssets.texture(&"battle_a_hood_fx"))
	_skin._snap(false)
	assert_eq(hood._cloth.texture, UiAssets.texture(&"panel_hood_a"))


## Autor 31.12.2026: zaklęcia rzucane same – bez obwódki; obie części wyzwalacza – zielona, gdy klik zadziała.
func test_ready_ring_only_when_cast_by_hand() -> void:
	await _fight("a")
	var id: String = _skin._spells[0]["id"]
	_skin._lit[id] = 0.0
	assert_false(STONES.by_hand())
	assert_eq(_skin._stones.light(id), 0.0, "rzuciło się samo")
	for part: String in BattleReelSystem.BattleTrigger.parts():
		Run.effects.apply_effect({"type": "battle_manual_part", "part": part}, StringName("test:" + part))
	assert_true(STONES.by_hand())
	assert_eq(_skin._stones.light(id), 0.0, "komora jeszcze pusta")
	Run.battle.trigger.hold(id, 1, false)
	await wait_seconds(POLL)
	assert_eq(_skin._stones.light(id), 1.0)


## Autor 31.12.2026: trwający Deszcz monet widać na sali – kamień po rzucie wraca do spoczynku, bez liczby.
func test_lasting_spell_does_not_light_its_stone() -> void:
	await _fight("a")
	assert_true(Run.battle.bounty.start({"currency": "blood", "base": 5, "value": 3}, &"spell:blood_rain"))
	await wait_seconds(POLL)
	assert_true(_skin.niche_lit("blood_rain"), "premia trwa")
	assert_false(_skin._stones.bright("blood_rain"))
	assert_eq(_skin._stones.light("blood_rain"), 0.0)
	assert_false(_skin._niches.visible, "mnożnik był tylko na dawnych wnękach")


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


## Autor 30.12.2026: zero Dusz jest białe jak każda liczba, a korba bez Dusz trzęsie duchem.
func test_no_souls_stay_white_and_the_ghost_shakes() -> void:
	await _fight("a")
	var row := get_tree().root.find_children("*", "ResourceRowJ4", true, false)[0] as ResourceRowJ4
	var lever := _skin.panel.lever()
	await wait_until(func() -> bool: return not lever.busy and not lever.is_moving(), 5.0)
	Run.souls = 0
	await wait_seconds(POLL)
	row.refresh()
	assert_eq((row._cols[&"souls"]["label"] as Label).get_theme_color(&"font_color"), Pal.BONE)
	assert_false(lever.pull())
	assert_true(row._shake.is_empty(), "Ogranicz ruch")
	Settings.reduce_motion = false
	var icon := row._cols[&"souls"]["icon"] as Control
	var home := icon.position.x
	var seen: Array[float] = []
	assert_false(lever.pull())
	assert_true(row._shake.has(&"souls"))
	for i in 60:
		row._process(0.02)
		seen.append(icon.position.x - home)
		if row._shake.is_empty():
			break
	assert_gt(seen.max(), 1.0, "w prawo")
	assert_lt(seen.min(), -1.0, "w lewo")
	row.refresh()
	assert_eq(icon.position.x, home, "wraca na miejsce")


func test_tanks_follow_the_souls() -> void:
	var p := await _fight("a")
	Run.souls = 0
	await wait_seconds(POLL)
	assert_almost_eq(p.charge(), 0.0, 0.001)
	Run.souls = 100000
	await wait_seconds(POLL)
	assert_almost_eq(p.charge(), 1.0, 0.001)


func test_hand_follows_the_seconds() -> void:
	var p := await _fight("a")
	Run.sand_ticks = DB.balance.s_to_ticks(75.0)
	assert_almost_eq(fposmod(p.hand_turn(), 1.0), 0.25, 0.01)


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


## Ósmy kamień: zablokowany i bez dymka, po odblokowaniu pusty; lot, samouczek i boss celują w kamień zaklęcia.
func test_eighth_stone_is_locked_until_unlocked() -> void:
	await _fight("a")
	assert_eq(_skin._spells.size(), STONES.COUNT - 1)
	assert_eq(_skin._stones.why(7), "spell_slot_locked")
	assert_eq(_skin._stones.why(6), "")
	for c: Node in _skin._slab.find_children("*", "Control", true, false):
		var over := (c as Control).get_global_rect().has_point(
			_skin._slab.get_global_transform() * STONES.box(7).get_center())
		assert_true(not over or (c as Control).tooltip_text == "", c.name)
	for i in _skin._spells.size():
		var id: String = _skin._spells[i]["id"]
		var cut := Vector2(0, float(UiAssets.entry(BattleSkin._id("altar"))["cut"]))
		assert_eq(_skin.niche_box(id), Rect2(STONES.box(i).position + cut, STONES.box(i).size), id)
	Run.effects.apply_effect({"type": "battle_slot_unlock"}, &"test:slot")
	await wait_seconds(POLL)
	assert_eq(_skin._stones.why(7), "")
	assert_null(_skin.panel.find_child("Seat_7", true, false))
