extends GutTest
# Maszyna bonusowa automatu (ReelSystem tryb bonus, reels.bonus, zdarzenie reels_bonus_spun).

var _events: Array = []


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	TutorialSystem.mark_all_seen()
	_events = []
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


## Worek bonusu z jedna nagroda (cala siatka = ta nagroda).
func _only(id: String) -> void:
	var one: Array = []
	for s: Variant in DB.balance.get_value("reels.bonus.symbols", []):
		if str((s as Dictionary)["id"]) == id:
			one.append(s)
	DB.balance.override("reels.bonus.symbols", one)


func _amount(id: String) -> float:
	return float(ReelSystem.bonus_symbol_def(id)["amount"])


func test_default_trigger_is_huge_win_not_skull_line() -> void:
	assert_eq(ReelSystem.bonus_trigger_tier(), ReelSystem.TIER_HUGE)
	assert_eq(ReelSystem.bonus_trigger_sym(), "", "linia czaszek domyslnie wylaczona")
	# sama linia czaszek (tier 1) nie wlacza bonusu, ale placi swoje
	var skulls := ["skull", "skull", "skull", "key", "blood", "crown", "soul", "key", "blood"]
	var wins := ReelSystem.wins_for(skulls)
	assert_eq(ReelSystem.tier_of(wins), ReelSystem.TIER_SMALL)
	assert_false(ReelSystem.bonus_triggered_by(wins))
	assert_eq(int(ReelSystem.total_of(wins)["blood"]), int(ReelSystem.symbol_def("skull")["amount"]))
	# 3 linie (wiersz 0, przekatne przez srodek) = tier 3 -> bonus
	var huge := ["blood", "blood", "blood", "key", "blood", "soul", "blood", "key", "blood"]
	var hw := ReelSystem.wins_for(huge)
	assert_eq(ReelSystem.tier_of(hw), ReelSystem.TIER_HUGE)
	assert_true(ReelSystem.bonus_triggered_by(hw))
	assert_true(ReelSystem.bonus_triggered_by(hw, ReelSystem.TIER_HUGE))
	assert_false(ReelSystem.bonus_triggered_by(hw, ReelSystem.TIER_BIG), "jawny tier ma pierwszenstwo")
	# 2 linie naraz (prog reels.tier_huge_lines) = tier 3 -> bonus
	var two := ["blood", "blood", "blood", "soul", "soul", "soul", "key", "crown", "key"]
	var tw := ReelSystem.wins_for(two)
	assert_eq(tw.size(), 2)
	assert_eq(ReelSystem.tier_of(tw), ReelSystem.TIER_HUGE)
	assert_true(ReelSystem.bonus_triggered_by(tw))
	# tier 2 (korona) nie wystarcza
	var crowns := ["crown", "crown", "crown", "key", "skull", "skull", "soul", "key", "blood"]
	assert_false(ReelSystem.bonus_triggered_by(ReelSystem.wins_for(crowns)))
	DB.balance.override("reels.bonus.spins", 0)
	assert_false(ReelSystem.bonus_triggered_by(hw), "spins 0 = bonus wylaczony")


func test_sym_line_trigger_option() -> void:
	DB.balance.override("reels.bonus.triggers.sym_line", "skull")
	DB.balance.override("reels.bonus.triggers.tier_min", 0)
	var skulls := ["skull", "skull", "skull", "key", "blood", "crown", "soul", "key", "blood"]
	assert_true(ReelSystem.bonus_triggered_by(ReelSystem.wins_for(skulls)))
	var huge := ["blood", "blood", "blood", "key", "blood", "soul", "blood", "key", "blood"]
	assert_false(ReelSystem.bonus_triggered_by(ReelSystem.wins_for(huge)), "tier_min 0 = poziom wylaczony")
	# oba wyzwalacze naraz
	DB.balance.override("reels.bonus.triggers.tier_min", ReelSystem.TIER_HUGE)
	assert_true(ReelSystem.bonus_triggered_by(ReelSystem.wins_for(skulls)))
	assert_true(ReelSystem.bonus_triggered_by(ReelSystem.wins_for(huge)))


func test_normal_spin_switches_to_bonus_mode() -> void:
	EventBus.reels_spun.connect(_on_event)
	var r := _spin_until_bonus()
	assert_false(r.is_empty(), "bonus nie wyzwolony w 5000 spinach")
	assert_eq(r["mode"], "normal")
	assert_eq(r["bonus_spins"], ReelSystem.bonus_spins_cfg())
	assert_true(bool(_events[-1]["bonus_triggered"]))
	assert_gte(int(r["tier"]), ReelSystem.bonus_trigger_tier(), "bonus z wielkiej wygranej")
	var snap: Dictionary = Run.snapshot()["reels"]
	assert_eq(snap["mode"], "bonus")
	assert_eq(snap["bonus_spins_left"], ReelSystem.bonus_spins_cfg())
	assert_eq(snap["bonus_symbols"], ["big_blood", "big_souls", "big_sand", "schematic", "jackpot"])
	assert_eq(snap["last_bonus"], {})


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


func test_each_reel_pays_own_prize() -> void:
	var g := ["big_blood", "big_souls", "big_sand"]
	assert_false(ReelSystem.bonus_is_triple(g))
	var prizes := ReelSystem.bonus_prizes_for(g)
	assert_eq(prizes.size(), 3, "kazdy beben placi")
	var syms: Array = []
	for i in prizes.size():
		var p: Dictionary = prizes[i]
		syms.append(p["sym"])
		assert_eq(int(p["reel"]), i)
		assert_eq(p["cells"], [i])
		assert_eq(float(p["mult"]), 1.0)
		assert_false(p.has("line"))
	assert_eq(syms, g)
	assert_eq(prizes[0]["res"], "blood")
	assert_eq(int(prizes[0]["amount"]), int(_amount("big_blood")))
	assert_eq(float(prizes[2]["amount"]), _amount("big_sand"))


func test_two_same_is_not_triple() -> void:
	var prizes := ReelSystem.bonus_prizes_for(["big_souls", "big_souls", "big_blood"])
	assert_false(ReelSystem.bonus_is_triple(["big_souls", "big_souls", "big_blood"]))
	for p: Variant in prizes:
		assert_eq(float((p as Dictionary)["mult"]), 1.0)


func test_triple_multiplier() -> void:
	var g := ["big_souls", "big_souls", "big_souls"]
	assert_true(ReelSystem.bonus_is_triple(g))
	var prizes := ReelSystem.bonus_prizes_for(g)
	assert_eq(prizes.size(), 3)
	var mult := float(DB.balance.get_value("reels.bonus.line_mult", 0))
	assert_gt(mult, 1.0)
	for p: Variant in prizes:
		assert_eq(float((p as Dictionary)["mult"]), mult)
		assert_eq(int((p as Dictionary)["amount"]), roundi(_amount("big_souls") * mult))


func test_jackpot_biggest_payout() -> void:
	EventBus.reels_bonus_spun.connect(_on_event)
	_only("jackpot")
	var blood0 := Run.blood
	var r := Run.reels.spin_bonus()
	assert_true(bool(r["jackpot"]))
	assert_true(bool(r["triple"]))
	var jm := ReelSystem.bonus_line_mult("jackpot")
	assert_gt(jm, float(DB.balance.get_value("reels.bonus.line_mult", 0)))
	var expect := roundi(_amount("jackpot") * jm) * ReelSystem.bonus_reel_count()
	assert_eq(int(r["total"]["blood"]), expect)
	assert_eq(Run.blood - blood0, expect)
	# najwieksza mozliwa wyplata Krwi: trojka innej nagrody krwawej daje mniej
	DB.reset_overrides()
	_only("big_blood")
	var other := Run.reels.spin_bonus()
	assert_true(bool(other["triple"]))
	assert_false(bool(other["jackpot"]))
	assert_lt(int(other["total"]["blood"]), expect)


func test_schematic_prize_unlocks_and_falls_back() -> void:
	_only("schematic")
	var r := Run.reels.spin_bonus()
	var ids: Array = r["total"]["schematics"]
	assert_gt(ids.size(), 0)
	for id: Variant in ids:
		assert_true(Run.schematics.is_bought(StringName(str(id))))
	# bez kandydatow -> zastepczo zasob z fallback
	var guard := 0
	while not ReelSystem.schematic_candidates().is_empty() and guard < 50:
		Run.reels.spin_bonus()
		guard += 1
	var fb: Dictionary = ReelSystem.bonus_symbol_def("schematic")["fallback"]
	var r2 := Run.reels.spin_bonus()
	assert_eq(r2["total"]["schematics"], [])
	for p: Variant in r2["prizes"]:
		assert_eq((p as Dictionary)["res"], str(fb["res"]))
		assert_eq((p as Dictionary)["ids"], [])
	assert_eq(int(r2["prizes"][0]["amount"]), roundi(float(fb["amount"]) * float(r2["prizes"][0]["mult"])))
	# bez trojki fallback × 1
	var p1 := ReelSystem.bonus_prizes_for(["schematic", "big_blood", "big_souls"])
	ReelSystem._resolve_schematics(p1)
	assert_eq(int(p1[0]["amount"]), int(fb["amount"]))


## 21.12.2026: bonus automatu = zrodlo schematu (zakupu brak). Pelna droga gracza: zwykle spiny az do bonusu, spin
## bonusowy wajcha (GameAPI), domyslne wagi z danych – schemat przyznany ze zrodlem reels.
func test_bonus_grants_schematic_through_game_api() -> void:
	var got: Array = []
	var cb := func(p: Dictionary) -> void: got.append(p)
	EventBus.schematic_bought.connect(cb)
	Rng.set_seed(3)
	var pulls := 0
	while got.is_empty() and pulls < 20000:
		Run.reels.survivor_pending = 0  # Ocalony z automatu blokuje wajche – tu nie testowany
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
	assert_eq(keys, ["big", "grid", "jackpot", "mode", "prizes", "spin_n", "spins_left", "total", "triple"])
	assert_eq((r["grid"] as Array).size(), 3)
	assert_eq(Run.snapshot()["reels"]["bonus_symbols"].size(), ReelSystem.bonus_symbol_ids().size())
	for s: Variant in r["grid"]:
		assert_true(ReelSystem.bonus_symbol_ids().has(str(s)))
	var tk := (r["total"] as Dictionary).keys()
	tk.sort()
	assert_eq(tk, ["blood", "sand", "schematics", "souls"])
	assert_eq((r["prizes"] as Array).size(), 3, "kazdy beben placi")
	for p: Variant in r["prizes"]:
		var pk := (p as Dictionary).keys()
		pk.sort()
		assert_eq(pk, ["amount", "cells", "ids", "mult", "reel", "res", "sym"])
		assert_true(["blood", "souls", "sand", "schematic"].has((p as Dictionary)["res"]))
	assert_eq(r["spin_n"], 1)
	assert_eq(_events.size(), 1)
	assert_eq(_events[0], r)
	assert_eq(Run.snapshot()["reels"]["last_bonus"], r)
	assert_true(JSON.stringify(Run.snapshot()["reels"]).length() > 0)


func test_bonus_stream_separate_and_deterministic() -> void:
	Rng.set_seed(9)
	var before := Rng.state()["streams"] as Dictionary
	var a: Array = Run.reels.spin_bonus()["grid"]
	var after := Rng.state()["streams"] as Dictionary
	for k: Variant in before:
		if str(k) == "reels_bonus":
			continue
		assert_eq(after[k], before[k], "strumien %s przesuniety" % k)
	Rng.set_seed(9)
	assert_eq(Run.reels.spin_bonus()["grid"], a)


func test_bonus_mode_survives_save() -> void:
	_spin_until_bonus()
	var d := Save.run_to_dict()
	var old := Run.reels
	# apply_run_dict tworzy zycie od nowa (Run.start -> nowy ReelSystem w trybie normal) i wczytuje pola
	assert_eq(Save.apply_run_dict(d), "")
	assert_ne(Run.reels, old)
	assert_eq(Run.reels.mode, "bonus")
	assert_eq(Run.reels.bonus_spins_left, ReelSystem.bonus_spins_cfg())


func test_bonus_mode_pauses_sand_in_logic() -> void:
	DB.balance.override("reels.bonus.spins", 2)
	assert_false(Hourglass.is_paused())
	_spin_until_bonus()
	assert_true(Hourglass.is_paused_by(Hourglass.PAUSE_REELS_BONUS), "wejscie w bonus – pauza logiki")
	var s := Hourglass.sand_ticks
	GameAPI.advance(40)
	assert_eq(Hourglass.sand_ticks, s, "headless: piasek stoi w bonusie")
	assert_true(bool(_pull()["ok"]))
	assert_eq(int(Hourglass._pauses.get(Hourglass.PAUSE_REELS_BONUS, 0)), 1, "kolejny spin – bez podwojenia")
	assert_true(bool(_pull()["ok"]))
	assert_eq(Run.reels.mode, "normal")
	assert_false(Hourglass.is_paused_by(Hourglass.PAUSE_REELS_BONUS), "wyjscie z bonusu zdejmuje pauze")
	assert_false(Hourglass.is_paused())


func test_bonus_pause_survives_save_once_and_released_on_death() -> void:
	_spin_until_bonus()
	var d := Save.run_to_dict()
	var st: Dictionary = JSON.to_native(d["state"])
	var pz: Dictionary = (st["hourglass"] as Dictionary).get("_pauses", {})
	assert_false(pz.has(Hourglass.PAUSE_REELS_BONUS) or pz.has(String(Hourglass.PAUSE_REELS_BONUS)), "nie w zapisie")
	assert_true(Hourglass.is_paused_by(Hourglass.PAUSE_REELS_BONUS))
	assert_eq(Save.apply_run_dict(d), "")
	assert_eq(int(Hourglass._pauses.get(Hourglass.PAUSE_REELS_BONUS, 0)), 1, "po wczytaniu raz, ze stanu")
	GameAPI.end_life(&"test")
	assert_false(Hourglass.is_paused_by(Hourglass.PAUSE_REELS_BONUS), "brak wycieku po smierci")
