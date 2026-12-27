extends GutTest
# Uklad gniazd i drog losowany na pietro (RoomLayout.draw, Run.phase.layout): ten sam seed = te same uklady, nigdy dwa
# razy z rzedu ten sam, staly w obrebie pietra, zapis; Maszyny przechodza na gniazda o tych samych numerach.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const RoomLayout := preload("res://scripts/systems/room_layout.gd")
const BotFloor := preload("res://scripts/sim/bots/bot_floor.gd")
const RANDOM := {"phase.paths.enabled": true, "phase.paths.layout": ""}
const FLOORS := 5
const SEEDS := 40


func after_each() -> void:
	Flow.stop()


func _plans() -> Array:
	return range(FLOORS).map(func(_i: int) -> Array: return Flow.PLANS[1])


func _room() -> Dictionary:
	return GameAPI.snapshot()["run"]["room"]


## Uklady kolejnych pieter jednego zycia.
func _run_layouts(life_seed: int) -> Array:
	Flow.start(RANDOM, _plans(), life_seed)
	var out: Array = [Run.phase.layout]
	for d in range(2, FLOORS + 1):
		Run.phase._enter_floor(d)
		out.append(Run.phase.layout)
	Flow.stop()
	return out


func test_every_floor_draws_and_never_repeats_the_last_one() -> void:
	var first := {}
	for s in range(1, SEEDS + 1):
		var got := _run_layouts(s)
		first[got[0]] = true
		for i in range(1, got.size()):
			assert_ne(got[i], got[i - 1], "seed %d, pietro %d" % [s, i + 1])
	assert_eq(first.size(), RoomLayout.layouts().size(), "pierwsze pietro tez losuje z calej puli")
	assert_eq(_run_layouts(7), _run_layouts(7), "ten sam seed")


func test_layout_stays_for_the_whole_floor() -> void:
	Flow.start(RANDOM)
	var id: String = _room()["layout"]
	assert_eq(id, Run.phase.layout)
	assert_true(Flow.until(PhaseSystem.HORDE_READY))
	assert_eq(_room()["layout"], id)


func test_snapshot_follows_the_layout_and_machines_keep_their_nest() -> void:
	Flow.start(RANDOM, _plans(), 3)
	Run.machines.build(&"salt_pump", true, 5)
	for d in range(2, FLOORS + 1):
		Run.phase._enter_floor(d)
		var snap: Dictionary = GameAPI.snapshot()["run"]
		var l := RoomLayout.layout()
		assert_eq(snap["room"]["layout"], l["id"])
		assert_eq(snap["room"]["loop"], l["loop"])
		assert_eq(snap["floor"]["cells"].size(), (l["nests"] as Array).size())
		assert_eq(snap["floor"]["cells"][5]["base_x"], float(l["nests"][5]["x"]))
		assert_eq(int(snap["floor"]["cells"][5]["machine"]), Run.machines.instances[1].id)


func test_save_roundtrip() -> void:
	Flow.start(RANDOM, _plans(), 3)
	Run.phase._enter_floor(2)
	var before := JSON.stringify(GameAPI.snapshot()["run"])
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	Run.phase._enter_floor(3)
	assert_eq(Save.apply_run_dict(d), "")
	assert_eq(JSON.stringify(GameAPI.snapshot()["run"]), before)
	Run.phase.layout = ""
	assert_eq(RoomLayout.layout()["id"], "ring", "zapis sprzed puli = dawny uklad")


func test_bot_finds_a_nest_in_every_layout() -> void:
	Flow.start({"phase.paths.enabled": true})
	var near := float(DB.balance.get_value("phase.paths.near_px"))
	for l: Dictionary in RoomLayout.layouts():
		Run.phase.layout = str(l["id"])
		var run: Dictionary = GameAPI.snapshot()["run"]
		for id: StringName in RoomLayout.path_ids(1):
			var plan := {"boss": {}, "paths": [{"path_id": String(id), "count": 3}]}
			assert_gte(BotFloor.best_nest(run["room"], plan, run["floor"]["cells"], near), 0, "%s %s" % [l["id"], id])


func test_switched_off() -> void:
	Flow.start()
	assert_eq(Run.phase.layout, "")
