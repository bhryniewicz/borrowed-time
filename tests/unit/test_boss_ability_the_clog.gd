extends GutTest
# Zator (boss_abilities/the_clog.gd) na prawdziwej walce: zapowiedz, progi, inne wejscie, dobicie, powrot i leczenie,
# szlam, zapis. Snapshot dla UI (run.phase.boss.ability.state):
# phase whole|tearing|split, next_in_s (do oderwania, -1), next_at_pct (nastepny prog, -1), weak_pct,
# faces [{state attached|tearing|entering|out|dead|returned, at_pct, entrance, path_id, victim, hp, hp_max, left_s,
#   returning}],
# targets [{kind entrance|machine, index}], sludge {machine, left_s}.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const BOSS := "the_clog"
const HP := 1000

var rec: RefCounted = null
var cfg: Dictionary = {}


func before_each() -> void:
	rec = Recorder.new(["boss_ability_announced", "boss_ability_fired", "machine_disrupted", "enemy_killed"])
	var plans := [[{"kind": "horde", "count": 1}], [{"kind": "wave", "count": 1}]]
	# range_px 1: pulapki nie strzelaja same, obrazenia zadaje test
	Flow.start({"phase.paths.enabled": true, "phase.boss.mini_hp": HP, "phase.floor_time_s.min": 600,
		"phase.floor_time_s.max": 600, "phase.paths.range_px": {"single": 1, "chain": 1, "splash": 1, "beam": 1}}, plans)
	Run.phase.bosses.floor_id = BOSS
	Run.phase.ability.prepare(Run.phase.ability_boss())
	cfg = DB.boss_ability(BOSS)


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _fight() -> void:
	assert_true(Flow.until(PhaseSystem.HORDE))
	GameAPI.advance(2)


func _wait(seconds: float) -> void:
	GameAPI.advance(DB.balance.s_to_ticks(seconds))


func _json() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]["boss"]["ability"]


func _state() -> Dictionary:
	return _json()["state"]


func _fired(ability: String) -> Array:
	return rec.call(&"of", "boss_ability_fired").filter(func(p: Dictionary) -> bool: return p["ability"] == ability)


func _hit(v: VictimSystem.VictimInst, amount: float) -> void:
	Run.traps.hurt(v, amount, Run.machines.instances[0], &"single")


func _boss() -> VictimSystem.VictimInst:
	return Run.phase.ability.ctx.victim()


## Obrazenia do `pct` % ponizej pierwszego progu.
func _to_first(pct: float) -> float:
	return HP * (100.0 - float(cfg["tear_at_pct"][0]) + pct) / 100.0


## Boss tuz pod pierwszym progiem i oderwana pierwsza twarz.
func _tear_first() -> VictimSystem.VictimInst:
	_fight()
	_hit(_boss(), _to_first(1.0))
	_wait(float(cfg["tear_lead_s"]) + 0.1)
	return Run.chute.victim_at_ring(int(_state()["faces"][0]["victim"]))


func test_everything_is_shown_before_play() -> void:
	var j := _json()
	assert_false(Run.phase.is_fighting())
	assert_eq((j["preview"] as Array).size(), 4)
	for p: Dictionary in j["preview"]:
		var text := tr(str(p["text_key"])).format(p["args"])
		assert_ne(text, str(p["text_key"]))
		assert_false(text.contains("{") or text.contains(".0"), text)
	var boss_path := str(Run.phase.entry()["boss_path"])
	assert_eq((j["state"]["faces"] as Array).size(), (cfg["tear_at_pct"] as Array).size())
	for f: Dictionary in j["state"]["faces"]:
		assert_ne(f["path_id"], boss_path, "twarz idzie innym wejsciem niz boss")
	assert_ne(j["state"]["faces"][0]["path_id"], j["state"]["faces"][1]["path_id"])


func test_threshold_warns_then_tears() -> void:
	_fight()
	assert_eq(_state()["phase"], "whole")
	var planned: String = _state()["faces"][0]["path_id"]
	_hit(_boss(), _to_first(-1.0))
	_wait(0.1)
	assert_eq(_state()["phase"], "whole", "1% przed progiem")
	_hit(_boss(), HP * 0.02)
	_wait(0.1)
	assert_eq(_state()["phase"], "tearing")
	assert_eq(_json()["announced"]["ability"], "tear")
	assert_eq(_state()["targets"][0]["kind"], "entrance")
	assert_eq(_fired("face_torn").size(), 0)
	_wait(float(cfg["tear_lead_s"]) + 0.1)
	assert_eq(_fired("face_torn").size(), 1)
	var v := Run.chute.victim_at_ring(int(_state()["faces"][0]["victim"]))
	assert_eq(String(v.path_id), planned)
	assert_eq(v.hp_max, roundi(HP * float(cfg["face_hp_pct"]) / 100.0))
	assert_eq(_state()["phase"], "split")


func test_killed_face_weakens_for_good() -> void:
	var v := _tear_first()
	_wait(0.1)
	var hp := _boss().hp
	_hit(_boss(), 10.0)
	assert_almost_eq(hp - _boss().hp, 10.0 * (1.0 + float(cfg["weak_out_pct"]) / 100.0), 0.001)
	_hit(v, v.hp_max)
	_wait(float(cfg["return_s"]) + 1.0)
	assert_eq(_state()["faces"][0]["state"], "dead")
	assert_eq(_state()["weak_pct"], int(cfg["weak_dead_pct"]))
	assert_eq(_fired("face_killed").size(), 1)
	assert_eq(_fired("face_returned").size(), 0)


func test_living_face_returns_and_heals() -> void:
	var v := _tear_first()
	var hp := _boss().hp
	_wait(float(cfg["return_s"]) - float(cfg["return_lead_s"]))
	assert_true(_state()["faces"][0]["returning"])
	assert_eq(_json()["announced"]["ability"], "return")
	assert_eq(_boss().hp, hp)
	_wait(float(cfg["return_lead_s"]) + 0.1)
	assert_almost_eq(_boss().hp, minf(HP, hp + HP * float(cfg["heal_pct"]) / 100.0), 0.001)
	assert_eq(Run.chute.ring_of(v.id), -1)
	assert_eq(_state()["faces"][0]["state"], "returned")
	assert_eq(_state()["weak_pct"], 0)
	assert_eq(rec.call(&"of", "enemy_killed").size(), 0, "powrot to nie zabojstwo")
	_hit(_boss(), HP * float(cfg["heal_pct"]) / 100.0)
	_wait(float(cfg["tear_lead_s"]) + 0.2)
	assert_eq(_fired("face_torn").size(), 1, "kazdy prog tylko raz")


func test_big_hit_tears_faces_one_by_one() -> void:
	_fight()
	_hit(_boss(), HP * 0.8)
	_wait(float(cfg["tear_lead_s"]) + 0.1)
	assert_eq(_fired("face_torn").size(), 1)
	_wait(float(cfg["tear_lead_s"]) * 2.0 + 0.2)
	assert_eq(_fired("face_torn").size(), 3)
	assert_eq(Run.chute.spawns.size(), 1, "4 pierscienie: trzecia twarz czeka na miejsce")
	assert_eq(_state()["weak_pct"], int(cfg["weak_out_pct"]) * 3)


func test_full_rings_face_goes_before_the_horde() -> void:
	_fight()
	while Run.chute.free_rings() > 0:
		Run.chute.land_victim(Run.victims.roll_victim_as(&"light"))
	Run.phase.queue += 5  # reszta hordy tez czeka
	_hit(_boss(), _to_first(1.0))
	_wait(float(cfg["tear_lead_s"]) + 1.0)
	assert_eq(_state()["faces"][0]["state"], "entering")
	assert_eq(_state()["weak_pct"], int(cfg["weak_out_pct"]))
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		if v.boss == &"":
			Run.chute.take(v.id)
			break
	GameAPI.advance(1)
	assert_eq(_state()["faces"][0]["state"], "out")
	assert_eq(_state()["faces"][0]["hp_max"], roundi(HP * float(cfg["face_hp_pct"]) / 100.0))


func test_boss_death_cancels_face_in_the_queue() -> void:
	_fight()
	while Run.chute.free_rings() > 0:
		Run.chute.land_victim(Run.victims.roll_victim_as(&"light"))
	_hit(_boss(), _to_first(1.0))
	_wait(float(cfg["tear_lead_s"]) + 0.2)
	assert_eq(Run.phase.queue, 1)
	_hit(_boss(), HP * 2.0)
	assert_eq(Run.phase.queue, 0)
	assert_eq(Run.chute.spawns.size(), 0)


func test_boss_death_takes_faces_with_him() -> void:
	var v := _tear_first()
	_hit(_boss(), HP * 2.0)
	assert_eq(Run.chute.ring_of(v.id), -1)
	assert_eq(_fired("faces_gone").size(), 1)


func test_sludge_slows_machine_after_warning() -> void:
	_fight()
	var m := Run.machines.instances[0].id
	var before: int = rec.call(&"of", "machine_disrupted").size()
	Run.phase.ability.script_obj.sludge = {}
	Run.phase.ability.script_obj.on_boss_reached_machine(m)
	assert_eq(_json()["announced"]["ability"], "sludge")
	assert_eq(_state()["sludge"]["machine"], m)
	assert_eq(rec.call(&"of", "machine_disrupted").size(), before)
	_wait(float(cfg["sludge_lead_s"]) + 0.1)
	assert_eq(_fired("sludge").filter(func(p: Dictionary) -> bool: return p["machine"] == m).size(), 1)
	assert_gt(rec.call(&"of", "machine_disrupted").size(), before)


func test_save_keeps_faces() -> void:
	_tear_first()
	var d: Dictionary = Run.phase.ability.script_obj.to_dict()
	var was := _state()
	Run.phase.ability.saved = d
	Run.phase.ability.after_load()
	assert_eq(_state(), was)
	_wait(float(cfg["return_s"]) + 0.1)
	assert_eq(_fired("face_returned").size(), 1)
