extends GutTest
# Sklep (M4 §12, decyzja autora 21.12.2026: tylko 7 towarow): formuly cen z danych, boost Maszyny z efektu, oferta
# krysztalow i odnowienie co 5 min czasu zycia, platny reset (counter_reset), pozycje NOT YET, reset na zycie.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	DB.balance.override("levels.waves.1.1", 0)  # poziom bez konca: bez Kajdan od fal i bez wygranej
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


func test_machine_boost_effect() -> void:
	var m: MachineSystem.MachineInst = Run.machines.instances[0]
	rec = Recorder.new(["boost_started", "boost_ended"])
	assert_true(Run.effects.apply_effect({"type": "machine_boost_timed", "boost": "test", "value": 1.5, "duration_s": 30,
		"machine": m.id, "chip": {"id": "boost_test"}}, &"test"))
	assert_almost_eq(Run.effects.machine_speed(m.id), 1.5, 0.0001)
	assert_eq(int(rec.call(&"of", "boost_started")[0]["machine"]), m.id)
	assert_eq(int(Run.snapshot()["chips"][0]["machine"]), m.id, "żeton z celem (Maszyna)")
	GameAPI.advance(DB.balance.s_to_ticks(30.0) + 1)
	assert_eq(rec.call(&"count", "boost_ended"), 1)
	assert_almost_eq(Run.effects.machine_speed(m.id), 1.0, 0.0001)


func test_offer_and_restock_5min() -> void:
	Run.blood = 1000
	rec = Recorder.new(["crystal_gained", "counter_restocked"])
	for i in 2:
		assert_true(bool(_buy("quartz")["ok"]))
	assert_eq(Run.crystal_count(&"quartz"), 2)
	assert_eq(Run.counter.can_buy(&"quartz")["why"], CounterSystem.WHY_SOLD_OUT)
	assert_eq(rec.call(&"count", "crystal_gained"), 2)
	assert_eq(Run.blood, 1000 - 2 * int(_b("counter.quartz_cost")))
	# Restock liczy czas życia – w pauzie stoi.
	Hourglass.push_pause(&"debug")
	GameAPI.advance(DB.balance.s_to_ticks(_b("counter.restock_s")) + 5)
	assert_eq(rec.call(&"count", "counter_restocked"), 0, "Lada = pauza, oferta stoi")
	Hourglass.pop_pause(&"debug")
	Run.sand_ticks = DB.balance.s_to_ticks(1000.0)
	GameAPI.advance(DB.balance.s_to_ticks(_b("counter.restock_s")))
	assert_eq(rec.call(&"count", "counter_restocked"), 1)
	assert_eq(Run.counter.offer, {"quartz": 2})
	assert_eq(Run.counter.to_json()["offer"], {"quartz": 2}, "oferta 2/2")


func test_restock_label_starts_full() -> void:
	var j := Run.counter.to_json()
	assert_almost_eq(float(j["restock_left_s"]), _b("counter.restock_s"), 0.001)
	assert_eq(j["offer"], j["offer_max"])


func test_uses_reset_per_life() -> void:
	Run.blood = 400
	_buy("discount")
	_buy("quartz")
	_reset()
	assert_eq(int(Run.counter.uses[&"discount"]), 1)
	GameAPI.end_life(&"test")
	GameAPI.start_life({"seed": 32})
	assert_eq(Run.counter.uses, {})
	assert_eq(Run.counter.resets, 0)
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


func test_no_counter_screen_action() -> void:
	# 21.12.2026: ekranu Lady nie ma – sklep kupuje wprost buy_counter (bez open_counter).
	for a: Dictionary in GameAPI.available_actions():
		assert_ne(str(a["id"]), "open_counter")
	assert_eq(GameAPI.decide({"id": "open_counter", "params": {}})["reason"], "not_available")
	assert_eq(Run.screen(), &"")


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


# --- decyzje autora 21.12.2026: 7 towarow, reset sklepu --------------------------------------------------------

func _reset() -> Dictionary:
	return GameAPI.decide({"id": "counter_reset", "params": {}})


func _reset_action() -> Dictionary:
	return GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == &"counter_reset")[0]


func test_only_seven_items() -> void:
	assert_eq(DB.counter_items.map(func(it: Dictionary) -> String: return str(it["id"])),
		["discount", "crowd", "quartz", "floor_slot", "bloodletting", "hour_vial", "credit_hour"])


func test_reset_refills_offer_with_growing_price() -> void:
	assert_eq(_reset_action()["why_disabled"], CounterSystem.WHY_NOTHING_TO_RESET, "polka pelna")
	Run.blood = 1000
	rec = Recorder.new(["counter_reset"])
	var paid: Array[int] = []
	for i in 3:
		assert_true(bool(_buy("quartz")["ok"]))
		var a := _reset_action()
		assert_true(bool(a["enabled"]))
		var b0 := Run.blood
		assert_true(bool(_reset()["ok"]))
		assert_eq(Run.blood, b0 - int(a["cost"]["blood"]), "cena w akcji = cena w kodzie (F9)")
		paid.append(b0 - Run.blood)
		assert_eq(Run.counter.offer, Run.counter.offer_max())
		assert_eq(paid[i], ResolveSystem.round_currency(_b("counter.reset_cost") * pow(_b("counter.reset_growth"), i)))
	assert_gt(paid[1], paid[0])
	assert_eq(int(rec.call(&"of", "counter_reset")[2]["resets"]), 3)


func test_reset_needs_currency() -> void:
	Run.blood = int(_b("counter.quartz_cost"))
	assert_true(bool(_buy("quartz")["ok"]))
	assert_eq(_reset_action()["why_disabled"], CounterSystem.WHY_NO_CURRENCY)
	assert_false(bool(_reset()["ok"]))
