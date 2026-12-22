extends GutTest
# M9 §12: YearsSystem – lata z czasu 1 / 1,5 / 2 na min (pauza i Zatrzymana Klepsydra stoja – D54), peak vs biezace,
# progi raz na zycie i trwale, 1/1/2/2 Kajdany, Pieczec, oferta (2 styl + 1 ogolna, < 10% nie wypada, bez noszonych),
# Scena (−10% Progu, Ostatnie wg top tagu, raz), wygrana po Scenie, Krwawa Godzina (30 s / 180 s), Zlodziej Lat (nie
# ponizej 0, peak bez zmian), strumienie przepadaja przy smierci, nakladka blokuje inne akcje.

const LegacyBalance := preload("res://tests/fixtures/legacy_balance.gd")

const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Fx := preload("res://tests/fixtures/shackle_fixtures.gd")

var rec: Recorder = null
var ys: YearsSystem


func before_each() -> void:
	DB.balance.override("years.enabled", true)  # 21.12.2026: Lata wylaczone w danych – test starej mechaniki
	LegacyBalance.apply()  # Z24/Z25/D227 neutralnie – test starej mechaniki
	LegacyBalance.four_stages()  # 4 etapy 1/1/2/2 (Pieczec przy 2 Kajdanach); 6 etapow – test_feedback_14_11
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	Fx.install()
	GameAPI.start_life({"seed": 91})
	Run.tutorial.skip_all()
	Run.demon.clear()
	ys = Run.years_sys
	Hourglass.add_sand(DB.balance.s_to_ticks(3000.0), &"debug")


func after_each() -> void:
	if rec != null:
		rec.stop()
		rec = null
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _ids() -> Array:
	# M12: bez akcji menu (open_menu – Esc dostepne zawsze w zyciu).
	return GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
		return a["kind"] != GameAPI.KIND_MENU).map(func(a: Dictionary) -> String: return String(a["id"]))


func _profile(w: Dictionary) -> void:
	for t: Variant in w:
		Run.profile.weights[StringName(str(t))] = float(w[t])


## Domyka nakladke: bierze pierwsza karte / kontynuuje.
func _close_overlay() -> void:
	for i in 20:
		match ys.overlay():
			YearsSystem.OVERLAY_PICK:
				if bool(ys.offer["seal_required"]):
					GameAPI.decide({"id": "seal_pick", "params": {"shackle": ys.offer["cards"][0]}})
				else:
					GameAPI.decide({"id": "pick_shackle", "params": {"shackle": ys.offer["cards"][0]}})
			YearsSystem.OVERLAY_SCENE:
				GameAPI.decide({"id": "continue_scene"})
			_:
				return


func test_time_rate_1_1_5_2() -> void:
	assert_almost_eq(YearsSystem.time_rate(0.0), 1.0, 0.0001)
	assert_almost_eq(YearsSystem.time_rate(599.0), 1.0, 0.0001)
	assert_almost_eq(YearsSystem.time_rate(600.0), 1.5, 0.0001)
	assert_almost_eq(YearsSystem.time_rate(1200.0), 2.0, 0.0001)
	GameAPI.advance(DB.balance.s_to_ticks(60.0))
	assert_eq(Run.years, 1.0, "1:00 zycia = 1 rok")
	assert_eq(float(ys.by_source.get("time", 0.0)), 1.0)
	# 10:00 -> 1,5/min: kolejne 2 minuty = 3 lata.
	Run.life_time_ticks = DB.balance.s_to_ticks(600.0)
	ys.acc = 0.0
	var before := Run.years
	GameAPI.advance(DB.balance.s_to_ticks(120.0))
	assert_almost_eq(Run.years - before, 3.0, 0.0001)


func test_paused_no_years() -> void:
	Hourglass.push_pause(&"debug")
	GameAPI.advance(DB.balance.s_to_ticks(120.0))
	assert_eq(Run.years, 0.0, "pauza – lata stoja (L2)")
	Hourglass.pop_pause(&"debug")
	Hourglass.stop_for_ticks(DB.balance.s_to_ticks(120.0))
	GameAPI.advance(DB.balance.s_to_ticks(119.0))
	assert_eq(Run.years, 0.0, "Zatrzymana Klepsydra – lata stoja (D54)")


func test_peak_vs_current() -> void:
	ys.add_years(20.0, &"test")
	ys.remove_years(3.0, &"card:lost_year")
	assert_eq(Run.years, 17.0)
	assert_eq(Run.years_peak, 20.0, "karta −3 nie obniza peak")
	assert_true(ys.spend_years(5.0, &"test"))
	assert_eq(Run.years, 12.0)
	assert_eq(Run.years_peak, 20.0, "wydatek nie obniza peak")
	assert_false(ys.spend_years(13.0, &"test"), "za malo lat")


func test_stage_once_per_life_and_permanent() -> void:
	rec = Recorder.new(["unrest_stage", "shackle_offer"])
	ys.add_years(25.0, &"test")
	assert_eq(ys.unrest_stage, 1)
	assert_eq(ys.overlay(), YearsSystem.OVERLAY_PICK, "25 lat -> wybor Kajdan")
	assert_true(Hourglass.is_paused_by(&"shackles"))
	_close_overlay()
	assert_false(Hourglass.is_paused())
	ys.remove_years(10.0, &"test")
	ys.add_years(10.0, &"test")
	assert_eq(rec.count("unrest_stage"), 1, "ponowne 25 nie daje Kajdan")
	assert_eq(rec.count("shackle_offer"), 1)


func test_stage_counts_1_1_2_2() -> void:
	rec = Recorder.new(["shackle_offer", "shackle_picked"])
	for target: float in [25.0, 50.0, 75.0, 90.0]:
		ys.add_years(target - Run.years_peak, &"test")
		_close_overlay()
	assert_eq(rec.count("shackle_offer"), 6, "1 + 1 + 2 + 2")
	assert_eq(ys.shackles.size(), 6)
	assert_eq(ys.unrest_stage, 4)
	var stages: Array = rec.of("shackle_picked").map(func(p: Dictionary) -> int: return int(p["stage"]))
	assert_eq(stages, [1, 2, 3, 3, 4, 4])


func test_two_stages_at_once_one_pause() -> void:
	rec = Recorder.new(["pause_changed", "shackle_offer"])
	ys.add_years(55.0, &"test")
	assert_eq(ys.pending.size(), 2, "dwa progi naraz – dwa wybory w kolejce")
	_close_overlay()
	assert_eq(rec.count("shackle_offer"), 2)
	var pauses: Array = rec.of("pause_changed").filter(func(p: Dictionary) -> bool: return bool(p["paused"]))
	assert_eq(pauses.size(), 1, "jedna pauza na oba wybory")


func test_seal_consumes_next_stage() -> void:
	rec = Recorder.new(["stage_sealed", "shackle_offer"])
	assert_true(ys.arm_seal(&"test"))
	assert_false(bool(ys.can_seal()["ok"]), "jedna aktywna")
	ys.add_years(25.0, &"test")
	assert_eq(ys.overlay(), &"", "Pieczec – brak wyboru na etapie z 1 Kajdanami")
	assert_eq(rec.count("stage_sealed"), 1)
	assert_eq(rec.of("stage_sealed")[0]["mode"], "auto")
	assert_eq(rec.count("shackle_offer"), 0)
	ys.add_years(25.0, &"test")
	assert_eq(ys.overlay(), YearsSystem.OVERLAY_PICK, "kolejny etap normalnie")


func test_offer_two_style_one_general() -> void:
	_profile({"kill": 70, "spare": 20, "gamble": 10})
	var cards := ys.offer_shackles(3)
	assert_eq(cards.size(), 3)
	var tags: Array = cards.map(func(c: StringName) -> String: return String(YearsSystem.shackle(c).tag))
	assert_true(tags[0] == "kill", "pierwsza ze stylu nr 1: %s" % [tags])
	# 21.12.2026: jedyne Kajdany stylu spare (cold_choir) sa martwe – miejsce stylu nr 2 zajmuje inna.
	assert_true(tags[1] in ["kill", "time", "economy"], "druga: %s" % [tags])
	assert_true(tags[2] in ["time", "economy"], "trzecia ogolna: %s" % [tags])


func test_offer_one_style_two_cards_from_it() -> void:
	_profile({"automation": 100})
	var cards := ys.offer_shackles(3)
	var tags: Array = cards.map(func(c: StringName) -> String: return String(YearsSystem.shackle(c).tag))
	assert_eq(tags.slice(0, 2), ["automation", "automation"])
	assert_ne(cards[0], cards[1], "rozne")


func test_offer_spare_fallback_to_general() -> void:
	_profile({"spare": 100})
	var cards := ys.offer_shackles(3)
	var tags: Array = cards.map(func(c: StringName) -> String: return String(YearsSystem.shackle(c).tag))
	assert_true(tags[0] in ["time", "economy"], "spare: 0 zywych kart – uzupelnienie z ogolnej (Q-166 p. 6)")
	assert_eq(cards.size(), 3)


func test_offer_excludes_under_10pct() -> void:
	_profile({"kill": 91, "gamble": 9})
	for i in 50:
		for c in ys.offer_shackles(3):
			assert_ne(String(YearsSystem.shackle(c).tag), "gamble", "tag < 10% nie wypada")


func test_offer_excludes_owned() -> void:
	_profile({"kill": 100})
	ys._wear(YearsSystem.shackle(&"dry_veins"))
	for i in 30:
		var cards := ys.offer_shackles(3)
		assert_false(cards.has(&"dry_veins"), "noszone nie wypadaja")


func test_scene_minus_10pct_and_final_by_top_tag() -> void:
	rec = Recorder.new(["demon_scene_started", "demon_scene_step", "demon_scene_ended"])
	_profile({"kill": 80, "spare": 20})
	ys.add_years(100.0, &"test")
	_close_until_scene()
	assert_eq(ys.overlay(), YearsSystem.OVERLAY_SCENE)
	assert_true(Hourglass.is_paused_by(&"demon_scene"))
	GameAPI.decide({"id": "continue_scene"})
	assert_eq(Run.years, 90.0, "100 -> 90 (10% Progu)")
	assert_eq(Run.years_peak, 100.0)
	GameAPI.decide({"id": "continue_scene"})
	assert_eq(ys.finals, [&"slaughterhouse_shut"], "krwawy: Zamknieta Rzeznia")
	assert_true(Run.effects.has_flag(&"verdict_disabled"))
	GameAPI.decide({"id": "continue_scene"})
	assert_eq(ys.overlay(), &"", "gra leci dalej")
	assert_false(Hourglass.is_paused())
	assert_eq(rec.count("demon_scene_step"), 2)
	assert_eq(rec.of("demon_scene_ended")[0]["finals"], ["slaughterhouse_shut"])


## Q-180: circles.<n>.final_shackles = 0 (nadpisanie) – Scena bez Ostatnich Kajdan (krok 3 pusty, nic nie noszone).
func test_scene_zero_final_shackles() -> void:
	GameAPI.end_life(&"test")
	DB.balance.override("circles.1.final_shackles", 0)
	GameAPI.start_life({"seed": 91})
	Run.tutorial.skip_all()
	Run.demon.clear()
	ys = Run.years_sys
	Hourglass.add_sand(DB.balance.s_to_ticks(3000.0), &"debug")
	rec = Recorder.new(["demon_scene_step", "demon_scene_ended"])
	_profile({"kill": 80, "spare": 20})
	ys.add_years(100.0, &"test")
	_close_until_scene()
	GameAPI.decide({"id": "continue_scene"})
	GameAPI.decide({"id": "continue_scene"})
	assert_eq(ys.finals, [], "0 Ostatnich Kajdan")
	assert_false(Run.effects.has_flag(&"verdict_disabled"))
	assert_eq(rec.of("demon_scene_step")[1]["finals"], [])
	GameAPI.decide({"id": "continue_scene"})
	assert_eq(ys.overlay(), &"", "gra leci dalej")
	assert_eq(rec.of("demon_scene_ended")[0]["finals"], [])
	assert_eq(ys.pick_finals(0), [])


func test_scene_cut_is_pct_of_threshold() -> void:
	ys.add_years(104.0, &"test")
	_close_until_scene()
	GameAPI.decide({"id": "continue_scene"})
	assert_eq(Run.years, 94.0, "−floor(0.1 × 100) – Q-166 p. 12")


func test_final_default_without_style() -> void:
	ys.add_years(100.0, &"test")
	_close_until_scene()
	assert_eq(ys.pick_finals(1), [&"cracked_hourglass"], "brak tagu >= 10% -> Peknieta Klepsydra")


func test_scene_once() -> void:
	rec = Recorder.new(["demon_scene_started"])
	ys.add_years(100.0, &"test")
	_close_overlay()
	ys.add_years(5.0, &"test")
	assert_eq(rec.count("demon_scene_started"), 1)


func test_second_threshold_wins() -> void:
	rec = Recorder.new(["game_won", "life_ended"])
	ys.add_years(100.0, &"test")
	_close_overlay()
	assert_eq(Run.years, 90.0)
	assert_false(ys.won)
	ys.add_years(10.0, &"test")
	assert_true(ys.won)
	assert_eq(GameAPI.state, GameAPI.STATE_GAME_WON)
	assert_eq(_ids(), ["continue_end"], "koniec gry – tylko continue_end")
	assert_eq(Meta.circle_unlocked, 2, "Krag II odblokowany")
	assert_eq(Meta.wins, 1)
	assert_true(bool(GameAPI.decide({"id": "continue_end"})["ok"]))
	assert_false(Run.is_alive)
	assert_eq(rec.of("life_ended")[0]["reason"], "game_won")
	assert_false(Hourglass.is_paused(), "pauza konca gry zdjeta")
	assert_eq(GameAPI.last_summary["won"], true)


func test_blood_hour_30s_cooldown_180() -> void:
	rec = Recorder.new(["bloody_hour"])
	var max_level := int(DB.balance.get_value("streak.max_level", 0))
	Run.streak.level = max_level
	Run.streak.freeze_until_tick = Run.life_time_ticks + DB.balance.s_to_ticks(1000.0)
	GameAPI.advance(DB.balance.s_to_ticks(29.0))
	assert_eq(rec.count("bloody_hour"), 0)
	GameAPI.advance(DB.balance.s_to_ticks(2.0))
	assert_eq(rec.count("bloody_hour"), 1, "30 s na max -> +1 rok")
	assert_eq(float(ys.by_source.get("blood_hour", 0.0)), 1.0)
	GameAPI.advance(DB.balance.s_to_ticks(170.0))
	assert_eq(rec.count("bloody_hour"), 1, "cooldown 180 s")
	GameAPI.advance(DB.balance.s_to_ticks(30.0))
	assert_eq(rec.count("bloody_hour"), 2)


func test_blood_hour_needs_continuous_max() -> void:
	rec = Recorder.new(["bloody_hour"])
	var max_level := int(DB.balance.get_value("streak.max_level", 0))
	Run.streak.level = max_level
	Run.streak.freeze_until_tick = Run.life_time_ticks + DB.balance.s_to_ticks(1000.0)
	GameAPI.advance(DB.balance.s_to_ticks(20.0))
	Run.streak.level = max_level - 1
	GameAPI.advance(1)
	Run.streak.level = max_level
	GameAPI.advance(DB.balance.s_to_ticks(20.0))
	assert_eq(rec.count("bloody_hour"), 0, "przerwa zeruje licznik")


func test_year_thief_not_below_0_keeps_peak() -> void:
	ys._wear(YearsSystem.shackle(&"year_thief"))
	ys.add_years(3.0, &"test")
	Run.life_time_ticks = 0
	ys.acc = -1000.0
	GameAPI.advance(DB.balance.s_to_ticks(120.0))
	assert_eq(Run.years, 1.0, "−2 po 2:00")
	GameAPI.advance(DB.balance.s_to_ticks(120.0))
	assert_eq(Run.years, 0.0, "nie ponizej 0")
	assert_eq(Run.years_peak, 3.0)


func test_streams_lost_on_death() -> void:
	rec = Recorder.new(["years_stream_ended"])
	ys.add_stream(1.0, 30.0, 6, &"marked_spare", 7)
	GameAPI.end_life(&"test")
	assert_eq(rec.count("years_stream_ended"), 1)
	assert_eq(rec.of("years_stream_ended")[0]["reason"], "death")
	assert_almost_eq(ys.lost, 6.0, 0.0001)
	GameAPI.start_life({"seed": 91})


func test_overlay_blocks_other_actions() -> void:
	ys.add_years(25.0, &"test")
	var ids := _ids()
	for id: String in ids:
		assert_eq(id, "pick_shackle", "w wyborze Kajdan tylko pick_shackle (jest %s)" % id)
	var r := GameAPI.decide({"id": "open_backroom"})
	assert_eq(r["reason"], "not_available")
	var cards: Array = ys.offer["cards"]
	assert_eq(ids.size(), cards.size())


func test_pick_applies_effect_and_icon_state() -> void:
	rec = Recorder.new(["shackle_picked"])
	ys.add_years(25.0, &"test")
	var id := StringName(str(ys.offer["cards"][0]))
	GameAPI.decide({"id": "pick_shackle", "params": {"shackle": String(id)}})
	assert_true(ys.shackles.has(id))
	var worn: Array = (Run.snapshot()["years_state"] as Dictionary)["shackles"]
	assert_eq(worn[0]["shackle"], String(id))
	assert_true(Run.effects.mods_json().any(func(m: Dictionary) -> bool: return m["source"] == "shackle:%s" % id)
		or Run.effects.periodics.size() > 0 or not Run.effects.flags.is_empty())
	assert_eq(rec.count("shackle_picked"), 1)


func test_sand_out_waits_for_overlay() -> void:
	ys.add_years(25.0, &"test")
	Run.sand_ticks = 0
	GameAPI.advance(5)
	assert_true(Run.is_alive, "nakladka – zycie czeka")


func test_years_changed_over_cap_flag() -> void:
	rec = Recorder.new(["years_changed"])
	ys.add_years(10.0, &"card:returned_decade")
	ys.add_years(11.0, &"card:test")
	var ev := rec.of("years_changed")
	assert_false(bool(ev[0]["over_cap"]), "10 = 10% Progu – w limicie L2")
	assert_true(bool(ev[1]["over_cap"]), "11 > 10% Progu")


func test_unrest_stage_feeds_fine_print() -> void:
	ys.add_years(90.0, &"test")
	_close_overlay()
	assert_eq(Run.envelopes.unrest_stage(), 4, "Drobny Druk czyta etap (Furia)")


func _close_until_scene() -> void:
	for i in 20:
		if ys.overlay() != YearsSystem.OVERLAY_PICK:
			return
		GameAPI.decide({"id": "pick_shackle", "params": {"shackle": ys.offer["cards"][0]}})


# v3 (autor 09.11.2026): THE CIRCLE IS CLOSED – years_state.end ma wszystko dla ekranu (bez nowych zasad).
func test_end_block_for_circle_closed_screen() -> void:
	assert_eq(Run.snapshot()["years_state"]["end"], {}, "przed wygrana pusto")
	ys.add_years(100.0, &"test")
	_close_overlay()
	ys.add_years(10.0, &"test")
	var end: Dictionary = Run.snapshot()["years_state"]["end"]
	assert_eq(int(end["circle"]), 1)
	assert_eq(int(end["next_circle"]), 2)
	assert_true(bool(end["unlocked"]))
	assert_eq(int(end["stage_reached"]), ys.unrest_stage, "osiagniety etap Niepokoju")
	var nc := DB.circle(2)
	assert_eq(end["stage_pcts_next"], (nc["stage_pcts"] as Array).map(func(p: Variant) -> float: return float(p)),
		"progi Niepokoju nastepnego Kregu z danych (Krag II: 20/45/70/85%)")
	assert_eq((end["finals"] as Array).size(), ys.finals.size())
	for fc: Dictionary in end["final_cards"]:
		assert_true(bool(fc["locked"]), "Ostatnie Kajdany zablokowane")
	assert_eq((end["worn_cards"] as Array).size(), ys.shackles.size())
	assert_eq(_ids(), ["continue_end"], "CONTINUE · DESCEND (plansza Kregu, D196) = continue_end")
	GameAPI.decide({"id": "continue_end"})


# D196 / API.md §4.7: continue_end tylko w nakladce game_end (po wygranej) – wczesniej not_available.
func test_continue_end_only_after_win() -> void:
	assert_false(_ids().has("continue_end"))
	assert_eq(GameAPI.decide({"id": "continue_end"})["reason"], "not_available", "przed wygrana")
	ys.add_years(100.0, &"test")
	_close_overlay()
	ys.add_years(10.0, &"test")
	assert_eq(GameAPI.state, GameAPI.STATE_GAME_WON)
	assert_true(bool(GameAPI.decide({"id": "continue_end"})["ok"]))


# API.md §4.7: plansza Kregu zawsze ma Krag do pokazania – na ostatnim Kregu next_circle = ostatni, unlocked false.
func test_end_on_last_circle_keeps_next_circle() -> void:
	var last := DB.circle_count()
	GameAPI.end_life(&"test")
	Meta.circle_unlocked = last
	GameAPI.start_life({"seed": 91, "circle": last})
	Run.tutorial.skip_all()
	Run.demon.clear()
	ys = Run.years_sys
	ys.add_years(ys.threshold, &"test")
	_close_overlay()
	ys.add_years(ys.threshold, &"test")
	var end: Dictionary = Run.snapshot()["years_state"]["end"]
	assert_false(end.is_empty(), "wygrana na ostatnim Kregu")
	assert_eq(int(end["next_circle"]), last)
	assert_false(bool(end["unlocked"]))
