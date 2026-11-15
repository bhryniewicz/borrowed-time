extends GutTest
# Lada Demona (M4 §12): formuly cen z danych, Okup z capem (osobno Cichy Piasek – D8c), Szal (cel – Maszyna), Laska
# (zeton na czas), oferta krysztalow i odnowienie co 5 min czasu zycia, pozycje NOT YET, reset na zycie.
# test_loaded_help_perk_grace_cost pominiety (brief M4: counter_grace_cost_mult nie powstal – Loaded Help poza MVP).

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 31})


func after_each() -> void:
	if rec != null:
		rec.call(&"stop")
		rec = null
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _b(path: String) -> float:
	return float(DB.balance.get_value(path, 0.0))


func _action(item: String, machine: int = -1) -> Dictionary:
	for a in GameAPI.available_actions():
		if a["id"] == &"buy_counter" and str(a["params"].get("item", "")) == item \
				and (machine < 0 or int(a["params"].get("machine", -1)) == machine):
			return a
	return {}


func _buy(item: String, extra: Dictionary = {}) -> Dictionary:
	var params := {"item": item}
	params.merge(extra)
	return GameAPI.decide({"id": "buy_counter", "params": params})


func test_discount_price_formula_and_step() -> void:
	# Cena = max(min, do 5(Krew × (pct + step_pp × zakupy))) – liczby z balance.json (P-029: krok 0.20).
	var pct := _b("counter.discount_pct")
	var step := _b("counter.discount_step_pp")
	var lo := int(_b("counter.discount_min"))
	Run.blood = 400
	var p0 := maxi(lo, ResolveSystem.round_currency(400 * pct))
	assert_eq(Run.counter.price(&"discount"), p0)
	assert_eq(_action("discount")["cost"], {"blood": p0}, "cena liczbą w akcji (F9)")
	var s0 := Run.sand_ticks
	assert_true(bool(_buy("discount")["ok"]))
	assert_eq(Run.blood, 400 - p0)
	assert_eq(Run.sand_ticks - s0, DB.balance.s_to_ticks(_b("counter.discount_sand_s")), "+0:15")
	var p1 := maxi(lo, ResolveSystem.round_currency(Run.blood * (pct + step)))
	assert_gt(p1, p0, "Upust drożeje po zakupie")
	assert_eq(Run.counter.price(&"discount"), p1)
	_buy("discount")
	assert_eq(Run.blood, 400 - p0 - p1)
	assert_eq(Run.counter.price(&"discount"), maxi(lo, ResolveSystem.round_currency(Run.blood * (pct + 2 * step))))
	assert_almost_eq(float(Run.counter.to_json()["sand_bought_s"]), 2 * _b("counter.discount_sand_s"), 0.001)


func test_discount_min_25() -> void:
	Run.blood = 30
	assert_eq(Run.counter.price(&"discount"), int(_b("counter.discount_min")))
	Run.blood = 20
	assert_eq(Run.counter.can_buy(&"discount")["why"], CounterSystem.WHY_NO_CURRENCY)
	assert_false(bool(_buy("discount")["ok"]))


func test_discount_override_pct() -> void:
	DB.balance.override("counter.discount_pct", 0.15)
	Run.blood = 400
	assert_eq(Run.counter.price(&"discount"), 60, "--override counter.discount_pct działa (sweep Analityka)")


func test_ransom_cap_15_with_quiet_sand() -> void:
	Run.souls = 1000
	var prices := []
	for i in 3:
		prices.append(Run.counter.price(&"ransom"))
		assert_true(bool(_buy("ransom")["ok"]), "Okup %d" % (i + 1))
	assert_eq(prices, [25, 50, 100])
	assert_eq(Run.counter.can_buy(&"ransom")["why"], CounterSystem.WHY_LIMIT)
	assert_almost_eq(Run.counter.ransom_pct(), _b("counter.ransom_cap"), 0.0001)
	assert_almost_eq(Hourglass.rate(), 1.0 - 0.15, 0.0001)
	# Cichy Piasek (karta M8): własny limit −4%, poza limitem Okupu.
	Run.effects.add_mod(&"quiet_sand_pct", &"add", 0.02, &"card:quiet_sand_1")
	Run.effects.add_mod(&"quiet_sand_pct", &"add", 0.02, &"card:quiet_sand_2")
	Run.effects.add_mod(&"quiet_sand_pct", &"add", 0.02, &"card:quiet_sand_3")
	assert_almost_eq(Hourglass.rate(), 0.85 * 0.96, 0.0001, "Okup −15% i Cichy Piasek −4% osobno")


## Q-180 / P-059 A / P-063 B / P-069 A: ransom_cap to stat z zakresem (min 0, max ze stats.json – 0.40) –
## Kajdany obnizaja (Okup max 5%), perki/wezly podnosza; twarde limity (min = max, np. trial_survive_cap)
## dalej odrzucane przez walidator.
func test_ransom_cap_modifiable_by_effects() -> void:
	Run.souls = 1000
	Run.effects.add_mod(&"ransom_cap", &"mult", 0.34, &"shackle:cold_choir")
	assert_almost_eq(Run.effects.stat(&"ransom_cap"), 0.15 * 0.34, 0.0001)
	assert_true(bool(_buy("ransom")["ok"]), "1. Okup (5%) miesci sie w 5,1%")
	assert_eq(Run.counter.can_buy(&"ransom")["why"], CounterSystem.WHY_LIMIT, "2. juz nie")
	assert_almost_eq(Run.counter.ransom_pct(), _b("counter.ransom_step"), 0.0001)
	Run.effects.remove_source(&"shackle:cold_choir")
	Run.effects.add_mod(&"ransom_cap", &"add", 1.0, &"node:test")
	var max_cap := 0.0
	for e: Dictionary in DB.stats:
		if str(e.get("id", "")) == "ransom_cap":
			max_cap = float(e["max"])
	assert_almost_eq(Run.effects.stat(&"ransom_cap"), max_cap, 0.0001, "max ze stats.json")
	assert_almost_eq(max_cap, 0.4, 0.0001, "P-069 A: Okup maks. −40%")
	var cat := {"stat_mod": "implemented"}
	var kinds := {"ransom_cap": "add", "trial_survive_cap": "add"}
	assert_true(DB._validate_effect({"type": "stat_mod", "stat": "ransom_cap", "op": "mult", "value": 0.33},
		cat, kinds).is_empty())
	assert_string_contains("\n".join(DB._validate_effect({"type": "stat_mod", "stat": "trial_survive_cap",
		"op": "add", "value": 0.1}, cat, kinds)), "twardy limit")


## Q-185: Okup 15% kupiony przed Zimnym Chorem – po nalozeniu Kajdan (ransom_cap ×0,34) tempo od razu wg limitu
## 5%; po zdjeciu efektu (Zerwanie) z powrotem 15%.
func test_ransom_refreshes_on_cap_change() -> void:
	Run.souls = 1000
	for i in 3:
		assert_true(bool(_buy("ransom")["ok"]))
	assert_almost_eq(Hourglass.rate(), 0.85, 0.0001)
	Run.effects.add_mod(&"ransom_cap", &"mult", float(DB.balance.get_value("shackles.cold_choir.ransom_cap_mult", 0.0)),
		&"shackle:cold_choir")
	var cap := Run.effects.stat(&"ransom_cap")
	assert_almost_eq(Run.counter.ransom_pct(), cap, 0.0001)
	assert_almost_eq(Hourglass.rate(), 1.0 - cap, 0.0001, "tempo wg limitu Zimnego Choru (~5%)")
	Run.effects.remove_source(&"shackle:cold_choir")
	assert_almost_eq(Hourglass.rate(), 0.85, 0.0001, "po Zerwaniu znow 15%")
	Run.effects.add_mod(&"souls_to_sand_mult", &"mult", 0.5, &"test:eye")
	assert_almost_eq(Hourglass.rate(), 1.0 - 0.15 * 0.5, 0.0001, "souls_to_sand_mult tez odswieza")


func test_ransom_slows_sand() -> void:
	Run.souls = 25
	var s0 := Run.sand_ticks
	_buy("ransom")
	GameAPI.advance(DB.balance.s_to_ticks(20.0))
	assert_almost_eq(s0 - Run.sand_ticks, DB.balance.s_to_ticks(20.0 * 0.95), 1, "piasek 5% wolniej (±1 tick akumulatora)")


func test_eyes_weaken_ransom() -> void:
	Run.souls = 25
	_buy("ransom")
	Run.backroom.sacrifice(&"eye")
	assert_almost_eq(Hourglass.rate(), 1.0 - 0.05 * 0.75, 0.0001, "Oko: Okup −25% (D249, ROBOCZE)")
	Run.backroom.sacrifice(&"eye")
	assert_almost_eq(Hourglass.rate(), 1.0 - 0.025, 0.0001, "2 oczy: −2,5% zamiast −5%")


func test_frenzy_requires_machine() -> void:
	Run.blood = 400
	var m: MachineSystem.MachineInst = Run.machines.instances[0]
	assert_eq(Run.counter.can_buy(&"frenzy")["why"], CounterSystem.WHY_NO_TARGET)
	assert_false(bool(_buy("frenzy")["ok"]), "bez Maszyny nie ma akcji")
	var a := _action("frenzy", m.id)
	assert_true(bool(a["enabled"]))
	rec = Recorder.new(["boost_started", "boost_ended"])
	assert_true(bool(_buy("frenzy", {"machine": m.id})["ok"]))
	assert_eq(Run.blood, 400 - int(_b("counter.frenzy_cost")))
	assert_almost_eq(Run.effects.machine_speed(m.id), _b("counter.frenzy_mult"), 0.0001)
	assert_eq(int(rec.call(&"of", "boost_started")[0]["machine"]), m.id)
	var chips: Array = Run.snapshot()["chips"]
	assert_eq(chips.size(), 1)
	assert_eq(str(chips[0]["id"]), "frenzy")
	assert_eq(int(chips[0]["machine"]), m.id, "żeton z celem (Maszyna)")
	# Cykl Skrzyni Kluczy 5 s z Szałem ×1,5 → 3,33 s.
	var v := Run.victims.make_victim(&"medium", &"plain")
	Run.machines.place_victim(m, v)
	GameAPI.advance(ceili(DB.balance.s_to_ticks(5.0) / 1.5) + 1)
	assert_ne(m.state, MachineSystem.ACTIVE, "skończyła szybciej")
	GameAPI.advance(DB.balance.s_to_ticks(_b("counter.frenzy_s")))
	assert_eq(rec.call(&"count", "boost_ended"), 1)
	assert_almost_eq(Run.effects.machine_speed(m.id), 1.0, 0.0001)


func test_grace_timed_chip() -> void:
	Run.souls = 100
	var m: MachineSystem.MachineInst = Run.machines.instances[0]
	var p0 := Run.resolve.trial_chance(m, null)
	assert_true(bool(_buy("grace")["ok"]))
	assert_almost_eq(Run.resolve.trial_chance(m, null), p0 + _b("counter.grace_pts") / 100.0, 0.0001,
		"popup Próby pokazuje +20")
	var chip: Dictionary = Run.effects.active_chips()[0]
	assert_eq(chip["id"], "grace")
	assert_almost_eq(float(chip["remaining_s"]), _b("counter.grace_s"), 0.001)
	# Ta sama Łaska odświeża (nie sumuje).
	GameAPI.advance(DB.balance.s_to_ticks(10.0))
	_buy("grace")
	assert_almost_eq(Run.resolve.trial_chance(m, null), p0 + 0.2, 0.0001)
	assert_almost_eq(float(Run.effects.active_chips()[0]["remaining_s"]), 30.0, 0.001)
	assert_eq(Run.souls, 100 - 2 * int(_b("counter.grace_cost")), "stała cena 40 (Loaded Help poza MVP)")
	GameAPI.advance(DB.balance.s_to_ticks(30.0))
	assert_almost_eq(Run.resolve.trial_chance(m, null), p0, 0.0001)


func test_offer_and_restock_5min() -> void:
	Run.blood = 1000
	Run.souls = 1000
	rec = Recorder.new(["crystal_gained", "counter_restocked"])
	for i in 2:
		assert_true(bool(_buy("quartz")["ok"]))
		assert_true(bool(_buy("garnet")["ok"]))
	assert_eq(Run.crystal_count(&"quartz"), 2)
	assert_eq(Run.crystal_count(&"garnet"), 2)
	assert_eq(Run.counter.can_buy(&"quartz")["why"], CounterSystem.WHY_SOLD_OUT)
	assert_eq(rec.call(&"count", "crystal_gained"), 4)
	assert_eq(Run.blood, 1000 - 2 * int(_b("counter.quartz_cost")))
	# Restock liczy czas życia – w pauzie stoi.
	Hourglass.push_pause(&"debug")
	GameAPI.advance(DB.balance.s_to_ticks(_b("counter.restock_s")) + 5)
	assert_eq(rec.call(&"count", "counter_restocked"), 0, "Lada = pauza, oferta stoi")
	Hourglass.pop_pause(&"debug")
	Run.sand_ticks = DB.balance.s_to_ticks(1000.0)
	GameAPI.advance(DB.balance.s_to_ticks(_b("counter.restock_s")))
	assert_eq(rec.call(&"count", "counter_restocked"), 1)
	assert_eq(Run.counter.offer, {"quartz": 2, "garnet": 2})
	assert_eq(Run.counter.to_json()["offer"], {"quartz": 2, "garnet": 2}, "oferta 2/2")


func test_restock_label_starts_full() -> void:
	var j := Run.counter.to_json()
	assert_almost_eq(float(j["restock_left_s"]), _b("counter.restock_s"), 0.001)
	assert_eq(j["offer"], j["offer_max"])


func test_years_items_active_from_m9() -> void:
	Run.blood = 10000
	Run.souls = 10000
	# Bez lat: Pieczec i Ostatnia Szansa – brak waluty; Zerwanie – brak Kajdan (M9, nie NOT YET).
	assert_eq(_action("seal")["why_disabled"], CounterSystem.WHY_NO_CURRENCY)
	assert_eq(_action("last_chance")["why_disabled"], CounterSystem.WHY_NO_CURRENCY)
	assert_eq(_action("break_shackle")["why_disabled"], YearsSystem.WHY_NO_SHACKLE)
	var row: Array = Run.counter.to_json()["items"].filter(func(r: Dictionary) -> bool: return r["id"] == "seal")
	assert_eq(int(row[0]["price"]), int(_b("counter.seal_years")), "cena widoczna mimo NOT YET (5 lat – D24)")


func test_uses_reset_per_life() -> void:
	Run.blood = 400
	Run.souls = 100
	_buy("discount")
	_buy("ransom")
	assert_eq(int(Run.counter.uses[&"discount"]), 1)
	GameAPI.end_life(&"test")
	GameAPI.start_life({"seed": 32})
	assert_eq(Run.counter.uses, {})
	assert_eq(Run.counter.ransom_level, 0)
	assert_almost_eq(Hourglass.rate(), 1.0, 0.0001)
	Run.blood = 400
	assert_eq(Run.counter.price(&"discount"), 40)


func test_counter_item_unlock() -> void:
	var it := DB.counter_item(&"discount")
	it["requires_unlock"] = true
	Run.blood = 400
	assert_eq(Run.counter.can_buy(&"discount")["why"], CounterSystem.WHY_LOCKED)
	assert_true(Run.effects.apply_effect({"type": "counter_item_unlock", "item": "discount"}, &"perk:test"))
	assert_true(bool(Run.counter.can_buy(&"discount")["ok"]))
	it.erase("requires_unlock")


func test_counter_screen_does_not_pause() -> void:
	Run.demon.clear()  # D250: INTRO mowi od startu zycia (testy: okna wylaczone – dymek)
	rec = Recorder.new(["screen_opened", "pause_changed", "tutorial_shown"])
	assert_true(bool(GameAPI.decide({"id": "open_counter", "params": {}})["ok"]))
	assert_false(Hourglass.is_paused(), "D237: Lada nie pauzuje")
	assert_eq(str(rec.call(&"of", "screen_opened")[0]["id"]), "counter")
	assert_eq(str(rec.call(&"of", "tutorial_shown")[0]["flag"]), "FIRST_COUNTER")
	GameAPI.decide({"id": "close_screen", "params": {}})
	assert_false(Hourglass.is_paused())


func test_counter_bought_event_payload() -> void:
	Run.blood = 400
	rec = Recorder.new(["counter_bought"])
	_buy("discount")
	var p: Dictionary = rec.call(&"of", "counter_bought")[0]
	assert_eq(p["item"], "discount")
	assert_eq(p["currency"], "blood")
	assert_eq(int(p["price"]), 40)
	assert_eq(int(p["uses"]), 1)
	assert_eq(p["section"], "blood")


func _ransom_cap_arg() -> String:
	for row: Dictionary in Run.counter.to_json()["items"]:
		if row["id"] == "ransom":
			return str(row["desc_args"]["cap"])
	return ""


## Q-196: opis Okupu „max −{cap}%” z biezacego statu ransom_cap (stat:ransom_cap), nie z bazy balance.json.
func test_ransom_desc_cap_from_live_stat() -> void:
	TranslationServer.set_locale("en")
	assert_eq(_ransom_cap_arg(), TextFmt.fmt(_b("counter.ransom_cap"), "pct"), "baza 15")
	Run.effects.add_mod(&"ransom_cap", &"add", 0.25, &"node:test")
	assert_eq(_ransom_cap_arg(), "40", "po wezle – max −40%")
	Run.effects.remove_source(&"node:test")
	Run.effects.add_mod(&"ransom_cap", &"mult", 0.34, &"shackle:cold_choir")
	assert_eq(_ransom_cap_arg(), TextFmt.fmt(Run.effects.stat(&"ransom_cap"), "pct"), "Zimny Chor obniza opis")
	assert_eq(TextFmt.value("stat:no_such_stat"), null, "nieznany stat = null (walidator)")
