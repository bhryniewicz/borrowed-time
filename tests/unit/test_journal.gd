extends GutTest
# Dziennik (journal_system.gd): obrazenia pulapek i zaklec w zleceniu, bestiariusz w Meta, akcja journal_seen, zapis.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const HP := 100000.0
const PLANS := [[{"kind": "wave", "count": 4}, {"kind": "horde", "count": 2}, {"kind": "horde", "count": 1}],
	[{"kind": "horde", "count": 1}]]

var rec: RefCounted = null


func before_each() -> void:
	rec = Recorder.new(["trap_hit", "journal_discovered", "journal_seen", "victim_arrived"])
	Flow.start({"phase.boss.mini_hp": int(HP)}, PLANS)


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _journal() -> Dictionary:
	return Run.snapshot()["journal"]


## Suma obrazen z trap_hit spelniajacych warunek.
func _dealt(pick: Callable) -> int:
	var out := 0
	for p: Dictionary in rec.call(&"of", "trap_hit"):
		if pick.call(p):
			out += int(p["damage"])
	return out


func _row(list: Array, id: Variant) -> Dictionary:
	for r: Dictionary in list:
		if r["id"] == id:
			return r
	return {}


func _entry(kind: String, id: String) -> Dictionary:
	for g: Dictionary in _journal()["bestiary"]["groups"]:
		for e: Dictionary in g["entries"]:
			if e["kind"] == kind and e["id"] == id:
				return e
	return {}


## Mocny stwor na sali (nie padnie od jednego uderzenia).
func _tough() -> VictimSystem.VictimInst:
	while Run.chute.waiting().is_empty():
		GameAPI.advance(1)
	var v: VictimSystem.VictimInst = Run.chute.waiting()[0]
	TrapSystem.set_hp(v, HP)
	return v


func test_machine_damage_per_copy_and_kind() -> void:
	assert_true(Flow.until(PhaseSystem.WAVE))
	var v := _tough()
	Run.slots_total = 12
	var a := Run.machines.build(&"salt_pump", true)
	var b := Run.machines.build(&"salt_pump", true)
	Run.traps.hurt(v, 10.0, a, &"single")
	Run.traps.hurt(v, 30.0, b, &"single")
	var s: Dictionary = _journal()["stats"]
	for m: MachineSystem.MachineInst in [a, b]:
		var sum := _dealt(func(p: Dictionary) -> bool: return int(p["machine"]) == m.id)
		assert_gt(sum, 0)
		assert_eq(_row(s["machines"], m.id)["damage"], sum)
	var kind := _row(s["machine_kinds"], "salt_pump")
	assert_eq(kind["damage"], _dealt(func(p: Dictionary) -> bool: return str(p["def"]) == "salt_pump"))
	assert_eq(kind["name_key"], (DB.machine(&"salt_pump") as MachineDef).name_key)
	assert_eq(s["machines"][0]["id"], b.id, "najwiecej obrazen na gorze")
	assert_eq(s["total_damage"], _dealt(func(_p: Dictionary) -> bool: return true))


func test_dismantled_machine_keeps_its_damage() -> void:
	assert_true(Flow.until(PhaseSystem.WAVE))
	var v := _tough()
	Run.slots_total = 12
	var m := Run.machines.build(&"salt_pump", true)
	Run.traps.hurt(v, 10.0, m, &"single")
	var before: int = _row(_journal()["stats"]["machines"], m.id)["damage"]
	Run.machines.dismantle(m.id)
	var ability := StringName(str(DB.balance.get_value("trap_abilities.salt_pump.key")))
	Run.traps.field.damage(v, 7.0, m.id, ability)  # umiejetnosc dziala dluzej niz pulapka
	var row := _row(_journal()["stats"]["machines"], m.id)
	assert_false(row["standing"])
	assert_gt(row["damage"], before)
	assert_eq(_journal()["stats"]["other_damage"], 0)


func test_spell_damage_and_casts() -> void:
	assert_true(Flow.until(PhaseSystem.HORDE))
	_tough()
	Run.battle._cast("frenzy", 1)
	Run.battle._cast("bolt", 2)
	Run.battle._cast("cleanup", 1)
	GameAPI.advance(DB.balance.s_to_ticks(2.0))
	var spells: Array = _journal()["stats"]["spells"]
	for id: String in ["bolt", "cleanup"]:
		var sum := _dealt(func(p: Dictionary) -> bool: return str(p["effect"]) == "spell:" + id)
		assert_gt(sum, 0, id)
		assert_eq(_row(spells, id)["damage"], sum, id)
		assert_true(_row(spells, id)["deals_damage"])
	assert_eq(_row(spells, "bolt")["casts"], 1)
	assert_eq(_row(spells, "frenzy")["damage"], 0)
	assert_false(_row(spells, "frenzy")["deals_damage"])
	for i in spells.size() - 1:
		assert_gte(spells[i]["damage"], spells[i + 1]["damage"])


func test_creature_met_once_and_kills_counted() -> void:
	assert_eq(_journal()["bestiary"]["met"], 0)
	assert_false(_journal()["alert"])
	assert_true(Flow.until(PhaseSystem.WAVE))
	var v := _tough()
	var id := String(v.weight_id)
	var e := _entry("creature", id)
	assert_true(e["met"] and e["new"])
	assert_eq(e["kills"], 0)
	Run.traps.hurt(v, HP * 10.0, null, &"test")
	assert_eq(_entry("creature", id)["kills"], 1)
	GameAPI.advance(200)
	var ids: Array = rec.call(&"of", "journal_discovered").map(func(p: Dictionary) -> String: return str(p["id"]))
	assert_eq(ids.count(id), 1, "odkrycie raz")
	assert_eq(ids.size(), Meta.bestiary.size())
	assert_eq(_journal()["stats"]["other_damage"], int(HP), "zrodlo bez wlasciciela")


func test_boss_is_met_as_boss() -> void:
	assert_true(Flow.until(PhaseSystem.HORDE))
	for i in 400:
		if Run.chute.waiting().any(func(v: VictimSystem.VictimInst) -> bool: return v.boss != &""):
			break
		GameAPI.advance(1)
	var boss := str(Run.phase.boss_info()["id"])
	assert_true(_entry("boss", boss)["met"])
	var found: Array = rec.call(&"of", "journal_discovered").filter(
		func(p: Dictionary) -> bool: return p["kind"] == "boss")
	assert_eq(found.size(), 1)
	assert_eq(found[0]["group"], "miniboss")
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		if v.boss != &"":
			Run.traps.hurt(v, HP * 10.0, Run.machines.instances[0], &"single")
	assert_eq(_entry("boss", boss)["kills"], 1)


func test_seen_clears_new_only() -> void:
	assert_eq(GameAPI.decide({"id": "journal_seen"})["reason"], "not_available")
	assert_true(Flow.until(PhaseSystem.WAVE))
	_tough()
	assert_true(_journal()["alert"])
	assert_true(GameAPI.decide({"id": "journal_seen"})["ok"], "takze w walce")
	assert_false(_journal()["alert"])
	assert_gt(_journal()["bestiary"]["met"], 0)
	assert_eq(rec.call(&"of", "journal_seen").size(), 1)


func test_saved_with_run_and_meta() -> void:
	assert_true(Flow.until(PhaseSystem.WAVE))
	var v := _tough()
	Run.traps.hurt(v, 10.0, Run.machines.instances[0], &"single")
	Run.battle._cast("bolt", 1)
	var before := JSON.stringify(_journal())
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	var meta: Dictionary = JSON.parse_string(JSON.stringify(Meta.to_dict()))
	Meta.load_from_dict(meta)
	assert_eq(Save.apply_run_dict(saved), "")
	assert_eq(JSON.stringify(_journal()), before)
	Run.traps.hurt(Run.chute.waiting()[0], 5.0, Run.machines.instances[0], &"single")
	assert_ne(JSON.stringify(_journal()), before, "po wczytaniu dalej zbiera")


func test_new_life_keeps_bestiary_and_clears_stats() -> void:
	assert_true(Flow.until(PhaseSystem.WAVE))
	Run.traps.hurt(_tough(), 10.0, Run.machines.instances[0], &"single")
	var id := String((Run.chute.waiting()[0] as VictimSystem.VictimInst).weight_id)
	Run.traps.hurt(Run.chute.waiting()[0], HP * 10.0, null, &"test")
	var met: int = _journal()["bestiary"]["met"]
	var killed: int = _entry("creature", id)["kills"]
	assert_eq(int(Meta.bestiary[id]), 0, "do Meta dopiero przy rozliczeniu")
	GameAPI.start_life({"seed": 3})
	assert_eq(_journal()["stats"]["total_damage"], 0)
	assert_eq(_journal()["bestiary"]["met"], met)
	assert_gt(killed, 0)
	assert_eq(_entry("creature", id)["kills"], killed)


func test_old_and_broken_meta() -> void:
	Meta.load_from_dict({"schema": Meta.SCHEMA_VERSION})
	assert_eq(Meta.bestiary, {})
	Meta.load_from_dict({"schema": 9, "bestiary": {"light": 2.0}, "bestiary_new": ["light", "nope", "light"]})
	assert_eq(Meta.bestiary, {"light": 2})
	assert_eq(Meta.bestiary_new, ["light"] as Array[String])
	Meta.load_from_dict({"bestiary": [1], "bestiary_new": "x"})
	assert_eq(Meta.bestiary, {})


func test_groups_cover_everything() -> void:
	assert_eq(Run.Journal.validate(DB._string_keys()), [] as Array[String])
	assert_eq(_journal()["bestiary"]["total"], DB.all(&"victims").size() + DB.bosses.size())
	var kept := DB.bestiary
	DB.bestiary = kept.slice(1)
	assert_gt(Run.Journal.validate(DB._string_keys()).size(), 0)
	DB.bestiary = kept
