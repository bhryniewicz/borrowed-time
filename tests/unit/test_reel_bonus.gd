extends GutTest
# Maszyna bonusowa automatu (ReelSystem tryb bonus, reels.bonus, zdarzenie reels_bonus_spun).

const BrokenDrum := preload("res://scripts/systems/encounters/broken_drum.gd")

var _events: Array = []


func before_each() -> void:
	DB.balance.override("reels.fuel", "time")  # monety: test_reel_fuel
	DB.balance.override("phase.reels_sand_mult", 1.0)
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	_events = []
	DB.balance.override("phase.clock.runs_in_prep", true)  # zegar leci przed fala (stojacy zegar: test_play_wait)
	GameAPI.start_life({"seed": 100})
	Run.sand_ticks = DB.balance.s_to_ticks(100000.0)


func after_each() -> void:
	for sig: Signal in [EventBus.reels_spun, EventBus.reels_bonus_spun]:
		if sig.is_connected(_on_event):
			sig.disconnect(_on_event)
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _on_event(p: Dictionary) -> void:
	_events.append(p)


func _pull() -> Dictionary:
	return GameAPI.decide({"id": "pull_lever"})


func _lever() -> Dictionary:
	var found := GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == &"pull_lever")
	return found[0] if not found.is_empty() else {}


## Zwykle spiny az do wyzwolenia bonusu (seed staly – deterministycznie).
func _spin_until_bonus() -> Dictionary:
	Rng.set_seed(3)
	for _i in 5000:
		# Ocalony z automatu (linia survivor) blokuje wajche – tu nie testowany (test_reel_survivor.gd)
		Run.reels.survivor_pending = 0
		var r: Dictionary = _pull()["result"]
		if bool(r["bonus_triggered"]):
			Run.reels.survivor_pending = 0
			return r
	return {}


## Worek bonusu z jedna nagroda (beben = samo to pole).
func _only(id: String) -> void:
	var one: Array = []
	for s: Variant in DB.balance.get_value("reels.bonus.symbols", []):
		if str((s as Dictionary)["id"]) == id:
			one.append(s)
	DB.balance.override("reels.bonus.symbols", one)


func _amount(id: String) -> float:
	return float(ReelSystem.bonus_symbol_def(id)["amount"])


func test_only_skull_line_triggers() -> void:
	assert_eq(ReelSystem.bonus_trigger_sym(), "skull")
	var skulls := ["skull", "skull", "skull", "scrap", "blood", "wanted", "soul", "scrap", "blood"]
	var wins := ReelSystem.wins_for(skulls)
	assert_true(ReelSystem.bonus_triggered_by(wins))
	assert_eq(int(ReelSystem.total_of(wins)["blood"]), int(ReelSystem.symbol_def("skull")["amount"]), "linia tez placi")
	# wielka wygrana (2 linie, 3 linie) bez czaszek nie wlacza bonusu
	for g: Array in [["blood", "blood", "blood", "scrap", "blood", "soul", "blood", "scrap", "blood"],
			["blood", "blood", "blood", "soul", "soul", "soul", "scrap", "wanted", "scrap"]]:
		var w := ReelSystem.wins_for(g)
		assert_eq(ReelSystem.tier_of(w), ReelSystem.TIER_HUGE)
		assert_false(ReelSystem.bonus_triggered_by(w))
	DB.balance.override("reels.bonus.spins", 0)
	assert_false(ReelSystem.bonus_triggered_by(wins), "spins 0 = bonus wylaczony")


## Czestosc bonusu = sama linia czaszek; Pieczec (wild) jej nie podbija (cel ok. 4–5%, dokladnie mierzy Analityk).
func test_bonus_rate_near_target() -> void:
	Rng.set_seed(101)
	var n := 20000
	var hit := 0
	var ids := ReelSystem.symbol_ids()
	var ws := ReelSystem.symbol_weights()
	for _i in n:
		var g: Array = []
		for _c in 9:
			g.append(Rng.pick_weighted(ReelSystem.STREAM, ids, ws))
		hit += int(ReelSystem.bonus_triggered_by(ReelSystem.wins_for(g)))
	assert_between(hit / float(n), 0.035, 0.055)


func test_normal_spin_switches_to_bonus_mode() -> void:
	EventBus.reels_spun.connect(_on_event)
	var r := _spin_until_bonus()
	assert_false(r.is_empty(), "bonus nie wyzwolony w 5000 spinach")
	assert_eq(r["mode"], "normal")
	assert_eq(r["bonus_spins"], ReelSystem.bonus_spins_cfg())
	assert_true(bool(_events[-1]["bonus_triggered"]))
	assert_eq(r["trigger_sym"], "skull")
	var snap: Dictionary = Run.snapshot()["reels"]
	assert_eq(snap["mode"], "bonus")
	assert_eq(snap["bonus_spins_left"], ReelSystem.bonus_spins_cfg())
	assert_eq(snap["bonus_symbols"], ["big_blood", "big_souls", "big_sand", "big_scrap", "schematic",
		"survivor", "jackpot"])
	assert_eq(snap["last_bonus"], {})
	assert_true(bool(snap["bonus_drum"]["active"]))
	assert_eq(int(snap["bonus_drum"]["field"]), -1)


func test_bonus_spin_is_free_and_returns_to_normal() -> void:
	_spin_until_bonus()
	var lever := _lever()
	assert_eq(lever["cost"], {})
	assert_true(bool(lever["enabled"]))
	# darmowy nawet bez piasku na zwykly spin
	Run.sand_ticks = DB.balance.s_to_ticks(ReelSystem.cost_sand_s())
	assert_true(bool(_lever()["enabled"]))
	_only("big_blood")
	var sand0 := Run.sand_ticks
	var blood0 := Run.blood
	var r := _pull()
	assert_true(bool(r["ok"]))
	var res: Dictionary = r["result"]
	assert_eq(res["mode"], "bonus")
	assert_eq(Run.sand_ticks, sand0, "spin bonusowy bez kosztu piasku")
	assert_eq(Run.blood - blood0, int(res["total"]["blood"]))
	assert_eq(res["spins_left"], 0)
	assert_eq(Run.snapshot()["reels"]["mode"], "normal")
	var back := _lever()
	assert_eq(back["cost"], {"sand_s": ReelSystem.cost_sand_s()})
	assert_false(bool(back["enabled"]), "zwykly spin znow kosztuje (piasek = koszt)")


## Jeden wielki beben (decyzja autora 24.12.2026): jeden rzut = jedna nagroda, dodana od razu.
func test_one_throw_pays_exactly_one_prize() -> void:
	for id: String in ["big_blood", "big_souls", "big_sand", "big_scrap"]:
		DB.reset_overrides()
		DB.balance.override("phase.reels_sand_mult", 1.0)
		_only(id)
		var before := {"blood": Run.blood, "souls": Run.souls, "scrap": Run.scrap, "sand": Run.sand_ticks}
		var r := Run.reels.spin_bonus()
		assert_eq(r["sym"], id)
		assert_eq((r["prizes"] as Array).size(), 1)
		assert_eq(float(r["amount"]), _amount(id), "kwota z danych, bez mnoznikow")
		var gained := {"blood": Run.blood - before["blood"], "souls": Run.souls - before["souls"],
			"scrap": Run.scrap - before["scrap"],
			"sand": DB.balance.ticks_to_s(Run.sand_ticks - before["sand"])}
		for res: String in gained:
			assert_eq(float(gained[res]), _amount(id) if res == r["res"] else 0.0, "%s: %s" % [id, res])
		assert_false(bool(r["jackpot"]))
		assert_eq(r["big"], r["jackpot"])


func test_drum_fields_match_bag() -> void:
	var fields := ReelSystem.bonus_fields()
	assert_eq(fields.size(), 7, "7 pol wielkiego bebna")
	var chance := {}
	var total := 0.0
	for i in fields.size():
		var f: Dictionary = fields[i]
		assert_eq(int(f["idx"]), i)
		assert_eq(f["sym"], str(DB.balance.get_value("reels.bonus.drum")[i]))
		chance[f["sym"]] = float(chance.get(f["sym"], 0.0)) + float(f["chance"])
		total += float(f["chance"])
	assert_almost_eq(total, 1.0, 0.0001)
	var bag := 0.0
	for id in ReelSystem.bonus_symbol_ids():
		bag += float(ReelSystem.bonus_symbol_def(id)["weight"])
	for id in ReelSystem.bonus_symbol_ids():
		assert_almost_eq(float(chance[id]), float(ReelSystem.bonus_symbol_def(id)["weight"]) / bag, 0.0001, id)
	assert_eq(ReelSystem.validate_bonus(), [])


## Szansa pola na ekranie = szansa w kodzie (10 000 rzutow, ±1,5 pkt).
func test_drum_field_chance_statistics() -> void:
	Rng.set_seed(42)
	Meta.scars = 100000
	var fields := ReelSystem.bonus_fields()
	var hits: Array = []
	hits.resize(fields.size())
	hits.fill(0)
	var weights := fields.map(func(f: Dictionary) -> float: return f["weight"])
	for _i in 10000:
		hits[int(Rng.pick_weighted(ReelSystem.STREAM_BONUS, range(fields.size()), weights))] += 1
	for i in fields.size():
		assert_almost_eq(hits[i] / 10000.0, float(fields[i]["chance"]), 0.015)


func test_validate_bonus_catches_orphans() -> void:
	DB.balance.override("reels.bonus.drum", ["big_blood", "nope"])
	var errs := ReelSystem.validate_bonus()
	assert_true(errs.any(func(e: String) -> bool: return e.contains("'nope'")))
	assert_true(errs.any(func(e: String) -> bool: return e.contains("'jackpot' nie ma pola")))


func test_bonus_started_event_after_trigger() -> void:
	var order: Array = []
	var a := func(_p: Dictionary) -> void: order.append("spun")
	var b := func(p: Dictionary) -> void: order.append(p)
	EventBus.reels_spun.connect(a)
	EventBus.reels_bonus_started.connect(b)
	_spin_until_bonus()
	EventBus.reels_spun.disconnect(a)
	EventBus.reels_bonus_started.disconnect(b)
	assert_eq(order.filter(func(o: Variant) -> bool: return o is Dictionary).size(), 1)
	assert_eq(order[-2], "spun")
	assert_eq(order[-1]["trigger_sym"], "skull")
	assert_eq(int(order[-1]["spins"]), ReelSystem.bonus_spins_cfg())
	assert_eq((order[-1]["fields"] as Array).size(), 7)


func test_schematic_prize_unlocks_and_falls_back() -> void:
	Meta.scars = 100000  # caly Kurs udzialow – wszystkie Maszyny w puli
	_only("schematic")
	var f: Dictionary = ReelSystem.bonus_fields()[0]
	assert_eq(f["res"], "schematic")
	assert_false(bool(f["fallback"]))
	var r := Run.reels.spin_bonus()
	assert_eq(r["res"], "schematic")
	assert_eq((r["ids"] as Array).size(), int(_amount("schematic")))
	assert_eq(r["total"]["schematics"], r["ids"])
	for id: Variant in r["ids"]:
		assert_true(Run.schematics.is_bought(StringName(str(id))))
	# bez kandydatow -> zastepczo zasob z fallback; pole bebna pokazuje go od razu
	var guard := 0
	while not ReelSystem.schematic_candidates().is_empty() and guard < 50:
		Run.reels.spin_bonus()
		guard += 1
	var fb: Dictionary = ReelSystem.bonus_symbol_def("schematic")["fallback"]
	f = ReelSystem.bonus_fields()[0]
	assert_true(bool(f["fallback"]))
	assert_eq(f["res"], str(fb["res"]))
	var blood0 := Run.blood
	var r2 := Run.reels.spin_bonus()
	assert_eq(r2["ids"], [])
	assert_eq(r2["res"], str(fb["res"]))
	assert_eq(int(r2["amount"]), int(fb["amount"]))
	assert_eq(Run.blood - blood0, int(fb["amount"]))


## 21.12.2026: bonus automatu = zrodlo schematu (zakupu brak). Pelna droga gracza: zwykle spiny az do bonusu, spin
## bonusowy wajcha (GameAPI), domyslne wagi z danych – schemat przyznany ze zrodlem reels.
func test_bonus_grants_schematic_through_game_api() -> void:
	Meta.scars = 100000
	var got: Array = []
	var cb := func(p: Dictionary) -> void: got.append(p)
	EventBus.schematic_bought.connect(cb)
	Rng.set_seed(3)
	var pulls := 0
	while got.is_empty() and pulls < 20000:
		Run.reels.survivor_pending = 0  # Ocalony z automatu blokuje wajche – tu nie testowany
		Run.years_sys.visit = ControllerVisit.new()  # wizyta kontrolera tak samo
		assert_true(_pull()["ok"])
		pulls += 1
	EventBus.schematic_bought.disconnect(cb)
	assert_false(got.is_empty(), "bonus przyznal schemat")
	assert_gt(Run.reels.bonus_spin_n, 0, "przez spin bonusowy")
	assert_eq(got[0]["source"], String(ReelSystem.SOURCE_WIN))
	assert_true(Run.schematics.is_bought(StringName(str(got[0]["schematic"]))))
	for a in GameAPI.available_actions():
		assert_ne(a["id"], &"buy_schematic")


func test_bonus_payload_contract_and_snapshot() -> void:
	EventBus.reels_bonus_spun.connect(_on_event)
	_spin_until_bonus()
	var r: Dictionary = _pull()["result"]
	var keys := r.keys()
	keys.sort()
	assert_eq(keys, ["amount", "big", "field", "fields", "grid", "ids", "jackpot", "mode", "prizes", "res",
		"spin_n", "spins_left", "survivor_pending", "survivor_routed", "sym", "total"])
	assert_eq(r["grid"], [r["sym"]])
	assert_eq(r["fields"][int(r["field"])]["sym"], r["sym"])
	var tk := (r["total"] as Dictionary).keys()
	tk.sort()
	assert_eq(tk, ["blood", "sand", "schematics", "scrap", "souls"])
	assert_eq(r["prizes"], [{"sym": r["sym"], "res": r["res"], "amount": r["amount"], "ids": r["ids"]}])
	var drum: Dictionary = Run.snapshot()["reels"]["bonus_drum"]
	assert_eq(int(drum["field"]), int(r["field"]))
	assert_false(bool(drum["active"]))
	assert_eq((drum["fields"] as Array).size(), 7)
	assert_eq(r["spin_n"], 1)
	assert_eq(_events.size(), 1)
	assert_eq(_events[0], r)
	assert_eq(Run.snapshot()["reels"]["last_bonus"], r)
	assert_true(JSON.stringify(Run.snapshot()["reels"]).length() > 0)


func test_bonus_stream_separate_and_deterministic() -> void:
	Rng.set_seed(9)
	var before := Rng.state()["streams"] as Dictionary
	var a: int = Run.reels.spin_bonus()["field"]
	var after := Rng.state()["streams"] as Dictionary
	for k: Variant in before:
		if str(k) == "reels_bonus":
			continue
		assert_eq(after[k], before[k], "strumien %s przesuniety" % k)
	Rng.set_seed(9)
	assert_eq(Run.reels.spin_bonus()["field"], a)


func test_bonus_mode_survives_save() -> void:
	_spin_until_bonus()
	var d := Save.run_to_dict()
	var old := Run.reels
	# apply_run_dict tworzy zycie od nowa (Run.start -> nowy ReelSystem w trybie normal) i wczytuje pola
	assert_eq(Save.apply_run_dict(d), "")
	assert_ne(Run.reels, old)
	assert_eq(Run.reels.mode, "bonus")
	assert_eq(Run.reels.bonus_spins_left, ReelSystem.bonus_spins_cfg())


func test_bonus_mode_costs_time() -> void:
	DB.balance.override("reels.bonus.spins", 2)
	_only("big_blood")  # bez nagrody w piasku
	_spin_until_bonus()
	for left: int in [1, 0]:
		assert_eq(Run.reels.mode, "bonus")
		assert_false(Hourglass.is_paused(), "bonus nie zatrzymuje piasku (decyzja autora 23.12.2026)")
		var s := Hourglass.sand_ticks
		GameAPI.advance(40)
		assert_eq(Hourglass.sand_ticks, s - 40)
		assert_true(bool(_pull()["ok"]))
		assert_eq(Run.reels.bonus_spins_left, left)
	assert_eq(Run.reels.mode, "normal")
	assert_false(Hourglass.is_paused())


func test_loaded_bonus_does_not_pause() -> void:
	_spin_until_bonus()
	assert_eq(Save.apply_run_dict(Save.run_to_dict()), "")
	assert_eq(Run.reels.mode, "bonus")
	assert_false(Hourglass.is_paused())


# --- Ocalony na wielkim bebnie (decyzja autora 29.12.2026): jeden symbol = linia 3× zwyklego automatu ---

func _picks() -> Array:
	return GameAPI.available_actions().filter(
		func(a: Dictionary) -> bool: return a["id"] == ReelSystem.ACTION_SURVIVOR_PICK)


## Rzut bonusu przez GameAPI, w ktorym wypada tylko Ocalony.
func _survivor_throw() -> Dictionary:
	DB.balance.override("helpers.enabled", true)
	DB.balance.override("helpers.require_free_machine", false)
	DB.balance.override("reels.survivor.targets", ["executioner", "confessor", "alembic"])
	_spin_until_bonus()
	_only("survivor")
	return _pull()["result"]


func test_bonus_survivor_same_as_line_of_three() -> void:
	EventBus.reels_bonus_spun.connect(_on_event)
	assert_eq(_amount("survivor"), float(ReelSystem.symbol_def("survivor")["amount"]), "tyle samo co linia 3×")
	var r := _survivor_throw()
	assert_eq(r["res"], "survivor")
	assert_eq(r["sym"], "survivor")
	assert_eq(r["total"], {"blood": 0, "souls": 0, "scrap": 0, "sand": 0, "schematics": []}, "bez waluty")
	assert_eq(int(r["survivor_pending"]), 1)
	assert_eq(r["survivor_routed"], [])
	assert_false(bool(r["jackpot"]))
	assert_eq(int(_events[-1]["survivor_pending"]), 1)
	assert_eq(Run.reels.mode, "normal")
	assert_eq(_lever()["why_disabled"], ReelSystem.WHY_SURVIVOR_PENDING)
	assert_eq(_picks().map(func(a: Dictionary) -> String: return a["params"]["target"]), ReelSystem.survivor_targets())
	var n0: int = Run.helpers.list.size()
	assert_true(bool(GameAPI.decide({"id": "reels_survivor_pick", "params": {"target": "executioner"}})["ok"]))
	assert_eq(Run.helpers.list.size(), n0 + 1)
	assert_eq(Run.reels.survivor_pending, 0)
	assert_true(bool(_lever()["enabled"]))


func test_bonus_survivor_adds_to_waiting_and_waits_for_last_spin() -> void:
	DB.balance.override("helpers.enabled", true)
	DB.balance.override("helpers.require_free_machine", false)
	DB.balance.override("reels.bonus.spins", 2)
	_spin_until_bonus()
	_only("survivor")
	Run.reels.survivor_pending = 1  # linia Ocalonych w spinie, ktory wlaczyl bonus
	assert_eq(int(_pull()["result"]["survivor_pending"]), 2)
	for a: Dictionary in _picks():
		assert_eq(a["why_disabled"], ReelSystem.WHY_BONUS_FIRST)
	assert_eq(int(_pull()["result"]["survivor_pending"]), 3)
	assert_true(_picks().any(func(a: Dictionary) -> bool: return a["enabled"]))


func test_bonus_survivor_without_options_becomes_souls() -> void:
	DB.balance.override("helpers.enabled", true)
	DB.balance.override("helpers.slots_block", true)
	DB.balance.override("reels.survivor.targets", ["executioner", "confessor", "alembic"])
	while Run.helpers.can_add():
		Run.helpers.add(&"executioner", HelperSystem.ORIGIN_HIRE)
	Run.survivors.cauldrons.clear()
	_only("survivor")
	var souls0 := Run.souls
	var r := Run.reels.spin_bonus()
	assert_eq(r["survivor_routed"], [ReelSystem.ROUTE_SOULS])
	assert_eq(int(r["survivor_pending"]), 0)
	assert_eq(Run.souls - souls0, ReelSystem.survivor_souls_value())


func test_bonus_survivor_survives_save() -> void:
	_survivor_throw()
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_eq(Save.apply_run_dict(d), "")
	assert_eq(Run.reels.mode, "normal")
	assert_eq(Run.reels.survivor_pending, 1)
	assert_eq(Run.reels.last_bonus["sym"], "survivor")
	assert_false(_picks().is_empty())


## Same czaszki: zepsute krecenie nie uruchamia bonusu, nastepne juz tak (autor 31.12.2026).
func test_dud_spin_never_starts_the_bonus() -> void:
	DB.balance.override("reels.symbols", [{"id": "skull", "weight": 1, "res": "blood", "amount": 6, "grade": 2}])
	Run.reels.dud_next = true
	assert_true(BrokenDrum.spoils_next_pull())
	var blood := Run.blood
	var r: Dictionary = _pull()["result"]
	assert_eq([r["dud"], r["bonus_triggered"], Run.reels.mode, Run.reels.bonus_spins_left, Run.blood],
		[true, false, ReelSystem.MODE_NORMAL, 0, blood])
	assert_false(Run.reels.dud_next)
	r = _pull()["result"]
	assert_eq([r["dud"], r["bonus_triggered"], Run.reels.mode], [false, true, ReelSystem.MODE_BONUS])


## Darmowe krecenia – beben bonusowy i moc klasy – placa normalnie, a zepsuty beben czeka dalej na platne.
func test_dud_spares_free_spins() -> void:
	DB.balance.override("reels.symbols", [{"id": "blood", "weight": 1, "res": "blood", "amount": 50, "grade": 1}])
	_only("big_blood")
	Run.reels.dud_next = true
	Run.reels.mode = ReelSystem.MODE_BONUS
	Run.reels.bonus_spins_left = 1
	Run.blood = 0
	assert_false(BrokenDrum.spoils_next_pull(), "wajcha bez X")
	_pull()
	assert_eq(float(Run.blood), _amount("big_blood"))
	assert_true(BrokenDrum.spoils_next_pull(), "czeka na platne")
	Run.reels.class_power.armed = ReelClassPower.FX_FREE_SPIN
	assert_false(BrokenDrum.spoils_next_pull())
	var before := Run.blood
	assert_false(_pull()["result"]["dud"])
	assert_gt(Run.blood, before)
	assert_true(Run.reels.dud_next)
	assert_true(_pull()["result"]["dud"])
	assert_false(Run.reels.dud_next)
