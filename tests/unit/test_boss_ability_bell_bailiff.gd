extends GutTest
# Komornik z dzwonami: progi zycia -> zapowiedz -> obstawa wskazanym wejsciem. Falszywy ctx i prawdziwa walka.

const Ability := preload("res://scripts/systems/boss_abilities/bell_bailiff.gd")
const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const ID := "bell_bailiff"
const HP := 100000
const RUSH := "set_creatures_speed_mult"

var cfg: Dictionary = {}
var spawned: Array = []
var told: Array = []
var fired: Array = []
var rushed: Array = []
var rec: RefCounted = null


func before_each() -> void:
	cfg = DB.boss_ability(ID).duplicate(true)
	spawned = []
	told = []
	fired = []
	rushed = []
	rec = Recorder.new(["boss_ability_announced", "boss_ability_fired", "victim_arrived"])


func after_each() -> void:
	rec.call(&"stop")


func _fake(rush: bool = true, entrances: int = 3) -> Dictionary:
	var list := range(entrances).map(func(i: int) -> Dictionary:
		return {"index": i, "path_id": ["nw", "n", "e"][i], "x": 10.0 * i, "y": 5.0, "active": true})
	var ctx := {
		"entrances": func() -> Array: return list,
		"spawn_creatures": func(w: String, n: int, e: int) -> int:
			spawned.append([w, n, e])
			return n,
		"announce": func(k: String, a: Dictionary, s: float) -> void: told.append([k, a, s]),
		"emit": func(e: String, d: Dictionary) -> void: fired.append([e, d]),
	}
	if rush:
		ctx[RUSH] = func(m: float, s: float) -> bool:
			rushed.append([m, s])
			return true
	return ctx


func _make(rush: bool = true, entrances: int = 3) -> RefCounted:
	var a := Ability.new()
	a.setup(_fake(rush, entrances), cfg)
	return a


func _run(a: RefCounted, seconds: float) -> void:
	for _i in DB.balance.s_to_ticks(seconds):
		a.call(&"tick", DB.balance.tick_seconds)


func _lead() -> float:
	return float(cfg["lead_s"])


func test_preview_lists_every_bell_with_its_entrance() -> void:
	var p: Array = _make().preview()
	assert_eq(p.size(), 5)
	assert_eq(p.slice(0, 3).map(func(r: Dictionary) -> int: return r["args"]["pct"]), [75, 50, 25])
	var names := p.slice(0, 3).map(func(r: Dictionary) -> String: return r["args"]["entrance"])
	assert_eq(names, [tr("BOSS_BELL_BAILIFF_AT_TOP_LEFT"), tr("BOSS_BELL_BAILIFF_AT_TOP"),
		tr("BOSS_BELL_BAILIFF_AT_RIGHT")])
	for row: Dictionary in p:
		var text := tr(row["text_key"]).format(row["args"])
		assert_false(text.contains("{"), text)
		assert_ne(text, str(row["text_key"]), "klucz jest w strings.csv")
	assert_eq(_make(false).preview().size(), 4, "bez metody ctx nie obiecujemy przyspieszenia")


func test_threshold_warns_first_then_rings() -> void:
	var a := _make()
	a.on_fight_start()
	a.on_hp_changed(76.0, 100.0)
	_run(a, 1.0)
	assert_eq(told.size(), 0)
	assert_eq(a.snapshot()["next_at_pct"], 0.75)
	a.on_hp_changed(75.0, 100.0)
	_run(a, 1.0)
	assert_eq(told.size(), 1)
	assert_eq(told[0][2], _lead())
	assert_eq(spawned, [])
	var s: Dictionary = a.snapshot()
	assert_eq(s["phase"], "ringing")
	assert_eq(s["targets"][0]["path_id"], "nw")
	_run(a, _lead())
	assert_eq(spawned, [["light", 2, 0]])
	assert_eq(rushed, [[float(cfg["rush_mult"]), float(cfg["rush_s"])]])
	a.on_hp_changed(74.0, 100.0)
	_run(a, _lead() * 2.0)
	assert_eq(spawned.size(), 1, "kazdy dzwon bije raz")


func test_one_big_hit_rings_bells_one_after_another() -> void:
	var a := _make(false)
	a.on_hp_changed(10.0, 100.0)
	_run(a, _lead() + 0.5)
	assert_eq(spawned.size(), 1)
	_run(a, _lead() * 2.0 + 1.0)
	assert_eq(spawned, [["light", 2, 0], ["medium", 2, 1], ["heavy", 2, 2]])
	assert_eq(a.snapshot()["phase"], "done")


func test_killing_boss_during_warning_silences_bells() -> void:
	var a := _make()
	a.on_hp_changed(20.0, 100.0)
	_run(a, 1.0)
	a.on_fight_end(true)
	assert_eq(spawned, [])
	assert_eq(fired, [["bells_silenced", {"count": 3}]])
	assert_eq(a.snapshot()["targets"], [])


func test_floor_without_paths() -> void:
	var a := _make(true, 0)
	assert_eq(a.preview().size(), 5)
	a.on_hp_changed(70.0, 100.0)
	_run(a, _lead() + 0.5)
	assert_eq(spawned, [["light", 2, -1]])


func test_state_survives_json() -> void:
	var a := _make()
	a.on_hp_changed(40.0, 100.0)
	_run(a, _lead() + 1.0)
	var b := _make()
	b.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
	assert_eq(JSON.stringify(b.snapshot()), JSON.stringify(a.snapshot()))


func test_real_fight_spawns_escort_at_shown_entrance() -> void:
	Flow.start({"phase.paths.enabled": true, "phase.boss.mini_hp": HP, "phase.floor_time_s.min": 600,
		"phase.floor_time_s.max": 600}, [[{"kind": "horde", "count": 1}], [{"kind": "wave", "count": 1}]])
	Run.phase.bosses.floor_id = ID
	Run.phase.ability.prepare(Run.phase.ability_boss())
	var before: Dictionary = GameAPI.snapshot()["run"]["phase"]["boss"]["ability"]
	assert_eq(before["id"], ID)
	assert_true(Flow.until(PhaseSystem.HORDE))
	GameAPI.advance(1)
	var boss: VictimSystem.VictimInst = Run.phase.ability.ctx.victim()
	Run.traps.hurt(boss, boss.hp_max * 0.3, Run.machines.instances[0], &"single")
	GameAPI.advance(2)
	assert_eq((rec.call(&"of", "boss_ability_announced") as Array).size(), 1)
	GameAPI.advance(DB.balance.s_to_ticks(_lead() + 1.0))
	var rung: Array = rec.call(&"of", "boss_ability_fired")
	assert_eq(rung.size(), 1)
	assert_eq(rung[0]["ability"], "bell_rung")
	assert_eq(rung[0]["path_id"], before["state"]["bells"][0]["path_id"])
	var came := (rec.call(&"of", "victim_arrived") as Array).filter(func(v: Dictionary) -> bool:
		return v["weight"] == "light" and v["path_id"] == rung[0]["path_id"])
	assert_eq(came.size(), 2, "obstawa wchodzi wskazanym wejsciem")
	var v := Run.chute.victim_at_ring(int(came[0]["victim"]))
	assert_almost_eq(v.speed, PhaseSystem.RoomLayout.speed_of(v) * float(cfg["rush_mult"]), 0.001)
	assert_almost_eq(boss.speed, PhaseSystem.RoomLayout.speed_of(boss), 0.001, "boss idzie swoim tempem")
	Flow.stop()
