extends GutTest
# M8 §12: Koperty – ceny (wzrost, zaokraglenie, modyfikatory), darmowa z Talii, losowanie (liczba kart, max_bad, bez
# duplikatow, wykluczenie poprzedniej Koperty – D107), Laski (limit 2, Cichy Piasek przy capie), Popielata (wybor,
# klauzula), Czarna (Wax Seal), Drobny Druk (5/15/25, SIGN/REFUSE, schemat ma pierwszenstwo), REROLL (D110),
# TAKE wg timing, tarcza Lak (D109), E2/D106 (zakryte karty bez zawartosci w snapshot), bramka akcji sesji.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Fx := preload("res://tests/fixtures/envelope_fixtures.gd")

var rec: Recorder = null
var env: EnvelopeSystem


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	Fx.install()
	GameAPI.start_life({"seed": 11})
	Run.tutorial.skip_all()
	Run.demon.clear()
	env = Run.envelopes
	Run.blood = 5000
	Run.souls = 5000
	Hourglass.add_sand(DB.balance.s_to_ticks(1200.0), &"debug")


func after_each() -> void:
	if rec != null:
		rec.stop()
		rec = null
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _ids() -> Array:
	return GameAPI.available_actions().map(func(a: Dictionary) -> String: return String(a["id"]))


## Zakup + rozerwanie (v3: Koperta lezy zamknieta – tear_envelope); tear = false zostawia stan closed.
func _buy(id: String, free: bool = false, tear: bool = true) -> Dictionary:
	var p := {"envelope": id}
	if free:
		p["free"] = true
	var r := GameAPI.decide({"id": "buy_envelope", "params": p})
	if tear and bool(r.get("ok", false)) and str(env.session.get("state", "")) == "closed":
		assert_true(bool(GameAPI.decide({"id": "tear_envelope"})["ok"]), "tear_envelope")
	return r


func _finish() -> void:
	for i in 10:
		var st := str(env.session.get("state", ""))
		if st == "":
			return
		match st:
			"closed":
				GameAPI.decide({"id": "tear_envelope"})
			"reveal":
				GameAPI.decide({"id": "reveal_all"})
			"pick":
				GameAPI.decide({"id": "pick_card", "params": {"index": 0}})
			"ready":
				GameAPI.decide({"id": "take_envelope"})
			"sign":
				GameAPI.decide({"id": "refuse_fine_print"})
			"hand_full":
				GameAPI.decide({"id": "discard_for_hand", "params": {"index": env.discard_options() - 1}})


func test_prices_growth_and_rounding() -> void:
	var expect := {"grey": [25, 30, 40, 50, 60], "red": [60, 75, 95, 120, 150], "ash": [120, 180, 270, 400, 600]}
	for id: String in expect:
		var e := EnvelopeSystem.env_def(StringName(id))
		for n in 5:
			assert_eq(int(EnvelopeSystem.base_price(e, n)), int(expect[id][n]), "%s nr %d" % [id, n + 1])
	var black := EnvelopeSystem.env_def(&"black")
	for n2 in 5:
		assert_eq(EnvelopeSystem.base_price(black, n2), 120.0 + 30.0 * n2, "Czarna 2:00 +0:30")
	assert_eq(env.price(&"grey"), {"blood": 25, "sand_s": 5.0}, "Krew + 0:05 (E1)")
	assert_eq(env.price(&"ash"), {"souls": 120, "sand_s": 10.0})
	assert_eq(env.price(&"black"), {"sand_s": 120.0})
	assert_true(bool(_buy("grey")["ok"]))
	_finish()
	assert_eq(int(env.price(&"grey")["blood"]), 30, "kolejna droższa")


func test_cheap_envelopes_and_flock() -> void:
	Run.effects.add_mod(&"envelope_price_blood_mult", &"mult", 0.9, &"perk:cheap_envelopes")
	assert_eq(int(env.price(&"red")["blood"]), 55, "60 × 0.9 = 54 → 55")
	assert_eq(int(env.price(&"ash")["souls"]), 120, "Popielata bez zmian (Dusze)")
	Run.effects.add_mod(&"envelope_price_blood_mult", &"mult", 1.25, &"pact:pact_of_the_flock")
	assert_eq(int(env.price(&"red")["blood"]), 70, "60 × (1 − 0.1 + 0.25) = 69 → 70 (E6: odchylenia sie sumuja)")


func test_usury_next_only() -> void:
	Run.envelopes.apply_card(EnvelopeSystem.card_def(&"usury"))
	assert_eq(int(env.price(&"grey")["blood"]), 40, "25 × 1.5 = 37.5 → 40")
	assert_eq(env.price(&"black")["sand_s"], 180.0, "Czarna 2:00 × 1.5")
	Run.free_envelopes = 1
	_buy("grey", true)
	_finish()
	assert_eq(int(env.price(&"grey")["blood"]), 40, "darmowa nie zużywa Lichwy")
	_buy("grey")
	_finish()
	assert_eq(int(env.price(&"grey")["blood"]), 30, "Lichwa zużyta przy płatnej")


func test_free_envelope_talia() -> void:
	Run.free_envelopes = 1
	var free_acts := GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
		return a["id"] == &"buy_envelope" and bool(a["params"].get("free", false)))
	assert_eq(free_acts.map(func(a: Dictionary) -> String: return str(a["params"]["envelope"])), ["grey", "red"])
	assert_eq(free_acts[0]["cost"], {}, "FREE (D89)")
	var b := Run.blood
	assert_true(bool(_buy("red", true)["ok"]))
	assert_eq(Run.blood, b, "nic nie pobrane")
	assert_eq(Run.free_envelopes, 0)
	_finish()
	assert_eq(int(env.price(&"red")["blood"]), 60, "darmowa nie podnosi ceny (ROBOCZE)")


func test_draw_count_and_max_bad() -> void:
	for i in 300:
		var cards := env._draw(EnvelopeSystem.env_def(&"red"), false)
		assert_eq(cards.size(), 3)
		assert_lte(cards.filter(func(w: Dictionary) -> bool: return bool(w["bad"])).size(), 1, "Czerwona max 1 zła")
		var ids := {}
		for w in cards:
			assert_false(ids.has(w["card"]), "bez duplikatów")
			ids[w["card"]] = true


func test_recent_exclusion() -> void:
	_buy("grey")
	var first: Array = env.session["cards"].map(func(w: Dictionary) -> StringName: return w["card"])
	_finish()
	for i in 50:
		var cards := env._draw(EnvelopeSystem.env_def(&"grey"), false)
		for w in cards:
			# pula Szarej jest dość głęboka – karta z poprzedniej Koperty wypada tylko przy pustym kubełku
			if not bool(w["bad"]) and int(w["rarity"]) <= 2:
				assert_false(first.has(w["card"]), "D107: bez powtórki z poprzedniej Szarej (%s)" % w["card"])


func test_blessing_limit_2() -> void:
	var d := EnvelopeSystem.card_def(&"candour")
	assert_true(env.allowed(d))
	env.apply_card(d)
	env.apply_card(d)
	assert_false(env.allowed(d), "ta sama Łaska max 2× (D8b)")
	assert_almost_eq(Run.effects.stat(&"recruit_cost_mult"), 0.6, 0.001, "dwie sztuki sumują się")


func test_quiet_sand_not_offered_at_cap() -> void:
	Run.effects.add_mod(&"quiet_sand_pct", &"add", 0.04, &"test")
	assert_false(env.allowed(EnvelopeSystem.card_def(&"quiet_sand")), "własny limit −4% pełny (D8c)")


func test_ash_pick_one_burns_rest() -> void:
	rec = Recorder.new(["card_burned", "card_applied", "card_picked"])
	_buy("ash")
	GameAPI.decide({"id": "reveal_all"})
	assert_false(_ids().has("take_envelope") and env.can_take(), "TAKE dopiero po wyborze")
	assert_true(bool(GameAPI.decide({"id": "pick_card", "params": {"index": 1}})["ok"]))
	assert_eq(rec.count("card_burned"), 2)
	GameAPI.decide({"id": "take_envelope"})
	var applied := rec.of("card_applied").filter(func(p: Dictionary) -> bool: return str(p["via"]) == "take")
	assert_eq(applied.size() + Run.hand.cards.size(), 1, "tylko wybrana karta")


func test_ash_clause_double_and_penalty() -> void:
	DB.balance.override("envelopes.recent_exclusion", false)
	var e := EnvelopeSystem.env_def(&"ash")
	e.clause_chance = 1.0
	var cards := env._draw(e, false)
	var with := cards.filter(func(w: Dictionary) -> bool: return str(w["clause"]) != "")
	assert_gt(with.size(), 0, "clause_ok + szansa 1 → klauzula")
	rec = Recorder.new(["card_applied"])
	var w: Dictionary = {}
	for c in cards:
		if str(c["clause"]) != "" and str(c["card"]) == "candour":
			w = c
	if w.is_empty():
		w = Fx.entry(&"candour")
		w["clause"] = "clotting"
	env._take_card(w)
	assert_almost_eq(Run.effects.stat(&"recruit_cost_mult"), 0.6, 0.001, "podwójny efekt")
	assert_eq(int(env.blessings_taken[&"candour"]), 2, "liczy się do limitu 2")
	assert_eq(rec.of("card_applied").back()["via"], "clause", "kara od razu")


func test_black_blind_one_and_wax_seal() -> void:
	Run.effects.set_flag(&"black_first_safe", true, &"perk:wax_seal")
	for i in 200:
		var cards := env._draw(EnvelopeSystem.env_def(&"black"), true)
		assert_eq(cards.size(), 1)
		assert_false(bool(cards[0]["bad"]), "Wax Seal: bez złej")
	_buy("black")
	assert_true(bool(env.session["safe"]), "pierwsza Czarna chroniona")
	_finish()
	_buy("black")
	assert_false(bool(env.session["safe"]), "druga już nie")
	_finish()


func test_black_needs_sand_margin() -> void:
	Run.sand_ticks = DB.balance.s_to_ticks(124.0)
	assert_eq(env.can_buy(&"black")["why"], &"no_sand", "zakup wymaga > cena + 5 s")
	Run.sand_ticks = DB.balance.s_to_ticks(126.0)
	assert_true(bool(env.can_buy(&"black")["ok"]))


func test_curse_never_kills() -> void:
	Run.sand_ticks = DB.balance.s_to_ticks(40.0)
	env.apply_card(EnvelopeSystem.card_def(&"demons_hunger"))
	assert_eq(Hourglass.sand_s(), 5.0, "floor 0:05 (E2)")


func test_fine_print_schedule_5_15_25() -> void:
	# Bez Lat z czasu: przy 25% Progu nakladka Kajdan (pauza) zatrzymalaby Drobny Druk (test nie o Latach).
	DB.balance.override("years.time_rates", [[0, 0.0]])
	Run.schematics.next_offer_tick = 0
	rec = Recorder.new(["fine_print_offered", "fine_print_expired"])
	var times: Array = []
	var guard := 0
	for slot in 3:
		while rec.count("fine_print_offered") == times.size() and Run.is_alive and guard < 1000:
			guard += 1
			Hourglass.add_sand(DB.balance.s_to_ticks(60.0), &"debug")
			GameAPI.advance(DB.balance.s_to_ticks(10.0))
		times.append(roundi(float(rec.of("fine_print_offered").back()["life_time_s"])))
	assert_eq(times, [300, 900, 1500], "5:00, 15:00, 25:00 od startu życia (D8g)")
	GameAPI.advance(DB.balance.s_to_ticks(30.0))
	assert_eq(rec.count("fine_print_expired"), 3, "niekliknięte przepada po 0:20")


func test_schematic_offer_has_priority() -> void:
	rec = Recorder.new(["fine_print_offered", "schematic_offer_shown"])
	Run.schematics.next_offer_tick = DB.balance.s_to_ticks(300.0)
	env.fp_next_tick = DB.balance.s_to_ticks(300.0)
	Run.life_time_ticks = DB.balance.s_to_ticks(300.0) - 1
	GameAPI.advance(1)
	if rec.count("schematic_offer_shown") > 0:
		assert_eq(rec.count("fine_print_offered"), 0, "w tej samej chwili – schemat pierwszy")
		assert_false(env.fine_print_active())
	GameAPI.advance(DB.balance.s_to_ticks(40.0))
	assert_eq(rec.count("fine_print_offered"), 1, "Drobny Druk po zamknięciu oferty schematu")


func test_fine_print_sign_both_refuse_none() -> void:
	env.make_fine_print_offer()
	assert_true(env.fine_print_active())
	var snap: Dictionary = Run.snapshot()["envelopes"]["fine_print"]
	assert_true(snap.has("seals") and snap.has("good"), "pieczęcie i dobra karta widoczne")
	assert_false(str(snap).contains(str((env.fp_offer["cards"] as Array)[1]["card"])), "D106: zła karta nieznana")
	rec = Recorder.new(["card_applied", "fine_print_signed"])
	GameAPI.decide({"id": "sign_fine_print"})
	assert_true(env.can_take())
	GameAPI.decide({"id": "take_envelope"})
	assert_eq(rec.count("fine_print_signed"), 1)
	assert_eq(rec.of("card_applied").size() + Run.hand.cards.size() + env.shielded, 2, "SIGN = obie")
	assert_false(Hourglass.is_paused())
	rec.clear()
	env.make_fine_print_offer()
	GameAPI.decide({"id": "refuse_fine_print"})
	assert_eq(rec.count("card_applied"), 0, "REFUSE = żadna")
	assert_false(env.fine_print_active())


func test_open_offer_opens_fine_print_table() -> void:
	env.make_fine_print_offer()
	assert_true(bool(GameAPI.decide({"id": "open_offer"})["ok"]))
	assert_true(Hourglass.is_paused_by(&"envelope"))
	assert_eq(str(env.session["state"]), "sign")
	assert_eq(_ids().filter(func(x: String) -> bool: return x == "sign_fine_print").size(), 1)
	GameAPI.decide({"id": "refuse_fine_print"})
	assert_false(Hourglass.is_paused())


func test_reroll_once_with_perk() -> void:
	_buy("grey")
	assert_false(bool(env.can_reroll()["ok"]), "bez perka – brak")
	_finish()
	Run.effects.add_mod(&"envelope_reroll_uses", &"add", 1, &"perk:free_reroll")
	rec = Recorder.new(["envelope_rerolled"])
	_buy("grey")
	GameAPI.decide({"id": "reveal_card", "params": {"index": 0}})
	assert_true(bool(GameAPI.decide({"id": "reroll_envelope"})["ok"]))
	var p: Dictionary = rec.of("envelope_rerolled")[0]
	assert_eq(p["reroll_context"], "after_reveal", "D110")
	assert_eq(p["revealed_before"], 1)
	assert_eq((p["before"] as Array).size(), 3)
	assert_false(bool(env.can_reroll()["ok"]), "raz na życie")
	assert_eq(str(env.session["state"]), "reveal", "karty znów zakryte")
	_finish()


func test_reroll_before_reveal_context() -> void:
	Run.effects.add_mod(&"envelope_reroll_uses", &"add", 1, &"perk:free_reroll")
	rec = Recorder.new(["envelope_rerolled"])
	_buy("red")
	GameAPI.decide({"id": "reroll_envelope"})
	assert_eq(rec.of("envelope_rerolled")[0]["reroll_context"], "before_reveal")
	_finish()


func test_take_applies_by_timing() -> void:
	var s0 := Run.sand_ticks
	env._take_card(Fx.entry(&"a_few_grains"))
	assert_eq(Run.sand_ticks - s0, DB.balance.s_to_ticks(10.0), "Ziarenka +0:10")
	var sc := Run.scrap
	env._take_card(Fx.entry(&"scrap"))
	assert_eq(Run.scrap - sc, 3, "Złom +3")
	env._take_card(Fx.entry(&"oiled_gears"))
	assert_almost_eq(Run.effects.stat(&"machine_cycle_mult"), 0.8, 0.001, "Naoliwione Tryby")
	var chips := Run.effects.active_chips().filter(func(c: Dictionary) -> bool: return c["id"] == "oiled_gears")
	assert_eq(chips.size(), 1, "żeton 0:20")
	assert_almost_eq(float(chips[0]["remaining_s"]), 20.0, 0.1)
	env._take_card(Fx.entry(&"call_the_wicked"))
	assert_eq(Run.hand.cards.size(), 1, "hand → Ręka")
	env._take_card(Fx.entry(&"mercy_of_trials"))
	var perm := Run.effects.active_chips().filter(func(c: Dictionary) -> bool: return c["id"] == "mercy_of_trials")
	assert_true(bool(perm[0]["permanent"]), "Łaska = stały żeton")
	assert_eq(perm[0]["kind"], "blessing")


func test_wax_shield_bad_card() -> void:
	rec = Recorder.new(["card_shielded"])
	env.apply_card(EnvelopeSystem.card_def(&"wax"))
	assert_eq(Run.effects.stat(&"bad_card_shield"), 1.0)
	var chip := Run.effects.active_chips().filter(func(c: Dictionary) -> bool: return c["id"] == "wax")
	assert_eq(int(chip[0]["charges"]), 1, "żeton z ładunkiem (D109)")
	var s0 := Run.sand_ticks
	env._take_card(Fx.entry(&"loose_sand"))
	assert_eq(Run.sand_ticks, s0, "zła karta zatrzymana")
	assert_eq(rec.count("card_shielded"), 1)
	assert_eq(Run.effects.stat(&"bad_card_shield"), 0.0, "tarcza zużyta")
	env._take_card(Fx.entry(&"loose_sand"))
	assert_lt(Run.sand_ticks, s0, "następna już działa")


func test_session_hides_contents_and_gates_actions() -> void:
	_buy("grey")
	assert_true(Hourglass.is_paused_by(&"envelope"), "stół = pauza")
	var sess: Dictionary = Run.snapshot()["envelopes"]["session"]
	for c: Dictionary in sess["cards"]:
		assert_eq(c.keys().filter(func(k: String) -> bool: return k != "index"), ["revealed", "seals"],
			"E2/D106: zakryta karta bez zawartości")
	var ids := _ids()
	assert_false(ids.has("place_victim") or ids.has("buy_envelope") or ids.has("buy_counter"), "tylko akcje sesji")
	assert_true(ids.has("reveal_all"))
	var r := GameAPI.decide({"id": "take_envelope"})
	assert_eq(r["reason"], "not_available", "TAKE przed odsłonięciem")
	_finish()
	assert_false(Hourglass.is_paused())


func test_envelopes_disabled_flag() -> void:
	Run.effects.set_flag(&"envelopes_disabled", true, &"shackle:test")
	assert_eq(env.can_buy(&"grey")["why"], &"disabled_by_shackle")
	assert_eq(_buy("grey")["reason"], "not_available")


func test_hand_full_discard_on_take() -> void:
	Run.hand.add(Fx.entry(&"shuffle_the_line", 801))
	Run.hand.add(Fx.entry(&"call_the_innocent", 802))
	rec = Recorder.new(["hand_full", "card_burned"])
	env.session = {"n": 1, "envelope": &"red", "free": true, "price": {}, "pick": &"all", "safe": false,
		"rerolled": false, "state": &"ready", "cards": [Fx.entry(&"call_the_wicked", 803)]}
	Hourglass.push_pause(&"envelope")
	GameAPI.decide({"id": "take_envelope"})
	assert_eq(rec.count("hand_full"), 1)
	assert_eq(env.discard_options(), 3, "2 z Ręki + nowa")
	assert_eq(_ids().filter(func(x: String) -> bool: return x == "discard_for_hand").size(), 3)
	GameAPI.decide({"id": "discard_for_hand", "params": {"index": 0}})
	assert_eq(rec.of("card_burned")[0]["card"], "shuffle_the_line", "stara płonie, nowa wchodzi")
	assert_eq(Run.hand.cards.map(func(w: Dictionary) -> String: return String(w["card"])),
		["call_the_innocent", "call_the_wicked"])
	assert_false(Hourglass.is_paused())


# --- v3 (autor 09.11.2026): zamknieta Koperta, akcja tear_envelope ---------------------------------------------

func test_closed_envelope_then_tear() -> void:
	rec = Recorder.new(["envelope_placed", "envelope_torn", "screen_opened"])
	assert_true(bool(_buy("red", false, false)["ok"]))
	assert_eq(str(env.session["state"]), "closed", "po zakupie Koperta zamknieta")
	assert_true(Hourglass.is_paused_by(&"envelope"), "pauza jak dotad")
	var sess: Dictionary = Run.snapshot()["envelopes"]["session"]
	assert_eq(sess["phase"], "closed")
	assert_eq((sess["cards"] as Array).size(), 3)
	for c: Dictionary in sess["cards"]:
		assert_false(bool(c["revealed"]), "E2: zakryte")
	assert_eq(rec.count("envelope_placed"), 1)
	assert_eq(rec.count("envelope_torn"), 0, "torn dopiero przy rozerwaniu")
	var ids := _ids()
	assert_true(ids.has("tear_envelope"))
	assert_false(ids.has("reveal_all") or ids.has("take_envelope") or ids.has("reroll_envelope"), "tylko tear")
	assert_eq(GameAPI.decide({"id": "reveal_all"})["reason"], "not_available")
	var drawn: Array = env.session["cards"].map(func(w: Dictionary) -> String: return String(w["card"]))
	assert_true(bool(GameAPI.decide({"id": "tear_envelope"})["ok"]))
	assert_eq(str(env.session["state"]), "reveal")
	assert_eq(Run.snapshot()["envelopes"]["session"]["phase"], "torn")
	var torn: Dictionary = rec.of("envelope_torn")[0]
	assert_eq((torn["cards"] as Array).map(func(c: Dictionary) -> String: return str(c["card"])), drawn,
		"karty wylosowane przy zakupie – rozerwanie nic nie losuje")
	assert_false(_ids().has("tear_envelope"))
	assert_eq(GameAPI.decide({"id": "tear_envelope"})["reason"], "not_available", "drugi raz nie")
	_finish()
	assert_false(Hourglass.is_paused())


# D201: ESC na stole Koperty = menu pauzy (open_menu na liscie takze w stanie closed); BACK (close_screen) dopiero
# po zabraniu kart – sesji nie da sie porzucic.
func test_esc_on_envelope_is_pause_menu() -> void:
	_buy("red", false, false)
	assert_eq(str(env.session["state"]), "closed")
	var ids := _ids()
	assert_true(ids.has("open_menu"), "ESC = menu pauzy (D201)")
	assert_false(ids.has("close_screen"), "BACK dopiero po TAKE (D201)")
	assert_eq(GameAPI.decide({"id": "close_screen"})["reason"], "not_available")
	GameAPI.decide({"id": "tear_envelope"})
	assert_true(_ids().has("open_menu"), "menu pauzy takze po rozerwaniu")
	_finish()
	assert_false(Hourglass.is_paused())


func test_tear_does_not_change_draw_vs_open_unsealed() -> void:
	# Ten sam seed: przebieg z closed + tear = te same karty co stary przebieg M8 (open_sealed false).
	var cards_a := _draw_after_seed(true)
	var cards_b := _draw_after_seed(false)
	assert_eq(cards_a, cards_b, "losowanie w tym samym momencie (zakup)")


func _draw_after_seed(sealed: bool) -> Array:
	GameAPI.end_life(&"test")
	DB.balance.override("envelopes.open_sealed", sealed)
	GameAPI.start_life({"seed": 23})
	Run.tutorial.skip_all()
	env = Run.envelopes
	Run.blood = 5000
	Hourglass.add_sand(DB.balance.s_to_ticks(600.0), &"debug")
	rec = Recorder.new(["envelope_torn"]) if rec == null else rec
	rec.clear()
	_buy("red")
	var out: Array = (rec.of("envelope_torn")[0]["cards"] as Array).map(func(c: Dictionary) -> String:
		return str(c["card"]))
	_finish()
	return out


func test_fine_print_has_no_closed_state() -> void:
	env.make_fine_print_offer()
	GameAPI.decide({"id": "open_offer"})
	assert_eq(str(env.session["state"]), "sign", "Drobny Druk bez stanu closed")
	GameAPI.decide({"id": "refuse_fine_print"})
