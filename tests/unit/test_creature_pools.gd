extends GutTest
# Pule stworow per pietro (creature_pool.gd, data/floors.json creatures / bottom_creatures).

const Pool := preload("res://scripts/systems/creature_pool.gd")
const Gen := preload("res://scripts/systems/floor_gen.gd")
const N := 1500

var floors: Dictionary = {}


func before_each() -> void:
	EventBus.disable_log()
	Meta.reset()
	DB.reset_overrides()
	floors = DB.floors.duplicate(true)
	GameAPI.start_life({"seed": 7})


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.floors = floors
	DB.reset_overrides()


func test_data_valid() -> void:
	assert_eq(Pool.validate(), [] as Array[String])


## Kazde z szesciu pieter wypuszcza dokladnie swoja pule, w proporcji wag.
func test_each_floor_rolls_only_its_pool() -> void:
	var last := (DB.floors["creatures"] as Array).size() + 1
	DB.balance.override("phase.depths", last)
	var sets := {}
	for depth in range(1, last + 1):
		Run.phase.depth = depth
		var want: Dictionary = Pool.row(depth)["weights"]
		var table := Run.victims.share_table()
		var got := {}
		for i in N:
			var id := Run.victims.roll_victim().weight_id
			got[id] = int(got.get(id, 0)) + 1
		assert_eq(got.size(), want.size(), "pietro %d" % depth)
		for id: StringName in got:
			assert_true(want.has(String(id)), "%s poza pula pietra %d" % [id, depth])
			assert_almost_eq(float(got[id]) / N, float(table[id]), 0.05)
		sets[JSON.stringify(want, "", true)] = true
	assert_eq(sets.size(), last, "kazde pietro ma inny sklad")
	assert_eq(Pool.row(last), DB.floors["bottom_creatures"])


func test_no_bomb_on_first_floor_nor_as_boss() -> void:
	assert_eq(float(Pool.weights(1)[&"timebomb"]), 0.0)
	Run.phase.depth = 2
	assert_gt(float(Pool.weights(2)[&"timebomb"]), 0.0)
	for i in N:
		if Run.victims.roll_victim(&"chute", false).weight_id == &"timebomb":
			fail_test("boss z bomba")
			return


func test_same_seed_same_creatures() -> void:
	var rolls: Array = []
	for k in 2:
		Rng.set_seed(99)
		rolls.append(range(50).map(func(_i: int) -> StringName: return Run.victims.roll_victim().weight_id))
	assert_eq(rolls[0], rolls[1])


func test_elite_from_pool() -> void:
	DB.balance.override("phase.route.gen.templates.elite.weight", 1000)
	for depth in [1, 2]:
		var seen := 0
		for e: Dictionary in Gen.make_floor(depth):
			if e.has("elite_weight"):
				seen += 1
				assert_eq(e["elite_weight"], Pool.row(depth)["elite"])
		assert_gt(seen, 0)


func test_validate_catches_errors() -> void:
	DB.floors = floors.duplicate(true)
	DB.floors["creatures"][0]["weights"]["timebomb"] = 5
	DB.floors["creatures"][1]["weights"]["ghost"] = 5
	DB.floors["creatures"][2]["elite"] = "contrite"
	DB.floors["creatures"][4]["weights"] = DB.floors["creatures"][3]["weights"].duplicate()
	assert_eq(Pool.validate().size(), 4)
	DB.floors["creatures"][1]["weights"] = {"timebomb": 1}
	assert_true(Pool.validate().any(func(s: String) -> bool: return s.contains("bez bomby")))


func test_no_pools_uses_weight_share() -> void:
	DB.floors = {"plans": floors["plans"]}
	assert_eq(Pool.weights(1)[&"heavy"], (DB.victim(&"heavy") as VictimDef).weight_share)
	assert_eq(float(Pool.weights(3)[&"timebomb"]), 0.0)
