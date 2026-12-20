extends GutTest
# Automat 3×3 – symbol Ocalonego (linia res survivor -> survivor_pending -> akcja reels_survivor_pick
# executioner / confessor / alembic; zdarzenie reels_survivor_picked; snapshot reels.survivor_*).

const SURV_GRID := ["survivor", "survivor", "survivor", "key", "skull", "crown", "soul", "blood", "skull"]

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
	# w tych testach rekrutacja nie zalezy od wolnych Maszyn (osobny test wlacza wymog)
	DB.balance.override("helpers.require_free_machine", false)


func after_each() -> void:
	for sig: StringName in [&"reels_spun", &"reels_survivor_picked"]:
		if EventBus.is_connected(sig, _on_event):
			EventBus.disconnect(sig, _on_event)
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _on_event(p: Dictionary) -> void:
	_events.append(p)


## Wymusza nastepny zwykly spin z linia ocalonych (worek: tylko survivor).
func _force_survivor_spin() -> Dictionary:
	DB.balance.override("reels.symbols", [{"id": "survivor", "weight": 1, "res": "survivor", "amount": 1, "grade": 3}])
	var r: Dictionary = GameAPI.decide({"id": "pull_lever"})
	return r


func _pick(target: String) -> Dictionary:
	return GameAPI.decide({"id": "reels_survivor_pick", "params": {"target": target}})


func _listed(id: StringName) -> Array:
	return GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == id)


func test_survivor_line_win_from_data() -> void:
	var d := ReelSystem.symbol_def("survivor")
	assert_eq(str(d["res"]), "survivor")
	assert_eq(int(d["grade"]), 3)
	var w := ReelSystem.wins_for(SURV_GRID)
	assert_eq(w.size(), 1)
	assert_eq(w[0]["res"], "survivor")
	assert_eq(int(w[0]["amount"]), 1)
	assert_eq(w[0]["sym"], "survivor")
	assert_eq(ReelSystem.total_of(w), {"blood": 0, "souls": 0, "sand": 0}, "ocalony bez waluty")
	assert_eq(ReelSystem.tier_of(w), ReelSystem.TIER_BIG, "survivor w tier_big_syms")


func test_spin_sets_pending_and_blocks_lever() -> void:
	EventBus.reels_spun.connect(_on_event)
	var r := _force_survivor_spin()
	assert_true(bool(r["ok"]))
	# 8 linii z samych ocalonych (z pionowymi) = 8 Ocalonych
	var lines := ReelSystem.line_defs().size()
	assert_eq(int(r["result"]["survivor_pending"]), lines)
	assert_eq(int(_events[0]["survivor_pending"]), lines)
	assert_eq(_events[0]["survivor_routed"], [])
	assert_eq(Run.reels.survivor_pending, lines)
	var pull: Array = _listed(&"pull_lever")
	assert_false(bool(pull[0]["enabled"]))
	assert_eq(pull[0]["why_disabled"], ReelSystem.WHY_SURVIVOR_PENDING)
	assert_eq(GameAPI.decide({"id": "pull_lever"})["reason"], String(GameAPI.REASON_NOT_AVAILABLE))
	var picks: Array = _listed(ReelSystem.ACTION_SURVIVOR_PICK)
	assert_eq(picks.size(), 3)
	var targets: Array = picks.map(func(a: Dictionary) -> String: return str(a["params"]["target"]))
	assert_eq(targets, ["executioner", "confessor", "alembic"])
	for a: Dictionary in picks:
		assert_eq(a["kind"], ReelSystem.KIND, "boty pomijaja (allow_reels)")
		assert_eq(a["cost"], {})


func test_snapshot_fields() -> void:
	var snap: Dictionary = Run.snapshot()["reels"]
	assert_eq(int(snap["survivor_pending"]), 0)
	assert_false(snap.has("survivor_options"), "opcje tylko w akcjach reels_survivor_pick")
	assert_eq(_listed(ReelSystem.ACTION_SURVIVOR_PICK).size(), 0, "bez Ocalonego brak akcji wyboru")


func test_pick_executioner_recruits_free_helper() -> void:
	_force_survivor_spin()
	var n0: int = Run.helpers.list.size()
	var sand0 := Run.sand_ticks
	var pend := Run.reels.survivor_pending
	EventBus.reels_survivor_picked.connect(_on_event)
	var r := _pick("executioner")
	assert_true(bool(r["ok"]))
	assert_eq(Run.helpers.list.size(), n0 + 1)
	assert_eq(Run.helpers.list[-1].def_id, &"executioner")
	assert_eq(Run.sand_ticks, sand0, "rekrutacja z automatu darmowa")
	assert_eq(Run.reels.survivor_pending, pend - 1)
	assert_eq(_events.size(), 1)
	var p: Dictionary = _events[0]
	assert_eq(p["target"], "executioner")
	assert_true(bool(p["ok"]))
	assert_eq(int(p["helper"]), Run.helpers.list[-1].id)
	assert_eq(int(p["pending"]), pend - 1)
	assert_eq(Run.survivors.cards.size(), 0, "Ocalony nie zostaje na kartach")


func test_pick_confessor() -> void:
	_force_survivor_spin()
	assert_true(bool(_pick("confessor")["ok"]))
	assert_eq(Run.helpers.list[-1].def_id, &"confessor")


func test_pick_alembic_uses_cauldron_and_blocks_when_full() -> void:
	_force_survivor_spin()
	var free := Run.survivors.free_cauldron()
	assert_true(free >= 0, "kociol startowy")
	var r := _pick("alembic")
	assert_true(bool(r["ok"]))
	assert_eq(int(r["result"]["cauldron"]), free)
	assert_eq(Run.survivors.cauldrons[free].survivor.souls_value, ReelSystem.survivor_souls_value())
	assert_eq(Run.survivors.cauldrons[free].survivor.state, SurvivorSystem.AT_ALEMBIC)
	if Run.survivors.free_cauldron() < 0:
		var a: Array = _listed(ReelSystem.ACTION_SURVIVOR_PICK).filter(
			func(x: Dictionary) -> bool: return x["params"]["target"] == "alembic")
		assert_false(bool(a[0]["enabled"]))
		assert_eq(a[0]["why_disabled"], SurvivorSystem.WHY_NO_CAULDRON)
		assert_eq(_pick("alembic")["reason"], String(GameAPI.REASON_NOT_AVAILABLE))


func test_all_picked_unblocks_lever() -> void:
	_force_survivor_spin()
	while Run.reels.survivor_pending > 0:
		assert_true(bool(_pick("executioner")["ok"]))
	assert_eq(_listed(ReelSystem.ACTION_SURVIVOR_PICK).size(), 0)
	assert_true(bool(_listed(&"pull_lever")[0]["enabled"]))


func test_helper_needs_free_machine_like_card() -> void:
	DB.balance.override("helpers.require_free_machine", true)
	_force_survivor_spin()
	for o: Dictionary in ReelSystem.survivor_options():
		if o["id"] == "alembic":
			continue
		var c := Run.helpers.can_add_class(StringName(str(o["id"])))
		assert_eq(bool(o["available"]), bool(c["ok"]), str(o["id"]))
		assert_eq(str(o["why"]), String(c["why"]), str(o["id"]))


func test_no_option_routes_default_without_deadlock() -> void:
	# brak kotlow i brak miejsc na pomocnikow -> Ocalony domyslna trasa (Chor/Prog), wajcha nie staje
	DB.balance.override("helpers.slots_block", true)
	while Run.helpers.can_add():
		Run.helpers.add(&"executioner", HelperSystem.ORIGIN_HIRE)
	Run.survivors.cauldrons.clear()
	assert_false(ReelSystem.survivor_options().any(func(o: Dictionary) -> bool: return bool(o["available"])))
	EventBus.reels_spun.connect(_on_event)
	var r := _force_survivor_spin()
	assert_true(bool(r["ok"]))
	assert_eq(Run.reels.survivor_pending, 0)
	var routed: Array = _events[0]["survivor_routed"]
	assert_eq(routed.size(), ReelSystem.line_defs().size())
	for to: Variant in routed:
		assert_true(["choir", "threshold"].has(str(to)), str(to))
	assert_true(bool(_listed(&"pull_lever")[0]["enabled"]))


func test_bonus_first_then_pick() -> void:
	DB.balance.override("reels.bonus.spins", 1)
	DB.balance.override("reels.bonus.triggers.tier_min", 3)
	_force_survivor_spin()  # 5 linii -> tier 3 -> bonus
	assert_eq(Run.reels.mode, ReelSystem.MODE_BONUS)
	assert_true(Run.reels.survivor_pending > 0)
	assert_true(bool(_listed(&"pull_lever")[0]["enabled"]), "bonus pierwszy")
	for a: Dictionary in _listed(ReelSystem.ACTION_SURVIVOR_PICK):
		assert_false(bool(a["enabled"]))
		assert_eq(a["why_disabled"], ReelSystem.WHY_BONUS_FIRST)
	assert_true(bool(GameAPI.decide({"id": "pull_lever"})["ok"]))
	assert_eq(Run.reels.mode, ReelSystem.MODE_NORMAL)
	assert_true(bool(_pick("confessor")["ok"]))


func test_pending_survives_save() -> void:
	_force_survivor_spin()
	var pend := Run.reels.survivor_pending
	var d := Save.run_to_dict()
	var old := Run.reels
	# apply_run_dict tworzy zycie od nowa (nowy ReelSystem) i wczytuje pola
	assert_eq(Save.apply_run_dict(d), "")
	assert_ne(Run.reels, old)
	assert_eq(Run.reels.survivor_pending, pend)


func test_survivor_pause_known_and_not_saved() -> void:
	assert_true(Hourglass.PAUSE_REASONS.has(Hourglass.PAUSE_REELS_SURVIVOR))
	assert_true(Hourglass.PAUSE_REASONS.has(Hourglass.PAUSE_REELS_SURVIVOR_ANIM))
	# pauza bez czekajacego Ocalonego (np. wiszaca pauza animacji UI) nie wraca z zapisu
	Hourglass.push_pause(Hourglass.PAUSE_REELS_SURVIVOR)
	Hourglass.push_pause(Hourglass.PAUSE_REELS_SURVIVOR_ANIM)
	var s := Hourglass.sand_ticks
	GameAPI.advance(20)
	assert_eq(Hourglass.sand_ticks, s, "pauza wyboru zatrzymuje piasek")
	var d := Save.run_to_dict()
	assert_eq(Save.apply_run_dict(d), "")
	assert_false(Hourglass.is_paused_by(Hourglass.PAUSE_REELS_SURVIVOR), "pending 0 – brak pauzy po wczytaniu")
	assert_false(Hourglass.is_paused_by(Hourglass.PAUSE_REELS_SURVIVOR_ANIM), "pauza UI nie wraca z zapisu")


func test_line_chance_per_spin() -> void:
	# 10 000 spinow z danymi: odsetek spinow z linia ocalonych ~ wartosc analityczna (± 0,3 pp)
	# wild nie zastepuje Ocalonego (reels.wild.except) – pole wilda = "nie Ocalony", wzor _exact_chance bez zmian
	# (linia z samych wildow liczy sie jak all_wild_sym, nie Ocalony)
	DB.balance.override("reels.wild.except", ["survivor"])
	Rng.set_seed(77)
	var hits := 0
	var n := 10000
	for _i in n:
		Run.sand_ticks = DB.balance.s_to_ticks(100000.0)
		Run.reels.survivor_pending = 0
		var r := Run.reels.spin()
		if int(r["survivor_pending"]) > 0 or not (r["survivor_routed"] as Array).is_empty():
			hits += 1
	var ids := ReelSystem.symbol_ids()
	var ws := ReelSystem.symbol_weights()
	var tot := 0.0
	for w: Variant in ws:
		tot += float(w)
	var p := float(ws[ids.find("survivor")]) / tot
	# 5 linii: 3 wiersze rozlaczne + 2 przekatne przez srodek – P(>=1) liczone dokladnie w _exact_chance
	assert_almost_eq(hits / float(n), _exact_chance(p), 0.003)


## P(co najmniej jedna linia ocalonych) dla reels.lines (wiersze, przekatne, kolumny), pola niezalezne z szansa p.
static func _exact_chance(p: float) -> float:
	var miss := 0.0
	# wylicz przez 2^9 ukladow pol (ocalony / nie)
	for mask in 512:
		var pr := 1.0
		for c in 9:
			pr *= p if (mask >> c) & 1 else 1.0 - p
		var any := false
		for l: Array in ReelSystem.line_defs():
			var all_in := true
			for c: Variant in l:
				if not (mask >> int(c)) & 1:
					all_in = false
			any = any or all_in
		if not any:
			miss += pr
	return 1.0 - miss


## Pauzy w _pauses (licznik per powod) – sprawdza brak podwojenia.
func _pause_count(reason: StringName) -> int:
	return int(Hourglass._pauses.get(reason, 0))


func test_pending_survivor_pauses_sand_in_logic() -> void:
	assert_false(Hourglass.is_paused())
	_force_survivor_spin()
	assert_eq(_pause_count(Hourglass.PAUSE_REELS_SURVIVOR), 1, "logika wklada pauze przy czekajacym Ocalonym")
	var s := Hourglass.sand_ticks
	GameAPI.advance(40)
	assert_eq(Hourglass.sand_ticks, s, "headless: piasek stoi jak u gracza")
	while Run.reels.survivor_pending > 1:
		assert_true(bool(_pick("confessor")["ok"]))
		assert_eq(_pause_count(Hourglass.PAUSE_REELS_SURVIVOR), 1, "kolejny Ocalony – pauza trwa, bez podwojenia")
	assert_true(bool(_pick("executioner")["ok"]))
	assert_false(Hourglass.is_paused_by(Hourglass.PAUSE_REELS_SURVIVOR), "ostatni wybor zdejmuje pauze")
	assert_false(Hourglass.is_paused())
	GameAPI.advance(40)
	assert_lt(Hourglass.sand_ticks, s, "piasek znow leci")


func test_routed_survivor_no_pause() -> void:
	DB.balance.override("helpers.slots_block", true)
	while Run.helpers.can_add():
		Run.helpers.add(&"executioner", HelperSystem.ORIGIN_HIRE)
	Run.survivors.cauldrons.clear()
	_force_survivor_spin()
	assert_eq(Run.reels.survivor_pending, 0)
	assert_false(Hourglass.is_paused_by(Hourglass.PAUSE_REELS_SURVIVOR), "domyslna trasa – bez wyboru, bez pauzy")


func test_survivor_pause_survives_save_once() -> void:
	_force_survivor_spin()
	var d := Save.run_to_dict()
	assert_eq(Save.apply_run_dict(d), "")
	assert_eq(_pause_count(Hourglass.PAUSE_REELS_SURVIVOR), 1, "po wczytaniu pauza raz (ze stanu)")
	ReelPause.sync(Run.reels)
	assert_eq(_pause_count(Hourglass.PAUSE_REELS_SURVIVOR), 1, "sync idempotentny")
	while Run.reels.survivor_pending > 0:
		assert_true(bool(_pick("confessor")["ok"]))
	assert_false(Hourglass.is_paused())


func test_survivor_pause_released_on_death() -> void:
	_force_survivor_spin()
	assert_true(Hourglass.is_paused_by(Hourglass.PAUSE_REELS_SURVIVOR))
	GameAPI.end_life(&"test")
	assert_false(Hourglass.is_paused_by(Hourglass.PAUSE_REELS_SURVIVOR), "brak wycieku po smierci")
	GameAPI.start_life({"seed": 101})
	assert_false(Hourglass.is_paused(), "nowe zycie bez pauzy automatu")


func test_pick_actions_preview() -> void:
	_force_survivor_spin()
	for a: Dictionary in _listed(ReelSystem.ACTION_SURVIVOR_PICK):
		var t := str(a["params"]["target"])
		assert_eq(a["label_key"], "ACTION_REELS_SURVIVOR_PICK")
		assert_eq(a["preview"]["target"], t)
		assert_eq(int(a["preview"]["pending"]), Run.reels.survivor_pending)
		assert_eq(a["preview"].has("souls_value"), t == "alembic")
		var o: Dictionary = ReelSystem.survivor_options().filter(
			func(x: Dictionary) -> bool: return x["id"] == t)[0]
		assert_eq(bool(a["enabled"]), bool(o["available"]), t)
