extends GutTest
# Dozorca kotlowni (boss_abilities/boiler_warden.gd): swiatlo latarni, zgaszenie zrywem obrazen, zawory. Najpierw na
# falszywym ctx (polozenia i liczby pod kontrola), na koncu przez hub w prawdziwej walce.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Warden := preload("res://scripts/systems/boss_abilities/boiler_warden.gd")
const DATA := "res://data/boss_abilities/boiler_warden.json"
const BOSS := "boiler_warden"
const DT := 0.05
const HP := 1000.0
const FAR := 5000.0

var cfg: Dictionary = {}
var a: RefCounted = null
var machines: Array = []
var boss_at := Vector2.ZERO
var immune: Array = []
var disabled: Array = []  # [id, s]
var held: Array = []
var canceled: Array = []
var told: Array = []
var fired: Array = []


func before_each() -> void:
	cfg = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	machines = [_m(7, 400.0), _m(3, 100.0), _m(5, 250.0), _m(9, FAR)]
	boss_at = Vector2(100.0, 0.0)
	immune = []
	disabled = []
	held = []
	canceled = []
	told = []
	fired = []
	a = _make()


func _m(id: int, x: float) -> Dictionary:
	return {"index": id, "x": x, "y": 0.0, "alive": true}


func _make() -> RefCounted:
	var ctx := {"machines": func() -> Array: return machines, "boss_pos": func() -> Vector2: return boss_at,
		"boss_hp": func() -> float: return HP, "boss_hp_max": func() -> float: return HP,
		"disable_machine": func(id: int, s: float) -> bool:
			disabled.append([id, s])
			return not immune.has(id),
		"hold_machine": func(id: int) -> bool:
			if immune.has(id):
				return false
			if not held.has(id):
				held.append(id)
			return true,
		"release_machine": func(id: int) -> void: held.erase(id),
		"cancel_announce": func(what: String) -> void: canceled.append(what),
		"announce": func(key: String, args: Dictionary, s: float) -> void: told.append([key, args, s]),
		"emit": func(event: String, data: Dictionary) -> void: fired.append([event, data])}
	var out := Warden.new()
	out.setup(ctx, cfg)
	return out


func _run(seconds: float) -> void:
	for _i in roundi(seconds / DT):
		a.tick(DT)


func _light() -> void:
	a.on_fight_start()
	_run(float(cfg["light_lead_s"]) + DT * 2.0)


func _targets(why: String) -> Array:
	return (a.snapshot()["targets"] as Array).filter(func(t: Dictionary) -> bool: return t["why"] == why).map(
		func(t: Dictionary) -> int: return t["index"])


func _names() -> Array:
	return fired.map(func(f: Array) -> String: return f[0])


func test_before_play_shows_rules_and_numbered_valves() -> void:
	assert_eq(a.preview().size(), 3)
	var s: Dictionary = a.snapshot()
	assert_eq(s["phase"], "idle")
	assert_eq((s["valves"] as Array).map(func(v: Dictionary) -> int: return v["index"]), [3, 5, 7])
	machines[0]["x"] = 0.0  # gracz przestawil Maszyne przed PLAY
	assert_eq(a.snapshot()["valves"][0], {"index": 7, "n": 1})


func test_light_is_announced_then_dims_only_machines_near() -> void:
	a.on_fight_start()
	assert_eq(told[0][0], cfg["light_warn_key"])
	_run(float(cfg["light_lead_s"]) - DT * 2.0)
	assert_eq(disabled, [])
	assert_eq(a.snapshot()["phase"], "lighting")
	_run(DT * 4.0)
	assert_eq(a.snapshot()["phase"], "lit")
	assert_eq(_targets("light"), [3, 5])  # 150 px w swietle, 300 px poza nim
	boss_at = Vector2(FAR, 0.0)
	_run(float(cfg["pulse_s"]) + DT)
	assert_eq(_targets("light"), [9])
	assert_eq(held, [9], "te, ktore zostaly w ciemnosci, od razu dzialaja")
	assert_eq(disabled, [], "swiatlo nie udaje skutku na czas")


func test_light_leaves_min_working_and_skips_immune() -> void:
	machines = [_m(1, 90.0), _m(2, 110.0), _m(3, 150.0)]
	_light()
	assert_eq(_targets("light"), [1, 2])
	machines = [_m(1, 90.0)]
	_run(float(cfg["pulse_s"]) + DT)
	assert_eq(_targets("light"), [])
	machines = [_m(1, 90.0), _m(2, 110.0), _m(9, FAR)]
	immune = [1]
	_run(float(cfg["pulse_s"]) + DT)
	assert_eq(_targets("light"), [2])


func test_no_light_before_boss_is_on_the_road() -> void:
	boss_at = Vector2.INF
	_light()
	assert_eq(_targets("light"), [])


func test_burst_puts_lantern_out_and_it_returns_steady() -> void:
	_light()
	var need := HP * float(cfg["burst_pct"])
	a.on_hp_changed(HP - need * 0.6, HP)
	_run(float(cfg["burst_window_s"]) + DT)
	a.on_hp_changed(HP - need * 1.2, HP)  # pierwsza strata juz sie nie liczy
	assert_eq(a.snapshot()["phase"], "lit")
	a.on_hp_changed(HP - need * 1.7, HP)
	assert_eq(a.snapshot()["phase"], "out")
	assert_eq(_targets("light"), [])
	assert_eq(held, [])
	told.clear()
	_run(float(cfg["out_s"]) - float(cfg["light_lead_s"]) + DT)
	assert_eq(told[0][0], cfg["light_warn_key"])
	_run(float(cfg["light_lead_s"]) + DT)
	assert_eq(a.snapshot()["phase"], "lit")
	a.on_hp_changed(0.1, HP)
	assert_eq(a.snapshot()["phase"], "lit", "zaraz po zapaleniu nie gasnie")


func test_valves_close_left_to_right_after_warning() -> void:
	boss_at = Vector2(-FAR, 0.0)
	_light()
	_run(float(cfg["valve_first_s"]))
	assert_eq(_targets("valve_next"), [3])
	assert_eq(told.back()[1]["n"], 1)
	assert_eq(told.back()[2], float(cfg["valve_lead_s"]))
	assert_eq(disabled, [])
	_run(float(cfg["valve_lead_s"]))
	assert_eq(disabled, [[3, float(cfg["valve_closed_s"])]])
	assert_eq(_targets("valve_closed"), [3])
	_run(float(cfg["valve_every_s"]) + DT)
	assert_eq(disabled.back()[0], 5)
	machines[0]["alive"] = false  # numer 3 zepsuty: wraca numer 1
	_run(float(cfg["valve_every_s"]) + DT)
	assert_eq(disabled.back()[0], 3)


func test_burst_stops_the_valve() -> void:
	boss_at = Vector2(-FAR, 0.0)
	_light()
	_run(float(cfg["valve_first_s"]))
	a.on_hp_changed(HP * (1.0 - float(cfg["burst_pct"])), HP)
	assert_has(_names(), "valve_stopped")
	assert_eq(canceled, ["valve"])
	_run(float(cfg["valve_lead_s"]) + DT)
	assert_eq(disabled, [])


func test_last_working_machine_keeps_power() -> void:
	boss_at = Vector2(-FAR, 0.0)
	machines = [_m(1, 0.0)]
	_light()
	_run(float(cfg["valve_first_s"]) + float(cfg["valve_every_s"]) * 2.0)
	assert_eq(disabled, [])


func test_save_roundtrip_through_json() -> void:
	_light()
	_run(float(cfg["valve_first_s"]) + 1.0)
	a.on_hp_changed(HP * 0.95, HP)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(a.to_dict()))
	var b := _make()
	b.from_dict(saved)
	assert_eq(JSON.stringify(b.snapshot()), JSON.stringify(a.snapshot()))
	assert_eq(JSON.stringify(b.to_dict()), JSON.stringify(a.to_dict()))


func test_real_fight_through_hub() -> void:
	var rec := Recorder.new(["machine_disrupted", "boss_ability_announced", "boss_ability_fired"])
	Flow.start({"phase.paths.enabled": true, "phase.boss.mini_hp": 100000},
		[[{"kind": "horde", "count": 1}], [{"kind": "wave", "count": 1}]])
	Run.phase.bosses.floor_id = BOSS
	Run.phase.ability.prepare(Run.phase.ability_boss())
	var j: Dictionary = GameAPI.snapshot()["run"]["phase"]["boss"]["ability"]
	assert_eq(j["id"], BOSS)
	assert_eq(j["state"]["phase"], "idle")
	for row: Dictionary in j["preview"]:
		assert_false(tr(row["text_key"]).format(row["args"]).contains("{"), str(row["text_key"]))
	assert_true(Flow.until(PhaseSystem.HORDE))
	GameAPI.advance(DB.balance.s_to_ticks(float(cfg["light_lead_s"]) + 1.0))
	assert_eq(GameAPI.snapshot()["run"]["phase"]["boss"]["ability"]["state"]["phase"], "lit")
	assert_eq(rec.of("boss_ability_announced")[0]["text_key"], cfg["light_warn_key"])
	var v := Run.phase.ability.ctx.victim()
	Run.traps.hurt(v, v.hp_max * float(cfg["burst_pct"]) + 1.0, Run.machines.instances[0], &"single")
	assert_eq(GameAPI.snapshot()["run"]["phase"]["boss"]["ability"]["state"]["phase"], "out")
	rec.stop()
	Flow.stop()
