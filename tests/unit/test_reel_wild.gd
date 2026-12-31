extends GutTest
# Wild na automacie 3×3 (ReelWild, reels.wild) = Pieczec (decyzja autora 22.12.2026): zastepuje wszystko oprocz czaszki.


func before_each() -> void:
	DB.balance.override("reels.fuel", "time")  # monety: test_reel_fuel
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	GameAPI.start_life({"seed": 100})
	Run.sand_ticks = DB.balance.s_to_ticks(100000.0)
	DB.balance.override("reels.bonus.spins", 0)
	# kontroler wchodzi do worka zaleznie od stanu wizyt – tu bez niego (test_controller_visit)
	DB.balance.override("reels.symbols", (DB.balance.get_value("reels.symbols") as Array).filter(
		func(d: Dictionary) -> bool: return d["id"] != "controller"))


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _grid(s: String) -> Array:
	return Array(s.split(","))


func _lines(w: Array) -> Array:
	return w.map(func(x: Dictionary) -> int: return x["line"])


func test_wild_in_data() -> void:
	assert_true(ReelSystem.symbol_ids().has("seal"))
	assert_true(ReelWild.is_wild("seal"))
	assert_false(ReelWild.is_wild("blood"))
	assert_false(ReelWild.is_wild(""))
	assert_gt(float(ReelSystem.symbol_def("seal").get("weight", 0.0)), 0.0)
	assert_eq(ReelWild.all_wild_sym(), "blood")


func test_one_wild_counts_as_line_symbol() -> void:
	var w := ReelSystem.wins_for(_grid("scrap,seal,scrap,a,b,c,d,e,f"))
	assert_eq(w.size(), 1)
	assert_eq(w[0]["sym"], "scrap")
	assert_eq(w[0]["line"], 0)
	assert_eq(w[0]["res"], "scrap")
	assert_almost_eq(float(w[0]["amount"]), 2.0, 0.001)
	assert_eq(w[0]["grade"], 2)
	assert_eq(w[0]["wild_cells"], [1] as Array[int])
	assert_eq(w[0]["cells"], [0, 1, 2] as Array[int])


func test_two_wilds_count_as_remaining_symbol() -> void:
	var w := ReelSystem.wins_for(_grid("seal,a,b,c,soul,d,e,f,seal"))
	assert_eq(_lines(w), [3])
	assert_eq(w[0]["sym"], "soul")
	assert_eq(w[0]["res"], "souls")
	assert_eq(w[0]["wild_cells"], [0, 8] as Array[int])


func test_mixed_line_with_two_different_symbols_misses() -> void:
	assert_eq(ReelSystem.wins_for(_grid("blood,seal,skull,a,b,c,d,e,f")), [])


func test_all_wild_line_uses_all_wild_sym() -> void:
	var w := ReelSystem.wins_for(_grid("seal,seal,seal,a,b,c,d,e,f"))
	assert_eq(_lines(w), [0])
	assert_eq(w[0]["sym"], "blood")
	assert_almost_eq(float(w[0]["amount"]), 6.0, 0.001)
	assert_eq(w[0]["wild_cells"], [0, 1, 2] as Array[int])
	DB.balance.override("reels.wild.all_wild_sym", "")
	assert_eq(ReelSystem.wins_for(_grid("seal,seal,seal,a,b,c,d,e,f")), [], "\"\" = linia z samych wildow nie placi")
	DB.balance.override("reels.wild.all_wild_sym", "seal")
	assert_eq(ReelSystem.wins_for(_grid("seal,seal,seal,a,b,c,d,e,f")), [], "wild jako symbol = nie placi")


func test_one_wild_feeds_several_lines() -> void:
	# srodek = wild: wiersz srodkowy (blood), kolumna srodkowa (soul) – dwie linie, dwa rozne symbole
	var w := ReelSystem.wins_for(_grid("a,soul,b,blood,seal,blood,c,soul,d"))
	assert_eq(_lines(w), [1, 6])
	assert_eq(w.map(func(x: Dictionary) -> String: return x["sym"]), ["blood", "soul"])
	assert_eq(ReelSystem.tier_of(w), ReelSystem.TIER_HUGE)
	assert_eq(ReelWild.cells_of(w), [4] as Array[int])


func test_wild_substitutes_survivor() -> void:
	var w := ReelSystem.wins_for(_grid("survivor,seal,survivor,a,b,c,d,e,f"))
	assert_eq(w[0]["res"], "survivor")


func test_except_list_turns_off_substitution() -> void:
	DB.balance.override("reels.wild.except", ["survivor"])
	assert_eq(ReelSystem.wins_for(_grid("survivor,seal,survivor,a,b,c,d,e,f")), [])
	# czysta linia wyjetego symbolu dalej placi
	assert_eq(ReelSystem.wins_for(_grid("survivor,survivor,survivor,a,b,c,d,e,f")).size(), 1)
	# inne symbole dalej zastepowane
	assert_eq(ReelSystem.wins_for(_grid("blood,seal,blood,a,b,c,d,e,f")).size(), 1)


## Bonus tylko z trzech prawdziwych czaszek: wild ich nie zastepuje – linia nie placi i nie wlacza bonusu.
func test_wild_never_replaces_skull() -> void:
	DB.balance.override("reels.bonus.spins", 1)
	for g: String in ["skull,seal,skull,a,b,c,d,e,f", "seal,skull,seal,a,b,c,d,e,f"]:
		assert_eq(ReelSystem.wins_for(_grid(g)), [], g)
	var clean := ReelSystem.wins_for(_grid("skull,skull,skull,a,b,c,d,e,f"))
	assert_true(ReelSystem.bonus_triggered_by(clean))
	assert_false(ReelSystem.bonus_triggered_by(ReelSystem.wins_for(_grid("seal,seal,seal,a,b,c,d,e,f"))))


## Trzy wildy placa jak all_wild_sym, ale bonusu nie wlaczaja – nawet gdy dane wskaza symbol bonusowy.
func test_all_wild_line_never_triggers_bonus() -> void:
	DB.balance.override("reels.bonus.spins", 1)
	var g := _grid("seal,seal,seal,a,b,c,d,e,f")
	var w := ReelSystem.wins_for(g)
	assert_eq(w.size(), 1)
	assert_eq(w[0]["sym"], "blood")
	assert_false(ReelSystem.bonus_triggered_by(w))
	DB.balance.override("reels.wild.all_wild_sym", ReelSystem.bonus_trigger_sym())
	assert_eq(ReelSystem.wins_for(g), [], "symbol bonusowy jako all_wild_sym = linia nie placi")


## Prawdziwe obroty z workiem pelnym czaszek i wildow: bonus dokladnie wtedy, gdy na linii sa 3 prawdziwe czaszki.
func test_spins_trigger_bonus_only_on_three_real_skulls() -> void:
	DB.balance.override("reels.bonus.spins", 1)
	DB.balance.override("reels.symbols.skull.weight", 30.0)
	DB.balance.override("reels.symbols.seal.weight", 30.0)
	Rng.set_seed(21)
	var bonus := ReelSystem.bonus_trigger_sym()
	var seen := {true: 0, false: 0}
	var mixed := 0
	var wrong := 0
	for _i in 300:
		Run.reels.mode = ReelSystem.MODE_NORMAL
		Run.reels.survivor_pending = 0
		Run.sand_ticks = DB.balance.s_to_ticks(100000.0)
		var p := Run.reels.spin_normal()
		var real := false
		var mix := false
		for cells: Array in ReelSystem.line_defs():
			var syms := cells.map(func(c: int) -> String: return p["grid"][c])
			real = real or syms.count(bonus) == syms.size()
			mix = mix or (syms.has(bonus) and syms.has("seal") and syms.count(bonus) + syms.count("seal") == syms.size())
		seen[real] += 1
		mixed += int(mix and not real)
		wrong += int(bool(p["bonus_triggered"]) != real or (Run.reels.mode == ReelSystem.MODE_BONUS) != real)
	assert_eq(wrong, 0, "bonus <=> linia 3 prawdziwych czaszek")
	assert_gt(int(seen[true]), 0)
	assert_gt(mixed, 0, "wypadly tez linie czaszki + wild bez bonusu")


func test_no_wild_behaviour_unchanged() -> void:
	var w := ReelSystem.wins_for(_grid("blood,blood,blood,a,b,c,d,e,f"))
	assert_eq(w.size(), 1)
	assert_eq(w[0]["wild_cells"], [] as Array[int])
	assert_eq(ReelSystem.hits(_grid("a,b,c,d,e,f,g,h,i"), ReelSystem.line_defs()), [] as Array[int])


func test_spin_payload_carries_wild_cells_and_pays() -> void:
	# worek z samych wildow: kazda linia = all_wild_sym (Moneta) × 8 linii
	DB.balance.override("reels.symbols.seal.weight", 1000000.0)
	var blood := Run.blood
	var got: Array = []
	var cb := func(p: Dictionary) -> void: got.append(p)
	EventBus.reels_spun.connect(cb)
	var r := GameAPI.decide({"id": "pull_lever"})
	EventBus.reels_spun.disconnect(cb)
	assert_true(r["ok"])
	assert_eq(got.size(), 1)
	var p: Dictionary = got[0]
	assert_eq(p["grid"], ["seal", "seal", "seal", "seal", "seal", "seal", "seal", "seal", "seal"])
	assert_eq(p["wild_cells"], [0, 1, 2, 3, 4, 5, 6, 7, 8] as Array[int])
	assert_eq((p["wins"] as Array).size(), ReelSystem.line_defs().size())
	assert_eq(Run.blood - blood, int(ReelSystem.symbol_def("blood")["amount"]) * ReelSystem.line_defs().size())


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
		wilds += (g as Array).count("seal")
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
		w += g.count("seal")
	var ws := ReelSystem.symbol_weights()
	var tot := 0.0
	for x: Variant in ws:
		tot += float(x)
	var p := float(ws[ReelSystem.symbol_ids().find("seal")]) / tot
	assert_almost_eq(w / float(n), p, 0.004)
