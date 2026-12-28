extends GutTest
# Zelazny palacz (boss_abilities/iron_stoker.gd): pancerz zamknietego rusztu, zapowiedz, para, okno obrazen, zapis.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const BOSS := "iron_stoker"
const HP := 100000
const FAR := 100000

var rec: RefCounted = null
var cfg: Dictionary = {}


func before_each() -> void:
	rec = Recorder.new(["boss_ability_announced", "boss_ability_fired", "machine_disrupted"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


## steam_px = FAR: kazda Maszyna jest w zasiegu pary, wiec cykl nie zalezy od ukladu sali.
func _start(overrides: Dictionary = {}) -> void:
	var plans := [[{"kind": "horde", "count": 1}], [{"kind": "wave", "count": 1}]]
	Flow.start({"phase.paths.enabled": true, "phase.boss.mini_hp": HP, "phase.floor_time_s.min": 600,
		"phase.floor_time_s.max": 600, "boss_abilities.iron_stoker.steam_px": FAR}.merged(overrides, true), plans)
	Run.phase.bosses.floor_id = BOSS
	Run.phase.ability.prepare(Run.phase.ability_boss())
	cfg = DB.boss_ability(BOSS)


func _fight(overrides: Dictionary = {}) -> void:
	_start(overrides)
	assert_true(Flow.until(PhaseSystem.HORDE))
	GameAPI.advance(1)


func _until_phase(target: String) -> bool:
	for i in DB.balance.s_to_ticks(60.0):
		if Run.phase.ability.script_obj.get(&"phase") == target:
			return true
		GameAPI.advance(1)
	return false


func _state() -> Dictionary:
	return _json()["state"]


func _json() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]["boss"]["ability"]


func _boss() -> VictimSystem.VictimInst:
	return Run.phase.ability.ctx.victim()


## Obrazenia, ktore naprawde weszly po ciosie za 100.
func _hit() -> float:
	var before := _boss().hp
	Run.traps.hurt(_boss(), 100.0, Run.machines.instances[0], &"single")
	return before - _boss().hp


func _fired(ability: String) -> Array:
	return rec.call(&"of", "boss_ability_fired").filter(
		func(p: Dictionary) -> bool: return p["ability"] == ability)


func test_preview_and_texts_before_play() -> void:
	_start()
	var manifest := FileAccess.get_file_as_string("res://data/assets.json")
	var j := _json()
	assert_false(j["active"])
	assert_eq((j["preview"] as Array).size(), 4)
	assert_eq(j["state"]["phase"], "closed")
	for p: Dictionary in j["preview"]:
		var text := tr(p["text_key"]).format(p["args"])
		assert_ne(text, p["text_key"])
		assert_false(text.contains("{"), text)
		assert_false(text.contains(".0"), text)
		assert_true(manifest.contains('"%s"' % p["icon"]), p["icon"])


func test_closed_grate_is_armor() -> void:
	_fight()
	GameAPI.advance(2)
	assert_almost_eq(_hit(), 100.0 * float(cfg["closed_taken_mult"]), 0.01)
	assert_eq(rec.call(&"count", "machine_disrupted"), 0)


func test_warns_then_opens_then_closes() -> void:
	_fight()
	assert_true(_until_phase("warning"))
	var told: Array = rec.call(&"of", "boss_ability_announced")
	assert_eq(told.size(), 1)
	assert_eq(told[0]["lead_s"], float(cfg["warn_s"]))
	assert_false(tr(told[0]["text_key"]).format(told[0]["args"]).contains("{"))
	var shown: Array = _state()["targets"]
	assert_gt(shown.size(), 0)
	assert_eq(_fired("grate_opened").size(), 0)
	GameAPI.advance(1)
	var at := _boss().dist
	GameAPI.advance(DB.balance.s_to_ticks(float(cfg["warn_s"])) - 2)
	assert_eq(_state()["phase"], "warning")
	assert_almost_eq(_hit(), 100.0 * float(cfg["closed_taken_mult"]), 0.01, "pancerz do konca zapowiedzi")
	GameAPI.advance(1)
	assert_eq(_state()["phase"], "open")
	assert_eq(_boss().dist, at, "stoi, wiec cele z zapowiedzi sa prawdziwe")
	assert_eq(_fired("grate_opened")[0]["machines"], shown)
	assert_almost_eq(MachineSystem.Reach.slow_pct(Run.machines.get_inst(shown[0])),
		minf(float(cfg["steam_slow_pct"]) * shown.size(), float(cfg["steam_slow_max"])), 0.001)
	assert_almost_eq(_hit(), 100.0 * float(cfg["open_taken_mult"]), 0.01)
	GameAPI.advance(DB.balance.s_to_ticks(float(cfg["open_s"])) - 1)
	assert_almost_eq(_hit(), 100.0 * float(cfg["open_taken_mult"]), 0.01, "okno trwa open_s")
	GameAPI.advance(1)
	assert_eq(_state()["phase"], "closed")
	assert_almost_eq(_hit(), 100.0 * float(cfg["closed_taken_mult"]), 0.01)
	GameAPI.advance(2)
	assert_gt(_boss().dist, at, "idzie dalej")


func test_each_machine_in_steam_makes_it_stronger() -> void:
	_fight()
	var a: RefCounted = Run.phase.ability.script_obj
	assert_almost_eq(float(a.call(&"_slow", 1)), float(cfg["steam_slow_pct"]), 0.001)
	assert_almost_eq(float(a.call(&"_slow", 2)), float(cfg["steam_slow_pct"]) * 2.0, 0.001)
	assert_almost_eq(float(a.call(&"_slow", 50)), float(cfg["steam_slow_max"]), 0.001)


func test_no_machine_near_delays_steam_at_most_max_wait() -> void:
	_fight({"boss_abilities.iron_stoker.steam_px": 0})
	GameAPI.advance(DB.balance.s_to_ticks(float(cfg["closed_s"])) + 2)
	assert_true(_state()["waiting"])
	assert_eq(_state()["phase"], "closed")
	GameAPI.advance(DB.balance.s_to_ticks(float(cfg["max_wait_s"])))
	assert_eq(_state()["phase"], "warning")
	assert_true(_until_phase("open"))
	assert_eq(_fired("grate_opened")[0]["machines"], [])
	assert_almost_eq(_hit(), 100.0 * float(cfg["open_taken_mult"]), 0.01, "okno i tak jest")


func test_immune_machine_ignores_steam() -> void:
	_fight()
	assert_true(_until_phase("warning"))
	var m := Run.machines.get_inst(_state()["targets"][0])
	m.immune_until = Run.life_time_ticks + DB.balance.s_to_ticks(60.0)
	assert_true(_until_phase("open"))
	assert_false((_fired("grate_opened")[0]["machines"] as Array).has(m.id))
	assert_eq(MachineSystem.Reach.slow_pct(m), 0.0)


func test_hot_below_threshold_shortens_closed_once() -> void:
	_fight()
	GameAPI.advance(2)
	_boss().hp = HP * float(cfg["hot_pct"]) + 1.0
	_hit()
	assert_true(_state()["hot"])
	assert_lte(_state()["next_in_s"], float(cfg["hot_closed_s"]))
	_hit()
	assert_eq(_fired("hot").size(), 1)
	assert_true(_until_phase("open"))
	assert_true(_until_phase("closed"))
	assert_eq(_state()["phase_s"], float(cfg["hot_closed_s"]))


func test_save_roundtrip_in_warning_and_open() -> void:
	_fight()
	for target: String in ["warning", "open"]:
		assert_true(_until_phase(target))
		GameAPI.advance(3)
		var before := JSON.stringify(Run.snapshot())
		var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
		assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
		assert_eq(JSON.stringify(Run.snapshot()), before, target)
	assert_almost_eq(_hit(), 100.0 * float(cfg["open_taken_mult"]), 0.01)


func test_kill_in_open_window_ends_ability() -> void:
	_fight()
	assert_true(_until_phase("open"))
	Run.traps.hurt(_boss(), HP, Run.machines.instances[0], &"single")
	assert_eq(Run.phase.bosses_killed, 1)
	assert_false(_json()["active"])
	assert_eq(_json()["damage_taken_mult"], 1.0)
