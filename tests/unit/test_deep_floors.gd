extends GutTest
# Dlugosc przebiegu (phase.floors): base pieter, po bossie pietra base odblokowanie glebi tej postaci w Meta, wybor
# „zamykam / schodze glebiej”, mocniejszy boss na dnie, wyplata zamiast perkow, plany i nazwy wszystkich pieter.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Moves := preload("res://scripts/systems/floor_moves.gd")
const Pool := preload("res://scripts/systems/creature_pool.gd")
const PLAN := [{"kind": "horde", "count": 1}]
const BASE := 2
const DEEP := 4
const WHO := "condemned"

var rec: RefCounted
var _floors: Dictionary


func before_each() -> void:
	_floors = DB.floors
	rec = Recorder.new(["depth_unlocked", "descend_offered", "floor_entered", "boss_spawned", "reward_picked"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()
	DB.floors = _floors


## Zycie z malymi planami; Flow.start zeruje Meta, wiec glebie otwiera dopiero drugi start.
func _start(deep_open: bool, extra: Dictionary = {}) -> void:
	var over := {"phase.floors.base": BASE, "phase.floors.deep": DEEP}.merged(extra, true)
	Flow.start(over, [PLAN, PLAN, PLAN, PLAN])
	if deep_open:
		_open_deep()
		GameAPI.start_life({"seed": Flow.SEED})


func _open_deep(who: String = WHO) -> void:
	Meta.boss_stamps = {who: {str(PhaseSystem.Depth.base()): 1}}


func _stamps() -> Dictionary:
	return Meta.boss_stamps.get(WHO, {})


func _phase() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]


## Przechodzi na pietro base i pokonuje jego bossa.
func _beat_base() -> void:
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_true(Flow.act(PhaseSystem.ACTION_DESCEND))
	if Run.phase.deep_open:
		assert_true(Flow.until(PhaseSystem.OFFER))
	else:
		Flow.until(PhaseSystem.OFFER)


func test_first_win_closes_and_unlocks() -> void:
	_start(false)
	var ahead: Dictionary = _phase()["ahead"]
	assert_eq([ahead["depth"], ahead["boss"], ahead["locked"], ahead["goal"]["depth"]], [2, "main", false, BASE])
	_beat_base()
	assert_false(Run.is_alive, "bez glebi boss konczy przebieg od razu")
	var s := GameAPI.last_summary
	assert_eq([s["reason"], s["outcome"], s["won"]], ["level_closed", "completed", true])
	assert_eq(s["unlocked_floors"], {"from": BASE + 1, "to": DEEP, "lore_key": "LORE_BOSS_%d" % BASE,
		"character": WHO})
	assert_eq([s["floors_news"], Meta.floors_announced], [true, true], "pierwszy raz w calej grze")
	assert_eq(s["unlocked_difficulties"], [], "zostal jeszcze boss na dnie")
	assert_true(PhaseSystem.Depth.is_open(&"condemned"))
	assert_false(PhaseSystem.Depth.is_open(&"butcher"), "kazda postac osobno")
	assert_eq([Meta.boss_stamps, Meta.wins], [{WHO: {str(BASE): 1}}, 1])
	assert_eq(rec.call(&"count", "depth_unlocked"), 1)


func test_locked_depth_is_announced() -> void:
	_start(false)
	Flow.until(PhaseSystem.OFFER)
	Flow.act(PhaseSystem.ACTION_DESCEND)
	var p := _phase()
	assert_eq(p["floors"], {"base": BASE, "deep": DEEP, "deep_open": false})
	assert_eq([p["depths"], p["ahead"]["depth"], p["ahead"]["locked"]], [BASE, BASE + 1, true])


func test_close_after_base_boss() -> void:
	_start(true)
	_beat_base()
	var o: Dictionary = _phase()["offer"]
	assert_eq([o["can_close"], o["can_stay"], o["next_depth"], o["next_boss"]], [true, false, BASE + 1, "mini"])
	assert_eq([o["goal"]["depth"], o["goal"]["boss_name"]], [DEEP, "UI_BOSS_RANDOM_NAME"])
	assert_false(Flow.act(PhaseSystem.ACTION_STAY))
	assert_true(Flow.act(PhaseSystem.ACTION_CLOSE))
	assert_eq(GameAPI.overlay(), &"")
	GameAPI.advance(1)
	assert_eq([Run.end_reason, Meta.wins, _stamps()], [LevelSystem.REASON_CLOSED, 1, {str(BASE): 2}])
	assert_eq(GameAPI.last_summary["unlocked_floors"], {}, "odblokowane juz wczesniej")
	assert_false(Hourglass.is_paused())


func test_close_only_after_base_boss() -> void:
	_start(true)
	assert_false(Flow.act(PhaseSystem.ACTION_CLOSE))
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_false(Flow.act(PhaseSystem.ACTION_CLOSE), "zwykla oferta zejscia")


func test_deeper_to_the_last_boss() -> void:
	_start(true, {"phase.boss.deep_hp_mult": 2.0})
	_beat_base()
	assert_true(Flow.act(PhaseSystem.ACTION_DESCEND))
	assert_eq([Run.phase.depth, Run.phase.depths_total], [BASE + 1, DEEP])
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_false(bool(_phase()["offer"]["can_close"]))
	Flow.act(PhaseSystem.ACTION_DESCEND)
	Flow.until(PhaseSystem.OFFER)
	assert_eq([Run.is_alive, Run.end_reason], [false, LevelSystem.REASON_CLOSED])
	var bosses: Array = rec.call(&"of", "boss_spawned").slice(-DEEP)
	assert_eq(bosses.map(func(b: Dictionary) -> String: return b["kind"]), ["mini", "main", "mini", "main"])
	assert_eq(int(bosses[3]["hp"]), int(bosses[1]["hp"]) * 2)
	assert_eq([_stamps(), Meta.wins], [{str(BASE): 2, str(DEEP): 1}, 1])
	assert_eq(GameAPI.last_summary["unlocked_difficulties"], ["overtime", "special_order"])


## Boss na dnie nic nie doklada: ten sam wiersz premii i ta sama kwota co po zamknieciu na pietrze base.
func test_last_boss_pays_no_extra_shares() -> void:
	var paid := []
	for deeper: bool in [false, true]:
		_start(true, {"share_gamble.offer_chance_finished": 0.0, "life.scars_per_minute": 0.0})
		_beat_base()
		if deeper:
			Flow.act(PhaseSystem.ACTION_DESCEND)
			Flow.until(PhaseSystem.OFFER)
			Flow.act(PhaseSystem.ACTION_DESCEND)
			Flow.until(PhaseSystem.OFFER)
		else:
			Flow.act(PhaseSystem.ACTION_CLOSE)
			GameAPI.advance(1)
		var s := GameAPI.last_summary
		assert_eq([s["outcome"], (Run.phase.main_bosses as Array).size()], ["completed", 1 + int(deeper)])
		paid.append([s["scars_total"], s["scars_bonus"], s["first_bonuses"]])
	assert_gt(int(paid[0][1]), 0)
	assert_eq(paid[1], paid[0])


## Boss pietra base pokonany, smierc nizej: wygrana i premia zostaja, wynik „niezakonczone”; zerwany – bez wygranej,
## ale pieczatka zostaje.
func test_loss_below_keeps_the_win() -> void:
	for reason: StringName in [&"sand_out", LevelSystem.REASON_ABANDONED]:
		_start(true)
		_beat_base()
		Flow.act(PhaseSystem.ACTION_DESCEND)
		var s := GameAPI.end_life(reason)
		var kept := reason == &"sand_out"
		assert_eq([s["won"], s["outcome"]], [kept, "unfinished" if kept else "abandoned"])
		if kept:
			var row: Dictionary = s["scar_rows"].filter(func(r: Dictionary) -> bool: return r["id"] == "finished")[0]
			assert_eq([row["label_key"], row["args"]], ["SCARS_BONUS_MAIN_BOSS_FMT", {"n": BASE}])
			assert_gt(int(row["scars"]), 0)
		assert_eq([Meta.wins, _stamps()], [int(kept), {str(BASE): 2}])


## Pokonani bossowie z umowami z tamtej chwili (oznaki firm) – z prawdziwej petli i po wczytaniu zapisu.
func test_beaten_bosses_remember_firms() -> void:
	_start(true)
	Run.side_deals.voided.assign(["procedure"])
	_beat_base()
	var log: Array = Run.phase.beaten_bosses
	assert_eq(log.back(), {"id": "main", "firms": ["nimbus"]})
	assert_eq(log.size(), BASE)
	var codec := preload("res://scripts/systems/save_codec.gd").new()
	var fields: Dictionary = JSON.parse_string(JSON.stringify(codec.encode_fields(Run.phase)))
	var copy := PhaseSystem.new()
	codec.decode_fields(copy, fields)
	assert_eq(copy.beaten_bosses, log)
	fields.erase("beaten_bosses")
	var old := PhaseSystem.new()
	codec.decode_fields(old, fields)
	assert_eq(old.beaten_bosses, [] as Array[Dictionary], "zapis zycia sprzed tego pola")
	assert_eq(GameAPI.end_life(&"sand_out")["new_marks"], ["nimbus"])


func test_loss_before_base_boss_unlocks_nothing() -> void:
	_start(false)
	var s := GameAPI.end_life(&"sand_out")
	assert_eq([s["won"], s["unlocked_floors"], Meta.boss_stamps], [false, {}, {}])


## Glebia otwarta jedna postacia: druga ma swoj pierwszy przebieg bez wyboru.
func test_deep_is_per_character() -> void:
	_start(true)
	assert_true(bool(_phase()["floors"]["deep_open"]))
	GameAPI.start_life({"seed": Flow.SEED, "character": "butcher"})
	assert_false(bool(_phase()["floors"]["deep_open"]))
	_beat_base()
	assert_eq([Run.is_alive, Run.end_reason], [false, LevelSystem.REASON_CLOSED])
	assert_eq(GameAPI.last_summary["unlocked_floors"]["character"], "butcher")
	assert_true(bool(GameAPI.last_summary["floors_news"]), "nic jeszcze nie bylo ogloszone")
	var open := {}
	for c: Dictionary in GameAPI.snapshot()["characters"]:
		open[c["id"]] = [c["deep_open"], c["done_level"], c["done_max"]]
	assert_eq([open["condemned"], open["butcher"], open["penitent"]], [[true, 1, 2], [true, 1, 2], [false, 0, 2]])


## Punkt i telefon z Kadr raz w calej grze: druga postac otwiera glebie po cichu.
func test_unlock_is_news_only_once() -> void:
	_start(false)
	_beat_base()
	assert_true(bool(GameAPI.last_summary["floors_news"]))
	Meta.load_from_dict(JSON.parse_string(JSON.stringify(Meta.to_dict())))
	assert_true(Meta.floors_announced, "przetrwalo zapis")
	GameAPI.start_life({"seed": Flow.SEED, "character": "butcher"})
	_beat_base()
	var s := GameAPI.last_summary
	assert_eq([s["unlocked_floors"]["character"], s["floors_news"]], ["butcher", false])


func test_old_save_with_open_depth_is_already_announced() -> void:
	var d := Meta.to_dict()
	d.erase("floors_announced")
	for stamps: Dictionary in [{}, {WHO: {"5": 1}}]:
		d["boss_stamps"] = stamps
		Meta.load_from_dict(d)
		assert_eq(Meta.floors_announced, not stamps.is_empty())


func test_stamps_survive_save() -> void:
	Meta.boss_stamps = {WHO: {"5": 2}, "butcher": {"5": 1, "8": 3}}
	var d: Dictionary = JSON.parse_string(JSON.stringify(Meta.to_dict()))
	Meta.reset()
	Meta.load_from_dict(d)
	assert_eq(Meta.boss_stamps, {WHO: {"5": 2}, "butcher": {"5": 1, "8": 3}})


## Zycie zapisane przy krotszym przebiegu dostaje brakujace pietra.
func test_old_run_gets_missing_floors() -> void:
	GameAPI.max_ticks = 0
	GameAPI.start_life({"seed": 3, "overrides": {"phase.floors.base": 3}})
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	DB.reset_overrides()
	assert_eq(Save.apply_run_dict(d), "")
	var base := PhaseSystem.Depth.base()
	assert_eq([Run.phase.depths_total, Run.phase.floor_plans.size()], [base, base])


func test_offer_survives_save_of_deep_run() -> void:
	_start(true)
	_beat_base()
	Flow.act(PhaseSystem.ACTION_DESCEND)
	var before := JSON.stringify(_phase())
	assert_eq(Save.apply_run_dict(JSON.parse_string(JSON.stringify(Save.run_to_dict()))), "")
	assert_eq(JSON.stringify(_phase()), before)


## Dane: plan, nazwa, pula i mnoznik zycia dla kazdego pietra; liczby nie maleja w glab.
func test_every_floor_has_data() -> void:
	var n := PhaseSystem.Depth.deep()
	assert_true(PhaseSystem.Depth.base() < n)
	assert_eq((DB.floors["plans"] as Array).size(), n)
	assert_eq((DB.floors["name_keys"] as Array).size(), n)
	assert_eq((DB.floors["creatures"] as Array).size(), n)
	var mults: Array = DB.balance.get_value("phase.creature.depth_hp_mult")
	assert_eq(mults.size(), n)
	var before := 0
	for d in range(1, n + 1):
		var sum := 0
		for e: Dictionary in PhaseSystem.plan_of(d):
			sum += int(e["count"])
		assert_gt(sum, before)
		before = sum
		assert_gt(float(mults[d - 1]), float(mults[d - 2]) if d > 1 else 0.0)
		assert_ne(tr(Moves.name_key(d)), Moves.name_key(d))
		assert_false(Pool.row(d).is_empty())
	assert_ne(tr("LORE_BOSS_%d" % PhaseSystem.Depth.base()), "LORE_BOSS_%d" % PhaseSystem.Depth.base())


func test_same_first_floors_with_and_without_depth() -> void:
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 5})
	var short := Run.phase.floor_plans.duplicate(true)
	GameAPI.end_life(&"test")
	_open_deep()
	GameAPI.start_life({"seed": 5})
	assert_eq(Run.phase.floor_plans.size(), PhaseSystem.Depth.deep())
	assert_eq(JSON.stringify(Run.phase.floor_plans.slice(1, short.size())), JSON.stringify(short.slice(1)))


func test_supplies_fill_an_empty_pool() -> void:
	var supplies := [{"id": "pay_blood", "currency": "blood", "amount": 70, "icon_id": "icon_blood"},
		{"id": "pay_scrap", "currency": "scrap", "amount": 2, "icon_id": "icon_scrap"}]
	_start(false, {"phase.reward.pool": ["careful_hands"], "phase.reward.supplies": supplies})
	assert_true(Flow.until(PhaseSystem.REWARD))
	var cards: Array = _phase()["reward"]["choices"]
	assert_eq(cards.map(func(c: Dictionary) -> Array: return [c["id"], c["kind"]]),
		[["careful_hands", "perk"], ["pay_blood", "supply"], ["pay_scrap", "supply"]])
	var blood := Run.blood
	assert_true(bool(GameAPI.decide({"id": "pick_reward", "params": {"id": "pay_blood"}})["ok"]))
	assert_eq([Run.blood - blood, Run.perks.size()], [70, 0])
	assert_eq(rec.call(&"of", "reward_picked")[0]["id"], "pay_blood")
