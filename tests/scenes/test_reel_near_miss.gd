extends GutTest
# „Prawie trafione” automatu (ReelNearMiss, decyzja autora 23.12.2026) – tylko pokaz: warunek, zgodność bębnów
# z wynikiem logiki, czasy, ukrycie wyniku do zatrzymania ostatniego bębna.

const SPINS := 400
const STEP := 1.0 / 30.0

var _rm := false


func before_each() -> void:
	Save.enabled = false
	_rm = Settings.reduce_motion
	Settings.reduce_motion = false
	GameAPI.start_life({"seed": 11})


func after_each() -> void:
	Settings.reduce_motion = _rm
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _panel() -> SidePanelJ4:
	var p := SidePanelJ4.new()
	p.size = Vector2(SidePanelJ4.frame_width(), 1080)
	add_child_autofree(p)
	p.reels().set_process(false)
	return p


## Kolejne prawdziwe wyniki (bez bonusu i Ocalonych na głowie), aż `ok` zwróci true.
func _pull_until(grid: ReelGrid, ok: Callable) -> Dictionary:
	for _i in SPINS:
		Run.reels.survivor_pending = 0
		Run.reels.mode = ReelSystem.MODE_NORMAL
		Run.years_sys.visit = ControllerVisit.new()  # bez wizyty kontrolera – blokowałaby wajchę
		Run.sand_ticks = DB.balance.s_to_ticks(100000.0)
		Run.blood = 100000
		if grid != null:
			grid.skip_play()
		var p: Dictionary = GameAPI.decide({"id": "pull_lever"})["result"]
		if ok.call(ReelNearMiss.from_payload(p)):
			return p
	return {}


func _shown(grid: ReelGrid) -> Array:
	return range(9).map(func(i: int) -> String: return grid._cell_sym(i))


## Czy do bonusu brakuje jednego symbolu na prawym bębnie – policzone niezależnie, z opisu reguły.
func _one_missing(g: Array, sym: String) -> bool:
	var one := false
	for l: Variant in ReelSystem.line_defs():
		var left := (l as Array).filter(func(c: int) -> bool: return c % 3 < 2)
		var n := left.filter(func(c: int) -> bool: return str(g[c]) == sym).size()
		if n == 3:
			return false
		one = one or (n == 2 and left.size() == 2)
	return one


func test_detected_only_when_one_symbol_missing() -> void:
	var s := ReelSystem.bonus_trigger_sym()
	var lines := ReelSystem.line_defs()
	var g := ["x", "x", "x", s, s, "x", "x", "x", "x"]
	var n := ReelNearMiss.find(g, lines, s, 3, 2)
	assert_eq(n.get("have"), [3, 4], "dwa stojące symbole")
	assert_eq(n.get("targets"), [5], "brakujące pole")
	assert_false(bool(n["hit"]))
	g[5] = s
	assert_true(bool(ReelNearMiss.find(g, lines, s, 3, 2)["hit"]), "trzeci wchodzi")
	assert_eq(ReelNearMiss.find([s, "x", "x", "x", "x", "x", "x", "x", "x"], lines, s, 3, 2), {}, "brakuje dwóch")
	assert_eq(ReelNearMiss.find([s, "x", s, "x", "x", "x", "x", "x", "x"], lines, s, 3, 2), {},
		"brakuje pola na bębnie, który już stoi")
	assert_eq(ReelNearMiss.find([s, "x", "x", s, "x", "x", "x", "x", "x"], lines, s, 3, 2), {}, "pionowo 2/3 – stoi")
	assert_eq(ReelNearMiss.find([s, s, "x", s, "x", "x", s, "x", "x"], lines, s, 3, 2), {}, "bonus już trafiony")
	assert_eq(ReelNearMiss.find([s, "x", s, "x", "x", "x", "x", "x", "x"], lines, s, 3, 1).get("targets"), [1],
		"cofany środkowy bęben")
	# inny próg: 4 bębny, linia z 4 pól
	assert_eq(ReelNearMiss.find([s, s, s, "x"], [[0, 1, 2, 3]], s, 4, 3).get("targets"), [3], "3 z 4")
	assert_eq(ReelNearMiss.find([s, s, "x", "x"], [[0, 1, 2, 3]], s, 4, 3), {}, "2 z 4")
	var seen := 0
	for _i in SPINS:
		var p := _pull_until(null, func(_n: Dictionary) -> bool: return true)
		var near := ReelNearMiss.from_payload(p)
		assert_eq(not near.is_empty(), _one_missing(p["grid"], s), "siatka %s" % str(p["grid"]))
		if not near.is_empty():
			seen += 1
			assert_eq(bool(near["hit"]), bool(p["bonus_triggered"]), "trafienie = bonus z logiki")
	gut.p("prawie trafione: %d / %d" % [seen, SPINS])
	assert_gt(seen, 0)


func test_wild_does_not_count() -> void:
	var s := ReelSystem.bonus_trigger_sym()
	assert_eq(ReelNearMiss.find([s, "seal", "x", "x", "x", "x", "x", "x", "x"], ReelSystem.line_defs(), s, 3, 2), {},
		"Pieczęć nie zastępuje symbolu bonusu")


func test_reels_show_logic_result_on_hit_and_miss() -> void:
	var grid := _panel().reels()
	var s := ReelSystem.bonus_trigger_sym()
	for want: bool in [true, false]:
		var p := _pull_until(grid, func(n: Dictionary) -> bool: return not n.is_empty() and bool(n["hit"]) == want)
		assert_false(p.is_empty(), "jest wynik hit=%s" % want)
		var pl := grid.play()
		assert_true(pl.near_slow)
		assert_almost_eq(pl.last_stop(), ReelPlay.STOPS_S[2] + ReelNearMiss.EXTRA_S, 0.001)
		assert_true(ReelNearMiss.secret, "wynik ukryty, dopóki bęben się kręci")
		var m := grid.motion_of(2)
		var v := m.speed(m.t1 - ReelNearMiss.DEC_S + 0.05)
		while grid.play_time() < pl.last_stop() - STEP:
			grid._process(STEP)
			var now := m.speed(grid.play_time())
			if grid.play_time() > m.t1 - ReelNearMiss.DEC_S + 0.05:
				assert_lte(now, v + 0.01, "coraz wolniej")
				v = now
		assert_eq(_shown(grid), p["grid"], "zatrzymany bęben = wynik logiki (hit=%s)" % want)
		for r: int in [-1, 3]:
			assert_ne(grid._sym(2, r - m.n), s, "pole obok wyniku nie udaje symbolu bonusu")
		grid._process(STEP * 2.0)
		assert_true(ReelNearMiss.secret, "panel nie zdradza wyniku do końca pokazu")
		grid._process(pl.settle_s)
		assert_false(grid.spinning)
		assert_eq(_shown(grid), p["grid"], "spoczynek = wynik logiki (hit=%s)" % want)
		assert_eq(pl.bonus_entry, want, "trafienie → fanfara bonusu")
		grid._process(pl.end_s)
		assert_false(ReelNearMiss.secret, "po pokazie wynik jawny")


func test_ordinary_spin_keeps_timing() -> void:
	var grid := _panel().reels()
	_pull_until(grid, func(n: Dictionary) -> bool: return n.is_empty())
	assert_eq(grid.play().stops, ReelPlay.STOPS_S)
	assert_eq(grid.extra_s(), 0.0)
	assert_true(ReelNearMiss.secret, "zwykłe pociągnięcie też nie zdradza wyniku")
	grid._process(grid.play().end_s)
	assert_false(ReelNearMiss.secret)


func test_reduce_motion_does_not_extend() -> void:
	Settings.reduce_motion = true
	var grid := _panel().reels()
	for want: bool in [true, false]:
		var p := _pull_until(grid, func(n: Dictionary) -> bool: return not n.is_empty() and bool(n["hit"]) == want)
		var pl := grid.play()
		assert_false(pl.near.is_empty(), "podświetlenie symboli zostaje")
		assert_eq(pl.stops, ReelPlay.STOPS_S, "bez wydłużenia")
		var plain := p.duplicate(true)
		plain["mode"] = ReelSystem.MODE_BONUS  # spin bez „prawie trafione” – ta sama oś
		if not want:
			assert_eq(pl.end_s, ReelPlay.from_payload(plain).end_s, "czas pociągnięcia jak zwykle")
		assert_false(ReelNearMiss.secret)
		assert_eq(_shown(grid), p["grid"])
