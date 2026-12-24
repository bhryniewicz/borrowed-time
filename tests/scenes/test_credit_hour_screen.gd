# Ekran działu kadr (Grafik, 22.12.2026): bez kary nie ma stempla, zablokowany warunek się nie zaznacza, PŁACĘ
# i WSZYSTKO ALBO NIC na prawdziwej logice (wygrana, przegrana, bez pokrycia), taśma bębna wg szansy, jeden odcisk
# na druku, przycisk wyjścia w trakcie wjazdu druku nie przepuszcza oferty; weksel w Piwnicy.
extends GutTest

const Flow := preload("res://tests/fixtures/flow.gd")
const SCENE := preload("res://scenes/screens/credit_hour/credit_hour.tscn")


func before_each() -> void:
	GameAPI.end_life(&"test")
	Flow.reset_between()
	Settings.set_value(&"reduce_motion", true)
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


## Czeka, aż bęben pokaże wynik i zniknie.
func _drawn(s: CreditHourScreen) -> void:
	await wait_until(func() -> bool: return s.drum == null, 8.0)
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


func test_gamble_shows_numbers() -> void:
	Run.earn(&"blood", 1000, &"test")
	var s := _screen()
	assert_false(s.form._gamble.available(), "bez kary nie ma zakładu")
	s.form.gamble_here()
	assert_false(s.form.locked())
	s.form.pick_at(0)
	assert_true(s.form._gamble.available())
	var shown := _texts(s.form._gamble)
	for part: String in ["%d%%" % roundi(CreditSystem.waiver_chance() * 100.0),
			str(_credit()["terms"][0]["waiver"]["loss_amount"])]:
		assert_string_contains(shown, part)
	for i in s.form.terms.size():
		s.form.pick_at(i)
		var rule := s.form._gamble.rule
		assert_lte(rule.get_minimum_size().x, CreditHourForm.GAMBLE.size.x - 8.0, "zasada w ramce: " + rule.text)


func test_pay_takes_plain_penalty() -> void:
	Run.earn(&"blood", 1000, &"test")
	var before := Run.blood
	var s := _picked()
	s.form.stamp_here()
	await wait_seconds(0.2)
	assert_eq(_states(), ["taken", "declined"])
	assert_eq(before - Run.blood, _amount())
	assert_null(s.drum)


func test_won_waives_penalty() -> void:
	Run.earn(&"blood", 1000, &"test")
	var before := Run.blood
	var sand := Run.sand_ticks
	var s := _picked(1.0)
	s.form.gamble_here()
	assert_eq(_states(), ["open", "won"], "wynik zna logika, zanim bęben ruszy")
	assert_true(s.drum.front_won(), "bęben stoi na umorzeniu")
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
	assert_false(s.drum.front_won(), "bęben stoi na podwójnej karze")
	await _drawn(s)
	assert_eq(_states(), ["taken", "lost"])
	assert_eq(before - Run.blood, loss)
	assert_string_contains(_texts(s.form.picked_term()), str(loss))


func test_without_cover_only_pays() -> void:
	Run.spend(&"blood", Run.blood, &"test")
	Run.earn(&"blood", _amount(), &"test")
	var s := _picked(1.0)
	assert_false(s.form._gamble.available())
	assert_string_contains(_texts(s.form._gamble), tr("WHY_NO_CURRENCY"))
	s.form.gamble_here()
	assert_eq(_states(), ["open", "available"], "zakład bez pokrycia nie rusza")
	s.form.stamp_here()
	await wait_seconds(0.2)
	assert_eq(str(_credit()["state"]), "taken")
	assert_eq(Run.blood, 0)


func test_seal_keeps_one_imprint_on_the_right() -> void:
	Run.earn(&"blood", 1000, &"test")
	var s := _picked(1.0)
	s.form.gamble_here()
	await _drawn(s)
	var prints := s.form._seal.find_children("*", "TextureRect", true, false)
	assert_eq(prints.size(), 1, "jeden odcisk na druku")
	assert_gt(CreditHourForm.SEAL.get_center().x, CreditHourForm.SIZE.x * 0.5, "stempel z prawej")


# --- bęben ---

func test_strip_follows_chance() -> void:
	for chance: float in [0.25, 0.5, 0.8]:
		assert_eq(GambleDraw.strip(chance).count(GambleDraw.WIN), roundi(chance * GambleDraw.RING))


func test_drum_spins_by_itself_and_stops_on_the_given_result() -> void:
	Settings.set_value(&"reduce_motion", false)
	for won: bool in [true, false]:
		var d := GambleDraw.new(0.4, CreditHourScreen.WON_SIGN, CreditHourScreen.LOST_SIGN)
		add_child_autofree(d)
		watch_signals(d)
		d.run(won)
		assert_false(d.landed(), "najpierw obrót")
		await wait_until(func() -> bool: return d.landed(), 9.0)
		assert_eq(d.front_won(), won)
		await wait_for_signal(d.finished, 3.0)
		assert_signal_emitted(d, "finished")


func test_drum_skip_gives_result_at_once() -> void:
	Settings.set_value(&"reduce_motion", false)
	var d := GambleDraw.new(0.5, CreditHourScreen.WON_SIGN, CreditHourScreen.LOST_SIGN)
	add_child_autofree(d)
	d.run(false)
	assert_true(d.skip())
	assert_true(d.landed())
	assert_false(d.front_won())


# --- układ (autor 24.12.2026) ---

func test_form_fills_the_height_and_back_is_bottom_left() -> void:
	var s := _screen()
	var below := 1080.0 - CreditHourScreen.FORM_POS.y - CreditHourForm.SIZE.y
	assert_lt(absf(below - CreditHourScreen.FORM_POS.y), 10.0, "równy odstęp od góry i dołu")
	assert_lt(s._next.position.x, 200.0)
	assert_gt(s._next.position.y, 900.0)
