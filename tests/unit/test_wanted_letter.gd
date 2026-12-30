extends GutTest
# List gonczy (wanted_letter.gd): linia na automacie -> elitarny stwor w najblizszej fali, lup po fali.

const Flow := preload("res://tests/fixtures/phase_flow.gd")

var _seen: Dictionary = {}


func before_each() -> void:
	_seen = {}
	_start()
	for sig: StringName in [&"wanted_posted", &"wanted_arrived", &"enemy_killed", &"wave_paid"]:
		(EventBus.get(sig) as Signal).connect(_note.bind(sig))


func after_each() -> void:
	for sig: StringName in [&"wanted_posted", &"wanted_arrived", &"enemy_killed", &"wave_paid"]:
		(EventBus.get(sig) as Signal).disconnect(_note.bind(sig))
	Flow.stop()


func _start(more: Dictionary = {}) -> void:
	Flow.start({"reels.bonus.spins": 0, "phase.machine_hp.base": 100000}.merged(more, true))
	Run.sand_ticks = DB.balance.s_to_ticks(100000.0)


func _note(p: Dictionary, sig: StringName) -> void:
	_seen.get_or_add(sig, []).append(p)


## Zwykle krecenie, w ktorym trafiona jest dokladnie jedna linia listow.
func _spin_letter() -> Dictionary:
	DB.balance.override("reels.symbols", [{"id": "wanted", "weight": 1, "res": "wanted", "amount": 1, "grade": 3}])
	DB.balance.override("reels.lines", [[0, 1, 2]])
	return GameAPI.decide({"id": "pull_lever"})["result"]


func _wanted_on_floor() -> Array:
	return Run.chute.waiting().filter(func(v: VictimSystem.VictimInst) -> bool: return v.wanted)


func test_line_posts_letter_up_to_limit() -> void:
	var limit := int(Run.phase.to_json()["wanted"]["max"])
	for i in limit:
		var r := _spin_letter()
		assert_eq(r["wanted"], {"added": 1, "waiting": i + 1, "over": 0, "over_pay": {}})
	assert_eq(_seen[&"wanted_posted"].size(), limit)
	var over := int(DB.balance.get_value("reels.wanted.over.amount"))
	var blood := Run.blood
	var r2 := _spin_letter()
	assert_eq(r2["wanted"], {"added": 0, "waiting": limit, "over": 1, "over_pay": {"blood": over}})
	assert_eq(int(r2["total"]["blood"]), over)
	assert_eq(Run.blood - blood, over, "nadmiarowy list placi od razu")
	assert_eq(int(Run.snapshot()["phase"]["wanted"]["waiting"]), limit)


func test_spin_without_letter_has_no_field() -> void:
	DB.balance.override("reels.symbols", [{"id": "blood", "weight": 1, "res": "blood", "amount": 6, "grade": 1}])
	assert_false((GameAPI.decide({"id": "pull_lever"})["result"] as Dictionary).has("wanted"))
	assert_false(_seen.has(&"wanted_posted"))


func _check_wave_with_letters(n: int, posted: int = 0) -> void:
	for _i in n - posted:
		_spin_letter()
	var count := int(Run.phase.entry()["count"])
	assert_true(Flow.act(PhaseSystem.ACTION_START_WAVE))
	assert_eq(Run.phase.wanted.waiting, 0, "fala zuzywa listy")
	assert_eq(Run.phase.enemies_left(), count + n)
	for _i in 4000:
		if (_seen.get(&"wanted_arrived", []) as Array).size() == n or not Run.phase.is_fighting():
			break
		GameAPI.advance(1)
	assert_eq(_seen[&"wanted_arrived"].size(), n)


func test_elite_enters_next_wave_only_and_pays_after_it() -> void:
	_check_wave_with_letters(1)
	var v: VictimSystem.VictimInst = _wanted_on_floor()[0]
	assert_eq(String(v.weight_id), PhaseSystem.Pool.elite(Run.phase.depth, String(v.weight_id)))
	var base: float = (DB.victim(v.weight_id) as VictimDef).hp * TrapSystem.depth_mult() * TrapSystem.hp_mult()
	assert_eq(v.hp_max, roundi(base * float(DB.balance.get_value("reels.wanted.hp_mult"))))
	assert_eq(_seen[&"wanted_arrived"][0]["victim"], v.id)
	assert_true(bool(v.to_json()["wanted"]))
	var mult := float(DB.balance.get_value("reels.wanted.loot_mult"))
	var want := {}
	if v.blood > 0:
		want["blood"] = roundi(v.blood * mult)
	if v.souls > 0:
		want["souls"] = roundi(v.souls * mult)
	assert_false(want.is_empty())
	Run.traps.hurt(v, 1000000.0, null, &"test")
	assert_eq((_seen[&"enemy_killed"] as Array).back()["wanted_pay"], want)
	for _i in 200:
		for o: VictimSystem.VictimInst in Run.chute.waiting():
			Run.traps.hurt(o, 1000000.0, null, &"test")
		if not Run.phase.is_fighting():
			break
		GameAPI.advance(20)
	assert_eq(_seen[&"wave_paid"][0]["loot_sources"]["wanted"], want)
	_seen.erase(&"wanted_arrived")
	Flow.go_on()
	assert_eq(int(Run.phase.to_json()["wanted"]["waiting"]), 0)


func test_two_letters_two_elites() -> void:
	_check_wave_with_letters(2)


func test_with_paths_letter_adds_to_planned_wave() -> void:
	Flow.stop()
	_start({"phase.paths.enabled": true})
	_spin_letter()
	assert_eq(int(Run.phase.to_json()["incoming"]["wanted"]), 1, "zapowiedz nastepnej fali")
	_check_wave_with_letters(1, 1)
	assert_ne(str(_seen[&"wanted_arrived"][0]["path_id"]), "", "wchodzi jednym z wejsc fali")


func test_letters_survive_save() -> void:
	_spin_letter()
	assert_eq(Save.apply_run_dict(Save.run_to_dict()), "")
	assert_eq(Run.phase.wanted.waiting, 1)


func test_validate() -> void:
	assert_eq(PhaseSystem.Wanted.validate(), [] as Array[String])
	DB.balance.override("reels.wanted.hp_mult", 0)
	assert_eq(PhaseSystem.Wanted.validate().size(), 1)
