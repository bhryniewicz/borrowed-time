extends GutTest
# Przegrupowanie (spotkanie regroup, encounters/regroup.gd) i poziom Maszyny (machine_level.gd): trzy rozne opcje,
# kazdy efekt, zamienniki, wyjscie bez wyboru, zapis w srodku, boty, dane.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Regroup := preload("res://scripts/systems/encounters/regroup.gd")
const Level := preload("res://scripts/systems/machine_level.gd")
const PATH := "phase.route.encounters.regroup."
const PICK: StringName = &"regroup_pick"
const LEAVE: StringName = &"leave_encounter"
const NAMES := ["regroup_picked", "machine_leveled", "machine_repaired", "encounter_closed", "encounter_resolved",
	"sand_added"]
const PLAN := [
	{"kind": "wave", "count": 1, "stops": [], "template": "standard"},
	{"kind": "wave", "count": 1, "stops": ["regroup"], "template": "standard"},
	{"kind": "wave", "count": 1, "stops": [], "template": "standard"},
	{"kind": "horde", "count": 1, "stops": [], "template": ""},
]

var rec: RefCounted
var _floors: Dictionary


func before_each() -> void:
	_floors = DB.floors
	rec = Recorder.new(NAMES)


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()
	DB.floors = _floors


func _of(event: String) -> Array:
	return rec.call(&"of", event)


func _met() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]["encounter"]


func _pick(index: int) -> bool:
	return bool(GameAPI.decide({"id": PICK, "params": {"index": index}})["ok"])


## Staje na przystanku; `setup` zmienia stan tuz przed wejsciem.
func _start(setup: Callable = Callable(), over: Dictionary = {}, life_seed: int = Flow.SEED) -> void:
	Flow.start(over, [PLAN, PLAN], life_seed)
	assert_true(Flow.until(PhaseSystem.CLEARED))
	if setup.is_valid():
		setup.call()
	Flow.go_on()
	assert_eq(Run.phase.phase, PhaseSystem.ENCOUNTER)


## Opcja `id` z wejscia, na ktorym na pewno jest (waga reszty znikoma).
func _with(id: String, setup: Callable = Callable(), over: Dictionary = {}) -> Dictionary:
	_start(setup, {PATH + "options.%s.weight" % id: 1000000}.merged(over))
	return _met()["data"]["options"].filter(func(o: Dictionary) -> bool: return o["id"] == id)[0]


func test_three_different_options_for_free() -> void:
	var seen := {}
	for s in 25:
		_start(Callable(), {}, s)
		var options: Array = _met()["data"]["options"]
		var ids := {}
		for o: Dictionary in options:
			ids[o["id"]] = true
			seen[o["id"]] = true
			for key: String in ["name_key", "desc_key"]:
				assert_ne(tr(o[key]), o[key], "tekst %s" % o[key])
			assert_false(tr(o["desc_key"]).format(o["desc_args"]).contains("{"), o["desc_key"])
		assert_eq([options.size(), ids.size()], [3, 3])
		var acts := GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == PICK)
		assert_eq(acts.map(func(a: Dictionary) -> Dictionary: return a["preview"]), options)
		assert_true(acts.all(func(a: Dictionary) -> bool: return a["enabled"] and a["cost"].is_empty()))
		Flow.stop()
	assert_eq(seen.size(), Regroup.OPTIONS.size())


func test_service_repairs_everything() -> void:
	var o := _with("service", func() -> void:
		var m := Run.machines.instances[0]
		m.hp = 0.0
		Run.machines.break_down(m))
	assert_eq([o["kind"], o["amount"], o["fallback"]], ["repair", 1, false])
	var scrap := Run.scrap
	assert_true(_pick(o["index"]))
	assert_true(Run.machines.instances.all(func(m: MachineSystem.MachineInst) -> bool:
		return m.hp == m.hp_max and not MachineHealth.is_broken(m)))
	assert_eq([Run.scrap, _of("machine_repaired").back()["by"]], [scrap, "regroup"])
	assert_false(_pick(o["index"]), "tylko jeden wybor")
	assert_eq(_met()["result"]["id"], "service")
	assert_eq(_of("encounter_resolved").size(), 0)


func test_upgrade_raises_power_and_health() -> void:
	var o := _with("upgrade")
	var m := Run.machines.get_inst(o["machine"])
	var hit := Run.traps.hit_damage(m)
	var hp := m.hp_max
	assert_eq([o["kind"], o["level_from"], o["level_to"], o["hp_from"]], ["upgrade", 1, 2, hp])
	assert_true(_pick(o["index"]))
	assert_eq([m.level, m.hp_max, m.hp], [2, o["hp_to"], float(o["hp_to"])])
	assert_almost_eq(float(m.hp_max), hp * (1.0 + float(DB.balance.get_value("phase.machine_level.hp_pct"))), 0.51)
	assert_almost_eq(Run.traps.hit_damage(m), hit * (1.0 + float(DB.balance.get_value("phase.machine_level.power_pct"))),
		0.01)
	assert_eq(_of("machine_leveled").back()["level_to"], 2)
	assert_eq(GameAPI.snapshot()["run"]["machines"].filter(func(j: Dictionary) -> bool:
		return j["id"] == m.id)[0]["level"], 2)


func test_level_stops_at_max_and_broken_stays_broken() -> void:
	_start()
	var m := Run.machines.instances[0]
	m.hp = 0.0
	Run.machines.break_down(m)
	for _i in Level.max_level() + 2:
		Level.up(m, &"test")
	assert_eq([m.level, m.hp, MachineHealth.is_broken(m)], [Level.max_level(), 0.0, true])
	assert_false(Level.upgradable().has(m))
	assert_eq(_of("machine_leveled").size(), Level.max_level() - 1)


func test_fallbacks_when_nothing_to_do() -> void:
	var o := _with("service")
	assert_eq([o["kind"], o["amount"], o["fallback"]], ["scrap", 2, true])
	var scrap := Run.scrap
	assert_true(_pick(o["index"]))
	assert_eq(Run.scrap, scrap + 2)
	Flow.stop()
	o = _with("upgrade", func() -> void:
		for m in Run.machines.instances:
			m.level = Level.max_level())
	assert_eq([o["kind"], o["crystal"], o["fallback"], o["machine"]], ["crystal", "quartz", true, -1])
	var had := Run.crystal_count(&"quartz")
	assert_true(_pick(o["index"]))
	assert_eq(Run.crystal_count(&"quartz"), had + 1)


## Kazda waluta i krysztal; rodzaj zamiennika sie nie powtarza.
func test_supplies() -> void:
	for row: Dictionary in DB.balance.get_value(PATH + "supplies"):
		var all: Array = (DB.balance.get_value(PATH + "supplies") as Array).map(func(r: Dictionary) -> Dictionary:
			return r.merged({"weight": 1000000 if r["kind"] == row["kind"] else 0.000001}, true))
		var o := _with("supplies", func() -> void:
			Run.machines.instances[0].hp -= 1.0, {PATH + "supplies": all})
		assert_eq(o["kind"], row["kind"])
		assert_between(int(o["amount"]), int(row["min"]), int(row["max"]))
		var crystal: bool = o["kind"] == "crystal"
		var have := func() -> int:
			return Run.crystal_count(&"quartz") if crystal else Run.currency_value(StringName(str(o["kind"])))
		var before: int = have.call()
		assert_true(_pick(o["index"]))
		assert_eq(have.call(), before + int(o["amount"]), row["kind"])
		Flow.stop()
	_start()
	for _i in 300:
		var kinds: Array = Regroup.draw()["options"].map(func(d: Dictionary) -> String: return d["kind"])
		if kinds.any(func(k: String) -> bool: return kinds.count(k) > 1):
			fail_test("powtorzony rodzaj: %s" % [kinds])
			return


func test_rest_adds_floor_time() -> void:
	var o := _with("rest")
	var sand := Run.sand_ticks
	assert_true(_pick(o["index"]))
	assert_eq(Run.sand_ticks - sand, DB.balance.s_to_ticks(float(DB.balance.get_value(PATH + "options.rest.seconds"))))
	assert_eq(_of("sand_added").back()["source"], "regroup")
	Flow.stop()
	_start(Callable(), {"phase.time_sources": ["reels"]})
	assert_false(_met()["data"]["options"].any(func(d: Dictionary) -> bool: return d["id"] == "rest"))


func test_leave_without_choice_gives_nothing() -> void:
	_start()
	var before := [Run.blood, Run.souls, Run.scrap, Run.crystals.duplicate(), Run.sand_ticks]
	assert_true(Flow.act(LEAVE))
	assert_eq([Run.blood, Run.souls, Run.scrap, Run.crystals, Run.sand_ticks], before)
	assert_eq([_of("regroup_picked").size(), _of("encounter_closed").back()["used"]], [0, false])
	assert_eq(Run.phase.phase, PhaseSystem.BREAK)


func test_save_in_the_middle_then_pick() -> void:
	for used: bool in [false, true]:
		var o := _with("upgrade")
		if used:
			assert_true(_pick(o["index"]))
		var before := JSON.stringify(Run.snapshot())
		var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
		assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
		assert_true(JSON.stringify(Run.snapshot()) == before, "po wczytaniu")
		if not used:
			assert_true(_pick(o["index"]))
		assert_eq(Run.machines.get_inst(o["machine"]).level, 2)
		assert_true(Flow.act(LEAVE))
		Flow.stop()


func test_bots_pick_and_go() -> void:
	for bot: BotBase in [BotBase.new(3), BotRandom.new(3)]:
		_start()
		bot.phase_step()
		assert_ne(Run.phase.phase, PhaseSystem.ENCOUNTER)
		Flow.stop()
	assert_eq(_of("regroup_picked").size(), 2)


func test_validate() -> void:
	var keys: Dictionary = DB._string_keys()
	assert_eq(Regroup.validate("x", keys) + Level.validate(), [] as Array[String])
	DB.balance.override(PATH + "options.rest.seconds", 0)
	DB.balance.override(PATH + "options.service.weight", 0)
	DB.balance.override(PATH + "options.upgrade.fallback", {"kind": "nope"})
	DB.balance.override(PATH + "supplies", [])
	DB.balance.override("phase.machine_level.max", 0)
	assert_eq((Regroup.validate("x", keys) + Level.validate()).size(), 6)
