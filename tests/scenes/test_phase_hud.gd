# HUD pętli piętra (PhaseHud) w Piwnicy: bez flagi niewidoczny i bez wpływu na układ, licznik i pasek bossa czytają
# snapshot, przycisk i Enter wołają właściwą akcję, wybór perka i „Co dalej?” otwierają się na nakładkach logiki
# i zamykają po wyborze.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")

var _cellar: Control
var _hud: PhaseHud


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = true
	TranslationServer.set_locale("pl")
	_cellar = CELLAR.instantiate()
	add_child_autofree(_cellar)
	_hud = _cellar.find_child("PhaseHud", true, false) as PhaseHud


func after_each() -> void:
	FLOW.stop()
	Settings.reduce_motion = false
	TranslationServer.set_locale("en")


func _start() -> void:
	FLOW.start()
	_hud.sign_view.clear()
	await wait_process_frames(2)


func _sync() -> void:
	_hud.sync(Run.snapshot(), 0.0)


func test_hidden_without_the_flag() -> void:
	GameAPI.start_life({"seed": 3, "overrides": {"phase.enabled": false}})
	_hud.sign_view.clear()
	await wait_process_frames(2)
	assert_false(_hud.visible)
	assert_eq(_hud.top_keep(), 0.0)
	assert_eq(PhaseHud.right_keep(), 0.0, "pasek perków w starym miejscu")
	assert_false(_hud.offer.screen.visible)
	assert_false(_hud.offer.reward.visible)


func test_waits_for_the_floor_sign() -> void:
	FLOW.start()
	_sync()
	assert_true(_hud.sign_view.busy())
	assert_false(_hud.visible)
	_hud.sign_view.clear()
	_sync()
	assert_true(_hud.visible)


func test_counter_reads_the_snapshot() -> void:
	await _start()
	assert_eq(_hud.plaque.head_text(), "FALA 1/4")
	assert_eq(_hud.plaque.side_text(), Hourglass.format_seconds(ceili(Run.phase.to_json()["left_s"])))
	assert_eq(_hud.plaque.cells(), [1, 5, 2, 5] as Array[int], "bieżąca fala, horda, fala, horda")
	assert_true(FLOW.until(PhaseSystem.HORDE_READY))
	_sync()
	assert_eq(_hud.plaque.head_text(), "FALA 2/4")
	assert_eq(_hud.plaque.side_text(), "HORDA CZEKA")
	assert_eq(_hud.plaque.cells(), [0, 4, 2, 5] as Array[int])


func test_button_and_enter_start_the_right_thing() -> void:
	await _start()
	assert_false(_hud.button.disabled)
	assert_eq(_hud.action(), PhaseSystem.ACTION_START_WAVE)
	_hud.button.pressed.emit()
	assert_eq(Run.phase.phase, PhaseSystem.WAVE)
	_sync()
	assert_true(_hud.button.disabled, "fala trwa")
	assert_true(FLOW.until(PhaseSystem.HORDE_READY))
	_sync()
	assert_false(_hud.button.disabled)
	assert_eq(_hud.action(), PhaseSystem.ACTION_START_HORDE)
	var e := InputEventKey.new()
	e.keycode = KEY_ENTER
	e.pressed = true
	_hud._unhandled_input(e)
	assert_eq(Run.phase.phase, PhaseSystem.HORDE)


func test_boss_bar_shows_the_last_hit() -> void:
	await _start()
	assert_true(FLOW.until(PhaseSystem.HORDE))
	_sync()
	assert_true(_hud.boss.visible)
	assert_eq(_hud.boss.streak(), 0.0)
	EventBus.emit(&"boss_hit", {"victim": 1, "kind": "mini", "machine": 1, "damage": 1, "hp": 1, "hp_max": 2})
	assert_almost_eq(_hud.boss.streak(), PhaseBossBar.IN.size.x * 0.5, PhaseBossBar.U)


func _pick(s: ChoiceFullscreen, i: int) -> void:
	await wait_until(func() -> bool: return s.state == ChoiceFullscreen.St.OPEN, 3.0)
	s.pick(i)
	await wait_for_signal(s.closed, 4.0)


func test_offer_opens_and_closes_after_the_choice() -> void:
	await _start()
	assert_true(FLOW.until(PhaseSystem.OFFER))
	await _pick(_hud.offer.screen, 0)
	assert_eq(Run.phase.phase, PhaseSystem.BREAK, "zostaję – przerwa przed następną falą")
	assert_false(_hud.offer.screen.visible)
	assert_true(FLOW.until(PhaseSystem.OFFER))
	await _pick(_hud.offer.screen, 1)
	assert_eq(Run.phase.depth, 2)
	assert_true(_hud.sign_view.busy(), "sztandar nowego piętra")


func test_last_wave_leaves_only_the_way_down() -> void:
	FLOW.start({}, [[{"kind": "horde", "count": 1}], [{"kind": "horde", "count": 1}]])
	assert_true(FLOW.until(PhaseSystem.OFFER))
	await wait_process_frames(2)
	var s := _hud.offer.screen
	assert_eq(s.options(), [StayScreen.DESCEND] as Array[StringName], "sama karta zejścia")
	assert_eq(s.forms().size(), 1)
	await _pick(s, 0)
	assert_eq(Run.phase.depth, 2)
	assert_true(_hud.sign_view.busy(), "od razu sztandar piętra")
	assert_eq(GameAPI.overlay(), &"", "bez wyboru Paktu ani miejsca")


func test_clock_stands_while_the_offer_is_open() -> void:
	await _start()
	assert_true(FLOW.until(PhaseSystem.OFFER))
	await wait_process_frames(2)
	assert_eq(_hud.offer.screen.state, ChoiceFullscreen.St.OPEN)
	assert_true(Hourglass.is_paused_by(Hourglass.PAUSE_PHASE_OFFER))
	var sand := Run.sand_ticks
	GameAPI.advance(DB.balance.s_to_ticks(5.0))
	await wait_process_frames(5)
	assert_eq(Run.sand_ticks, sand, "piasek stoi")
	assert_eq(Run.phase.phase, PhaseSystem.OFFER)
	await _pick(_hud.offer.screen, 0)
	assert_false(Hourglass.is_paused_by(Hourglass.PAUSE_PHASE_OFFER))
	GameAPI.advance(DB.balance.s_to_ticks(1.0))
	assert_lt(Run.sand_ticks, sand, "po wyborze znów leci")


func test_reward_screen_picks_the_perk() -> void:
	FLOW.start({"phase.reward.choices": 3})
	assert_true(FLOW.until(PhaseSystem.REWARD))
	await wait_process_frames(2)
	var id: StringName = Run.phase.reward.choices[1]
	await _pick(_hud.offer.reward, 1)
	assert_true(Run.perks.has(id))
	assert_eq(Run.phase.phase, PhaseSystem.OFFER)


func test_battle_reels_spin_on_the_lever() -> void:
	await _start()
	assert_true(FLOW.until(PhaseSystem.HORDE))
	await wait_seconds(0.3)
	var view := _cellar.find_child("BattleReels", true, false) as BattleReelView
	var lever := view.get_parent().get_node("Lever") as ReelLever
	var n := BattleReelSystem.charges_max()
	assert_eq(view.charges(), n)
	assert_has(BattleReelSystem.symbol_ids(), view.grid.symbol_at(0), "bębny pokazują symbole zaklęć")
	assert_true(lever.pull(), "wajcha woła battle_pull")
	assert_eq(Run.battle.charges, n - 1)
	await wait_until(func() -> bool: return not view.grid.busy(), 4.0)
	for i in Run.battle.grid.size():
		assert_eq(view.grid.symbol_at(i), Run.battle.grid[i])


func test_calls_name_the_spell_and_the_spare_time() -> void:
	await _start()
	_hud.calls.clear()
	EventBus.emit(&"boss_clock_set", {"limit_s": 60.0, "surplus_s": 0.0, "bonus": 0})
	assert_eq(_hud.calls.texts(), [] as Array[String], "bez nadwyżki nie ma karteczki")
	EventBus.emit(&"boss_clock_set", {"limit_s": 60.0, "surplus_s": 5.0, "bonus": 7})
	assert_eq(_hud.calls.texts(), ["+7 Krwi za zapas czasu"] as Array[String])
	EventBus.emit(&"spell_cast", {"id": "mark", "count": 2, "applied": true, "duration_s": 10.0})
	assert_eq(_hud.calls.texts().size(), 1, "nazwa dopiero po zatrzymaniu bębnów")
	await wait_until(func() -> bool: return _hud.calls.texts().has("Piętno ×2"), 4.0)
	assert_has(_hud.calls.texts(), "Piętno ×2")
