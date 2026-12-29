# Wejście podsumowania życia (Grafik, 21.12.2026): przycisk „dalej” nie łapie kliknięć, dopóki go nie widać; klik oraz
# `ui_accept` / `ui_cancel` pomijają wejście i niczego nie wybierają.
extends GutTest

const SCENE := preload("res://scenes/screens/life_summary/life_summary.tscn")
const OFFER := {"state": "open", "stake": 22, "win": 44, "chance": 0.5, "gained": 0}


func before_each() -> void:
	GameAPI.end_life(&"test")
	GameAPI.between_screen = &""
	Settings.set_value(&"reduce_motion", false)


func after_each() -> void:
	GameAPI.pending_unlocks.clear()
	GameAPI.between_screen = &""
	LifeSummaryScreen.mock_gamble = Callable()
	Meta.shares_pending = 0


func _screen(extra := {}) -> LifeSummaryScreen:
	var s: LifeSummaryScreen = SCENE.instantiate()
	var sum := {"life": 1, "reason": "sand_out", "time_s": 60.0, "scar_rows": []}
	sum.merge(extra, true)
	s.setup(sum)
	add_child_autofree(s)
	return s


func _action(id: StringName) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = id
	e.pressed = true
	return e


func test_button_ignores_mouse_until_shown() -> void:
	var s := _screen()
	assert_true(s.busy())
	assert_eq(s._next_btn.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_gt(s._next_btn.size.x, 0.0, "prostokąt dla samouczka zostaje")
	s._finish_all()
	assert_eq(s._next_btn.mouse_filter, Control.MOUSE_FILTER_STOP)
	assert_eq(s._art.modulate.a, 1.0)


func test_actions_skip_entry() -> void:
	for id: StringName in [&"ui_accept", &"ui_cancel"]:
		var s := _screen()
		s._unhandled_input(_action(id))
		assert_false(s.busy(), "%s – od razu gotowy ekran" % id)


func test_entry_waits_for_character_unlock() -> void:
	var had := Meta.characters_unlocked.duplicate()
	if not had.has(&"butcher"):
		Meta.characters_unlocked.append(&"butcher")
	GameAPI.pending_unlocks.assign([&"butcher"])  # bez oczekującej postaci GameAPI samo schodzi z planszy
	GameAPI.between_screen = GameAPI.SCREEN_CHARACTER_UNLOCK
	var s := _screen()
	s._unhandled_input(_action(&"ui_accept"))
	assert_true(s.busy(), "pod planszą odblokowania wejście czeka")
	Meta.characters_unlocked.assign(had)
	GameAPI.pending_unlocks.clear()
	GameAPI.between_screen = &""
	s._try_enter()
	s._unhandled_input(_action(&"ui_accept"))
	assert_false(s.busy())


func test_accept_on_ready_screen_goes_next() -> void:
	var s := _screen()
	s._unhandled_input(_action(&"ui_accept"))
	watch_signals(s._next_btn)
	s._unhandled_input(_action(&"ui_cancel"))
	assert_signal_not_emitted(s._next_btn, "pressed", "Esc nie zamyka raportu")
	s._unhandled_input(_action(&"ui_accept"))
	assert_signal_emitted(s._next_btn, "pressed")


func test_counters_killed_and_machines_only() -> void:
	var s := _screen({"kills": 128, "spared": 46, "survivors": 7, "machines_built": 5})
	s._finish_all()
	var texts: Array[String] = []
	for l: Node in s.find_children("*", "Label", true, false):
		texts.append((l as Label).text)
	for t: String in [tr("UI_STAT_KILLED"), tr("UI_STAT_MACHINES"), "128", "5"]:
		assert_has(texts, t)
	for t: String in [tr("UI_STAT_SPARED"), tr("UI_STAT_SURVIVORS"), "46", "7"]:
		assert_does_not_have(texts, t)


func test_boss_note_only_when_depth_opens() -> void:
	assert_null(_screen({"won": true, "unlocked_floors": {}})._note)
	var floors := {"from": 6, "to": 8, "lore_key": "LORE_BOSS_5", "character": "butcher"}
	for locale: String in ["en", "pl"]:
		TranslationServer.set_locale(locale)
		var s := _screen({"won": true, "unlocked_floors": floors})
		Settings.reduce_motion = true  # set_value przywraca też język ustawień
		s._finish_all()
		Settings.reduce_motion = false
		var n := s._note
		assert_true(n.stamped(), "pieczątka bossa")
		assert_eq((n.find_child("Lore", true, false) as Label).text, tr("LORE_BOSS_5"))
		assert_eq((n.find_child("Unlocked", true, false) as Label).text,
			tr("UI_SUMMARY_UNLOCKED_FMT").format({"from": 6, "to": 8}))
		assert_eq((n.find_child("Who", true, false) as Label).text, tr("CHAR_BUTCHER_NAME"))
		await wait_physics_frames(2)
		for part: Array in [["Lore", n.LORE], ["Unlocked", n.OPENED], ["Who", n.WHO]]:
			var l := n.find_child(part[0], true, false) as Label
			assert_lte(l.get_minimum_size().y, (part[1] as Rect2).size.y, "%s %s mieści się" % [locale, part[0]])
		assert_lte(s.NOTE_POS.x + n.SIZE.x, s.SHEET_POS.x, "obok raportu")
	TranslationServer.set_locale("en")


## Pierwsze odblokowanie w całej grze: punkt nad RAZEM i telefon z Kadr; bez `floors_news` – ani jednego.
func test_floors_news_point_and_call() -> void:
	var floors := {"from": 6, "to": 8, "lore_key": "LORE_BOSS_5", "character": "butcher"}
	var quiet := _screen({"won": true, "unlocked_floors": floors, "floors_news": false})
	assert_not_null(quiet._note, "kartka o bossie zostaje")
	assert_null(quiet._call)
	assert_null(quiet.find_child("FloorsNews", true, false))
	var s := _screen({"won": true, "unlocked_floors": floors, "floors_news": true})
	s._finish_all()
	var point := s.find_child("FloorsNews", true, false) as Label
	assert_eq(point.text, tr("UI_SUMMARY_FLOORS_OPEN_FMT").format({"from": 6, "to": 8}))
	assert_lt(point.get_rect().end.y, s._total_num.position.y, "nad udziałami")
	assert_true(s._call.active())
	assert_eq(s._next_btn.mouse_filter, Control.MOUSE_FILTER_IGNORE, "strzałka czeka na koniec rozmowy")
	watch_signals(s._next_btn)
	s._unhandled_input(_action(&"ui_accept"))
	assert_eq(s._call.live.bubble._text, tr("UI_HR_FLOORS_OPEN"))
	assert_true(s._call.live.bubble.next.visible, "ROZŁĄCZ")
	for r: Rect2 in s._call.live.rects():
		assert_lte(r.end.x, LifeSummaryScreen.NOTE_POS.x, "obok kartki o bossie")
	s._unhandled_input(_action(&"ui_accept"))
	s._unhandled_input(_action(&"ui_accept"))
	assert_true(s._call.done())
	assert_signal_not_emitted(s._next_btn, "pressed")
	assert_eq(s._next_btn.mouse_filter, Control.MOUSE_FILTER_STOP)
	s._unhandled_input(_action(&"ui_accept"))
	assert_signal_emitted(s._next_btn, "pressed")


func test_call_rings_by_itself() -> void:
	var s := _screen({"won": true, "floors_news": true, "unlocked_floors": {"from": 6, "to": 8,
		"lore_key": "LORE_BOSS_5", "character": "butcher"}})
	s._finish_all()
	assert_false(s._call.live.visible)
	s._call._process(s._call.RING_AFTER_S)
	s._call._process(s._call.TALK_AFTER_S)
	assert_true(s._call.live.visible)
	s._call.live.bubble.next.press()
	assert_true(s._call.done())


func test_single_button() -> void:
	var s := _screen()
	assert_eq(s.find_children("*", "BaseButton", true, false).size(), 1, "tylko „dalej”")
	assert_eq(s._next_btn.tip_text(), tr("UI_NEXT_STEP"), "napis w dymku")
	assert_true(s._sheet.is_ancestor_of(s._next_btn), "strzałka stoi na druku")
	assert_true(Rect2(Vector2.ZERO, SummarySheet.SIZE).encloses(s._next_btn.get_rect()))
	assert_eq(s._next_btn.get_parent().find_children("*", "Label", true, false).filter(func(l: Label) -> bool:
		return absf(l.get_rect().get_center().y - s._next_btn.get_rect().get_center().y) < 20.0), [], "sama strzałka")
	var big := autofree(ArrowButton.forward()) as ArrowButton
	assert_lt(s._next_btn.size.x, big.size.x * 0.7, "wyraźnie mniejsza od zwykłej „naprzód”")
	var below := 1080.0 - LifeSummaryScreen.SHEET_POS.y - SummarySheet.SIZE.y
	assert_lt(absf(below - LifeSummaryScreen.SHEET_POS.y), 10.0, "równy odstęp od góry i dołu")


func test_banner_by_result() -> void:
	assert_eq(_screen({"won": true})._banner.title_key, "UI_SUMMARY_WON")
	var deep := _screen({"won": true, "outcome": LevelSystem.OUTCOME_UNFINISHED})
	assert_eq(deep._banner.title_key, "UI_SUMMARY_UNFINISHED")
	assert_null(deep.find_child("TornStamp", true, false), "wygrana z 5. piętra zostaje")
	assert_eq(_screen({"outcome": LevelSystem.OUTCOME_FAILED})._banner.title_key, "UI_SUMMARY_LOST")
	assert_eq(_screen({"outcome": LevelSystem.OUTCOME_ABANDONED})._banner.title_key, "UI_SUMMARY_ABANDONED")
	for lang: String in ["en", "pl"]:
		var prev := TranslationServer.get_locale()
		TranslationServer.set_locale(lang)
		var seen := {}
		for key: String in ["UI_SUMMARY_WON", "UI_SUMMARY_UNFINISHED", "UI_SUMMARY_LOST", "UI_SUMMARY_ABANDONED"]:
			seen[tr(key)] = true
		TranslationServer.set_locale(prev)
		assert_eq(seen.size(), 4, "cztery wyniki – cztery różne napisy (%s)" % lang)


func _stamps(s: LifeSummaryScreen) -> Array:
	return s._sheet._stamps.map(func(d: Dictionary) -> String: return (d["node"] as Node).name)


func test_stamps_after_win_and_loss() -> void:
	assert_eq(_stamps(_screen({"new_best_time": true})), ["TornStamp"], "przegrana – skreślenie")
	assert_eq(_stamps(_screen({"won": true, "new_best_time": true})).size(), 1, "sam znak firmy, bez rekordu")


## Porzucone: skreślenie, liczniki i czas zostają, Udziałów 0, oferty premii nie ma nawet z ofertą w danych.
func test_abandoned_has_stats_but_no_shares() -> void:
	var s := _screen({"reason": "abandoned", "outcome": LevelSystem.OUTCOME_ABANDONED, "kills": 128,
		"scars_total": 0, "gamble": OFFER})
	s._finish_all()
	assert_eq(_stamps(s), ["TornStamp"])
	assert_null(s._gamble)
	assert_eq(s._total_num.text, "0")
	assert_has(_typed(s).map(func(l: Label) -> String: return l.text), "128")
	assert_eq(s._next_btn.mouse_filter, Control.MOUSE_FILTER_STOP)


## To samo z prawdziwego rozliczenia: akcja `abandon_run` w menu pauzy.
func test_abandon_run_report() -> void:
	GameAPI.start_life({"seed": 5})
	GameAPI.decide({"id": "open_menu"})
	assert_true(GameAPI.decide({"id": "abandon_run"})["ok"])
	var s := _screen(GameAPI.last_summary)
	s._finish_all()
	assert_eq(_stamps(s), ["TornStamp"])
	assert_eq(s._banner.title_key, "UI_SUMMARY_ABANDONED")
	assert_null(s._gamble)
	assert_eq(s._total_num.text, "0")


func test_numbers_end_on_exact_values() -> void:
	var s := _screen({"time_s": 872.9, "kills": 128, "scars_total": 40,
		"scar_rows": [{"id": "found", "label_key": "SCARS_FOUND", "args": {}, "scars": 7}]})
	s._finish_all()
	assert_eq((s._sheet._counts[0]["label"] as Label).text, "14:32")
	var texts := _typed(s).map(func(l: Label) -> String: return l.text)
	for t: String in ["128", "+7", "+40"]:
		assert_has(texts, t)
	for l: Label in _typed(s):
		assert_eq(l.visible_characters, -1, "cały tekst: " + l.text)


func _typed(s: LifeSummaryScreen) -> Array:
	return s._sheet._writer._items.map(func(d: Dictionary) -> Label: return d["label"])


func test_typing_is_fast_and_skippable() -> void:
	var rows := []
	for i in 9:
		rows.append({"id": "minutes", "label_key": "SCARS_FOUND", "args": {}, "scars": i})
	var s := _screen({"won": true, "scar_rows": rows})
	assert_lt(s._sheet.duration(), 3.1, "kartka gotowa w ok. 3 s niezależnie od liczby wierszy")
	s._sheet.play()
	s._sheet._process(0.5)
	assert_eq((_typed(s)[-1] as Label).visible_characters, 0, "koniec kartki jeszcze pusty")
	assert_true(s.busy())
	s._finish_all()
	assert_eq((_typed(s)[-1] as Label).visible_characters, -1)
	assert_false(s.busy())


## Wiersz wyższego poziomu trudności stoi na raporcie; z wyłączonym `ui.difficulty.visible` znika.
func test_difficulty_row_follows_switch() -> void:
	for on: bool in [true, false]:
		DB.balance.override("ui.difficulty.visible", on)
		_check_difficulty_row(on)
	DB.reset_overrides()


func _check_difficulty_row(on: bool) -> void:
	var s := _screen({"won": true, "scar_rows": [
		{"id": "found", "label_key": "SCARS_FOUND", "args": {}, "scars": 7},
		{"id": "difficulty", "label_key": "SCARS_DIFFICULTY_FMT", "args": {"k": 1.5}, "scars": 4}]})
	var texts := _typed(s).map(func(l: Label) -> String: return l.text)
	assert_has(texts, tr("SCARS_FOUND"))
	assert_eq(texts.has(tr("SCARS_DIFFICULTY_FMT").format({"k": 1.5})), on)


func test_time_counts_from_zero() -> void:
	var s := _screen({"time_s": 872.0})
	s._sheet.play()
	var c: Dictionary = s._sheet._counts[0]
	s._sheet._t = float(c["at"])
	s._sheet._apply()
	assert_eq((c["label"] as Label).text, "0:00")


func test_report_waits_for_background() -> void:
	var s := _screen()
	s._sheet._process(1.0)
	assert_false(s._sheet.body().visible, "przed play() kartki nie widać")
	s._sheet.play()
	s._sheet._process(60.0)
	assert_false(s.busy(), "koniec wejścia odblokowuje przycisk")
	assert_eq(s._next_btn.mouse_filter, Control.MOUSE_FILTER_STOP)


# --- wszystko albo nic za premię: pola na raporcie i moneta ---

func test_no_offer_no_gamble() -> void:
	var s := _screen({"won": true})
	s._finish_all()
	assert_null(s._gamble)
	assert_eq(s._next_btn.mouse_filter, Control.MOUSE_FILTER_STOP)


## Rozstrzygnięta oferta: moneta potrzebuje chwili także przy „Ogranicz ruch”.
func _choose(s: LifeSummaryScreen, stake: bool) -> void:
	s._gamble.choose(stake)
	await wait_until(func() -> bool: return not s._gamble.pending(), 4.0)
	assert_false(s._gamble.pending())
	assert_eq(s._next_btn.mouse_filter, Control.MOUSE_FILTER_STOP)


func _play(stake: bool, won: bool, run_won := true) -> LifeSummaryScreen:
	Settings.set_value(&"reduce_motion", true)
	LifeSummaryScreen.mock_gamble = func(pick: bool) -> Dictionary: return {"accepted": pick, "won": won}
	var s := _screen({"won": run_won, "scars_total": 22, "gamble": OFFER})
	assert_eq(s._next_btn.mouse_filter, Control.MOUSE_FILTER_IGNORE, "„dalej” czeka na decyzję")
	await _choose(s, stake)
	return s


func test_gamble_outcomes() -> void:
	var kept := await _play(false, true)
	assert_eq(kept._total_num.text, "+22", "BIORĘ – bez zmian")
	var win := await _play(true, true)
	assert_eq(win._total_num.text, "+44")
	assert_null(win._sheet.body().find_child("Strike", true, false))
	var lost := await _play(true, false)
	assert_eq(lost._total_num.text, "+22")
	assert_not_null(lost._sheet.body().find_child("Strike", true, false), "stara kwota skreślona")


func test_gamble_lives_on_the_report() -> void:
	Settings.set_value(&"reduce_motion", true)
	LifeSummaryScreen.mock_gamble = func(pick: bool) -> Dictionary: return {"accepted": pick, "won": true}
	var s := _screen({"won": true, "scars_total": 22, "gamble": OFFER})
	assert_true(s._sheet.is_ancestor_of(s._gamble), "bez drugiego dokumentu")
	assert_eq(_stamps(s), [], "pole pieczątki czeka na wynik")
	var g := s._gamble as SummaryGambleDrum
	assert_eq(g._take.size, g._stake.size, "równe pola")
	var names := {g._take: "UI_SUMMARY_GAMBLE_TAKE", g._stake: "UI_ALL_OR_NOTHING"}
	for f: SummaryGambleDrum.SignField in names:
		assert_eq(f.rule.text, "", "same znaki, bez szans i kwot")
		assert_false(f.word.visible, "znak zamiast napisu")
		assert_eq(f.accessibility_name, tr(names[f]))
		var faded := f.icon.self_modulate
		f.grab_focus()
		assert_eq(f.icon.self_modulate, Pal.VOID, "wskazany znak jest w pełni czarny")
		assert_eq(faded, Color(Pal.VOID, faded.a), "wyblakły nadruk tym samym tuszem")
		assert_lt(faded.a, 0.6)
		assert_eq(f.find_children("*", "PanelContainer", true, false), [], "bez karteczki")
	var total := s._total_icon.get_rect().end.x
	assert_lt(g._stake.position.x, g._take.position.x, "z lewej moneta, z prawej dłoń")
	assert_gt(g._stake.position.x, total, "pola nie zachodzą na RAZEM")


func test_coin_lands_in_the_middle_of_the_screen() -> void:
	Settings.set_value(&"reduce_motion", true)
	LifeSummaryScreen.mock_gamble = func(pick: bool) -> Dictionary: return {"accepted": pick, "won": true}
	var s := _screen({"won": true, "scars_total": 22, "gamble": OFFER})
	s._gamble.choose(true)
	var g := s._gamble as SummaryGambleDrum
	assert_eq(g.coin._coin.global_position, (s.size * 0.5).round())
	assert_eq(g.coin.face(), 0, "leży korona")
	assert_eq(g.coin.find_children("*", "Label", true, false), [], "bez napisów i liczb")


func test_one_stamp_after_every_decision() -> void:
	for stake: bool in [false, true]:
		for won: bool in [true, false]:
			var s := await _play(stake, won)
			assert_eq(s._sheet.body().find_children("Verdict", "", true, false).size(), 1, "jedna pieczątka")
			assert_eq(_stamps(s), [], "bez zwykłej pieczątki raportu")
			var g := s._gamble as SummaryGambleDrum
			assert_not_null((g._stake if stake else g._take).find_child("Verdict", false, false), "w wybranym polu")
			for f: SummaryGambleDrum.SignField in [g._take, g._stake]:
				assert_false(f.available(), "pola wygaszone")
				assert_eq(f.mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_take_always_gets_the_firm_stamp() -> void:
	for run_won: bool in [true, false]:
		var g := (await _play(false, true, run_won))._gamble as SummaryGambleDrum
		assert_eq(g._take.imprint.texture, LevelPaper.stamp(g._take.stamp_room(), 0.0).texture, "znak firmy")


func test_gamble_decides_in_logic() -> void:
	Settings.set_value(&"reduce_motion", true)
	var scars := Meta.scars
	for sure: float in [1.0, 0.0]:
		DB.balance.override("share_gamble.win_chance", sure)
		Meta.scars = 0
		Meta.shares_pending = 22
		var s := _screen({"won": true, "scars_total": 22, "gamble": OFFER})
		await _choose(s, true)
		assert_eq(Meta.scars, 44 if sure > 0.0 else 0)
		assert_eq(s._gamble._won, sure > 0.0, "ekran pokazuje wynik z logiki")
		assert_false(ShareGambleSystem.is_open())
	DB.reset_overrides()
	Meta.scars = scars


func test_gamble_without_offer_in_logic_keeps_bonus() -> void:
	Settings.set_value(&"reduce_motion", true)
	var s := _screen({"won": true, "scars_total": 22, "gamble": OFFER})
	await _choose(s, true)
	assert_eq(s._total_num.text, "+22", "odrzucona akcja = premia bez zmian")
