extends GutTest
# Rozporzadzenia od kontrolera (ControllerVisit, YearsSystem, DecreeOffer): liczba drukow, bezpieczniki, kazda kara,
# zapis, pauza, druk dla UI. Przeplyw wizyty: test_controller_visit.gd.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const EVENTS := ["controller_visit", "shackle_offer", "shackle_picked", "shackle_skipped", "decree_expired",
	"reels_spun", "descend_offered", "wave_paid", "reward_offered", "crystal_destroyed", "machine_dismantled"]
const VISIT := {"id": "controller", "weight": 1, "visit": true}
const DUD := {"id": "dud", "weight": 1}
const RICH := 200

var rec: Recorder = null


func before_each() -> void:
	rec = Recorder.new(EVENTS)


func after_each() -> void:
	rec.stop()
	Flow.stop()


## Petla pietra bez bezpiecznikow i bez opoznienia.
func _start(extra: Dictionary = {}) -> void:
	var o := {"reels.visit.delay_s": 0.0, "reels.visit.min_spins_between": 0, "reels.visit.max_per_floor": 1000,
		"reels.visit.first_floor_min_spins": 0, "reels.visit.extra_chance": 0.0, "reels.bonus.spins": 0}
	o.merge(extra, true)
	Flow.start(o)


## Majatek, przy ktorym kazda kara jest wykonalna.
func _fill() -> void:
	Run.blood = RICH
	Run.souls = RICH
	Run.scrap = RICH
	_give_perk(&"mercy_ledger")
	for id: StringName in _tier_one().slice(0, 2):
		Run.machines.build(id, true)
	Run.add_crystal(&"quartz", 4, &"test")


func _tier_one() -> Array:
	return DB.all(&"machines").filter(func(d: MachineDef) -> bool: return d.tier == 1).map(
		func(d: MachineDef) -> StringName: return d.id)


func _give_perk(id: StringName) -> void:
	Run.perks.append(id)
	Run.effects.apply_perk(id)


## Wizyta n kontrolerow -> otwarta oferta.
func _trigger(n: int) -> void:
	var cells: Array[int] = []
	cells.assign(range(n))
	Run.years_sys.visit.request(cells, Run.reels.spins)
	GameAPI.advance(1)


func _cards() -> Array:
	return Run.years_sys.offer.get("cards", [])


## Otwiera wybor z jedna, wskazana kara.
func _offer(id: StringName) -> Dictionary:
	var o := DecreeOffer.build(DB.get_def(&"decrees", id) as DecreeDef)
	assert_false(o.is_empty(), "%s wykonalne" % id)
	var ys := Run.years_sys
	ys.pending.append({"stage": 0, "n": 1, "of": 1, "source": ControllerVisit.SOURCE, "controllers": 1})
	ys.offer = {"cards": [String(id)], "stage": 0, "n": 1, "of": 1, "source": ControllerVisit.SOURCE,
		"decrees": {String(id): o}}
	Hourglass.push_pause(YearsSystem.OVERLAY_PICK)
	return o


func _choose(index: int = 0) -> Dictionary:
	return GameAPI.decide({"id": "pick_shackle", "params": {"shackle": _cards()[index]}})


func _available(id: StringName) -> bool:
	return not DecreeOffer.build(DB.get_def(&"decrees", id) as DecreeDef).is_empty()


# --- wyzwalacz -------------------------------------------------------------------------------------------------

func test_controllers_to_cards() -> void:
	for pair: Array in [[1, 3], [2, 2], [3, 1], [5, 1]]:
		_start()
		_fill()
		_trigger(pair[0])
		assert_eq(_cards().size(), pair[1], "%d kontrolerow" % pair[0])
		var o: Dictionary = rec.of("shackle_offer").back()
		assert_eq((o["decrees"] as Dictionary).size(), int(pair[1]), "w petli pietra same kary")
		assert_true((o["tags"] as Array).all(func(t: String) -> bool: return t == "decree"))


func test_old_shackles_stay_in_the_pool_outside_floor_loop() -> void:
	var seen := {}
	for life_seed in 12:
		GameAPI.start_life({"seed": life_seed, "overrides": {"reels.visit.delay_s": 0.0}})
		assert_false(PhaseSystem.on())
		_fill()
		_trigger(1)
		assert_eq(_cards().size(), 3)
		for c: String in _cards():
			seen[(Run.years_sys.offer["decrees"] as Dictionary).has(c)] = true
		assert_false(_cards().has("block_perk"), "bez pieter blokada nie ma konca")
		assert_false(_cards().has("end_floor"))
	assert_eq(seen.size(), 2, "i Kajdany, i kary")


func test_one_controller_brings_others() -> void:
	_start({"reels.visit.extra_chance": 1.0})
	var g: Array[String] = ["dud", "controller", "dud", "dud", "dud", "dud", "dud", "dud", "dud"]
	ControllerVisit.bring_more(g, 3)
	assert_eq(ControllerVisit.cells_in(g, 3).size(), 3)
	var clean: Array[String] = ["dud", "dud", "dud"]
	ControllerVisit.bring_more(clean, 3)
	assert_eq(ControllerVisit.cells_in(clean, 3).size(), 0)


func test_fuses() -> void:
	_start({"reels.visit.first_floor_min_spins": 3, "reels.visit.min_spins_between": 4, "reels.visit.max_per_floor": 2})
	_fill()
	var visit := Run.years_sys.visit
	for i in 2:
		assert_false(ReelSystem.symbol_ids().has("controller"), "pietro 1, krecenie %d" % (i + 1))
		Run.reels.spins += 1
	assert_true(ReelSystem.symbol_ids().has("controller"), "od 3. krecenia")
	assert_eq(ReelSystem.symbol_ids().size(), ReelSystem.symbol_weights().size())
	for round_n in 2:
		Run.reels.spins += 1
		_trigger(1)
		assert_false(visit.allowed())
		Run.years_sys.offer = {}
		Run.years_sys.pending.clear()
		Hourglass.pop_pause(YearsSystem.OVERLAY_PICK)
		for i in 3:
			Run.reels.spins += 1
			assert_false(visit.allowed(), "za wczesnie po poprzedniej")
		Run.reels.spins += 1
		assert_eq(visit.allowed(), round_n == 0, "limit 2 na pietro")
	Run.phase._enter_floor(2)
	assert_true(visit.allowed(), "nowe pietro zeruje limit, bez progu pietra 1")
	Flow.act(&"start_wave")
	assert_false(visit.allowed(), "w walce bez kontrolera")


func test_real_spin_in_floor_loop() -> void:
	_start({"reels.symbols": [VISIT]})
	_fill()
	var r := GameAPI.decide({"id": "pull_lever"})
	assert_eq((r["result"]["visit_cells"] as Array).size(), 9)
	GameAPI.advance(1)
	assert_eq(_cards().size(), 1)


# --- decyzja i pauza -------------------------------------------------------------------------------------------

func test_pause_and_only_pick_actions() -> void:
	_start()
	_fill()
	_trigger(1)
	assert_true(Hourglass.is_paused_by(&"shackles"))
	var sand := Run.sand_ticks
	GameAPI.advance(200)
	assert_eq(Run.sand_ticks, sand)
	var ids := {}
	for a in GameAPI.available_actions():
		ids[String(a["id"])] = true
		if a["id"] == &"pick_shackle":
			assert_eq(a["preview"]["id"], a["params"]["shackle"])
	assert_eq(ids.keys(), ["pick_shackle", "open_menu"])
	assert_false(bool(GameAPI.decide({"id": "pull_lever"})["ok"]))
	var first := str(_cards()[0])
	BotBase.new(1).years_step()
	assert_eq(_cards(), [])
	assert_eq(rec.of("shackle_picked")[0]["shackle"], first, "bot bierze pierwszy druk")
	assert_eq(rec.of("shackle_picked")[0]["decree"]["id"], first)
	assert_false(Hourglass.is_paused_by(&"shackles"))


func test_card_has_everything_the_screen_reads() -> void:
	_start()
	_fill()
	for loc: String in ["pl", "en"]:
		TranslationServer.set_locale(loc)
		for d: DecreeDef in DB.all(&"decrees"):
			_offer(d.id)
			var form: Dictionary = ChoiceOffers.shackles()[0]
			assert_eq(form["key"], String(d.id))
			assert_ne(str(form["name"]), "")
			assert_false(str(form["desc"]).contains("{"), str(form["desc"]))
			assert_true(UiAssets.has(StringName(str(form["photo"]))), "%s: %s" % [d.id, form["photo"]])
			gut.p("%s: %s | %s | %s" % [d.id, form["name"], form["desc"], form["photo"]])
			Run.years_sys.offer = {}
			Run.years_sys.pending.clear()
			Hourglass.pop_pause(YearsSystem.OVERLAY_PICK)
	TranslationServer.set_locale("en")


# --- kary ------------------------------------------------------------------------------------------------------

func test_block_perk_until_next_floor() -> void:
	_start()
	assert_false(_available(&"block_perk"), "bez perkow")
	_give_perk(&"quartz_seed")
	assert_false(_available(&"block_perk"), "perk jednorazowy nie ma czego wylaczyc")
	var base := Run.effects.stat(&"souls_mult_penance")
	_give_perk(&"mercy_ledger")
	var with_perk := Run.effects.stat(&"souls_mult_penance")
	assert_gt(with_perk, base)
	assert_eq(str(_offer(&"block_perk")["perk"]), "mercy_ledger")
	_choose()
	assert_eq(Run.effects.stat(&"souls_mult_penance"), base)
	assert_true(Run.perks.has(&"mercy_ledger"), "perk zostaje u gracza")
	assert_eq(Run.snapshot()["years_state"]["shackles"][0]["perk"], "mercy_ledger")
	assert_false(_available(&"block_perk"), "juz zablokowany")
	Run.phase._enter_floor(2)
	assert_eq(Run.effects.stat(&"souls_mult_penance"), with_perk)
	assert_eq(rec.of("decree_expired")[0]["perk"], "mercy_ledger")
	assert_eq(Run.snapshot()["years_state"]["shackles"], [])


func test_block_keeps_used_hooks_and_rescues() -> void:
	_start()
	Run.perks.append(&"mercy_ledger")
	var src := PerkBlock.source_of(&"mercy_ledger")
	Run.effects.apply_effect({"type": "extra_life_minute_once", "value": 60}, src)
	Run.effects.apply_effect({"type": "once_per_life", "event": "wave_cleared", "uses": 2,
		"effect": {"type": "add_scrap", "value": 1}}, src)
	Run.effects.take_rescue()
	EventBus.emit(&"wave_cleared", {})
	assert_eq(Run.scrap, 1)
	var stash := PerkBlock.block(&"mercy_ledger")
	EventBus.emit(&"wave_cleared", {})
	assert_eq(Run.scrap, 1, "zablokowany hook milczy")
	PerkBlock.restore(stash)
	assert_eq(Run.effects.rescues_left(), 0, "zuzyty ratunek nie wraca")
	EventBus.emit(&"wave_cleared", {})
	EventBus.emit(&"wave_cleared", {})
	assert_eq(Run.scrap, 2, "zostalo jedno uzycie")


func test_take_machine_returns_crystals() -> void:
	_start()
	while Run.machines.instances.size() > 1:
		Run.machines.dismantle(Run.machines.instances.back().id)
	assert_false(_available(&"take_machine"), "ostatniej nie zabiera")
	Run.machines.build(_tier_one()[0], true)
	for m in Run.machines.instances:
		m.crystal = &"quartz"
	var scrap := Run.scrap
	var o := _offer(&"take_machine")
	assert_eq(o["crystals"], ["quartz"])
	_choose()
	assert_null(Run.machines.get_inst(int(o["machine"])))
	assert_eq(Run.machines.instances.size(), 1)
	assert_eq(Run.crystal_count(&"quartz"), 1)
	assert_eq(Run.scrap, scrap, "bez zwrotu")
	assert_eq(rec.count("crystal_destroyed"), 0)
	assert_eq(str(rec.of("machine_dismantled").back()["cause"]), "decree")


func test_take_best_machine_loses_crystals() -> void:
	_start()
	var ids: Array = _tier_one().filter(func(id: StringName) -> bool:
		return not Run.machines.instances.any(func(m: MachineSystem.MachineInst) -> bool: return m.def_id == id))
	DB.override_def("machines/%s" % ids[1], "cost_blood", 100000)
	Run.machines.build(ids[0], true)
	var best := Run.machines.build(ids[1], true)
	best.crystal = &"quartz"
	assert_eq(int(_offer(&"take_best_machine")["machine"]), best.id)
	_choose()
	assert_null(Run.machines.get_inst(best.id))
	assert_eq(Run.crystal_count(&"quartz"), 0)
	assert_eq(rec.count("crystal_destroyed"), 1)


func test_take_crystals_stock_first() -> void:
	_start()
	assert_false(_available(&"take_crystal"))
	if Run.machines.instances.is_empty():
		Run.machines.build(_tier_one()[0], true)
	var m := Run.machines.instances[0]
	m.crystal = &"quartz"
	m.crystals_extra = [&"quartz"] as Array[StringName]
	Run.add_crystal(&"quartz", 1, &"test")
	Run.add_crystal(&"quartz", 1, &"test", true)
	var o := _offer(&"take_crystals")
	assert_eq(int(o["n"]), 3)
	_choose()
	assert_eq(Run.crystal_count(&"quartz"), 0)
	assert_eq(m.crystals().size(), 1, "trzeci z pulapki")


func test_take_currency_shows_exact_amount() -> void:
	_start()
	for id: StringName in [&"take_blood", &"take_souls", &"take_scrap"]:
		var cur := (DB.get_def(&"decrees", id) as DecreeDef).currency
		Run.set(cur, 0)
		assert_false(_available(id), "%s bez waluty" % id)
		Run.set(cur, RICH)
		var o := _offer(id)
		assert_between(int(o["n"]), 1, RICH)
		_choose()
		assert_eq(Run.currency_value(cur), int(o["left"]))


func test_end_floor_goes_to_descent_without_pay() -> void:
	_start()
	var blood := Run.blood
	_offer(&"end_floor")
	_choose()
	assert_true(Run.is_alive)
	assert_eq(Run.phase.phase, PhaseSystem.OFFER)
	assert_true(Hourglass.is_paused_by(Hourglass.PAUSE_PHASE_OFFER))
	assert_eq(rec.count("wave_paid") + rec.count("reward_offered"), 0)
	assert_eq(Run.blood, blood)
	assert_false(Flow.act(&"stay_floor"))
	assert_true(Flow.act(&"descend_floor"))
	assert_eq(Run.phase.depth, 2)
	assert_false(Hourglass.is_paused())
	assert_false(_available(&"end_floor"), "ostatniego pietra nie konczy")


func test_poor_player_gets_only_doable_offers() -> void:
	_start()
	while Run.machines.instances.size() > 1:
		Run.machines.dismantle(Run.machines.instances.back().id)
	Run.scrap = 1  # ponizej have_min: tylko jako uzupelnienie
	Run.blood = 0
	Run.souls = 0
	for i in 20:
		var kinds := DecreeOffer.roll(3, []).keys().map(func(k: StringName) -> String: return String(k))
		kinds.sort()
		assert_eq(kinds, ["end_floor", "take_scrap"])


func test_nothing_to_take_does_not_stop_the_game() -> void:
	_start()
	Run.phase._enter_floor(2)
	while Run.machines.instances.size() > 1:
		Run.machines.dismantle(Run.machines.instances.back().id)
	Run.scrap = 0
	Run.blood = 0
	Run.souls = 0
	_trigger(1)
	assert_false(bool(rec.of("controller_visit")[0]["offer"]))
	assert_eq(rec.count("shackle_skipped"), 1)
	assert_false(Hourglass.is_paused())
	assert_false(Run.years_sys.visit.active())


# --- zapis -----------------------------------------------------------------------------------------------------

func test_save_with_open_offer_and_blocked_perk() -> void:
	_start()
	_fill()
	var with_perk := Run.effects.stat(&"souls_mult_penance")
	_offer(&"block_perk")
	_choose()
	_trigger(2)
	assert_eq(_cards().size(), 2)
	var before := JSON.stringify(Run.snapshot())
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_eq(JSON.stringify(Run.snapshot()), before)
	assert_true(Hourglass.is_paused_by(&"shackles"))
	assert_true(bool(_choose()["ok"]))
	Run.phase._enter_floor(2)
	assert_eq(Run.effects.stat(&"souls_mult_penance"), with_perk, "blokada wygasa takze po wczytaniu")


func test_data_is_valid() -> void:
	assert_eq(DecreeOffer.validate(DB._string_keys()), [])
	assert_eq(DB.all(&"decrees").size(), 9)
	for d: DecreeDef in DB.all(&"decrees"):
		assert_eq(d._validate().size(), 0, String(d.id))
