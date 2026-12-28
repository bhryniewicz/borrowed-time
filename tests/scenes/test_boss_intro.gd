# Boss pętli piętra w Piwnicy: zapowiedź (BossIntro) jest tylko na chwilę, figura (BossFigure) stoi do śmierci,
# stempel (BossEndStamp) pada po bossie kończącym piętro i wstrzymuje wybór nagrody oraz raport, zegar panelu pokazuje
# przeskok po przycięciu. Przed walką nic z tego nie widać.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const MAIN_BOSS := [[{"kind": "horde", "count": 1}]]
const MINUTE := {"phase.boss.limit_s.main": 60.0, "phase.boss.limit_max_s": 60.0}  # czas bossa głównego 1:00
const ONE_BOSS := [[{"kind": "horde", "count": 1}], [{"kind": "horde", "count": 1}]]

var _cellar: Control
var _hud: PhaseHud
var _intro: BossIntro
var _stamp: BossEndStamp
var _figure: BossFigure


func before_each() -> void:
	Settings.persist = false
	TranslationServer.set_locale("pl")
	_cellar = CELLAR.instantiate()
	add_child_autofree(_cellar)
	_hud = _cellar.find_child("PhaseHud", true, false) as PhaseHud
	_intro = _hud.find_child("BossIntro", true, false) as BossIntro
	_stamp = _hud.find_child("BossEndStamp", true, false) as BossEndStamp
	_figure = _cellar.find_child("BossFigure", true, false) as BossFigure


func after_each() -> void:
	FLOW.stop()
	TranslationServer.set_locale("en")


func _start(plans: Array = ONE_BOSS, overrides: Dictionary = {}) -> void:
	FLOW.start(overrides, plans)
	_hud.sign_view.clear()
	assert_true(FLOW.until(PhaseSystem.HORDE))
	_hud.sync(Run.snapshot(), 0.0)


func _killed(kind: String) -> void:
	EventBus.emit(&"boss_killed", {"victim": 1, "kind": kind, "machine": 0, "depth": 1, "time_s": 1.0})


func test_nothing_before_the_fight() -> void:
	GameAPI.start_life({"seed": 3})
	await wait_process_frames(2)
	assert_false(_intro.visible)
	assert_false(_figure.visible)
	assert_false(_stamp.visible)
	assert_null(BossEndStamp.playing)


func test_intro_shows_the_name_and_leaves_only_the_bar() -> void:
	_start()
	assert_true(_intro.busy())
	assert_true(_intro.is_visible_in_tree())
	assert_eq(_intro.title, ScreenBanner.title_case(tr(str(Run.phase.boss_info()["name_key"]))))
	assert_false(_hud.plaque.visible, "zapowiedź zastępuje pasek fal")
	assert_false(_figure.visible, "boss wchodzi po zapowiedzi")
	assert_true(_figure.active())
	_intro._process(BossIntro.total_s())
	_figure._process(BossIntro.total_s())
	_figure._process(0.0)
	_hud.sync(Run.snapshot(), 0.0)
	assert_false(_intro.visible)
	assert_false(_hud.plaque.visible, "zostaje sam pasek bossa")
	assert_true(_hud.boss.visible)
	assert_true(_figure.visible)


func test_every_boss_has_a_name_and_art() -> void:
	for kind: StringName in [PhaseSystem.BOSS_MINI, PhaseSystem.BOSS_MAIN]:
		assert_ne(BossIntro.name_of({"kind": String(kind)}), "")
		assert_true(UiAssets.has_file(BossFigure.art_of({"kind": String(kind)})))


func test_figure_stays_through_the_cycles_and_dies() -> void:
	_start(ONE_BOSS, {"phase.boss.mini_hp": 5})
	EventBus.emit(&"boss_hit", {"victim": 1, "kind": "mini", "machine": 0, "damage": 1, "hp": 4, "hp_max": 5})
	_figure._process(0.0)
	assert_true(_figure.visible, "pierwszy cios nie trafia w pustkę")
	_figure.release_ring()  # boss w Maszynie
	_figure._process(0.1)
	assert_true(_figure.visible)
	_killed("mini")
	_figure._process(maxf(BossFigure.DIE_S, _figure._tape.length_s(&"die")))
	assert_false(_figure.visible)


func test_stamp_closes_the_floor_and_holds_the_reward() -> void:
	_start()
	_killed("mini")  # jedyna horda planu = ostatni wpis
	assert_gt(_figure.die_s(), BossEndStamp.FALL_S)
	assert_false(_stamp.visible, "najpierw widać śmierć bossa")
	assert_eq(BossEndStamp.playing, _stamp, "ekrany czekają od zabicia")
	assert_true(FLOW.until(PhaseSystem.REWARD))
	_hud.sync(Run.snapshot(), 0.0)
	assert_eq(_hud.offer.reward.state, ChoiceFullscreen.St.HIDDEN, "najpierw stempel")
	_stamp._process(_figure.die_s())
	assert_false(_stamp.visible, "stempel dopiero po całej taśmie śmierci")
	_stamp._process(BossEndStamp.AFTER_S + 0.01)
	assert_true(_stamp.visible)
	_stamp._process(BossEndStamp.FALL_S + BossEndStamp.HOLD_S + BossEndStamp.OUT_S)
	assert_null(BossEndStamp.playing)
	assert_false(_stamp.visible)
	_hud.sync(Run.snapshot(), 0.0)
	assert_eq(_hud.offer.reward.state, ChoiceFullscreen.St.HIDDEN, "potem zapłata za hordę")
	_hud.pay.clear()
	_hud.sync(Run.snapshot(), 0.0)
	assert_ne(_hud.offer.reward.state, ChoiceFullscreen.St.HIDDEN)


func test_no_stamp_for_a_boss_in_the_middle_of_the_floor() -> void:
	_start([[{"kind": "horde", "count": 1}, {"kind": "wave", "count": 1}], ONE_BOSS[1]])
	_killed("mini")
	assert_null(BossEndStamp.playing)


func test_report_waits_for_the_stamp() -> void:
	_start()
	_killed("main")
	GameAPI.end_life(&"level_closed")
	assert_eq(BossEndStamp.playing, _stamp, "koniec zlecenia nie zdejmuje stempla")
	var s := (load("res://scenes/screens/life_summary/life_summary.tscn") as PackedScene).instantiate() \
		as LifeSummaryScreen
	s.setup({"won": true, "reason": "level_closed", "scar_rows": []})
	add_child_autofree(s)
	assert_true(s._waiting)
	assert_true(_stamp.visible, "śmierć na obrazie pola, nad raportem")
	assert_false(_stamp._mark.visible, "stempel jeszcze nie spadł")
	assert_false(_stamp._ghost.is_empty())
	_stamp._process(float(_stamp._ghost["s"]) + BossEndStamp.AFTER_S + 0.01)
	assert_true(_stamp._mark.visible)
	assert_true(s._waiting)
	_stamp._process(BossEndStamp.FALL_S + BossEndStamp.HOLD_S + BossEndStamp.OUT_S)
	assert_false(s._waiting)


func test_panel_clock_jumps_down_to_the_boss_time() -> void:
	var niche := _cellar.find_children("*", "HourglassNiche", true, false)[0] as HourglassNiche
	_start(MAIN_BOSS, MINUTE)
	assert_eq(Hourglass.format_mmss(Run.sand_ticks), "1:00")
	assert_gt(niche._drop_left(), 0, "cyfry zbiegają od starego czasu")
	niche._process(HourglassNiche.DROP_S)
	assert_eq(niche._drop_left(), 0)
	assert_eq(niche._timer.text, Hourglass.format_mmss(Run.sand_ticks))
	niche._process(HourglassNiche.DROP_BLINK_S)
	assert_false(niche._drop_lit())


func test_panel_clock_rises_without_red() -> void:
	var niche := _cellar.find_children("*", "HourglassNiche", true, false)[0] as HourglassNiche
	_start(MAIN_BOSS, {"phase.floor_time_s": 30.0}.merged(MINUTE))
	assert_eq(Hourglass.format_mmss(Run.sand_ticks), "1:00", "zegar dolany do czasu bossa")
	assert_false(niche._drop_lit())
	assert_eq(niche._bump_t, 0.0)


func test_calm_motion_keeps_the_intro_and_the_stamp() -> void:
	Settings.reduce_motion = true
	_start()
	assert_true(_intro.busy())
	_intro._process(BossIntro.total_s())
	assert_false(_intro.visible)
	_killed("mini")
	assert_true(_stamp.visible)
	_stamp._process(BossEndStamp.FALL_S + BossEndStamp.HOLD_S + BossEndStamp.OUT_S)
	assert_null(BossEndStamp.playing)
	Settings.reduce_motion = false
