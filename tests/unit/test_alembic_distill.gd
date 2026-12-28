extends GutTest
# Destylacja dalej w Alembiku (AlembicDistill, decyzja autora 23–24.12.2026): zbieram / gram dalej o calosc, bez
# limitu prob, malejaca szansa, porazka = przepada wszystko; sukces = krysztal nie gorszy zastepuje zawartosc.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	DB.balance.override("hourglass.start_sand", 900)
	DB.balance.override("phase.clock.runs_in_prep", true)  # zegar leci przed fala (stojacy zegar: test_play_wait)
	GameAPI.start_life({"seed": 71})
	rec = Recorder.new(["alembic_ready", "alembic_collected", "alembic_distill_started", "alembic_distilled"])


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _odds(p: float) -> void:
	DB.balance.override("survivors.distill.chances", [p])
	DB.balance.override("survivors.distill.chance_tail_mult", 1.0)


## Kazdy sukces daje podany krysztal.
func _always(crystal: String) -> void:
	DB.balance.override("survivors.distill.weights", [{crystal: 1}])


## Gotowe naczynie z podanym krysztalem.
func _ready_with(crystal: String) -> void:
	var w := {}
	for r: Variant in DB.alembic_weights(&"common"):
		w[r] = 1 if str(r) == crystal else 0
	DB.balance.override("survivors.alembic_weights.common", w)
	Run.survivors.brew(Run.survivors.spawn(10))
	GameAPI.advance(Run.survivors.alembic_ticks())


func _act(id: StringName) -> Dictionary:
	return GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == id)[0]


func _do(id: String) -> Dictionary:
	return GameAPI.decide({"id": id, "params": {"cauldron": 0}})


func _state() -> Dictionary:
	return Run.snapshot()["alembic"]["chambers"][0]


func test_choice_appears_when_ready() -> void:
	assert_false(bool(_act(&"alembic_distill")["enabled"]))
	assert_eq(_do("alembic_distill")["reason"], "not_available")
	_ready_with("quartz")
	assert_true(bool(_act(&"alembic_collect")["enabled"]))
	var a := _act(&"alembic_distill")
	assert_true(bool(a["enabled"]))
	assert_eq(a["cost"], {})
	var d: Dictionary = _state()["distill"]
	assert_eq(a["preview"], d)
	assert_eq(d["crystal"], "quartz")
	assert_eq(int(d["amount"]), 1)
	assert_eq(int(d["try"]), 1)
	assert_false(bool(d["in_play"]))
	assert_eq(float(d["chance"]), AlembicDistill.chance(0))
	assert_not_null(DB.crystal(StringName(str(d["next"]["crystal"]))))
	var pool: Array = d["pool"]
	assert_eq(pool.size(), DB.all(&"crystals").size(), "beben widzi wszystkie krysztaly")
	for p: Dictionary in pool:
		assert_eq(float(p["weight"]), float(AlembicDistill.weights(0)[p["crystal"]]))


func test_win_raises_and_asks_again() -> void:
	_odds(1.0)
	_ready_with("quartz")
	var next: Dictionary = _state()["distill"]["next"]
	var r: Dictionary = _do("alembic_distill")["result"]
	assert_true(bool(r["success"]))
	assert_eq(r["from"], {"crystal": "quartz", "amount": 1})
	assert_eq(r["crystal"], next["crystal"], "wynik z gory = wynik proby")
	assert_eq(rec.call(&"of", "alembic_distill_started")[0]["next"], next)
	assert_eq(rec.call(&"of", "alembic_distilled")[0], r)
	var ch := _state()
	assert_eq(ch["state"], "ready")
	assert_eq(ch["result"], next["crystal"])
	assert_true(bool(ch["distill"]["in_play"]))
	assert_eq(int(ch["distill"]["level"]), 1)
	assert_true(bool(_act(&"alembic_collect")["enabled"]))
	assert_true(bool(_act(&"alembic_distill")["enabled"]))
	assert_eq(Run.crystals.size(), 0, "nic nie trafia do zapasu przed zebraniem")
	assert_eq(rec.call(&"count", "alembic_ready"), 1)


func test_no_try_limit_and_result_replaces() -> void:
	_odds(1.0)
	_always("onyx")
	_ready_with("quartz")
	for i in 20:
		assert_true(bool(_do("alembic_distill")["ok"]), "proba %d" % (i + 1))
	var d: Dictionary = _state()["distill"]
	assert_eq(d["crystal"], "onyx")
	assert_eq(int(d["level"]), 20)
	assert_eq(int(d["amount"]), 1, "wynik zastepuje zawartosc, nie dodaje")
	_do("alembic_collect")
	assert_eq(Run.crystal_count(&"onyx"), 1)
	var ev: Dictionary = rec.call(&"of", "alembic_collected")[0]
	assert_eq(int(ev["amount"]), 1)
	assert_eq(int(ev["level"]), 20)
	assert_false(bool(ev["auto"]))
	assert_eq(_state()["state"], "empty")


func _top() -> String:
	return str((DB.balance.get_value("survivors.distill.rank") as Array)[-1])


## Szczyt kolejnosci destylacji = krysztal o najwyzszym rarity w data/crystals.
func test_top_matches_crystal_defs() -> void:
	for res: Resource in DB.all(&"crystals"):
		var d := res as CrystalDef
		assert_eq(AlembicDistill.is_top(d.id), String(d.id) == _top())
		assert_true(d.rarity < DB.crystal(StringName(_top())).rarity or AlembicDistill.is_top(d.id), String(d.id))


func test_top_crystal_is_collected_at_once() -> void:
	_odds(1.0)
	_always(_top())
	_ready_with("quartz")
	var r: Dictionary = _do("alembic_distill")["result"]
	assert_true(bool(r["success"]) and bool(r["auto"]))
	assert_eq([r["crystal"], r["next"], r["next_chance"]], [_top(), {}, 0.0])
	assert_eq(Run.crystals, {StringName(_top()): 1})
	assert_eq(rec.call(&"of", "alembic_distilled")[0], r)
	var got: Array = rec.call(&"of", "alembic_collected")
	assert_eq(got.size(), 1)
	assert_eq([got[0]["crystal"], got[0]["amount"], got[0]["level"], got[0]["auto"]], [_top(), 1, 1, true])
	assert_eq(_state()["state"], "empty")
	assert_false(bool(_act(&"alembic_collect")["enabled"]))
	assert_false(bool(_act(&"alembic_distill")["enabled"]))
	assert_true(bool(Run.survivors.can_alembic()["ok"]), "naczynie wolne")


## Najlepszy prosto z saczenia: czeka na odslone, bez destylacji – takze po wczytaniu zapisu.
func test_brewed_top_crystal_only_collects() -> void:
	_ready_with(_top())
	for loaded in 2:
		var a := _act(&"alembic_distill")
		assert_false(bool(a["enabled"]))
		assert_eq(a["why_disabled"], AlembicDistill.WHY_NO_DISTILL)
		var d: Dictionary = _state()["distill"]
		assert_eq([d["top"], d["chance"], d["next"]], [true, 0.0, {}])
		assert_eq(Save.apply_run_dict(Save.run_to_dict()), "")
	assert_true(bool(_do("alembic_collect")["ok"]))
	assert_eq(Run.crystal_count(StringName(_top())), 1)


func test_loss_takes_everything() -> void:
	_odds(1.0)
	_always("onyx")
	_ready_with("quartz")
	_do("alembic_distill")
	_odds(0.0001)
	var souls := Run.souls
	var r: Dictionary = _do("alembic_distill")["result"]
	assert_false(bool(r["success"]))
	assert_eq(r["from"]["crystal"], "onyx")
	assert_eq(r["crystal"], "")
	assert_eq(int(r["amount"]), 0)
	assert_eq(_state()["state"], "empty")
	assert_eq(Run.crystals.size(), 0)
	assert_eq(Run.souls, souls)
	assert_eq(_do("alembic_collect")["reason"], "not_available")
	assert_true(bool(Run.survivors.can_alembic()["ok"]), "naczynie wolne")
	assert_eq(GameAPI.end_life(&"test")["alembic_distill"], {"tries": 2, "wins": 1, "lost": 1})


func test_chance_falls_with_every_try() -> void:
	var prev := 1.0
	var low := float(DB.balance.get_value("survivors.distill.chance_min"))
	for level in 30:
		var p := AlembicDistill.chance(level)
		assert_true(p < prev or is_equal_approx(p, low), "poziom %d: %s po %s" % [level, p, prev])
		assert_gte(p, low)
		assert_almost_eq(p * 100.0, roundf(p * 100.0), 0.0001, "pelne procenty = liczba na ekranie")
		prev = p
	assert_eq(AlembicDistill.validate(), [])


func test_shown_chance_matches_rolls() -> void:
	Rng.set_seed(42)
	for level in 4:
		var hits := 0
		for _i in 10000:
			hits += int(Rng.roll(AlembicDistill.STREAM, AlembicDistill.chance(level)))
		assert_almost_eq(hits / 10000.0, AlembicDistill.chance(level), 0.015)


## Kazda proba: wynik sukcesu zgodny z wagami z danych, takze za koncem tabeli.
func test_results_match_weights() -> void:
	Rng.set_seed(42)
	var c := SurvivorSystem.Cauldron.new()
	c.result = &"quartz"  # najgorszy – pula pelna
	var rows: Array = DB.balance.get_value("survivors.distill.weights")
	for level in rows.size() + 1:
		c.level = level
		var hits := {}
		for _i in 10000:
			AlembicDistill.roll_next(c)
			hits[String(c.next_result)] = int(hits.get(String(c.next_result), 0)) + 1
		var w: Dictionary = rows[mini(level, rows.size() - 1)]
		var total := 0.0
		for id: Variant in w:
			total += float(w[id])
		assert_eq(hits.size(), w.size())
		for id: Variant in w:
			assert_almost_eq(int(hits.get(id, 0)) / 10000.0, float(w[id]) / total, 0.015, "%d %s" % [level, id])


## Pula naczynia = wiersz wag bez krysztalow gorszych niz zawartosc; snapshot pokazuje to samo.
func test_pool_excludes_worse_crystals() -> void:
	var order: Array = DB.balance.get_value("survivors.distill.rank")
	_ready_with("quartz")
	var c := Run.survivors.cauldrons[0]
	for level in 5:
		c.level = level
		var row := AlembicDistill.weights(level)
		for i in order.size():
			c.result = StringName(str(order[i]))
			var got := {}
			for p: Dictionary in _state()["distill"]["pool"]:
				got[p["crystal"]] = p["weight"]
			assert_eq(got.size(), order.size() - i, "%s, poziom %d" % [order[i], level])
			for id: Variant in order.slice(i):
				assert_eq(float(got.get(id, 0.0)), float(row[id]), "waga %s bez zmian" % id)
	c.result = &"opal"
	var last: Array = _state()["distill"]["pool"]
	assert_eq(last.size(), 1)
	assert_eq(last[0]["crystal"], "opal")


## 10 000 losowan na krysztal: nigdy gorszy, a czestosci = wagi po renormalizacji.
func test_result_never_worse_than_vessel() -> void:
	Rng.set_seed(42)
	var order: Array = DB.balance.get_value("survivors.distill.rank")
	var row := AlembicDistill.weights(0)
	var c := SurvivorSystem.Cauldron.new()
	for i in order.size() - 1:  # najlepszy nie ma nastepnej proby
		c.result = StringName(str(order[i]))
		var hits := {}
		for _i in 10000:
			AlembicDistill.roll_next(c)
			hits[String(c.next_result)] = int(hits.get(String(c.next_result), 0)) + 1
		var total := 0.0
		for id: Variant in order.slice(i):
			total += float(row[id])
		for k in order.size():
			var share := int(hits.get(order[k], 0)) / 10000.0
			if k < i:
				assert_eq(share, 0.0, "%s gorszy niz %s" % [order[k], order[i]])
			else:
				assert_almost_eq(share, float(row[order[k]]) / total, 0.015, "%s -> %s" % [order[i], order[k]])


func _chain(rng_seed: int) -> Array[String]:
	Rng.set_seed(rng_seed)
	var c := SurvivorSystem.Cauldron.new()
	c.result = &"quartz"
	var out: Array[String] = []
	for level in 12:
		c.level = level
		if AlembicDistill.is_top(c.result):
			break
		AlembicDistill.roll_next(c)
		assert_gte(AlembicDistill.rank(c.next_result), AlembicDistill.rank(c.result), "jakosc nie spada")
		c.result = c.next_result
		out.append(String(c.result))
	return out


func test_chain_is_deterministic() -> void:
	var seen := {}
	for s in 20:
		var a := _chain(s)
		assert_eq(a, _chain(s), "ziarno %d" % s)
		seen[str(a)] = true
	assert_gt(seen.size(), 1, "rozne ziarna daja rozne ciagi")


func test_old_save_with_worse_next_rerolls() -> void:
	_ready_with("onyx")
	Run.survivors.cauldrons[0].next_result = &"quartz"  # zapis sprzed reguly rank
	assert_eq(Save.apply_run_dict(Save.run_to_dict()), "")
	var next := StringName(str(_state()["distill"]["next"]["crystal"]))
	assert_gte(AlembicDistill.rank(next), AlembicDistill.rank(&"onyx"))


func test_validate_rank() -> void:
	DB.balance.override("survivors.distill.rank", ["quartz", "garnet", "amethyst", "onyx", "onyx"])
	assert_eq(AlembicDistill.validate().size(), 2, "zdublowany onyks i brak opalu")


func test_own_stream() -> void:
	_ready_with("quartz")
	var before := Rng.state()["streams"] as Dictionary
	_do("alembic_distill")
	var after := Rng.state()["streams"] as Dictionary
	for k: Variant in before:
		if str(k) == "distill":
			assert_ne(after[k], before[k])
		else:
			assert_eq(after[k], before[k], "strumien %s przesuniety" % k)


func test_save_in_play_keeps_state_and_outcome() -> void:
	_odds(1.0)
	_ready_with("quartz")
	_do("alembic_distill")
	DB.balance.override("survivors.distill.chances", [0.5])
	var d := Save.run_to_dict()
	var before := _state()
	var r1: Dictionary = _do("alembic_distill")["result"]
	assert_eq(Save.apply_run_dict(d), "")
	assert_eq(_state()["distill"], before["distill"])
	assert_eq(_do("alembic_distill")["result"], r1, "wczytanie nie daje nowego rzutu")


func test_old_save_ready_vessel_gets_next() -> void:
	_ready_with("garnet")
	Run.survivors.cauldrons[0].next_result = &""  # zapis sprzed destylacji
	assert_eq(Save.apply_run_dict(Save.run_to_dict()), "")
	var next: Dictionary = _state()["distill"]["next"]
	assert_true(AlembicDistill.weights(0).has(next["crystal"]))
	assert_eq(int(next["amount"]), 1)
	assert_true(bool(_act(&"alembic_distill")["enabled"]))


func test_old_souls_result_cannot_distill() -> void:
	DB.balance.override("survivors.alembic_weights.common", {"souls_x3": 1})
	Run.survivors.brew(Run.survivors.spawn(10))
	GameAPI.advance(Run.survivors.alembic_ticks())
	Run.survivors.cauldrons[0].result = DB.ALEMBIC_SOULS
	Run.survivors.cauldrons[0].next_result = &""
	Run.survivors.after_load()
	var a := _act(&"alembic_distill")
	assert_false(bool(a["enabled"]))
	assert_eq(a["why_disabled"], AlembicDistill.WHY_NO_DISTILL)
	assert_true(bool(_act(&"alembic_collect")["enabled"]))


func test_bots_only_collect_by_default() -> void:
	_ready_with("quartz")
	var bot := BotBase.new(1)
	assert_eq(bot.legal_of(&"alembic_collect").size(), 1)
	assert_eq(bot.legal_of(&"alembic_distill").size(), 0)
	bot.allow_distill = true
	assert_eq(bot.legal_of(&"alembic_distill").size(), 1)
