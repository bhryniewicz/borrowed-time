extends GutTest
# Wild na automacie 3×3 (ReelWild, reels.wild; zyczenie autora 20.12.2026). Od 21.12.2026 wild domyslnie wylaczony
# (flaga reel_wild_enabled, baza reels.wild.enabled = 0) – testy regul wlaczaja go nadpisaniem w before_each.


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	TutorialSystem.mark_all_seen()
	DB.balance.override("reels.wild.enabled", 1)
	GameAPI.start_life({"seed": 100})
	Run.sand_ticks = DB.balance.s_to_ticks(100000.0)
	DB.balance.override("reels.bonus.spins", 0)


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _grid(s: String) -> Array:
	return Array(s.split(","))


func _lines(w: Array) -> Array:
	return w.map(func(x: Dictionary) -> int: return x["line"])


func test_wild_in_data() -> void:
	assert_true(ReelSystem.symbol_ids().has("wild"))
	assert_true(ReelWild.is_wild("wild"))
	assert_false(ReelWild.is_wild("blood"))
	assert_false(ReelWild.is_wild(""))
	assert_gt(float(ReelSystem.symbol_def("wild").get("weight", 0.0)), 0.0)
	assert_eq(ReelWild.all_wild_sym(), "crown")


func test_one_wild_counts_as_line_symbol() -> void:
	var w := ReelSystem.wins_for(_grid("skull,wild,skull,a,b,c,d,e,f"))
	assert_eq(w.size(), 1)
	assert_eq(w[0]["sym"], "skull")
	assert_eq(w[0]["line"], 0)
	assert_eq(w[0]["res"], "blood")
	assert_almost_eq(float(w[0]["amount"]), 9.0, 0.001)
	assert_eq(w[0]["grade"], 2)
	assert_eq(w[0]["wild_cells"], [1] as Array[int])
	assert_eq(w[0]["cells"], [0, 1, 2] as Array[int])


func test_two_wilds_count_as_remaining_symbol() -> void:
	var w := ReelSystem.wins_for(_grid("wild,a,b,c,key,d,e,f,wild"))
	assert_eq(_lines(w), [3])
	assert_eq(w[0]["sym"], "key")
	assert_eq(w[0]["res"], "souls")
	assert_eq(w[0]["wild_cells"], [0, 8] as Array[int])


func test_mixed_line_with_two_different_symbols_misses() -> void:
	assert_eq(ReelSystem.wins_for(_grid("blood,wild,skull,a,b,c,d,e,f")), [])


func test_all_wild_line_uses_all_wild_sym() -> void:
	var w := ReelSystem.wins_for(_grid("wild,wild,wild,a,b,c,d,e,f"))
	assert_eq(_lines(w), [0])
	assert_eq(w[0]["sym"], "crown")
	assert_almost_eq(float(w[0]["amount"]), 15.0, 0.001)
	assert_eq(w[0]["wild_cells"], [0, 1, 2] as Array[int])
	DB.balance.override("reels.wild.all_wild_sym", "")
	assert_eq(ReelSystem.wins_for(_grid("wild,wild,wild,a,b,c,d,e,f")), [], "\"\" = linia z samych wildow nie placi")
	DB.balance.override("reels.wild.all_wild_sym", "wild")
	assert_eq(ReelSystem.wins_for(_grid("wild,wild,wild,a,b,c,d,e,f")), [], "wild jako symbol = nie placi")


func test_one_wild_feeds_several_lines() -> void:
	# srodek = wild: wiersz srodkowy (blood), kolumna srodkowa (soul) – dwie linie, dwa rozne symbole
	var w := ReelSystem.wins_for(_grid("a,soul,b,blood,wild,blood,c,soul,d"))
	assert_eq(_lines(w), [1, 6])
	assert_eq(w.map(func(x: Dictionary) -> String: return x["sym"]), ["blood", "soul"])
	assert_eq(ReelSystem.tier_of(w), ReelSystem.TIER_HUGE)
	assert_eq(ReelWild.cells_of(w), [4] as Array[int])


func test_wild_substitutes_survivor_and_seal_by_default() -> void:
	var w := ReelSystem.wins_for(_grid("survivor,wild,survivor,a,b,c,d,e,f"))
	assert_eq(w[0]["res"], "survivor")
	# scatter: 2 pieczecie + 1 wild = 3 (scatter_min), wild w cells i wild_cells
	var s := ReelSystem.wins_for(_grid("seal,a,b,c,wild,d,e,f,seal"))
	assert_eq(s.size(), 1)
	assert_eq(s[0]["line"], -1)
	assert_eq(s[0]["res"], "bonus")
	assert_eq(s[0]["cells"], [0, 4, 8] as Array[int])
	assert_eq(s[0]["wild_cells"], [4] as Array[int])


func test_scatter_needs_real_seal() -> void:
	# 3 wildy rozrzucone bez pieczeci – brak bonusu (scatter_min_real 1)
	assert_eq(ReelSystem.wins_for(_grid("wild,a,b,c,d,wild,e,wild,f")), [])
	DB.balance.override("reels.wild.scatter_min_real", 2)
	assert_eq(ReelSystem.wins_for(_grid("seal,a,b,c,wild,d,e,f,wild")), [])
	assert_eq(ReelSystem.wins_for(_grid("seal,a,b,c,wild,d,e,f,seal")).size(), 1)


func test_except_list_turns_off_substitution() -> void:
	DB.balance.override("reels.wild.except", ["seal", "survivor"])
	assert_eq(ReelSystem.wins_for(_grid("survivor,wild,survivor,a,b,c,d,e,f")), [])
	assert_eq(ReelSystem.wins_for(_grid("seal,a,b,c,wild,d,e,f,seal")), [])
	# czysta linia wyjetego symbolu dalej placi
	assert_eq(ReelSystem.wins_for(_grid("survivor,survivor,survivor,a,b,c,d,e,f")).size(), 1)
	# inne symbole dalej zastepowane
	assert_eq(ReelSystem.wins_for(_grid("blood,wild,blood,a,b,c,d,e,f")).size(), 1)


func test_wild_line_triggers_bonus_like_plain_line() -> void:
	DB.balance.override("reels.bonus.spins", 1)
	DB.balance.override("reels.bonus.triggers.sym_line", "skull")
	DB.balance.override("reels.bonus.triggers.tier_min", 0)
	assert_true(ReelSystem.bonus_triggered_by(ReelSystem.wins_for(_grid("skull,wild,skull,a,b,c,d,e,f"))))


func test_no_wild_behaviour_unchanged() -> void:
	var w := ReelSystem.wins_for(_grid("blood,blood,blood,a,b,c,d,e,f"))
	assert_eq(w.size(), 1)
	assert_eq(w[0]["wild_cells"], [] as Array[int])
	assert_eq(ReelSystem.hits(_grid("a,b,c,d,e,f,g,h,i"), ReelSystem.line_defs()), [] as Array[int])
	assert_eq(ReelSystem.wins_for(_grid("seal,a,b,c,seal,d,e,f,seal"))[0]["wild_cells"], [] as Array[int])


func test_spin_payload_carries_wild_cells_and_pays() -> void:
	# worek z samych wildow: kazda linia = all_wild_sym (crown, 15 Krwi) × 8 linii
	DB.balance.override("reels.symbols.wild.weight", 1000000.0)
	var blood := Run.blood
	var got: Array = []
	var cb := func(p: Dictionary) -> void: got.append(p)
	EventBus.reels_spun.connect(cb)
	var r := GameAPI.decide({"id": "pull_lever"})
	EventBus.reels_spun.disconnect(cb)
	assert_true(r["ok"])
	assert_eq(got.size(), 1)
	var p: Dictionary = got[0]
	assert_eq(p["grid"], ["wild", "wild", "wild", "wild", "wild", "wild", "wild", "wild", "wild"])
	assert_eq(p["wild_cells"], [0, 1, 2, 3, 4, 5, 6, 7, 8] as Array[int])
	assert_eq((p["wins"] as Array).size(), ReelSystem.line_defs().size())
	assert_eq(Run.blood - blood, 15 * ReelSystem.line_defs().size())


func test_same_seed_same_wilds() -> void:
	var a: Array = []
	Rng.set_seed(5)
	for _i in 200:
		a.append(Run.reels.spin()["grid"])
	Rng.set_seed(5)
	var b: Array = []
	for _i in 200:
		b.append(Run.reels.spin()["grid"])
	assert_eq(a, b)
	var wilds := 0
	for g: Variant in a:
		wilds += (g as Array).count("wild")
	assert_gt(wilds, 0, "wild wypada na bebnach")


func test_wild_frequency_matches_weight() -> void:
	Rng.set_seed(11)
	var n := 0
	var w := 0
	for _i in 2000:
		Run.reels.survivor_pending = 0
		Run.sand_ticks = DB.balance.s_to_ticks(100000.0)
		var g: Array = Run.reels.spin()["grid"]
		n += g.size()
		w += g.count("wild")
	var ws := ReelSystem.symbol_weights()
	var tot := 0.0
	for x: Variant in ws:
		tot += float(x)
	var p := float(ws[ReelSystem.symbol_ids().find("wild")]) / tot
	assert_almost_eq(w / float(n), p, 0.004)


## Decyzja autora 21.12.2026: wild nie jest dostepny od poczatku – bez flagi waga 0, nie wypada na bebnach.
func test_wild_off_by_default() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	assert_eq(float(DB.balance.get_value("reels.wild.enabled", -1)), 0.0, "baza w danych 0")
	GameAPI.start_life({"seed": 100})
	DB.balance.override("reels.bonus.spins", 0)
	assert_false(ReelWild.enabled())
	assert_false(Run.effects.has_flag(&"reel_wild_enabled"))
	var ws := ReelSystem.symbol_weights()
	assert_eq(float(ws[ReelSystem.symbol_ids().find("wild")]), 0.0, "waga wilda 0")
	assert_gt(float(ReelSystem.symbol_def("wild").get("weight", 0.0)), 0.0, "waga w danych zostaje")
	Rng.set_seed(11)
	var w := 0
	for _i in 1000:
		Run.reels.survivor_pending = 0
		Run.sand_ticks = DB.balance.s_to_ticks(100000.0)
		var p: Dictionary = Run.reels.spin()
		w += (p["grid"] as Array).count("wild")
		assert_eq(p["wild_cells"], [] as Array[int])
	assert_eq(w, 0, "wild nie wypada")


## Wlaczenie efektem (perk/przedmiot w przyszlosci): flag_set reel_wild_enabled.
func test_wild_enabled_by_flag_effect() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	GameAPI.start_life({"seed": 100})
	DB.balance.override("reels.bonus.spins", 0)
	assert_false(ReelWild.enabled())
	assert_true(Run.effects.apply_effect({"type": "flag_set", "flag": "reel_wild_enabled", "value": true},
		&"perk:test"))
	assert_true(ReelWild.enabled())
	assert_gt(float(ReelSystem.symbol_weights()[ReelSystem.symbol_ids().find("wild")]), 0.0)
	Rng.set_seed(5)
	var w := 0
	for _i in 200:
		Run.reels.survivor_pending = 0
		Run.sand_ticks = DB.balance.s_to_ticks(100000.0)
		w += (Run.reels.spin()["grid"] as Array).count("wild")
	assert_gt(w, 0, "wild wypada po wlaczeniu")
