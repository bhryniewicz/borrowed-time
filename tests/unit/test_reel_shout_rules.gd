extends GutTest
# Okrzyki nad automatem – eskalacja (ReelSystem.shout_for, streak; reels_spun.streak / shout_tier / shout_mult /
# shout_streak / trigger_sym, reels_bonus_spun.big; reels.shout).

const WIN_SYMS := [{"id": "hourglass", "weight": 1, "res": "sand", "amount": 30, "grade": 3}]
const DEAD_SYMS := [{"id": "dud", "weight": 1}]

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


func after_each() -> void:
	for sig: Signal in [EventBus.reels_spun, EventBus.reels_bonus_spun]:
		if sig.is_connected(_on_event):
			sig.disconnect(_on_event)
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _on_event(p: Dictionary) -> void:
	_events.append(p)


func _cfg(k: String) -> Variant:
	return DB.balance.get_value("reels.shout." + k, null)


func _shout(g: Array, run_streak: int, triggered := false) -> Dictionary:
	var wins := ReelSystem.wins_for(g)
	return ReelSystem.shout_for(wins, ReelSystem.tier_of(wins), triggered, run_streak)


func _line(sym: String) -> Array:
	return [sym, sym, sym, "key", "soul", "crown", "soul", "seal", "key"]


func test_config_in_data() -> void:
	for k in ["streak_min", "tier4_streak", "tier4_grade", "tier4_payout_x", "seal_mult", "mult_max"]:
		assert_not_null(_cfg(k), "reels.shout.%s" % k)


func test_levels_1_to_3_from_grade() -> void:
	assert_eq(_shout(_line("blood"), 1)["shout_tier"], 1)
	assert_eq(_shout(_line("skull"), 1)["shout_tier"], 2)
	assert_eq(_shout(_line("hourglass"), 1)["shout_tier"], 3)  # grade 3, tier 1
	assert_eq(_shout(_line("crown"), 1)["shout_tier"], 3)  # tier 2
	assert_eq(_shout(_line("blood"), 1)["shout_mult"], 0)


func test_empty_spin_no_shout() -> void:
	var s := ReelSystem.shout_for([], ReelSystem.TIER_NONE, false, 0)
	assert_eq(s, {"shout_tier": 0, "shout_mult": 0, "shout_mult_src": "", "shout_streak": false})


func test_tier4_line_plus_seals() -> void:
	var g := ["blood", "blood", "blood", "seal", "key", "seal", "soul", "seal", "skull"]
	var s := _shout(g, 1)
	assert_eq(s["shout_tier"], 4)
	assert_eq(s["shout_mult"], int(_cfg("seal_mult")))


func test_tier4_streak_with_top_grade_line() -> void:
	var need := int(_cfg("tier4_streak"))
	assert_eq(_shout(_line("hourglass"), need - 1)["shout_tier"], 3)
	var s := _shout(_line("hourglass"), need)
	assert_eq(s["shout_tier"], 4)
	assert_eq(s["shout_mult"], need)
	assert_eq(_shout(_line("hourglass"), 50)["shout_mult"], int(_cfg("mult_max")))
	# seria przy linii niskiego grade – bez eskalacji
	assert_eq(_shout(_line("blood"), need + 2)["shout_tier"], 1)


func test_tier4_payout_multiple_of_base() -> void:
	var wins := ReelSystem.wins_for(_line("blood"))
	var base := float(ReelSystem.symbol_def("blood")["amount"])
	var px := float(_cfg("tier4_payout_x"))
	wins[0]["amount"] = roundi(base * px) - 1
	assert_eq(ReelSystem.shout_for(wins, ReelSystem.TIER_SMALL, false, 1)["shout_tier"], 1)
	wins[0]["amount"] = roundi(base * 5)
	var s := ReelSystem.shout_for(wins, ReelSystem.TIER_SMALL, false, 1)
	assert_eq(s["shout_tier"], 4)
	assert_eq(s["shout_mult"], 5)


func test_big_shot_and_bonus_zero() -> void:
	var all_same: Array = []
	for _i in 9:
		all_same.append("blood")
	var s := _shout(all_same, 5)
	assert_eq(ReelSystem.tier_of(ReelSystem.wins_for(all_same)), ReelSystem.TIER_HUGE)
	assert_eq(s["shout_tier"], 0)
	assert_eq(s["shout_mult"], 0)
	assert_true(s["shout_streak"], "seria liczona także przy Wielkim Strzale")
	assert_eq(_shout(_line("hourglass"), 5, true)["shout_tier"], 0)


func test_shout_streak_threshold() -> void:
	var m := int(_cfg("streak_min"))
	assert_false(_shout(_line("blood"), m - 1)["shout_streak"])
	assert_true(_shout(_line("blood"), m)["shout_streak"])


func test_streak_grows_resets_and_payload() -> void:
	EventBus.reels_spun.connect(_on_event)
	DB.balance.override("reels.symbols", WIN_SYMS)
	for i in 3:
		Run.reels.spin()
		assert_eq(Run.reels.streak, i + 1)
	var p: Dictionary = _events[-1]
	assert_eq(p["streak"], 3)
	for k in ["shout_tier", "shout_mult", "shout_mult_src", "shout_streak", "trigger_sym"]:
		assert_true(p.has(k), k)
	assert_true(p["shout_streak"])
	var snap: Dictionary = Run.snapshot()["reels"]
	assert_eq(snap["streak"], 3)
	assert_eq(snap["shout_tier"], p["shout_tier"])
	assert_eq(snap["shout_streak"], true)
	DB.balance.override("reels.symbols", DEAD_SYMS)
	Run.reels.spin()
	assert_eq(Run.reels.streak, 0)
	assert_eq(_events[-1]["streak"], 0)
	assert_eq(_events[-1]["shout_tier"], 0)
	assert_false(_events[-1]["shout_streak"])


func test_bonus_spins_do_not_touch_streak() -> void:
	DB.balance.override("reels.symbols", WIN_SYMS)
	Run.reels.spin()
	Run.reels.spin()
	Run.reels.mode = ReelSystem.MODE_BONUS
	Run.reels.bonus_spins_left = 2
	Run.reels.spin()
	Run.reels.spin()
	assert_eq(Run.reels.mode, ReelSystem.MODE_NORMAL)
	assert_eq(Run.reels.streak, 2)
	Run.reels.spin()
	assert_eq(Run.reels.streak, 3)


func test_trigger_sym_and_bonus_big() -> void:
	EventBus.reels_spun.connect(_on_event)
	EventBus.reels_bonus_spun.connect(_on_event)
	DB.balance.override("reels.bonus.spins", 1)
	DB.balance.override("reels.bonus.triggers.tier_min", 0)
	DB.balance.override("reels.bonus.triggers.sym_line", "hourglass")
	DB.balance.override("reels.symbols", WIN_SYMS)
	Run.reels.spin()
	assert_eq(_events[-1]["trigger_sym"], "hourglass")
	assert_eq(_events[-1]["shout_tier"], 0)  # bonus – okrzyk zastępuje pokaz bonusu
	DB.balance.override("reels.bonus.symbols", [{"id": "jackpot", "weight": 1, "res": "blood", "amount": 100}])
	Run.reels.spin()
	assert_true(_events[-1]["big"])
	DB.balance.override("reels.symbols", DEAD_SYMS)
	Run.reels.spin()
	assert_eq(_events[-1]["trigger_sym"], "")


func test_bonus_not_big_without_jackpot() -> void:
	var r := Run.reels.spin_bonus()
	assert_eq(r["big"], bool(r["jackpot"]))


func test_streak_survives_save() -> void:
	DB.balance.override("reels.symbols", WIN_SYMS)
	for _i in 4:
		Run.reels.spin()
	var shout := Run.reels.last_shout.duplicate()
	var d := Save.run_to_dict()
	assert_eq(Save.apply_run_dict(d), "")
	assert_eq(Run.reels.streak, 4)
	assert_eq(Run.reels.last_shout, shout)


func test_shout_mult_src() -> void:
	assert_eq(_shout(_line("blood"), 1)["shout_mult_src"], "", "bez mnoznika")
	var seals := ["blood", "blood", "blood", "seal", "key", "seal", "soul", "seal", "skull"]
	assert_eq(_shout(seals, 1)["shout_mult_src"], ReelSystem.SHOUT_SRC_SEAL)
	var need := int(_cfg("tier4_streak"))
	var st := _shout(_line("hourglass"), need)
	assert_eq(st["shout_mult_src"], ReelSystem.SHOUT_SRC_STREAK)
	var wins := ReelSystem.wins_for(_line("blood"))
	wins[0]["amount"] = roundi(float(ReelSystem.symbol_def("blood")["amount"]) * 5)
	var pay := ReelSystem.shout_for(wins, ReelSystem.TIER_SMALL, false, 1)
	assert_eq(pay["shout_mult_src"], ReelSystem.SHOUT_SRC_PAYOUT)
	# wyzszy mnoznik wygrywa: seria mult_max ponad pieczecie (seal_mult)
	var mx := int(_cfg("mult_max"))
	if mx > int(_cfg("seal_mult")):
		var both := ["hourglass", "hourglass", "hourglass", "seal", "key", "seal", "soul", "seal", "skull"]
		var b := _shout(both, mx)
		assert_eq(b["shout_mult"], mx)
		assert_eq(b["shout_mult_src"], ReelSystem.SHOUT_SRC_STREAK)
	# pole w zdarzeniu i snapshocie
	EventBus.reels_spun.connect(_on_event)
	DB.balance.override("reels.symbols", WIN_SYMS)
	Run.reels.spin()
	assert_true(_events[-1].has("shout_mult_src"))
	assert_eq(Run.snapshot()["reels"]["shout_mult_src"], _events[-1]["shout_mult_src"])
