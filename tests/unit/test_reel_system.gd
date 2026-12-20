extends GutTest
# Automat 3×3 (ReelSystem, akcja pull_lever, zdarzenie reels_spun, snapshot reels).

var _events: Array = []


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	TutorialSystem.mark_all_seen()
	_events = []
	GameAPI.start_life({"seed": 100})
	# duzo spinow w testach – piasek ponad koszt, zeby zycie nie skonczylo sie w petli
	Run.sand_ticks = DB.balance.s_to_ticks(100000.0)
	# stare testy zwyklego automatu – bez wyzwalania bonusu (testy bonusu wlaczaja go same)
	DB.balance.override("reels.bonus.spins", 0)


func after_each() -> void:
	if EventBus.reels_spun.is_connected(_on_spun):
		EventBus.reels_spun.disconnect(_on_spun)
	if EventBus.reels_bonus_spun.is_connected(_on_spun):
		EventBus.reels_bonus_spun.disconnect(_on_spun)
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _on_spun(p: Dictionary) -> void:
	_events.append(p)


func _pull() -> Dictionary:
	return GameAPI.decide({"id": "pull_lever"})


func test_spin_grid_size_and_known_symbols() -> void:
	var known := ReelSystem.symbol_ids()
	assert_eq(known, ["blood", "soul", "skull", "key", "crown", "hourglass", "seal", "survivor", "wild"] as Array[String])
	for _i in 50:
		var r := Run.reels.spin()
		var g: Array = r["grid"]
		assert_eq(g.size(), ReelSystem.cols() * ReelSystem.rows())
		assert_eq(g.size(), 9)
		for s: Variant in g:
			assert_true(known.has(str(s)), "nieznany symbol %s" % s)


func test_same_seed_same_sequence() -> void:
	var a: Array = []
	Rng.set_seed(42)
	for _i in 5:
		a.append(Run.reels.spin()["grid"])
	Rng.set_seed(42)
	var b: Array = []
	for _i in 5:
		b.append(Run.reels.spin()["grid"])
	assert_eq(a, b)


func test_line_detection() -> void:
	var lines := ReelSystem.line_defs()
	assert_eq(lines.size(), 8, "3 poziome + 2 ukosne + 3 pionowe")
	var g := ["blood", "blood", "blood", "key", "skull", "crown", "soul", "seal", "skull"]
	assert_eq(ReelSystem.hits(g, lines), [0] as Array[int])
	var all_same: Array = []
	for _i in 9:
		all_same.append("soul")
	assert_eq(ReelSystem.hits(all_same, lines), [0, 1, 2, 3, 4, 5, 6, 7] as Array[int])
	var diag := ["crown", "key", "skull", "blood", "crown", "key", "skull", "blood", "crown"]
	assert_eq(ReelSystem.hits(diag, lines), [3] as Array[int])
	var anti := ["soul", "key", "seal", "blood", "seal", "key", "seal", "blood", "crown"]
	assert_eq(ReelSystem.hits(anti, lines), [4] as Array[int])
	assert_eq(ReelSystem.hits(["a", "b", "c", "d", "e", "f", "g", "h", "i"], lines), [] as Array[int])
	assert_eq(ReelSystem.hits([], lines), [] as Array[int])


func test_spin_lines_match_grid() -> void:
	Rng.set_seed(7)
	for _i in 200:
		var r := Run.reels.spin()
		var exp: Array[int] = []
		for i in ReelSystem.hits(r["grid"], ReelSystem.line_defs()):
			if r["grid"][ReelSystem.line_defs()[i][0]] != "seal":
				exp.append(i)
		assert_eq(r["lines"], exp)


func test_pull_lever_listed_during_life() -> void:
	var found := GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == &"pull_lever")
	assert_eq(found.size(), 1)
	assert_true(bool(found[0]["enabled"]))
	assert_eq(found[0]["cost"], {"sand_s": ReelSystem.cost_sand_s()})
	assert_gt(ReelSystem.cost_sand_s(), 0.0)
	assert_eq(found[0]["label_key"], "ACTION_PULL_LEVER")


func test_pull_lever_disabled_flag() -> void:
	DB.balance.override("reels.enabled", false)
	var found := GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == &"pull_lever")
	assert_false(bool(found[0]["enabled"]))
	assert_eq(found[0]["why_disabled"], ReelSystem.WHY_DISABLED)
	assert_eq(_pull()["reason"], String(GameAPI.REASON_NOT_AVAILABLE))


func test_pull_lever_not_listed_without_life() -> void:
	GameAPI.end_life(&"test")
	var found := GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == &"pull_lever")
	assert_eq(found.size(), 0)
	assert_false(bool(_pull()["ok"]))


func test_decide_emits_and_snapshot() -> void:
	EventBus.reels_spun.connect(_on_spun)
	var snap0: Dictionary = Run.snapshot()["reels"]
	assert_eq(snap0["grid"], [])
	assert_eq(snap0["spins"], 0)
	var r := _pull()
	assert_true(bool(r["ok"]))
	var res: Dictionary = r["result"]
	assert_eq((res["grid"] as Array).size(), 9)
	assert_eq(res["spin_n"], 1)
	assert_eq(_events.size(), 1)
	assert_eq(_events[0]["grid"], res["grid"])
	assert_eq(_events[0]["lines"], res["lines"])
	assert_eq(_events[0]["spin_n"], 1)
	_pull()
	var snap: Dictionary = Run.snapshot()["reels"]
	assert_eq(snap["spins"], 2)
	assert_eq(snap["cols"], 3)
	assert_eq(snap["rows"], 3)
	assert_true(bool(snap["enabled"]))
	assert_eq(snap["symbols"], ["blood", "soul", "skull", "key", "crown", "hourglass", "seal", "survivor", "wild"])
	assert_eq((snap["lines"] as Array).size(), 8)
	assert_eq(snap["grid"], _events[1]["grid"])
	assert_eq(snap["hit_lines"], _events[1]["lines"])
	# snapshot w typach JSON
	assert_eq(JSON.parse_string(JSON.stringify(snap))["spins"], 2.0)


func test_other_streams_untouched() -> void:
	Rng.set_seed(5)
	var before := Rng.state()["streams"] as Dictionary
	for _i in 20:
		Run.reels.spin()
	var after := Rng.state()["streams"] as Dictionary
	for k: Variant in before:
		if str(k) == "reels":
			continue
		assert_eq(after[k], before[k], "strumien %s przesuniety" % k)
	assert_ne(after["reels"], before["reels"])


func test_bot_skips_reels_by_default() -> void:
	var bot := BotBase.new(1)
	assert_eq(bot.legal_of(&"pull_lever").size(), 0)
	bot.allow_reels = true
	bot.cache_reads = false
	assert_eq(bot.legal_of(&"pull_lever").size(), 1)


func _grid(s: String) -> Array:
	return Array(s.split(","))


func test_line_payouts_from_data() -> void:
	var cases := {
		"blood": ["blood", 6.0], "skull": ["blood", 9.0], "crown": ["blood", 15.0], "soul": ["souls", 6.0],
		"key": ["souls", 9.0], "hourglass": ["sand", 30.0],
	}
	for sym: String in cases:
		var g := _grid("%s,%s,%s,a,b,c,d,e,f" % [sym, sym, sym])
		var w := ReelSystem.wins_for(g)
		assert_eq(w.size(), 1, sym)
		assert_eq(w[0]["line"], 0)
		assert_eq(w[0]["sym"], sym)
		assert_eq(w[0]["cells"], [0, 1, 2] as Array[int])
		assert_eq(w[0]["res"], cases[sym][0], sym)
		assert_almost_eq(float(w[0]["amount"]), float(cases[sym][1]), 0.001, sym)
		assert_eq(w[0]["grade"], int(ReelSystem.symbol_def(sym)["grade"]), sym)


func test_win_grade_from_data() -> void:
	var expect := {"blood": 1, "soul": 1, "skull": 2, "key": 2, "crown": 3, "hourglass": 3, "seal": 3, "survivor": 3}
	for sym: String in expect:
		assert_eq(ReelSystem.grade_of(sym), expect[sym], sym)
	assert_eq(ReelSystem.grade_of("nope"), ReelSystem.GRADE_MIN, "brak symbolu = GRADE_MIN")
	DB.balance.override("reels.symbols", [{"id": "x", "weight": 1, "res": "blood", "amount": 1, "grade": 9}])
	assert_eq(ReelSystem.grade_of("x"), ReelSystem.GRADE_MAX, "przyciete do GRADE_MAX")
	DB.reset_overrides()


func test_scatter_bonus_and_seal_line_does_not_pay() -> void:
	var g := _grid("seal,a,b,c,seal,d,e,f,seal")
	var w := ReelSystem.wins_for(g)
	assert_eq(w.size(), 1)
	assert_eq(w[0], {"line": -1, "sym": "seal", "cells": [0, 4, 8] as Array[int], "res": "bonus", "amount": 0,
		"grade": 3, "wild_cells": [] as Array[int]})
	assert_eq(ReelSystem.tier_of(w), ReelSystem.TIER_BIG)
	assert_eq(ReelSystem.total_of(w), {"blood": 0, "souls": 0, "sand": 0})
	assert_eq(ReelSystem.wins_for(_grid("seal,a,b,c,seal,d,e,f,g")), [])


func test_wins_order_lines_then_scatter_total_tier() -> void:
	# linia 1 (blood), linia 2 (soul) + 3 pieczecie w gornym rzedzie (linia 0 z pieczeci nie placi)
	var g := _grid("seal,seal,seal,blood,blood,blood,soul,soul,soul")
	var w := ReelSystem.wins_for(g)
	assert_eq(w.map(func(x: Dictionary) -> int: return x["line"]), [1, 2, -1])
	assert_eq(ReelSystem.total_of(w), {"blood": 6.0, "souls": 6.0, "sand": 0})
	# 2 linie: tier 3 od progu tier_huge_lines 2 (decyzja autora 16.12.2026), przy progu 3 – tylko tier 2 (pieczecie)
	assert_eq(int(DB.balance.get_value("reels.tier_huge_lines", 0)), 2)
	assert_eq(ReelSystem.tier_of(w), ReelSystem.TIER_HUGE)
	DB.balance.override("reels.tier_huge_lines", 3)
	assert_eq(ReelSystem.tier_of(w), ReelSystem.TIER_BIG)
	DB.reset_overrides()
	assert_eq(ReelSystem.tier_of([]), ReelSystem.TIER_NONE)
	assert_eq(ReelSystem.tier_of(ReelSystem.wins_for(_grid("blood,blood,blood,a,b,c,d,e,f"))), ReelSystem.TIER_SMALL)
	assert_eq(ReelSystem.tier_of(ReelSystem.wins_for(_grid("crown,crown,crown,a,b,c,d,e,f"))), ReelSystem.TIER_BIG)
	var all_key := _grid("key,key,key,key,key,key,key,key,key")
	assert_eq(ReelSystem.tier_of(ReelSystem.wins_for(all_key)), ReelSystem.TIER_HUGE)
	assert_eq(ReelSystem.total_of(ReelSystem.wins_for(all_key))["souls"], 9.0 * ReelSystem.line_defs().size())


func test_spin_pays_cost_and_wins_into_state() -> void:
	Rng.set_seed(3)
	var seen_win := false
	for _i in 300:
		Run.sand_ticks = DB.balance.s_to_ticks(1000.0)
		var b0 := Run.blood
		var s0 := Run.souls
		var sand0 := Run.sand_ticks
		var r := Run.reels.spin()
		var t: Dictionary = r["total"]
		assert_eq(Run.souls - s0, int(t["souls"]))
		assert_eq(Run.blood - b0, int(t["blood"]))
		var exp_sand := sand0 - DB.balance.s_to_ticks(ReelSystem.cost_sand_s()) + DB.balance.s_to_ticks(t["sand"])
		# Krew moze dorzucic piasek (blood_to_sand) – sprawdzamy dolna granice
		assert_true(Run.sand_ticks >= exp_sand, "piasek po spinie")
		if not (r["wins"] as Array).is_empty():
			seen_win = true
	assert_true(seen_win)


func test_no_sand_disables_action() -> void:
	Run.sand_ticks = DB.balance.s_to_ticks(ReelSystem.cost_sand_s())
	var found := GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == &"pull_lever")
	assert_false(bool(found[0]["enabled"]))
	assert_eq(found[0]["why_disabled"], ReelSystem.WHY_NO_SAND)
	assert_eq(_pull()["reason"], String(GameAPI.REASON_NOT_AVAILABLE))


func test_payload_contract_and_snapshot_last() -> void:
	EventBus.reels_spun.connect(_on_spun)
	Rng.set_seed(11)
	var r: Dictionary = _pull()["result"]
	var keys := r.keys()
	keys.sort()
	assert_eq(keys, ["bonus_spins", "bonus_triggered", "cost", "grid", "lines", "mode", "shout_mult",
		"shout_mult_src", "shout_streak", "shout_tier", "spin_n", "streak", "survivor_pending", "survivor_routed",
		"tier", "total", "trigger_sym", "wild_cells", "wins"])
	assert_eq(r["mode"], "normal")
	assert_eq((r["total"] as Dictionary).keys().size(), 3)
	for k: String in ["blood", "souls", "sand"]:
		assert_true((r["total"] as Dictionary).has(k))
	assert_eq(r["cost"], {"sand": ReelSystem.cost_sand_s()})
	for w: Variant in r["wins"]:
		var wk := (w as Dictionary).keys()
		wk.sort()
		assert_eq(wk, ["amount", "cells", "grade", "line", "res", "sym"])
		var gr := int((w as Dictionary)["grade"])
		assert_true(gr >= ReelSystem.GRADE_MIN and gr <= ReelSystem.GRADE_MAX, "grade 1..3")
		assert_true(["blood", "souls", "sand", "bonus", "survivor"].has((w as Dictionary)["res"]))
	assert_eq(_events[0], r)
	var snap: Dictionary = Run.snapshot()["reels"]
	assert_eq(snap["last_wins"], r["wins"])
	assert_eq(snap["last_total"], r["total"])
	assert_eq(snap["last_tier"], r["tier"])
	JSON.parse_string(JSON.stringify(_events[0]))
	assert_true(JSON.stringify(_events[0]).length() > 0)


func test_bonus_pause_known_and_not_saved() -> void:
	assert_true(Hourglass.PAUSE_REASONS.has(Hourglass.PAUSE_REELS_BONUS))
	Hourglass.push_pause(Hourglass.PAUSE_REELS_BONUS)
	var s := Hourglass.sand_ticks
	GameAPI.advance(20)
	assert_eq(Hourglass.sand_ticks, s, "pauza bonusu zatrzymuje piasek")
	var d := Save.run_to_dict()
	assert_eq(Save.apply_run_dict(d), "")
	assert_false(Hourglass.is_paused_by(Hourglass.PAUSE_REELS_BONUS), "pauza UI nie wraca z zapisu")
	Hourglass.push_pause(Hourglass.PAUSE_REELS_BONUS)
	GameAPI.start_life({"seed": 5})
	assert_false(Hourglass.is_paused(), "nowe zycie czysci pauze bonusu")


# --- linie pionowe (zyczenie autora 19.12.2026: kolumna = jeden beben, reels.lines 5–7) ---------------------------

func test_vertical_lines_defined_in_data() -> void:
	var lines := ReelSystem.line_defs()
	var c := ReelSystem.cols()
	for col in c:
		var exp: Array[int] = []
		for r in ReelSystem.rows():
			exp.append(r * c + col)
		assert_true(lines.has(exp), "kolumna %d jako linia" % col)


func test_vertical_line_detected_and_pays() -> void:
	# kolumna srodkowa (1, 4, 7) – Czaszka; bez innych linii
	var g := _grid("blood,skull,soul,key,skull,crown,soul,skull,hourglass")
	var lines := ReelSystem.line_defs()
	var hit := ReelSystem.hits(g, lines)
	assert_eq(hit.size(), 1)
	assert_eq(lines[hit[0]], [1, 4, 7] as Array[int])
	var wins := ReelSystem.wins_for(g)
	assert_eq(wins.size(), 1)
	assert_eq(wins[0]["cells"], [1, 4, 7] as Array[int], "ksztalt jak linia pozioma: lista pol")
	assert_eq(wins[0]["line"], hit[0])
	assert_eq(wins[0]["res"], "blood")
	assert_eq(wins[0]["amount"], ReelSystem.symbol_def("skull")["amount"])
	assert_eq(ReelSystem.total_of(wins)["blood"], float(ReelSystem.symbol_def("skull")["amount"]))
	assert_eq(ReelSystem.tier_of(wins), ReelSystem.TIER_SMALL)


func test_vertical_seal_column_does_not_pay_but_scatters() -> void:
	var wins := ReelSystem.wins_for(_grid("seal,a,b,seal,c,d,seal,e,f"))
	assert_eq(wins.size(), 1)
	assert_eq(wins[0]["line"], -1)
	assert_eq(wins[0]["res"], "bonus")


func test_horizontal_and_vertical_together() -> void:
	# gorny wiersz + lewa kolumna z Krwi (wspolne pole 0) – 2 linie = Wielki Strzal (tier_huge_lines)
	var g := _grid("blood,blood,blood,blood,a,b,blood,c,d")
	var wins := ReelSystem.wins_for(g)
	var cells: Array = wins.map(func(w: Dictionary) -> Array: return w["cells"])
	assert_eq(cells, [[0, 1, 2], [0, 3, 6]])
	assert_eq(ReelSystem.total_of(wins)["blood"], 12.0)
	assert_eq(ReelSystem.tier_of(wins), ReelSystem.TIER_HUGE)
	# sama prawa kolumna (Dusze) – lewa kolumna ma Krew tylko w 2 polach, wiec nie placi
	var g2 := _grid("blood,a,soul,b,c,soul,blood,d,soul")
	var w2 := ReelSystem.wins_for(g2)
	assert_eq(w2.size(), 1)
	assert_eq(w2[0]["cells"], [2, 5, 8] as Array[int])
	assert_eq(ReelSystem.total_of(w2)["souls"], 6.0)


func test_vertical_line_in_spin_event_and_snapshot() -> void:
	EventBus.reels_spun.connect(_on_spun)
	# worek z jednym symbolem – wszystkie 8 linii, w tym 3 pionowe
	DB.balance.override("reels.symbols", [{"id": "blood", "weight": 1, "res": "blood", "amount": 6, "grade": 1}])
	var b0 := Run.blood
	var r: Dictionary = _pull()["result"]
	var n := ReelSystem.line_defs().size()
	assert_eq(r["lines"], [0, 1, 2, 3, 4, 5, 6, 7])
	assert_eq(_events[0]["lines"], r["lines"])
	var last: Dictionary = (r["wins"] as Array)[n - 1]
	assert_eq(last["cells"], [2, 5, 8])
	assert_eq(int(r["total"]["blood"]), n * 6)
	assert_eq(Run.blood - b0, n * 6)
	var snap: Dictionary = Run.snapshot()["reels"]
	assert_eq(snap["hit_lines"], r["lines"])
	assert_eq((snap["lines"] as Array)[5], [0, 3, 6])

