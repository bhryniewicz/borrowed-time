# Ekran działu kadr (Grafik, 22.12.2026): bez kary nie ma stempla, zablokowany warunek się nie zaznacza, PŁACĘ
# i WSZYSTKO ALBO NIC na prawdziwej logice (wygrana, przegrana, bez pokrycia), rzut monetą, jeden odcisk
# na druku, przycisk wyjścia w trakcie wjazdu druku nie przepuszcza oferty; weksel w Piwnicy.
extends GutTest

const Calm := preload("res://tests/fixtures/calm.gd")
const Flow := preload("res://tests/fixtures/flow.gd")
const SCENE := preload("res://scenes/screens/credit_hour/credit_hour.tscn")


func before_each() -> void:
	GameAPI.end_life(&"test")
	Flow.reset_between()
	Settings.set_value(&"reduce_motion", true)
	Calm.apply()  # pozyczka daje czas tylko, gdy credit jest w phase.time_sources
	GameAPI.start_life({"seed": 5})
	Run.credit._offer()


func after_each() -> void:
	Settings.set_value(&"reduce_motion", false)
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _screen() -> CreditHourScreen:
	assert_true(GameAPI.decide({"id": "credit_open"})["ok"])
	var s: CreditHourScreen = SCENE.instantiate()
	add_child_autofree(s)
	s.skip()
	return s


func test_stamp_needs_term() -> void:
	Run.earn(&"blood", 1000, &"test")
	var s := _screen()
	s.form.stamp_here()
	assert_false(s.form.locked(), "bez kary nie ma stempla")
	s.form.pick_at(0)
	assert_eq(s.form.picked, "blood")
	s.form.stamp_here()
	assert_true(s.form.locked())


func test_blocked_term_is_not_picked() -> void:
	Run.spend(&"blood", Run.blood, &"test")
	var s := _screen()
	s.form.pick_at(0)
	assert_eq(s.form.picked, "")


func test_leave_waits_for_entry() -> void:
	assert_true(GameAPI.decide({"id": "credit_open"})["ok"])
	var s: CreditHourScreen = SCENE.instantiate()
	add_child_autofree(s)
	assert_true(s.busy())
	s._next.pressed.emit()
	assert_eq(str(Run.snapshot()["credit"]["state"]), "open", "klik w trakcie wjazdu tylko pomija wejście")
	assert_false(s.busy())
	s._next.pressed.emit()
	assert_eq(str(Run.snapshot()["credit"]["state"]), "gone")


func test_offer_paper_follows_state() -> void:
	var o := CreditHourOffer.new()
	add_child_autofree(o)
	o.sync({"state": "none"})
	assert_false(o.visible)
	o.sync(Run.snapshot()["credit"])
	assert_true(o.visible)
	o.sync({"state": "gone"})
	await wait_seconds(0.6)
	assert_false(o.visible, "kartka znika po przepadku oferty")


# --- czas ---

## Sekundy gry płyną dla logiki (`GameAPI.advance`), a piasek ma stać, aż ekran zniknie.
func _assert_time_stands(s: CreditHourScreen, sand: int, gain: int, what: String) -> void:
	GameAPI.advance(DB.balance.s_to_ticks(5.0))
	assert_eq(Run.sand_ticks, sand + gain, what + ": czas stoi, gdy ekran jeszcze widać")
	var id := s.get_instance_id()
	await wait_until(func() -> bool: return not is_instance_id_valid(id), 4.0)
	assert_false(is_instance_id_valid(id), what + ": ekran zniknął")
	assert_eq(Run.sand_ticks, sand + gain, what + ": wyjście nic nie kosztuje")
	assert_false(Hourglass.is_paused(), what + ": pauza zdjęta")
	GameAPI.advance(DB.balance.s_to_ticks(2.0))
	assert_lt(Run.sand_ticks, sand + gain, what + ": w Piwnicy czas znowu leci")


func test_time_stands_from_entry_to_exit() -> void:
	var gain := DB.balance.s_to_ticks(CreditSystem.sand_s())
	for way: String in ["pay", "gamble", "leave"]:
		GameAPI.end_life(&"test")
		Flow.reset_between()
		GameAPI.start_life({"seed": 5})
		Run.credit._offer()
		Run.earn(&"blood", 1000, &"test")
		var sand := Run.sand_ticks
		if way == "leave":
			var s := _screen()
			GameAPI.advance(DB.balance.s_to_ticks(5.0))
			s._next.pressed.emit()
			await _assert_time_stands(s, sand, 0, way)
			continue
		var f := _picked(1.0)
		GameAPI.advance(DB.balance.s_to_ticks(5.0))
		assert_eq(Run.sand_ticks, sand, way + ": decyzja na druku bez kosztu czasu")
		if way == "gamble":
			f.form.gamble_here()
			GameAPI.advance(DB.balance.s_to_ticks(5.0))
			assert_eq(Run.sand_ticks, sand, way + ": losowanie bez kosztu czasu")
			await _drawn(f)
		else:
			f.form.stamp_here()
		await wait_seconds(0.2)
		await _assert_time_stands(f, sand, gain, way)


func test_life_end_releases_time() -> void:
	_screen()
	assert_true(Hourglass.is_paused())
	GameAPI.end_life(&"test")
	assert_false(Hourglass.is_paused(), "koniec życia przy otwartym ekranie zdejmuje pauzę")


# --- PŁACĘ / WSZYSTKO ALBO NIC ---

## Druk z zaznaczoną karą Krwi; `win` – wynik zakładu wymuszony szansą z danych (0 / 1).
func _picked(win := 0.5) -> CreditHourScreen:
	DB.balance.override("credit.waiver.win_chance", win)
	var s := _screen()
	s.form.pick_at(0)
	return s


## Czeka, aż moneta pokaże wynik i zniknie.
func _drawn(s: CreditHourScreen) -> void:
	await wait_until(func() -> bool: return s.coin == null, 8.0)
	await wait_seconds(0.1)


func _credit() -> Dictionary:
	return Run.snapshot()["credit"]


func _states() -> Array:
	return [str(_credit()["state"]), str(_credit()["waiver"]["state"])]


func _amount() -> int:
	return int(Run.credit.term("blood")["amount"])


func _texts(n: Node) -> String:
	var out := PackedStringArray()
	for l: Label in n.find_children("*", "Label", true, false):
		out.append(l.text)
	return " | ".join(out)


func test_gamble_field_shows_only_the_sign() -> void:
	Run.earn(&"blood", 1000, &"test")
	var s := _screen()
	assert_false(s.form._gamble.available(), "bez kary nie ma zakładu")
	s.form.gamble_here()
	assert_false(s.form.locked())
	s.form.pick_at(0)
	assert_true(s.form._gamble.available())
	for i in s.form.terms.size():
		s.form.pick_at(i)
		if s.form._gamble.available():
			assert_eq(s.form._gamble.rule.text, "", "bez szansy (autor 28.12.2026)")
	assert_false(s.form._gamble.word.visible, "znak zamiast napisu")
	assert_not_null(s.form._gamble.icon.texture)
	s.form._gamble.grab_focus()
	assert_eq(s.form._gamble.icon.self_modulate, Pal.VOID, "wskazany znak jest w pełni czarny")
	assert_lt(s.form._seal.icon.self_modulate.a, 0.6, "niewskazany – wyblakły")
	assert_eq(s.form._gamble.find_children("*", "PanelContainer", true, false), [], "bez karteczki")
	assert_eq(s.form._gamble.accessibility_name, tr("UI_ALL_OR_NOTHING"))
	assert_eq(CreditHourForm.GAMBLE.size, CreditHourForm.SEAL.size, "równe pola")


func test_pay_takes_plain_penalty() -> void:
	Run.earn(&"blood", 1000, &"test")
	var before := Run.blood
	var s := _picked()
	s.form.stamp_here()
	await wait_seconds(0.2)
	assert_eq(_states(), ["taken", "declined"])
	assert_eq(before - Run.blood, _amount())
	assert_null(s.coin)


func test_won_waives_penalty() -> void:
	Run.earn(&"blood", 1000, &"test")
	var before := Run.blood
	var sand := Run.sand_ticks
	var s := _picked(1.0)
	s.form.gamble_here()
	assert_eq(_states(), ["open", "won"], "wynik zna logika, zanim moneta poleci")
	assert_true(s.coin.front_won(), "moneta staje na koronie")
	assert_eq(Run.sand_ticks, sand)
	await _drawn(s)
	assert_eq(_states(), ["taken", "won"])
	assert_eq(Run.blood, before)
	assert_eq(Run.sand_ticks - sand, DB.balance.s_to_ticks(CreditSystem.sand_s()))
	assert_string_contains(_texts(s.form.picked_term()), tr("UI_CREDIT_WAIVER_WON"))


func test_lost_takes_double_penalty() -> void:
	Run.earn(&"blood", 1000, &"test")
	var before := Run.blood
	var s := _picked(0.0)
	var loss := int(_credit()["terms"][0]["waiver"]["loss_amount"])
	s.form.gamble_here()
	assert_false(s.coin.front_won(), "moneta staje na demonie")
	await _drawn(s)
	assert_eq(_states(), ["taken", "lost"])
	assert_eq(before - Run.blood, loss)
	assert_string_contains(_texts(s.form.picked_term()), str(loss))


## Krwi tylko na zwykłą karę: przegrana kończyłaby zlecenie.
func _uncovered(win: float) -> CreditHourScreen:
	Run.spend(&"blood", Run.blood, &"test")
	Run.earn(&"blood", _amount(), &"test")
	return _picked(win)


func test_warning_before_bet_without_cover() -> void:
	var s := _uncovered(1.0)
	assert_true(s.form._gamble.available(), "zakład dostępny także bez pokrycia")
	assert_eq(s.form._gamble.rule.text, "")
	s.form.gamble_here()
	assert_not_null(s.warning)
	assert_eq(_states(), ["open", "available"], "najpierw pytanie, zakład jeszcze nie ruszył")
	for lang: String in ["en", "pl"]:
		var prev := TranslationServer.get_locale()
		TranslationServer.set_locale(lang)
		for key: String in ["UI_CREDIT_WARN_TITLE", "UI_CREDIT_WARN_BODY", "UI_CREDIT_WARN_GO", "UI_CREDIT_WARN_BACK"]:
			assert_ne(tr(key), key, "%s (%s)" % [key, lang])
		TranslationServer.set_locale(prev)
	assert_eq(s.warning.back.size, s.warning.go.size, "równe pola")
	s.warning.cancel()
	assert_null(s.warning)
	assert_eq(_states(), ["open", "available"])
	assert_false(s.form.locked(), "druk znów wolny")
	s.form.stamp_here()
	await wait_seconds(0.2)
	assert_eq(str(_credit()["state"]), "taken", "zwykłą karę dalej można zapłacić")
	assert_eq(Run.blood, 0)


func test_no_warning_with_cover() -> void:
	Run.earn(&"blood", 1000, &"test")
	var s := _picked(1.0)
	s.form.gamble_here()
	assert_null(s.warning)
	assert_not_null(s.coin)


func test_lost_without_cover_ends_the_job() -> void:
	var s := _uncovered(0.0)
	s.form.gamble_here()
	s.warning.go.press()
	assert_not_null(s.coin)
	assert_eq(_states(), ["open", "lost"])
	await _drawn(s)
	await wait_seconds(0.2)
	assert_true(Run.is_alive, "najpierw widać odcisk")
	assert_string_contains(_texts(s.form.picked_term()), tr("UI_CREDIT_WAIVER_END"))
	assert_eq(_prints(s.form), [true, false], "jeden odcisk, w polu zakładu")
	await wait_until(func() -> bool: return not Run.is_alive, 4.0)
	assert_false(Run.is_alive)
	assert_false(s.visible, "ekran nie zasłania raportu")
	assert_eq(str(GameAPI.last_summary.get("reason", "")), String(CreditSystem.REASON_GAMBLE))


func _prints(f: CreditHourForm) -> Array:
	return [f._gamble, f._seal].map(func(q: CreditHourForm.SignField) -> bool:
		return q.imprint != null and q.imprint.visible)


func test_stamp_hits_the_chosen_field_and_both_go_out() -> void:
	Settings.set_value(&"reduce_motion", true)
	Run.earn(&"blood", 1000, &"test")
	var s := _picked(1.0)
	s.form.gamble_here()
	await _drawn(s)
	assert_eq(_prints(s.form), [true, false], "wynik rzutu w polu WSZYSTKO ALBO NIC")
	for f: CreditHourForm.SignField in [s.form._gamble, s.form._seal]:
		assert_false(f.available(), "pole wygaszone")
		assert_eq(f.mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_click_on_pay_field_pays() -> void:
	Settings.set_value(&"reduce_motion", true)
	Run.earn(&"blood", 1000, &"test")
	var s := _screen()
	s.form._seal.press()
	assert_false(s.form.locked(), "bez kary nie ma za co płacić")
	s.form.pick_at(0)
	s.form._seal.press()
	await wait_seconds(0.2)
	assert_eq(_states(), ["taken", "declined"])
	assert_eq(_prints(s.form), [false, true], "pieczątka w polu PŁACĘ")
	assert_eq(s.form._seal.imprint.texture, LevelPaper.stamp(s.form._seal.stamp_room(), 0.0).texture, "znak firmy")


# --- moneta ---

func test_coin_flies_bounces_and_lands_on_the_given_side() -> void:
	Settings.set_value(&"reduce_motion", false)
	for won: bool in [true, false]:
		var c := CreditHourScreen.CoinTossView.new()
		add_child_autofree(c)
		watch_signals(c)
		c.run(won)
		assert_false(c.landed(), "najpierw lot")
		await wait_until(func() -> bool: return c.landed(), 4.0)
		assert_eq(c.front_won(), won)
		assert_eq(c.face(), 0 if won else 8, "korona albo demon na wierzchu")
		assert_eq(c._coin.position, (c.get_viewport_rect().size * 0.5).round(), "środek ekranu")
		assert_eq(c.find_children("*", "Label", true, false), [], "bez napisów i liczb")
		await wait_for_signal(c.finished, 3.0)
		assert_signal_emitted(c, "finished")


func test_coin_flight_is_short() -> void:
	var v := CreditHourScreen.CoinTossView
	assert_almost_eq(v.FLY_S + v.HOP_S + v.ROCK_S, 1.5, 0.01)


func test_coin_skip_and_reduced_motion_give_result_at_once() -> void:
	for reduced: bool in [false, true]:
		Settings.set_value(&"reduce_motion", reduced)
		var c := CreditHourScreen.CoinTossView.new()
		add_child_autofree(c)
		c.run(false)
		assert_eq(c.landed(), reduced)
		assert_true(c.skip())
		assert_true(c.landed())
		assert_eq(c.face(), 8)


# --- układ (autor 24.12.2026) ---

func test_form_fills_the_height_and_back_is_bottom_left() -> void:
	var s := _screen()
	var below := 1080.0 - CreditHourScreen.FORM_POS.y - CreditHourForm.SIZE.y
	assert_lt(absf(below - CreditHourScreen.FORM_POS.y), 10.0, "równy odstęp od góry i dołu")
	assert_lt(s._next.position.x, 200.0)
	assert_gt(s._next.position.y, 900.0)


## „Płacę” w stopce druku, pod wszystkim: ta sama mała strzałka co „dalej” na raporcie, z dopiskiem po lewej.
func test_pay_is_a_small_arrow_at_the_foot_of_the_form() -> void:
	Run.earn(&"blood", 1000, &"test")
	var s := _screen()
	var pay := s.form._pay
	assert_true(pay.disabled, "bez kary nie można zapłacić")
	assert_eq(s.form._pay_note.text, tr("UI_CREDIT_PICK_FIRST"))
	s.form.pick_at(0)
	assert_false(pay.disabled)
	assert_eq(s.form._pay_note.text, tr("UI_CREDIT_WAIVER_PAY"))
	assert_gt(pay.position.y, CreditHourForm.SEAL.end.y, "pod polami")
	assert_true(Rect2(Vector2.ZERO, CreditHourForm.SIZE).encloses(pay.get_rect()), "na papierze")
	var next := autofree(ArrowButton.forward_small()) as ArrowButton
	assert_eq(pay.size, next.size, "jak „dalej” na raporcie")
	pay.pressed.emit()
	assert_true(s.form.locked())
	assert_true(pay.disabled)
