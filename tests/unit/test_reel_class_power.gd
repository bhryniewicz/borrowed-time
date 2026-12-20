extends GutTest
# Moc klasy na automacie (ReelClassPower; akcja reels_class_power; snapshot reels.class_power;
# zdarzenia reels_class_power_charged / _used / _resolved).

const BAG_DUD := [{"id": "dud", "weight": 1}]
const BAG_BLOOD := [{"id": "blood", "weight": 1, "res": "blood", "amount": 6, "grade": 1}]
const BAG_SOUL := [{"id": "soul", "weight": 1, "res": "souls", "amount": 6, "grade": 1}]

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
	DB.balance.override("reels.bonus.spins", 0)
	for sig: StringName in [&"reels_class_power_charged", &"reels_class_power_used", &"reels_class_power_resolved"]:
		EventBus.connect(sig, _on_event.bind(sig))


func after_each() -> void:
	for sig: StringName in [&"reels_class_power_charged", &"reels_class_power_used", &"reels_class_power_resolved"]:
		for c: Dictionary in EventBus.get_signal_connection_list(sig):
			if (c["callable"] as Callable).get_object() == self:
				EventBus.disconnect(sig, c["callable"])
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _on_event(p: Dictionary, sig: StringName) -> void:
	_events.append({"e": sig, "p": p})


func _as(character: String) -> void:
	Run.character = StringName(character)


func _bag(bag: Array) -> void:
	DB.balance.override("reels.symbols", bag)


func _pull() -> Dictionary:
	return GameAPI.decide({"id": "pull_lever"})


func _cp() -> Dictionary:
	return Run.snapshot()["reels"]["class_power"]


func _power_actions() -> Array:
	return GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == &"reels_class_power")


func _use(params: Dictionary = {}) -> Dictionary:
	return GameAPI.decide({"id": "reels_class_power", "params": params})


func _events_of(sig: StringName) -> Array:
	return _events.filter(func(x: Dictionary) -> bool: return x["e"] == sig).map(
		func(x: Dictionary) -> Dictionary: return x["p"])


func _fill(n: int) -> void:
	for _i in n:
		assert_true(bool(_pull()["ok"]))


# --- ladowanie ------------------------------------------------------------------------------------------------

func test_snapshot_shape_and_max_from_data() -> void:
	var cp := _cp()
	for k in ["id", "charge", "max", "ready", "armed", "needs_target"]:
		assert_true(cp.has(k), "brak pola %s" % k)
	assert_eq(cp["id"], "condemned")
	assert_eq(int(cp["max"]), int(DB.balance.get_value("reels.class_power.condemned.max", 0)))
	assert_eq(int(cp["charge"]), 0)
	assert_false(bool(cp["ready"]))
	assert_eq(cp["armed"], "")
	_as("clockmaker")
	assert_eq(int(_cp()["max"]), int(DB.balance.get_value("reels.class_power.clockmaker.max", 0)))
	assert_true(bool(_cp()["needs_target"]))


func test_condemned_charges_on_empty_spin_only() -> void:
	_bag(BAG_BLOOD)
	_pull()
	assert_eq(int(_cp()["charge"]), 0, "wygrana nie laduje Skazanca")
	_bag(BAG_DUD)
	_pull()
	assert_eq(int(_cp()["charge"]), 1)
	var ch := _events_of(&"reels_class_power_charged")
	assert_eq(ch.size(), 1)
	assert_eq(ch[0], {"id": "condemned", "charge": 1, "max": 5, "ready": false})


func test_butcher_charges_per_blood_line_and_caps_at_max() -> void:
	_as("butcher")
	_bag(BAG_SOUL)
	_pull()
	assert_eq(int(_cp()["charge"]), 0)
	_bag(BAG_BLOOD)
	_pull()  # 8 linii Krwi (3 poziome, 2 ukosne, 3 pionowe)
	var mx := int(DB.balance.get_value("reels.class_power.butcher.max", 0))
	assert_eq(int(_cp()["charge"]), mini(5, mx))
	_pull()
	assert_eq(int(_cp()["charge"]), mx, "nie ponad max")
	assert_true(bool(_cp()["ready"]))


func test_penitent_charges_per_souls_line() -> void:
	_as("penitent")
	DB.balance.override("reels.class_power.penitent.max", 20)
	_bag(BAG_BLOOD)
	_pull()
	assert_eq(int(_cp()["charge"]), 0)
	_bag(BAG_SOUL)
	_pull()
	assert_eq(int(_cp()["charge"]), ReelSystem.line_defs().size(), "ladunek za kazda linie Dusz, takze pionowa")


func test_clockmaker_charges_every_spin() -> void:
	_as("clockmaker")
	_bag(BAG_DUD)
	_fill(3)
	assert_eq(int(_cp()["charge"]), 3)


func test_gambler_charges_on_win_spin() -> void:
	_as("gambler")
	_bag(BAG_DUD)
	_pull()
	assert_eq(int(_cp()["charge"]), 0)
	_bag(BAG_BLOOD)
	_pull()
	assert_eq(int(_cp()["charge"]), 1, "jeden spin z wygrana = +1 (nie za linie)")


func test_bonus_spins_do_not_charge() -> void:
	_as("clockmaker")
	DB.balance.override("reels.bonus.spins", 2)
	DB.balance.override("reels.bonus.triggers.tier_min", 0)
	DB.balance.override("reels.bonus.triggers.sym_line", "blood")
	_bag(BAG_BLOOD)
	_pull()  # wyzwala bonus
	assert_eq(Run.reels.mode, ReelSystem.MODE_BONUS)
	var c := int(_cp()["charge"])
	_pull()
	_pull()
	assert_eq(Run.reels.mode, ReelSystem.MODE_NORMAL)
	assert_eq(int(_cp()["charge"]), c, "spiny bonusu nie laduja")


# --- blokady ----------------------------------------------------------------------------------------------------

func test_not_charged_blocks_and_decide_rejects() -> void:
	var a := _power_actions()
	assert_eq(a.size(), 1)
	assert_false(bool(a[0]["enabled"]))
	assert_eq(a[0]["why_disabled"], &"not_charged")
	assert_eq(a[0]["label_key"], "ACTION_REELS_CLASS_POWER")
	assert_eq(_use()["reason"], "not_available")


func test_bonus_mode_blocks() -> void:
	_bag(BAG_DUD)
	_fill(5)
	Run.reels.mode = ReelSystem.MODE_BONUS
	Run.reels.bonus_spins_left = 1
	assert_eq(_power_actions()[0]["why_disabled"], &"reels_bonus")


func test_survivor_pending_blocks() -> void:
	_bag(BAG_DUD)
	_fill(5)
	Run.reels.survivor_pending = 1
	assert_eq(_power_actions()[0]["why_disabled"], &"reels_busy")


func test_no_character() -> void:
	_as("nobody")
	var cp := _cp()
	assert_eq(cp["id"], "")
	assert_false(bool(cp["ready"]))
	assert_eq(_power_actions()[0]["why_disabled"], &"no_character")
	_bag(BAG_DUD)
	_pull()
	assert_eq(int(Run.reels.class_power.charge), 0)


func test_gambler_needs_last_win() -> void:
	_as("gambler")
	_bag(BAG_BLOOD)
	_fill(5)
	_bag(BAG_DUD)
	_pull()
	assert_true(bool(_cp()["ready"]))
	assert_eq(_power_actions()[0]["why_disabled"], &"no_last_win")


# --- efekty -----------------------------------------------------------------------------------------------------

func test_condemned_free_spin() -> void:
	_bag(BAG_DUD)
	_fill(5)
	assert_true(bool(_cp()["ready"]))
	var r := _use()
	assert_true(bool(r["ok"]))
	assert_eq(_cp()["armed"], "free_spin")
	assert_eq(int(_cp()["charge"]), 0)
	var pl: Array = GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == &"pull_lever")
	assert_eq(pl[0]["cost"], {}, "uzbrojony darmowy spin – koszt 0")
	var before := Run.sand_ticks
	var s := _pull()["result"] as Dictionary
	assert_eq(Run.sand_ticks, before, "spin bez kosztu")
	assert_eq(s["class_power"]["effect"], "free_spin")
	assert_eq(_cp()["armed"], "")
	assert_eq(int(_cp()["charge"]), 0, "spin rozliczajacy efekt nie laduje")
	var res := _events_of(&"reels_class_power_resolved")
	assert_eq(res.size(), 1)
	assert_eq(res[0]["effect"], "free_spin")


func test_butcher_blood_x2_adds() -> void:
	_as("butcher")
	_bag(BAG_BLOOD)
	_pull()
	assert_true(bool(_cp()["ready"]))
	_use()
	assert_eq(_cp()["armed"], "blood_x2")
	var b0 := Run.blood
	var s := _pull()["result"] as Dictionary
	var base := ReelSystem.line_defs().size() * 6
	var mult := float(DB.balance.get_value("reels.class_power.butcher.blood_mult", 1.0))
	var extra := roundi(base * (mult - 1.0))
	assert_eq(int(s["total"]["blood"]), base + extra)
	assert_eq(s["class_power"]["extra"], {"blood": extra})
	assert_eq(Run.blood - b0, base + extra)


func test_penitent_refund_on_empty_spin_only() -> void:
	_as("penitent")
	_bag(BAG_SOUL)
	_pull()
	_use()
	assert_eq(_cp()["armed"], "refund")
	_bag(BAG_DUD)
	var before := Run.sand_ticks
	var s := _pull()["result"] as Dictionary
	assert_eq(Run.sand_ticks, before, "koszt zwrocony")
	assert_eq(float(s["class_power"]["refunded"]["sand"]), ReelSystem.cost_sand_s())
	# z wygrana – bez zwrotu
	_bag(BAG_SOUL)
	_pull()
	_use()
	var before2 := Run.sand_ticks
	var s2 := _pull()["result"] as Dictionary
	assert_eq(float(s2["class_power"]["refunded"]["sand"]), 0.0)
	assert_eq(Run.sand_ticks, before2 - DB.balance.s_to_ticks(ReelSystem.cost_sand_s()))


func test_clockmaker_respin_pays_only_gain() -> void:
	_as("clockmaker")
	_bag(BAG_BLOOD)
	_fill(8)
	var a := _power_actions()
	assert_eq(a.size(), ReelSystem.cols(), "akcja na kazda kolumne")
	assert_eq(_use()["reason"], "not_available", "Zegarmistrz wymaga {reel}")
	# gorszy wynik: kolumna z workiem bez wygranej – nic nie zabiera
	_bag(BAG_DUD)
	var b0 := Run.blood
	var r := _use({"reel": 1})
	assert_true(bool(r["ok"]))
	var res: Dictionary = r["result"]["result"]
	assert_true(bool(res["respin"]))
	assert_eq(int(res["respin_reel"]), 1)
	assert_eq(res["grid"][1], "dud")
	assert_eq(res["grid"][0], "blood", "pozostale kolumny stoja")
	assert_eq(res["total"], {"blood": 0, "souls": 0, "sand": 0})
	assert_eq(Run.blood, b0, "gorszy wynik nic nie zabiera")
	assert_eq(int(_cp()["charge"]), 0)
	assert_eq(_events_of(&"reels_class_power_resolved")[0]["effect"], "respin")


func test_clockmaker_respin_pays_difference() -> void:
	_as("clockmaker")
	_bag(BAG_DUD)
	_fill(8)
	_bag(BAG_BLOOD)
	Run.reels.grid = ["blood", "dud", "blood", "blood", "dud", "blood", "blood", "dud", "blood"] as Array[String]
	Run.reels.last_wins = ReelSystem.wins_for(Run.reels.grid)
	Run.reels.last_total = ReelSystem.total_of(Run.reels.last_wins)
	var b0 := Run.blood
	var r := _use({"reel": 1})
	var res: Dictionary = r["result"]["result"]
	# przed respinem placily 2 pionowe (kolumny 0 i 2), po – wszystkie linie; wyplata = roznica
	var gain := (ReelSystem.line_defs().size() - 2) * 6
	assert_eq(int(res["total"]["blood"]), gain)
	assert_eq(Run.blood - b0, gain)


func test_clockmaker_unavailable_after_bonus() -> void:
	_as("clockmaker")
	_bag(BAG_DUD)
	_fill(8)
	Run.reels.class_power.on_bonus_spin()
	assert_eq(_power_actions()[0]["why_disabled"], &"no_last_spin")


func test_gambler_va_banque_win() -> void:
	_as("gambler")
	DB.balance.override("reels.class_power.gambler.chance", 1.0)
	_bag(BAG_BLOOD)
	_fill(5)
	var pv: Dictionary = _power_actions()[0]["preview"]
	assert_eq(float(pv["chance"]), 1.0)
	var win := ReelSystem.line_defs().size() * 6
	assert_eq(int(pv["win"]["blood"]), win)
	var b0 := Run.blood
	var r := _use()
	assert_true(bool(r["ok"]))
	assert_true(bool(r["result"]["result"]["won"]))
	assert_eq(Run.blood - b0, win)
	var res := _events_of(&"reels_class_power_resolved")
	assert_eq(res[0]["result"]["amounts"]["blood"], win)


func test_gambler_va_banque_lose_not_below_zero() -> void:
	_as("gambler")
	DB.balance.override("reels.class_power.gambler.chance", 0.0)
	_bag(BAG_BLOOD)
	_fill(5)
	Run.spend(&"blood", Run.blood - 10, &"test")
	assert_eq(int(_power_actions()[0]["preview"]["lose"]["blood"]), 10)
	var r := _use()
	assert_false(bool(r["result"]["result"]["won"]))
	assert_eq(int(r["result"]["result"]["amounts"]["blood"]), 10)
	assert_eq(Run.blood, 0)


func test_gambler_chance_matches_data() -> void:
	_as("gambler")
	var p := float(DB.balance.get_value("reels.class_power.gambler.chance", 0.0))
	Rng.set_seed(42)
	var hits := 0
	for _i in 10000:
		if Rng.roll(ReelSystem.STREAM, ReelClassPower.chance()):
			hits += 1
	assert_almost_eq(hits / 10000.0, p, 0.015)


# --- zapis --------------------------------------------------------------------------------------------------------

func test_save_round_trip() -> void:
	_as("butcher")
	_bag(BAG_BLOOD)
	_pull()
	_use()
	var codec := SaveCodec.new(Save.run_roots())
	var enc := codec.encode_fields(Run.reels)
	var fresh := ReelSystem.new()
	var codec2 := SaveCodec.new({})
	codec2.decode_fields(fresh, enc)
	assert_eq(fresh.class_power.armed, "blood_x2")
	assert_eq(fresh.class_power.charge, 0)
	Run.reels.class_power.armed = ""
	Run.reels.class_power.charge = 3
	var fresh2 := ReelSystem.new()
	SaveCodec.new({}).decode_fields(fresh2, SaveCodec.new(Save.run_roots()).encode_fields(Run.reels))
	assert_eq(fresh2.class_power.charge, 3)


func test_new_life_resets() -> void:
	_bag(BAG_DUD)
	_fill(2)
	GameAPI.end_life(&"test")
	GameAPI.start_life({"seed": 101})
	assert_eq(int(_cp()["charge"]), 0)
	assert_eq(_cp()["armed"], "")


func test_fuzz_all_characters_reels_actions_only() -> void:
	DB.balance.override("reels.bonus.spins", 3)
	for ch in ["condemned", "butcher", "clockmaker", "gambler", "penitent"]:
		GameAPI.end_life(&"test")
		GameAPI.start_life({"seed": 7})
		Run.sand_ticks = DB.balance.s_to_ticks(100000.0)
		_as(ch)
		DB.balance.override("reels.class_power.%s.max" % ch, 1)
		var used := 0
		for i in 60:
			var legal := GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
				return bool(a["enabled"]) and a["kind"] == ReelSystem.KIND)
			if legal.is_empty():
				break
			var pick: Dictionary = legal[i % legal.size()]
			for a: Dictionary in legal:
				if a["id"] == &"reels_class_power":
					pick = a
			if pick["id"] == &"reels_class_power":
				used += 1
			assert_true(bool(GameAPI.decide({"id": pick["id"], "params": pick["params"]})["ok"]))
			var cp := _cp()
			assert_between(int(cp["charge"]), 0, int(cp["max"]))
			assert_gte(Run.blood, 0)
			assert_gte(Run.souls, 0)
		assert_gt(used, 0, "%s uzyl mocy" % ch)


# --- linie pionowe (reels.lines 5–7) --------------------------------------------------------------------------

func test_butcher_charges_on_vertical_blood_line() -> void:
	_as("butcher")
	var col := ReelSystem.wins_for(Array("dud,blood,dud,dud,blood,dud,dud,blood,dud".split(",")))
	Run.reels.class_power.on_spin(col, "")
	assert_eq(int(_cp()["charge"]), 1, "sama kolumna Krwi laduje")
	var cross := ReelSystem.wins_for(Array("blood,blood,blood,blood,dud,dud,blood,dud,dud".split(",")))
	Run.reels.class_power.on_spin(cross, "")
	assert_eq(int(_cp()["charge"]), 3, "wiersz + kolumna = 2 linie")


func test_clockmaker_respin_completes_vertical_line() -> void:
	_as("clockmaker")
	_bag(BAG_DUD)
	_fill(8)
	_bag(BAG_BLOOD)
	var b0 := Run.blood
	var r := _use({"reel": 1})
	var res: Dictionary = r["result"]["result"]
	assert_eq(res["lines"].size(), 1, "przelosowany beben = pelna kolumna")
	assert_eq(res["wins"][0]["cells"], [1, 4, 7])
	assert_eq(int(res["total"]["blood"]), 6)
	assert_eq(Run.blood - b0, 6)
