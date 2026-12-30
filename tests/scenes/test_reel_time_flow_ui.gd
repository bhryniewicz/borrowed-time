extends GutTest
# Decyzja autora 23.12.2026: z prawdziwym panelem automatu piasek leci od pociagniecia do konca pokazu – tak samo przy
# pudle i trafieniu; staje dopiero, gdy druki losu Ocalonego sa na ekranie.

const STEP := 0.05
const LIMIT := 1200
const MISS := [{"id": "blood", "weight": 1}]
const SURVIVOR := [{"id": "survivor", "weight": 1, "res": "survivor", "amount": 1, "grade": 3}]
const SKULL := [{"id": "skull", "weight": 1, "res": "blood", "amount": 9, "grade": 2}]

var _panel: SidePanelJ4


func before_each() -> void:
	Save.enabled = false
	DB.balance.override("phase.clock.runs_in_prep", true)  # zegar leci przed fala (stojacy zegar: test_play_wait)
	GameAPI.start_life({"seed": 11})
	Run.sand_ticks = DB.balance.s_to_ticks(1000.0)
	_panel = SidePanelJ4.new()
	_panel.size = Vector2(SidePanelJ4.frame_width(), 1080)
	add_child_autofree(_panel)
	_panel.process_mode = Node.PROCESS_MODE_DISABLED  # klatki tylko z _frame()
	await get_tree().process_frame  # warstwy pokazu nagrody dochodza odroczone (ReelBonusPrize._attach)


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _pull(bag: Array) -> void:
	DB.balance.override("reels.symbols", bag)
	assert_true(bool(GameAPI.decide({"id": "pull_lever"})["ok"]))


## Klatka UI + jeden tick logiki; piasek musi ubyc o 1.
func _frame() -> bool:
	var s := Run.sand_ticks
	GameAPI.advance(1)
	var flowed := Run.sand_ticks == s - 1
	simulate(_panel, 1, STEP)
	return flowed


func _bonus() -> ReelBonus:
	return _panel.find_child("ReelBonus", true, false) as ReelBonus


func test_whole_bonus_costs_time() -> void:
	DB.balance.override("reels.bonus.symbols", [{"id": "big_blood", "weight": 1, "res": "blood", "amount": 40}])
	_pull(SKULL)
	var b := _bonus()
	assert_eq(b.state, ReelBonus.St.PENDING, "warunek testu: UI wchodzi w bonus")
	var n := 0
	var stalls := 0
	while b.state != ReelBonus.St.WAIT and n < LIMIT:
		stalls += 0 if _frame() else 1
		n += 1
	assert_eq(b.state, ReelBonus.St.WAIT)
	assert_true(bool(GameAPI.decide({"id": "pull_lever"})["ok"]))
	while b.state != ReelBonus.St.IDLE and n < LIMIT:
		stalls += 0 if _frame() else 1
		n += 1
	assert_eq(b.state, ReelBonus.St.IDLE)
	assert_eq(stalls, 0, "piasek lecial w kazdym ticku bonusu (%d)" % n)
	assert_false(Hourglass.anim_running(Hourglass.PAUSE_REELS_BONUS_ANIM))


## Wyglad panelu, ktory widzi gracz: licznik (tekst, alarm, pauza), zakladki, Krew i Dusze, czaszka mocy.
func _look() -> Array:
	var n := _panel.find_child("Timer", true, false).get_parent() as HourglassNiche
	var res := _panel.find_children("Cur_*", "", true, false)
	var tabs := _tabs()
	return [n._timer.text, n._timer.get_theme_color(&"font_color"), n._state, tabs.open_tab,
		PanelTabs.TABS.map(func(t: Array) -> Array:
			var b := tabs.button(t[0])
			return [b.disabled, b.active, b.dimmed, b.fresh, b.marked]),
		res.map(func(c: Node) -> String: return (c.find_children("*", "Label", true, false)[0] as Label).text),
		_panel.crest().charge, _panel.crest().ready_now, _panel.lever().busy, _panel.hot_view().look()]


func _tabs() -> PanelTabs:
	return _panel.find_children("*", "PanelTabs", true, false)[0] as PanelTabs


## Pudlo, wygrana piasku, bonus, Ocalony, Ocalony zamieniony na Dusze i kontroler: do zatrzymania bebnow panel
## klatka w klatke taki sam (start przy alarmie, zakladka otwarta).
func test_panel_looks_the_same_until_reels_stop() -> void:
	var bags := {"pudlo": MISS, "bonus": SKULL, "ocalony": SURVIVOR,
		"piasek": [{"id": "hourglass", "weight": 1, "res": "sand", "amount": 40, "grade": 1}],
		"kontroler": [{"id": "visit", "weight": 1}]}
	var alarm_s := EffectSystem.base_value(&"alarm_threshold_s")
	for start_s: float in [1000.0, alarm_s + 1.0, alarm_s - 1.0]:
		var want: Array = []
		for k: String in bags:
			GameAPI.start_life({"seed": 11})
			_frame()
			Run.sand_ticks = DB.balance.s_to_ticks(start_s + DB.balance.get_value("reels.cost_sand", 0.0))
			GameAPI.advance(1)
			_tabs().open(&"alembic")
			assert_eq(_tabs().open_tab, &"alembic", "warunek testu")
			for _i in 25:  # odswiezenia wajchy i zakladek
				_frame()
			_pull(bags[k])
			await get_tree().process_frame  # wywolania odroczone
			var got: Array = []
			while _panel.reels().play() != null and _panel.reels().play_time() < ReelPlay.STOPS_S[2]:
				assert_true(_frame(), "piasek leci (%s)" % k)
				got.append(_look())
			assert_gt(got.size(), 10)
			if want.is_empty():
				want = got
			assert_eq(got.size(), want.size(), k)
			for i in mini(got.size(), want.size()):
				if str(got[i]) != str(want[i]):
					fail_test("%s, start %s s, klatka %d: %s zamiast %s" % [k, start_s, i, got[i], want[i]])
					break
			GameAPI.end_life(&"test")


## Hazardzista: przed seria (zapali sie zarnik / zacznie seria) i w serii (kolejny stopien / koniec) panel do konca
## calego pokazu nie zdradza, czy pociagniecie wygralo.
func test_hot_streak_looks_the_same_until_the_show_ends() -> void:
	const WIN := [{"id": "blood", "weight": 1, "res": "blood", "amount": 6, "grade": 1}]
	GameAPI.allow_locked = true
	DB.balance.override("reels.bonus.spins", 0)
	var need := ReelHotStreak.wins_needed()
	for before: int in [0, need - 1, need, need + 1]:
		var want: Array = []
		for bag: Array in [MISS, WIN]:
			GameAPI.start_life({"seed": 11, "character": &"gambler"})
			Run.sand_ticks = DB.balance.s_to_ticks(1000.0)
			for _i in before:
				_pull(WIN)
				_panel.reels().skip_play()
				_frame()
			for _i in 25:
				_frame()
			assert_eq(int(_panel.hot_view().shown["level"]), maxi(0, before - need + 1), "warunek testu")
			var still := str(_panel.hot_view().shown)
			_pull(bag)
			var got: Array = []
			while _panel.reels().busy() and got.size() < LIMIT:
				_frame()
				if not _panel.reels().busy():
					break
				assert_eq(str(_panel.hot_view().shown), still)
				if _panel.reels().play_time() < ReelPlay.STOPS_S[2]:
					got.append(_panel.hot_view().look())
			assert_gt(got.size(), 10)
			if want.is_empty():
				want = got
			assert_eq(str(got), str(want), "wygrane przed: %d" % before)
			GameAPI.end_life(&"test")
	GameAPI.allow_locked = false


func test_bonus_marker_is_always_cleared() -> void:
	var mark := func() -> bool: return Hourglass.anim_running(Hourglass.PAUSE_REELS_BONUS_ANIM)
	_pull(SKULL)
	assert_true(mark.call(), "animacja bonusu trwa")
	GameAPI.end_life(&"test")
	assert_false(mark.call(), "koniec zycia zdejmuje znacznik")
	GameAPI.start_life({"seed": 11})
	Run.sand_ticks = DB.balance.s_to_ticks(1000.0)
	_pull(SKULL)
	GameAPI.start_life({"seed": 11})
	assert_false(mark.call(), "nowe zycie w srodku bonusu")
	assert_eq(_bonus().state, ReelBonus.St.IDLE)
	Run.sand_ticks = DB.balance.s_to_ticks(1000.0)
	_pull(SKULL)
	assert_true(mark.call())
	remove_child(_panel)
	assert_false(mark.call(), "usuniety panel")
	add_child(_panel)


func test_survivor_forms_leave_while_time_flows() -> void:
	_pull(SURVIVOR)
	var ch := _panel.survivor_choice()
	var n := 0
	while ch.state != ReelSurvivorChoice.St.OPEN and n < LIMIT:
		_frame()
		n += 1
	ch._on_chosen(str(ch._options[0]["key"]))
	while ch.state == ReelSurvivorChoice.St.PICK and n < LIMIT:
		_frame()
		n += 1
	assert_eq(ch.state, ReelSurvivorChoice.St.OUT)
	assert_true(_frame(), "wyjscie drukow kosztuje czas")


func test_miss_costs_time() -> void:
	_pull(MISS)
	var n := 0
	while _panel.reels().busy() and n < LIMIT:
		assert_true(_frame())
		n += 1
	assert_gt(n, 1)
	assert_false(Hourglass.is_paused())


func test_survivor_choice_pauses_only_when_forms_are_open() -> void:
	_pull(SURVIVOR)
	var ch := _panel.survivor_choice()
	var n := 0
	var early := 0
	while ch.state == ReelSurvivorChoice.St.HIDDEN and n < LIMIT:
		early += 1 if Hourglass.is_paused() else 0
		_frame()
		n += 1
	assert_ne(ch.state, ReelSurvivorChoice.St.HIDDEN, "druki otwarte")
	assert_eq(early, 0, "bez pauzy przed otwarciem drukow")
	assert_gt(n, DB.balance.s_to_ticks(ReelPlay.STOPS_S[2]), "dopiero po zatrzymaniu bebnow")
	assert_true(Hourglass.is_paused(), "wybor gracza – piasek stoi")
	var s := Run.sand_ticks
	GameAPI.advance(20)
	assert_eq(Run.sand_ticks, s)


## Autor 30.12.2026: po linii złapanego demona gra ten sam duży pokaz co na bębnie bonusowym – raz, także przy kilku
## liniach, po pokazach linii i przed drukami; wajcha czeka, piasek leci.
func test_line_plays_the_big_show_once_before_forms() -> void:
	_pull(SURVIVOR)  # cały automat w demonach – wszystkie linie naraz
	var ch := _panel.survivor_choice()
	var pz := _bonus().drum.prize
	var n := 0
	var starts := 0
	var was := false
	var frames := 0
	while ch.state == ReelSurvivorChoice.St.HIDDEN and n < LIMIT:
		_frame()
		n += 1
		if pz._active:
			frames += 1
			assert_false(_panel.reels().busy(), "po pokazach linii")
			assert_true(_panel.lever().busy, "wajcha czeka")
		starts += 1 if pz._active and not was else 0
		was = pz._active
	assert_eq(starts, 1, "jeden pokaz na pociągnięcie")
	assert_almost_eq(frames * STEP, 3.65, 0.3)
	assert_false(pz.prepared(), "posprzątany przed drukami")
	assert_ne(ch.state, ReelSurvivorChoice.St.HIDDEN, "potem druki")


func test_line_show_skips_on_click_and_respects_reduce_motion() -> void:
	var p := {"wins": [{"sym": "survivor", "res": "survivor", "amount": 1, "cells": [0, 4, 8]},
		{"sym": "blood", "res": "blood", "amount": 6, "cells": [0, 1, 2]},
		{"sym": "survivor", "res": "survivor", "amount": 1, "cells": [2, 4, 6]}]}
	var show := ReelBonusPrize.from_line(p)
	assert_eq(show["spun"]["amount"], 2, "wszystkie linie demona w jednym pokazie")
	assert_eq(show["cell"], 4)
	assert_eq(ReelBonusPrize.from_line({"wins": [p["wins"][1]]}), {}, "bez linii demona – bez pokazu")
	var routed := ReelBonusPrize.from_line(p.merged({"survivor_routed": ["souls", "souls"]}))
	assert_eq(routed["spun"]["res"], "souls", "bez wolnej opcji – podpis z Duszami")
	var pz := _bonus().drum.prize
	pz.prepare(show)
	var a := pz.step(0.0, 0.5)
	pz._skip = true
	a = pz.step(a, STEP)
	assert_almost_eq(a, pz.skip_to(), 0.001, "klik – od razu wyjście")
	pz.stop()
	var rm := Settings.reduce_motion
	Settings.reduce_motion = true
	pz.prepare(show)
	pz.step(0.0, 0.1)
	var f := pz._frame_i()
	pz.step(0.1, 0.8)
	assert_eq(pz._frame_i(), f, "jedna nieruchoma klatka")
	assert_lt(pz.length_s(), 1.5)
	pz.stop()
	Settings.reduce_motion = rm
