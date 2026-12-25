extends "res://tests/fixtures/legacy_test.gd"
# ChuteSystem (M2 §12, D204 – Z07): start 2, fala 2 co chute.wave_interval_s (dane); fale bez kumulacji – nadwyzka
# bez wolnego pierscienia przepada od razu (licznik lost, zdarzenie wave_lost), bez rynny; licznik fali nie stoi.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	rec = Recorder.new(["victim_arrived", "wave_fell", "wave_lost"])
	GameAPI.start_life({"seed": 21})


## Odstep fali z danych (balance.json → chute.wave_interval_s), nie stala w tescie.
func _interval_s() -> float:
	return float(DB.balance.get_value("chute.wave_interval_s", 0.0))


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")
	DB.reload()


func test_start_two_victims() -> void:
	assert_eq(Run.chute.rings.size(), 4)
	assert_eq(Run.chute.waiting().size(), 2)
	assert_eq(Run.chute.lost_last_wave, 0)
	assert_eq(Run.chute.wave_left_ticks, DB.balance.s_to_ticks(_interval_s()), "zegar fali = chute.wave_interval_s")


func test_victim_arrived_events() -> void:
	var arrived: Array = rec.call(&"of", "victim_arrived")
	assert_eq(arrived.size(), 2)
	assert_eq(int(arrived[0]["ring"]), 0)
	assert_eq(int(arrived[1]["ring"]), 1)
	for p: Dictionary in arrived:
		for key: String in ["victim", "weight", "look", "blood", "souls", "only", "ring"]:
			assert_true(p.has(key), "victim_arrived ma %s" % key)


func test_wave_every_interval_size_2() -> void:
	var t := DB.balance.s_to_ticks(_interval_s())
	GameAPI.advance(t - 1)
	assert_eq(Run.chute.waiting().size(), 2)
	GameAPI.advance(1)
	assert_eq(Run.chute.waiting().size(), 4)
	assert_eq(Run.chute.waves, 1)
	assert_eq(rec.call(&"count", "wave_fell"), 2, "startowa + pierwsza fala")


func test_full_rings_wave_lost_no_queue() -> void:
	var t := DB.balance.s_to_ticks(_interval_s())
	GameAPI.advance(t * 2)
	assert_eq(Run.chute.waiting().size(), 4)
	assert_false("gutter" in Run.chute, "rynny nie ma (D204)")
	assert_eq(Run.chute.lost_last_wave, 2, "druga fala przepadla cala")
	assert_eq(Run.chute.lost_total, 2)
	var lost: Array = rec.call(&"of", "wave_lost")
	assert_eq(lost.size(), 1)
	assert_eq(int(lost[0]["n"]), 2)
	assert_eq(int(lost[0]["wave"]), 2)
	assert_eq(int(lost[0]["total"]), 2)
	var fell: Array = rec.call(&"of", "wave_fell")
	assert_eq(int(fell[fell.size() - 1]["lost"]), 2)
	assert_eq(Run.victims.next_id - 1, 4, "stracone nie sa losowane")
	var snap: Dictionary = Run.chute.to_json()
	assert_eq(int(snap["lost"]), 2, "snapshot chute.lost = −N nad Zsypem")
	assert_false(snap.has("gutter_count"))


func test_partial_wave_lost_and_counter_resets() -> void:
	var t := DB.balance.s_to_ticks(_interval_s())
	GameAPI.advance(t)
	Run.chute.take((Run.chute.rings[3] as VictimSystem.VictimInst).id)
	GameAPI.advance(t)
	assert_eq(Run.chute.waiting().size(), 4, "jedna weszla na wolny pierscien")
	assert_eq(Run.chute.lost_last_wave, 1, "druga przepadla")
	for k in 4:
		Run.chute.take((Run.chute.rings[k] as VictimSystem.VictimInst).id)
	GameAPI.advance(t)
	assert_eq(Run.chute.lost_last_wave, 0, "fala bez strat zeruje −N")
	assert_eq(Run.chute.lost_total, 1)


func test_wave_timer_runs_when_full() -> void:
	var t := DB.balance.s_to_ticks(_interval_s())
	GameAPI.advance(t * 2)
	var waves := Run.chute.waves
	GameAPI.advance(t * 3)
	assert_eq(Run.chute.waves, waves + 3, "pasek fali leci przy pelnych pierscieniach (D204)")
	assert_eq(Run.chute.lost_total, 2 + 6)


func test_take_frees_ring_until_next_wave() -> void:
	var t := DB.balance.s_to_ticks(_interval_s())
	GameAPI.advance(t * 2)
	var first: VictimSystem.VictimInst = Run.chute.rings[0]
	var v := Run.chute.take(first.id)
	assert_eq(v, first)
	assert_null(Run.chute.rings[0], "nikt nie czeka w kolejce – pierscien wolny do nastepnej fali")
	assert_eq(Run.chute.free_rings(), 1)
	assert_null(Run.chute.take(9999), "brak ofiary = null")


func test_place_victim_action_takes_from_ring() -> void:
	var v: VictimSystem.VictimInst = Run.chute.rings[0]
	var m: MachineSystem.MachineInst = Run.machines.instances[0]
	var r := GameAPI.decide({"id": "place_victim", "params": {"victim": v.id, "machine": m.id}})
	assert_true(r["ok"])
	assert_eq(Run.chute.waiting().size(), 1)
	assert_eq(m.victims[0], v)
	var other: VictimSystem.VictimInst = Run.chute.waiting()[0]
	var r2 := GameAPI.decide({"id": "place_victim", "params": {"victim": other.id, "machine": m.id}})
	assert_false(r2["ok"], "Maszyna zajeta – brak pary na liscie")


func test_wave_interval_mult_stat() -> void:
	Run.effects.add_mod(&"wave_interval_mult", &"mult", 0.8, &"test:open_door")
	assert_eq(Run.chute.interval_ticks(), DB.balance.s_to_ticks(_interval_s() * 0.8))
