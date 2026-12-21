extends GutTest
# SurvivorSystem (M6 §12): karta 15 s → Chor, rzadki 30 s → Prog, Chor pelny → Alembik → Prog, karta nie blokuje
# Maszyny, decyzje z karty i z Progu, rozbiorka Maszyny → Prog, Niewinny zawsze Ocalonym (K1).

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	DB.balance.override("survivors.choir_enabled", true)  # 21.12.2026: Chor wylaczony w danych
	Meta.reset()
	GameAPI.start_life({"seed": 61})
	rec = Recorder.new(["survivor_appeared", "survivor_auto_routed", "survivor_to_threshold", "survivor_decided",
		"choir_joined", "alembic_started"])


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _m() -> MachineSystem.MachineInst:
	return Run.machines.instances[0]


func _spawn(weight: StringName = &"medium") -> SurvivorSystem.SurvivorInst:
	return Run.survivors.on_survivor(_m(), Run.victims.make_victim(weight, &"plain"))


func _ticks(key: String) -> int:
	return DB.balance.s_to_ticks(float(DB.balance.get_value(key, 0)))


func test_card_15s_then_choir() -> void:
	var s := _spawn()
	assert_eq(Run.survivors.cards.size(), 1)
	assert_eq(s.state, SurvivorSystem.AT_CARD)
	GameAPI.advance(_ticks("survivors.decide_s") - 1)
	assert_eq(Run.survivors.cards.size(), 1, "przed 15 s karta czeka")
	GameAPI.advance(1)
	assert_eq(Run.survivors.cards.size(), 0)
	assert_eq(Run.survivors.choir.size(), 1)
	assert_eq(Run.choir_count, 1)
	assert_eq(rec.call(&"of", "survivor_auto_routed")[0]["to"], "choir")


func test_rare_30s_then_threshold() -> void:
	var s := _spawn(&"innocent")
	assert_eq(s.kind, SurvivorSystem.KIND_INNOCENT)
	GameAPI.advance(_ticks("survivors.decide_s") + 1)
	assert_eq(Run.survivors.cards.size(), 1, "rzadki nie idzie sam do Choru")
	GameAPI.advance(_ticks("survivors.decide_rare_s") - _ticks("survivors.decide_s"))
	assert_eq(Run.survivors.threshold.size(), 1)
	assert_eq(Run.survivors.choir.size(), 0)
	var p: Dictionary = rec.call(&"of", "survivor_to_threshold")[0]
	assert_eq(p["reason"], "rare_timeout")
	assert_eq(int(Run.snapshot()["survivors"]["threshold_rare"]), 1, "!1 na ROOMS")


func test_choir_full_goes_alembic() -> void:
	for i in Run.survivors.seats():
		Run.survivors.decide(_spawn().id, SurvivorSystem.CHOICE_CHOIR)
	_spawn()
	GameAPI.advance(_ticks("survivors.decide_s"))
	assert_eq(Run.survivors.cauldrons[0].survivor.state, SurvivorSystem.AT_ALEMBIC)
	assert_eq(rec.call(&"of", "survivor_auto_routed").back()["to"], "alembic")


func test_both_full_goes_threshold() -> void:
	for i in Run.survivors.seats():
		Run.survivors.decide(_spawn().id, SurvivorSystem.CHOICE_CHOIR)
	Run.survivors.decide(_spawn().id, SurvivorSystem.CHOICE_ALEMBIC)
	_spawn()
	GameAPI.advance(_ticks("survivors.decide_s"))
	assert_eq(Run.survivors.threshold.size(), 1)
	assert_eq(rec.call(&"of", "survivor_to_threshold")[0]["reason"], "full")


func test_card_does_not_block_machine() -> void:
	_spawn()
	assert_eq(_m().state, MachineSystem.IDLE)
	var place := GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
		return a["id"] == &"place_victim" and bool(a["enabled"]))
	assert_false(place.is_empty(), "Maszyna przyjmuje ofiare mimo karty")
	assert_true(bool(GameAPI.decide({"id": "place_victim", "params": place[0]["params"]})["ok"]))


func test_decide_choir_alembic_recruit() -> void:
	var a := _spawn()
	var b := _spawn()
	var c := _spawn()
	assert_true(bool(GameAPI.decide({"id": "survivor_choir", "params": {"survivor": a.id}})["ok"]))
	assert_true(bool(GameAPI.decide({"id": "survivor_alembic", "params": {"survivor": b.id}})["ok"]))
	var sand := Run.sand_ticks
	var r := GameAPI.decide({"id": "survivor_recruit", "params": {"survivor": c.id, "class": "confessor"}})
	assert_true(bool(r["ok"]))
	assert_eq(Run.sand_ticks, sand - DB.balance.s_to_ticks(Run.helpers.recruit_cost_s()), "−0:15")
	assert_eq(Run.helpers.list.size(), 1)
	assert_eq(Run.survivors.cards.size(), 0)
	var choices: Array = rec.call(&"of", "survivor_decided").map(func(p: Dictionary) -> String: return p["choice"])
	assert_eq(choices, ["choir", "alembic", "recruit"])
	# Drugi kociol jest zajety → survivor_alembic disabled no_cauldron.
	var d := _spawn()
	var al := GameAPI.available_actions().filter(func(x: Dictionary) -> bool:
		return x["id"] == &"survivor_alembic" and int(x["params"]["survivor"]) == d.id)
	assert_eq(al[0]["why_disabled"], SurvivorSystem.WHY_NO_CAULDRON)
	assert_eq(GameAPI.decide({"id": "survivor_alembic", "params": {"survivor": d.id}})["reason"], "not_available")


func test_threshold_decisions() -> void:
	var s := _spawn(&"innocent")
	GameAPI.advance(_ticks("survivors.decide_rare_s"))
	assert_eq(Run.survivors.threshold.size(), 1)
	var r := GameAPI.decide({"id": "survivor_choir", "params": {"survivor": s.id}})
	assert_true(bool(r["ok"]), "decyzja z Progu ta sama akcja")
	assert_eq(Run.survivors.threshold.size(), 0)
	assert_eq(rec.call(&"of", "survivor_decided")[0]["from"], "threshold")


func test_special_cant_be_recruited() -> void:
	var s := _spawn()
	s.kind = SurvivorSystem.KIND_SPECIAL
	s.special = &"gambler"
	var r := GameAPI.available_actions().filter(func(x: Dictionary) -> bool:
		return x["id"] == &"survivor_recruit" and int(x["params"]["survivor"]) == s.id)
	assert_eq(r.size(), 2)
	assert_eq(r[0]["why_disabled"], SurvivorSystem.WHY_CANT_RECRUIT)


func test_dismantle_moves_card_to_threshold() -> void:
	_spawn()
	Run.machines.dismantle(_m().id)
	assert_eq(Run.survivors.threshold.size(), 1)
	assert_eq(rec.call(&"of", "survivor_to_threshold")[0]["reason"], "machine_gone")


func test_innocent_always_survivor() -> void:
	var m := _m()
	var n := 0
	for i in 20:
		m.victims.append(Run.victims.make_victim(&"innocent", &"plain"))
		var o: Dictionary = Run.resolve.resolve(m)[0]
		m.victims.clear()
		if o["outcome"] == "spared":
			n += 1
			assert_true(bool(o["survivor"]), "K1: Niewinny po przezyciu zawsze Ocalonym")
	assert_gt(n, 0)


func test_pause_stops_card_timer() -> void:
	_spawn()
	Hourglass.push_pause(&"debug")
	GameAPI.advance(_ticks("survivors.decide_s") * 2)
	assert_eq(Run.survivors.cards.size(), 1, "C1: timer karty stoi w pauzie")
	Hourglass.pop_pause(&"debug")


func _card_route(id: int) -> String:
	for c: Dictionary in Run.snapshot()["survivors"]["cards"]:
		if int(c["id"]) == id:
			return String(c["route"])
	return "?"


## Q-128: snapshot karty mowi, dokad Ocalony pojdzie po czasie karty – zgodnie z _timeout().
func test_card_route_matches_timeout() -> void:
	var a := _spawn()
	assert_eq(_card_route(a.id), "choir")
	var rare := _spawn(&"innocent")
	assert_eq(_card_route(rare.id), "threshold", "rzadki czeka na Progu")
	Run.survivors.decide(a.id, SurvivorSystem.CHOICE_CHOIR)
	for i in Run.survivors.seats() - 1:
		Run.survivors.decide(_spawn().id, SurvivorSystem.CHOICE_CHOIR)
	var b := _spawn()
	assert_eq(_card_route(b.id), "alembic", "Chor pelny → Alembik")
	Run.survivors.decide(_spawn().id, SurvivorSystem.CHOICE_ALEMBIC)
	assert_eq(_card_route(b.id), "threshold", "Chor i kotly pelne → Prog")
	GameAPI.advance(_ticks("survivors.decide_s"))
	assert_eq(rec.call(&"of", "survivor_auto_routed").back()["to"], "threshold")
	for t: Dictionary in Run.snapshot()["survivors"]["threshold"]:
		assert_eq(String(t["route"]), "threshold")


## Q-128: dochod jednego czlonka Choru = baza rodzaju × choir_income_mult (bez zaokraglenia).
func test_member_income_with_mult() -> void:
	Run.survivors.decide(_spawn().id, SurvivorSystem.CHOICE_CHOIR)
	var inn := _spawn(&"innocent")
	Run.survivors.decide(inn.id, SurvivorSystem.CHOICE_CHOIR)
	var base := float(DB.balance.get_value("survivors.choir_income", 0))
	var base_inn := float(DB.balance.get_value("survivors.choir_income_innocent", 0))
	Run.effects.add_mod(&"choir_income_mult", &"mult", 1.5, &"test:q128")
	var mult := Run.effects.stat(&"choir_income_mult")
	var ch: Dictionary = Run.snapshot()["choir"]
	assert_almost_eq(float(ch["income_per_member"]), base * mult, 0.001)
	assert_almost_eq(float(ch["income_per_innocent"]), base_inn * mult, 0.001)
	for m: Dictionary in ch["members"]:
		var want := base_inn if String(m["kind"]) == "innocent" else base
		assert_almost_eq(float(m["income"]), want * mult, 0.001)
	assert_gt(mult, 1.0, "modyfikator dziala")
	Run.effects.remove_source(&"test:q128")


## Decyzja autora 21.12.2026 (dane domyslne): los Ocalonego = Alembik / Kat / Spowiednik, bez Choru.
func test_default_three_fates_without_choir() -> void:
	DB.reset_overrides()
	var a := _spawn()
	var acts := GameAPI.available_actions().filter(func(x: Dictionary) -> bool:
		return x["kind"] == GameAPI.KIND_SURVIVOR and int(x["params"].get("survivor", -1)) == a.id)
	var fates := acts.map(func(x: Dictionary) -> String: return str(x["params"].get("class", x["id"])))
	fates.sort()
	assert_eq(fates, ["confessor", "executioner", "survivor_alembic"])
	for id: String in ["survivor_choir", "choir_buy_seat"]:
		assert_eq(GameAPI.decide({"id": id, "params": {"survivor": a.id}})["reason"], "not_available")
	assert_eq(_card_route(a.id), "alembic", "bez decyzji: wolny kociol")
	Run.survivors.decide(_spawn().id, SurvivorSystem.CHOICE_ALEMBIC)
	assert_eq(_card_route(a.id), "threshold", "kociol zajety: Prog")
	assert_false(bool(Run.snapshot()["choir"]["choir_enabled"]))
