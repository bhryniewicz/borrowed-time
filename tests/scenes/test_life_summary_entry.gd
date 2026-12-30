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


## Jeden rząd: czas, wyczyszczone demony, Maszyny; podpis pod liczbą, nic się nie zachodzi i nie wychodzi z druku.
func test_header_is_one_row_of_three() -> void:
	for lang: String in ["en", "pl"]:
		TranslationServer.set_locale(lang)
		var s := _screen({"time_s": 7472.0, "kills": 1, "machines_built": 2, "cleared_total": 1280, "machines_total": 15})
		s._finish_all()
		var end := 0.0
		for part: Array in [["124:32", "UI_SUMMARY_TIME"], ["1280", "UI_STAT_CLEANED"], ["15", "UI_STAT_MACHINES"]]:
			var num := _label(s, part[0])
			var cap := _label(s, tr(part[1]))
			assert_eq(num.position.x, cap.position.x)
			assert_gt(cap.position.y, num.position.y, "podpis pod liczbą")
			assert_gt(num.position.x, end)
			end = maxf(num.get_rect().end.x, cap.get_rect().end.x)
		assert_lte(end, SummarySheet.TEXT_X + SummarySheet.TEXT_W + 1.0, lang)
	TranslationServer.set_locale("en")


func _label(s: LifeSummaryScreen, text: String) -> Label:
	for l: Label in s._sheet.body().find_children("*", "Label", true, false):
		if l.text == text:
			return l
	fail_test("brak napisu " + text)
	return null


const FLOORS := {"kind": "floors", "id": "floors", "name_key": "UI_SUMMARY_FLOORS_FMT", "args": {"from": 6, "to": 8}}
const WHO := {"kind": "person", "id": "butcher", "name_key": "CHAR_BUTCHER_NAME", "args": {}}


func test_unlocked_section_only_with_items() -> void:
	assert_null(_screen({"won": true, "unlocked_items": []})._unlocks)
	for lang: String in ["en", "pl"]:
		TranslationServer.set_locale(lang)
		var s := _screen({"won": true, "unlocked_items": [WHO, FLOORS]})
		s._finish_all()
		assert_string_contains(s._unlocks.text, tr("UI_SUMMARY_FLOORS_FMT").format({"from": 6, "to": 8}))
		assert_eq(s._unlocks.text.to_upper().find(tr("CHAR_BUTCHER_NAME").to_upper()), 0)
		assert_lt(_label(s, tr("UI_SUMMARY_UNLOCKED")).position.y, s._total_num.position.y, "nad kwotą")
		await wait_physics_frames(2)
		assert_eq(s._unlocks.size, s.UNLOCK_SIZE, "mieści się w sekcji")
	TranslationServer.set_locale("en")


func _rows(n: int) -> Array:
	var out := []
	for i in n:
		out.append({"id": "found", "label_key": "SCARS_FOUND", "args": {}, "scars": i + 1})
	return out


## Działy jeden pod drugim w każdym zestawie: równe odstępy wierszy, wszystko nad polem pieczątki na dole druku.
func test_sections_flow_from_the_top() -> void:
	for n: int in [0, 4, 6, 9]:
		for items: Array in [[], [WHO, FLOORS]]:
			for offer: Dictionary in [{}, OFFER]:
				var s := _screen({"won": true, "scars_total": 22, "gamble": offer, "scar_rows": _rows(n),
					"unlocked_items": items})
				s._finish_all()
				_check_flow(s, n, not items.is_empty())


func _check_flow(s: LifeSummaryScreen, n: int, unlocked: bool) -> void:
	var keys := ["UI_SUMMARY_STATS"]
	if n > 0:
		keys.append("UI_SUMMARY_BONUSES")
	if unlocked:
		keys.append("UI_SUMMARY_UNLOCKED")
	keys.append("UI_SHARES_TITLE")
	var titles := keys.map(func(k: String) -> Label: return _label(s, tr(k)))
	var texts := _typed(s).map(func(l: Label) -> String: return l.text)
	assert_eq(texts.has(tr("UI_SUMMARY_BONUSES")), n > 0)
	assert_eq(texts.has(tr("UI_SUMMARY_UNLOCKED")), unlocked)
	for i in range(1, titles.size()):
		assert_eq(titles[i].get_theme_font(&"font"), titles[0].get_theme_font(&"font"))
		assert_eq(titles[i].get_theme_font_size(&"font_size"), titles[0].get_theme_font_size(&"font_size"))
		assert_gt(titles[i].position.y, titles[i - 1].position.y)
	var rows := _typed(s).filter(func(l: Label) -> bool: return l.text == tr("SCARS_FOUND"))
	assert_eq(rows.size(), n)
	for i in range(1, n):
		assert_eq(rows[i].position.y - rows[i - 1].position.y, rows[1].position.y - rows[0].position.y)
	var shares: Label = titles[-1]
	if n > 0:
		assert_gt(titles[2].position.y, rows[-1].position.y)
	if not unlocked and s._gamble == null and n in [4, 6]:
		assert_eq(shares.position.y + _ascent(shares) - rows[-1].position.y - _ascent(rows[-1]), s.SECTION_GAP,
			"UDZIAŁY zaraz pod PREMIAMI")
	assert_gt(s._total_num.position.y, shares.position.y, "kwota pod tytułem")
	var field := s._sheet.field()
	assert_eq(field.position, SummarySheet.FIELD_AT, "pole pieczątki zawsze w tym samym miejscu")
	assert_lt(s._total_icon.get_rect().end.y, field.position.y)
	if s._gamble != null:
		assert_gte(s._gamble.position.y, s._total_icon.get_rect().end.y, "wybór pod kwotą")
		assert_lt(s._gamble.get_rect().end.y, field.position.y, "wybór nad polem pieczątki")
	assert_false(field.intersects(s._next_btn.get_rect()), "strzałka obok pola")
	assert_true(Rect2(Vector2.ZERO, SummarySheet.SIZE).encloses(field))


func _ascent(l: Label) -> float:
	return roundf(l.get_theme_font(&"font").get_ascent(l.get_theme_font_size(&"font_size")))


## Wygrany zakład dokłada cyfrę: znak waluty nie wchodzi na kwotę.
func test_icon_moves_with_longer_total() -> void:
	var s := _screen({"scars_total": 58})
	s._finish_all()
	s._set_total(1160)
	assert_gte(s._total_icon.position.x, s._total_num.get_rect().end.x)


## Kurs po decyzji o premii może coś otworzyć – sekcja pojawia się na gotowym raporcie.
func test_unlocks_refresh_after_gamble() -> void:
	Settings.set_value(&"reduce_motion", true)
	var s := _screen({"won": true, "scars_total": 22, "gamble": OFFER, "unlocked_items": []})
	assert_null(s._unlocks)
	GameAPI.last_summary["unlocked_items"] = [WHO]
	await _choose(s, false)
	assert_not_null(s._unlocks)
	assert_eq(s._unlocks.visible_characters, -1)
	var shares := _label(s, tr("UI_SHARES_TITLE"))
	assert_lt(s._unlocks.position.y, shares.position.y, "ODBLOKOWANO wchodzi nad UDZIAŁY")
	assert_lt(shares.position.y, s._total_num.position.y)
	assert_lt(s._gamble.get_rect().end.y, s._sheet.field().position.y)
	GameAPI.last_summary["unlocked_items"] = []


## Pierwsze odblokowanie pięter w całej grze: telefon z Kadr; bez `floors_news` – cisza.
func test_floors_news_call() -> void:
	assert_null(_screen({"won": true, "unlocked_items": [FLOORS], "floors_news": false})._call)
	var s := _screen({"won": true, "unlocked_items": [FLOORS], "floors_news": true})
	s._finish_all()
	assert_true(s._call.active())
	assert_eq(s._next_btn.mouse_filter, Control.MOUSE_FILTER_IGNORE, "strzałka czeka na koniec rozmowy")
	watch_signals(s._next_btn)
	s._unhandled_input(_action(&"ui_accept"))
	assert_eq(s._call.live.bubble._text, tr("UI_HR_FLOORS_OPEN"))
	assert_true(s._call.live.bubble.next.visible, "ROZŁĄCZ")
	for r: Rect2 in s._call.live.rects():
		assert_lte(r.end.x, LifeSummaryScreen.SHEET_POS.x, "obok raportu")
	s._unhandled_input(_action(&"ui_accept"))
	s._unhandled_input(_action(&"ui_accept"))
	assert_true(s._call.done())
	assert_signal_not_emitted(s._next_btn, "pressed")
	assert_eq(s._next_btn.mouse_filter, Control.MOUSE_FILTER_STOP)
	s._unhandled_input(_action(&"ui_accept"))
	assert_signal_emitted(s._next_btn, "pressed")


func test_call_rings_by_itself() -> void:
	var s := _screen({"won": true, "floors_news": true, "unlocked_items": [FLOORS]})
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
	var s := _screen({"reason": "abandoned", "outcome": LevelSystem.OUTCOME_ABANDONED, "cleared_total": 128,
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
	var s := _screen({"time_s": 872.9, "cleared_total": 128, "scars_total": 40,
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
	assert_lt(g._stake.position.x, g._take.position.x, "z lewej moneta, z prawej dłoń")
	assert_gt(g.position.y, s._total_num.position.y, "pola pod kwotą")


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
			var st := s._sheet.body().find_child("Verdict", true, false) as TextureRect
			assert_true(st.visible)
			assert_true(s._sheet.field().has_point(st.get_rect().get_center()), "na polu na dole druku")
			assert_gt((g._stake if stake else g._take).modulate.a, (g._take if stake else g._stake).modulate.a)
			for f: SummaryGambleDrum.SignField in [g._take, g._stake]:
				assert_false(f.available(), "pola wygaszone")
				assert_eq(f.mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_take_always_gets_the_firm_stamp() -> void:
	for run_won: bool in [true, false]:
		var s := await _play(false, true, run_won)
		var st := s._sheet.body().find_child("Verdict", true, false) as TextureRect
		var room := s._sheet.field().grow(-LifeSummaryScreen.STAMP_PAD)
		assert_eq(st.texture, (autofree(LevelPaper.stamp(room, 0.0)) as TextureRect).texture, "znak firmy")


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
