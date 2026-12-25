extends GutTest
# ChuteSystem: pierscienie, wpuszczanie stworow (spawn_batch, land_victim), zdejmowanie. Fale prowadzi PhaseSystem
# (test_phase_system.gd), Tlum – test_chute_upgrades.gd.

const Calm := preload("res://tests/fixtures/calm.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	Calm.apply()
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	rec = Recorder.new(["victim_arrived", "wave_fell"])
	GameAPI.start_life({"seed": 21})


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")
	DB.reload()


func test_life_starts_with_empty_rings() -> void:
	assert_eq(Run.chute.rings.size(), int(DB.balance.get_value("chute.rings", 0)))
	GameAPI.advance(DB.balance.s_to_ticks(30.0))
	assert_eq(Run.chute.waiting().size(), 0, "przygotowania: nic nie spada samo")
	assert_eq(rec.call(&"count", "wave_fell"), 0)


func test_batch_lands_from_left_with_events() -> void:
	assert_eq(Run.chute.spawn_batch(2, false), 2)
	var arrived: Array = rec.call(&"of", "victim_arrived")
	assert_eq(arrived.map(func(p: Dictionary) -> int: return int(p["ring"])), [0, 1])
	for p: Dictionary in arrived:
		for key: String in ["victim", "weight", "look", "blood", "souls", "only", "ring"]:
			assert_true(p.has(key), "victim_arrived ma %s" % key)
	var fell: Dictionary = rec.call(&"of", "wave_fell")[0]
	assert_eq(int(fell["n"]), 2)
	assert_eq(int(fell["rings_free"]), Run.chute.free_rings())


func test_batch_stops_at_full_rings() -> void:
	var rings := Run.chute.rings.size()
	assert_eq(Run.chute.spawn_batch(rings + 3, false), rings, "reszta czeka u PhaseSystem")
	assert_eq(Run.chute.free_rings(), 0)
	assert_eq(Run.chute.spawn_batch(1, false), 0)
	assert_eq(Run.victims.next_id - 1, rings, "nadwyzka nie jest losowana")
	assert_false(Run.chute.land_victim(Run.victims.make_victim(&"heavy", &"plain")), "boss tez czeka")


func test_take_frees_ring() -> void:
	Run.chute.spawn_batch(Run.chute.rings.size(), false)
	var first: VictimSystem.VictimInst = Run.chute.rings[0]
	assert_eq(Run.chute.take(first.id), first)
	assert_null(Run.chute.rings[0])
	assert_eq(Run.chute.free_rings(), 1)
	assert_null(Run.chute.take(9999), "brak ofiary = null")


func test_snapshot_shape() -> void:
	var snap := Run.chute.to_json()
	for key: String in ["rings", "free_rings", "waves", "waves_total", "crowd_level", "value_mult", "summons"]:
		assert_true(snap.has(key), key)
	assert_eq(int(snap["waves_total"]), Run.phase.waves_in_run())
