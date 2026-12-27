# HUD pętli piętra (PhaseHud) w Piwnicy: bez życia niewidoczny i bez wpływu na układ, licznik i pasek bossa czytają
# snapshot, klik w pasek i Enter wołają właściwą akcję, wybór perka i „Co dalej?” otwierają się na nakładkach logiki
# i zamykają po wyborze.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const ROUTE := preload("res://scripts/ui/route/route_bar.gd")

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


func test_hidden_without_a_life() -> void:
	GameAPI.end_life(&"test")
	_hud.sign_view.clear()
	await wait_process_frames(2)
	assert_false(_hud.visible)
	assert_eq(_hud.top_keep(), 0.0)
	assert_false(_hud.offer.screen.visible)
	assert_false(_hud.offer.reward.visible)


## Dawny sztandar piętra (bez paska trasy).
func test_waits_for_the_floor_sign() -> void:
	FLOW.start({"ui.route_bar": false})
	_sync()
	assert_true(_hud.sign_view.busy())
	assert_false(_hud.visible)
	_hud.sign_view.clear()
	_sync()
	assert_true(_hud.visible)


func test_counter_reads_the_snapshot() -> void:
	await _start()
	assert_null(_hud.find_child("PhaseTimer", true, false), "przygotowanie bez limitu – żadnego napisu")
	assert_eq(_hud.plaque.cells(), [1, 5, 2, 5] as Array[int], "bieżąca fala, horda, fala, horda")
	assert_true(FLOW.until(PhaseSystem.HORDE_READY))
	_sync()
	assert_eq(_hud.plaque.cells(), [0, 4, 2, 5] as Array[int])


func test_panel_clock_counts_the_break_and_returns() -> void:
	await _start()
	var niche := _cellar.find_children("*", "HourglassNiche", true, false)[0] as HourglassNiche
	assert_false(niche.break_shown())
	assert_true(FLOW.until(PhaseSystem.OFFER))
	FLOW.act(PhaseSystem.ACTION_STAY)
	assert_eq(Run.phase.phase, PhaseSystem.BREAK)
	assert_true(niche.break_shown())
	assert_eq(niche._timer.text, Hourglass.format_seconds(ceili(Run.phase.to_json()["left_s"])))
	assert_eq(niche._timer.get_theme_color(&"font_color"), Pal.BONE)
	var sand := Run.sand_ticks
	GameAPI.advance(DB.balance.s_to_ticks(3.0))
	niche._process(0.0)
	assert_eq(niche._timer.text, Hourglass.format_seconds(ceili(Run.phase.to_json()["left_s"])))
	assert_lt(Run.sand_ticks, sand, "zegar piętra leci w tle")
	assert_true(FLOW.act(PhaseSystem.ACTION_START_WAVE), "pominięta przerwa")
	assert_eq(niche._timer.text, Hourglass.format_mmss(Run.sand_ticks))
	assert_ne(niche._timer.get_theme_color(&"font_color"), Pal.BONE)


func _seconds_left(s: float) -> void:
	Run.sand_ticks = DB.balance.s_to_ticks(s)
	GameAPI.advance(1)


func test_low_time_is_red_and_ticks_every_second() -> void:
	Settings.reduce_motion = false
	var hub := AudioHub.new()
	add_child_autofree(hub)
	await _start()
	var niche := _cellar.find_children("*", "HourglassNiche", true, false)[0] as HourglassNiche
	var low := float(DB.balance.get_value("ui.low_time_seconds", 0.0))
	_seconds_left(low + 5.0)
	niche.refresh()
	assert_ne(niche._timer.get_theme_color(&"font_color"), Pal.ALARM)
	assert_eq(hub.last_ids.count(HourglassNiche.TICK_SOUND), 0)
	niche._process(1.0)
	var y := niche._timer.position.y
	_seconds_left(low)
	niche.refresh()
	assert_eq(niche._timer.get_theme_color(&"font_color"), Pal.ALARM)
	assert_eq(hub.last_ids.count(HourglassNiche.TICK_SOUND), 1)
	assert_eq(niche._timer.position.y, y - HourglassNiche.TICK_UP, "drgnięcie")
	for i in 2:
		niche._process(HourglassNiche.TICK_S)
	assert_eq(niche._timer.position.y, y)
	assert_eq(hub.last_ids.count(HourglassNiche.TICK_SOUND), 1, "raz na sekundę")
	Settings.reduce_motion = true
	hub.set(&"_last_ms", {})
	_seconds_left(low - 1.0)
	niche.refresh()
	assert_eq(hub.last_ids.count(HourglassNiche.TICK_SOUND), 2)
	assert_eq(niche._timer.position.y, y, "„Ogranicz ruch” – sam kolor i dźwięk")


func test_no_low_time_alarm_during_the_break() -> void:
	await _start()
	var niche := _cellar.find_children("*", "HourglassNiche", true, false)[0] as HourglassNiche
	assert_true(FLOW.until(PhaseSystem.OFFER))
	FLOW.act(PhaseSystem.ACTION_STAY)
	_seconds_left(10.0)
	niche.refresh()
	assert_eq(niche._timer.get_theme_color(&"font_color"), Pal.BONE)
	assert_false(niche.low_time())
	assert_true(FLOW.act(PhaseSystem.ACTION_START_WAVE))
	assert_eq(niche._timer.get_theme_color(&"font_color"), Pal.ALARM, "po przerwie wraca zegar piętra")


func test_horde_payment_shows_before_the_reward_and_never_at_the_start() -> void:
	FLOW.start({"phase.reward.choices": 3})
	_hud.sign_view.clear()
	await wait_process_frames(2)
	assert_true(FLOW.act(PhaseSystem.ACTION_START_WAVE))
	await wait_process_frames(2)
	assert_eq(_hud.pay.texts(), [] as Array[String], "start fali – bez kwitu")
	assert_true(FLOW.until(PhaseSystem.REWARD))
	await wait_process_frames(3)
	assert_eq(_hud.pay.texts()[0], "ZAPŁATA ZA HORDĘ")
	assert_eq(_hud.offer.reward.state, ChoiceFullscreen.St.HIDDEN, "nagroda czeka")
	await wait_until(func() -> bool: return _hud.offer.reward.state == ChoiceFullscreen.St.OPEN, 4.0)
	assert_false(_hud.pay.pending())
	assert_eq(_hud.offer.reward.state, ChoiceFullscreen.St.OPEN)


func test_bar_click_and_enter_start_the_right_thing() -> void:
	await _start()
	assert_null(_hud.find_child("StartButton", true, false), "przycisk startu usunięty")
	assert_true(_hud.plaque.ready_to_start)
	assert_eq(_hud.action(), PhaseSystem.ACTION_START_WAVE)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	_hud.plaque._gui_input(click)
	assert_eq(Run.phase.phase, PhaseSystem.WAVE)
	_sync()
	assert_false(_hud.plaque.ready_to_start, "fala trwa")
	assert_true(FLOW.until(PhaseSystem.HORDE_READY))
	_sync()
	assert_true(_hud.plaque.ready_to_start)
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
	assert_almost_eq(_hud.boss.streak(), PhaseBossBar.IN.size.x * 0.5, 1.0)


## Podziałka i dolna rynienka z `phase.boss.bar_ticks_hp`; życie co 1 px, bez nazwy bossa.
func test_boss_bar_scale_comes_from_the_data() -> void:
	var bar := _hud.boss
	bar.sync({"kind": "main", "hp": 4871, "hp_max": 5500, "bar_ticks_hp": [250, 1000]})
	assert_eq(bar.hp_text(), "4871 / 5500")
	assert_eq(bar.ticks(0).size(), 21)
	assert_eq(bar.ticks(1).size(), 5)
	assert_almost_eq(bar.ticks(1)[0], PhaseBossBar.IN.size.x * 1000.0 / 5500.0, 1.0)
	assert_eq(bar.segment(4871.0), [871.0, 1000.0] as Array[float])
	assert_eq(bar.segment(4000.0), [1000.0, 1000.0] as Array[float], "równy próg – pełny odcinek")
	assert_eq(bar.segment(0.0), [0.0, 1000.0] as Array[float])
	bar.sync({"kind": "mini", "hp": 3, "hp_max": 5, "bar_ticks_hp": [50, 250]})
	assert_eq(bar.ticks(0), [] as Array[float])
	assert_eq(bar.segment(3.0), [3.0, 5.0] as Array[float], "życie krótsze niż odcinek")
	bar.sync({"kind": "main", "hp": 90000, "hp_max": 90000, "bar_ticks_hp": [250, 1000]})
	assert_eq(bar.ticks(0), [] as Array[float], "za gęsta podziałka znika")


func test_streak_waits_and_drains_smoothly() -> void:
	Settings.reduce_motion = false
	var bar := _hud.boss
	bar.sync({"kind": "main", "hp": 1000, "hp_max": 1000, "bar_ticks_hp": [50, 250]})
	EventBus.emit(&"boss_hit", {"victim": 1, "kind": "main", "machine": 1, "damage": 400, "hp": 600, "hp_max": 1000})
	var full := bar.streak()
	assert_gt(full, 0.0)
	bar._process(PhaseBossBar.HOLD_S * 0.5)
	assert_eq(bar.streak(), full, "smuga czeka")
	bar._process(PhaseBossBar.HOLD_S * 0.5)
	bar._process(0.1)
	assert_between(bar.streak(), 1.0, full - 1.0)
	for i in 60:
		bar._process(0.1)
	assert_eq(bar.streak(), 0.0)


func _pick(s: ChoiceFullscreen, i: int) -> void:
	await wait_until(func() -> bool: return s.state == ChoiceFullscreen.St.OPEN, 8.0)  # po stemplu i zapłacie
	s.pick(i)
	await wait_for_signal(s.closed, 4.0)


func test_offer_opens_and_closes_after_the_choice() -> void:
	await _start()
	assert_true(FLOW.until(PhaseSystem.OFFER))
	await _pick(_hud.offer.screen, 0)
	assert_eq(Run.phase.phase, PhaseSystem.BREAK, "zostaję – przerwa przed następną falą")
	assert_false(_hud.offer.screen.visible)
	assert_true(FLOW.until(PhaseSystem.OFFER))
	await _pick(_hud.offer.screen, 0)  # po ostatniej hordzie jest już tylko karta zejścia
	assert_eq(Run.phase.depth, 2)
	_sync()
	assert_eq(ROUTE.spot(Run.phase.route_nodes()), 0, "nowa trasa od początku")
	assert_true(_hud.route.visible)


func test_last_wave_leaves_only_the_way_down() -> void:
	FLOW.start({}, [[{"kind": "horde", "count": 1}], [{"kind": "horde", "count": 1}]])
	assert_true(FLOW.until(PhaseSystem.OFFER))
	var s := _hud.offer.screen
	await wait_until(func() -> bool: return not s.forms().is_empty(), 5.0)  # najpierw stempel pokonania bossa
	assert_eq(s.options(), [StayScreen.DESCEND] as Array[StringName], "sama karta zejścia")
	assert_eq(s.forms().size(), 1)
	await _pick(s, 0)
	assert_eq(Run.phase.depth, 2)
	_sync()
	assert_eq(ROUTE.spot(Run.phase.route_nodes()), 0, "nowa trasa od początku")
	assert_true(_hud.route.visible)
	assert_false(_hud.sign_view.busy(), "piętro zapowiada plansza tytułowa, bez sztandaru")
	assert_eq(GameAPI.overlay(), &"", "bez wyboru Paktu ani miejsca")


func test_clock_stands_while_the_offer_is_open() -> void:
	await _start()
	assert_true(FLOW.until(PhaseSystem.OFFER))
	await wait_until(func() -> bool: return _hud.offer.screen.state == ChoiceFullscreen.St.OPEN, 8.0)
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
	DB.balance.override("battle_reels.pay", "charges")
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
	assert_eq(_hud.calls.texts(), ["+7 monet za zapas czasu"] as Array[String])
	EventBus.emit(&"spell_cast", {"id": "bolt", "count": 1, "applied": true, "duration_s": 0.0})
	assert_has(_hud.calls.texts(), "Piorun", "„Ogranicz ruch” – od razu")
	_hud.calls.clear()
	Settings.reduce_motion = false
	EventBus.emit(&"spell_cast", {"id": "mark", "count": 2, "applied": true, "duration_s": 10.0})
	assert_eq(_hud.calls.texts().size(), 0, "nazwa dopiero po zatrzymaniu bębnów")
	await wait_until(func() -> bool: return _hud.calls.texts().has("Piętno ×2"), 4.0)
	assert_has(_hud.calls.texts(), "Piętno ×2")


## Kręcenie, którego zaklęcie zadaje bossowi 1 cios (tak samo, jednym wywołaniem, robi BattleReelSystem.pull).
func _spin_hit() -> void:
	EventBus.emit(&"battle_reels_spun", {"grid": [], "lines": [0], "spells": [{"id": "bolt", "count": 1, "lines": [0]}],
		"charges": 1})
	Run.traps.hurt(Run.chute.victim_at_ring(Run.phase.boss_id), 1.0, null, &"spell:bolt")
	EventBus.emit(&"spell_cast", {"id": "bolt", "count": 1, "applied": true, "duration_s": 0.0})


func test_spell_damage_waits_for_the_reels() -> void:
	Settings.reduce_motion = false
	await _start()
	assert_true(FLOW.until(PhaseSystem.HORDE))
	while Run.chute.victim_at_ring(Run.phase.boss_id) == null:
		GameAPI.advance(1)
	_sync()
	var before := _hud.boss.hp_text()
	var hp := Run.phase.boss_hp
	_spin_hit()
	assert_eq(Run.phase.boss_hp, hp - 1)
	_sync()
	assert_eq(_hud.boss.hp_text(), before, "bębny jeszcze jadą")
	assert_eq(_hud.boss.streak(), 0.0)
	_hud.sync(Run.snapshot(), PhaseSpellHold.reel_s())
	assert_ne(_hud.boss.hp_text(), before)
	assert_gt(_hud.boss.streak(), 0.0)


func test_spell_damage_shows_at_once_with_reduced_motion() -> void:
	await _start()
	assert_true(FLOW.until(PhaseSystem.HORDE))
	while Run.chute.victim_at_ring(Run.phase.boss_id) == null:
		GameAPI.advance(1)
	_sync()
	_spin_hit()
	assert_gt(_hud.boss.streak(), 0.0)
	assert_string_starts_with(_hud.boss.hp_text(), "%d / " % Run.phase.boss_hp)


## Deszcz monet (premia za zabicia): bez odliczania – mnożnik, dopóki premia działa.
func test_kill_bounty_chip_shows_the_multiplier() -> void:
	await _start()
	assert_true(FLOW.until(PhaseSystem.HORDE))
	assert_true(Run.battle.bounty.start({"currency": "blood", "base": 5, "value": 2}, &"spell:blood_rain"))
	_sync()
	assert_true(_hud.spells.visible)
	assert_eq(_hud.spells.labels(), {"blood_rain": "×2"})
	Run.battle.bounty.stop()
	_sync()
	assert_false(_hud.spells.visible)


func test_running_spells_and_the_bar_without_a_limit() -> void:
	await _start()
	assert_true(FLOW.until(PhaseSystem.HORDE))
	_sync()
	assert_false(_hud.spells.visible)
	Run.battle._cast("frenzy", 1)
	_sync()
	assert_eq(_hud.spells.labels(), {"frenzy": str(ceili(BattleReelSystem.spell_left_s("frenzy")))})
	_hud.boss.sync({"kind": "main", "hp": 3, "hp_max": 3, "limit_s": 120.0})
	assert_eq(_hud.boss.hp_text(), "3 / 3", "same liczby; czas bossa tylko na zegarze panelu")
	assert_false(_hud.plaque.visible, "w walce z bossem bez paska fal")
