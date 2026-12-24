extends GutTest


func test_same_seed_same_sequence() -> void:
	Rng.set_seed(42)
	var a: Array = []
	for i in 20:
		a.append(Rng.randi_range(&"victims", 0, 1000))
	Rng.set_seed(42)
	var b: Array = []
	for i in 20:
		b.append(Rng.randi_range(&"victims", 0, 1000))
	assert_eq(a, b)


func test_different_seed_different_sequence() -> void:
	Rng.set_seed(1)
	var a := Rng.randf(&"trials")
	Rng.set_seed(2)
	assert_ne(Rng.randf(&"trials"), a)


func test_streams_independent() -> void:
	Rng.set_seed(7)
	var expected: Array = []
	for i in 10:
		expected.append(Rng.randf(&"trials"))
	Rng.set_seed(7)
	var got: Array = []
	for i in 10:
		Rng.randf(&"victims")
		Rng.randi_range(&"victims", 0, 99)
		got.append(Rng.randf(&"trials"))
	assert_eq(got, expected, "losowanie z victims nie przesuwa trials")


func test_pick_weighted_distribution() -> void:
	Rng.set_seed(42)
	var counts := {"a": 0, "b": 0, "c": 0}
	var n := 10000
	for i in n:
		var item: String = Rng.pick_weighted(&"offers", ["a", "b", "c"], [70.0, 20.0, 10.0])
		counts[item] += 1
	assert_almost_eq(counts["a"] / float(n), 0.70, 0.015)
	assert_almost_eq(counts["b"] / float(n), 0.20, 0.015)
	assert_almost_eq(counts["c"] / float(n), 0.10, 0.015)


func test_pick_weighted_empty_returns_null() -> void:
	assert_null(Rng.pick_weighted(&"offers", [], []))
	assert_null(Rng.pick_weighted(&"offers", ["a"], [0.0]))


func test_shuffle_deterministic() -> void:
	Rng.set_seed(3)
	var a := [1, 2, 3, 4, 5, 6, 7, 8]
	Rng.shuffle(&"offers", a)
	Rng.set_seed(3)
	var b := [1, 2, 3, 4, 5, 6, 7, 8]
	Rng.shuffle(&"offers", b)
	assert_eq(a, b)
	var sorted := a.duplicate()
	sorted.sort()
	assert_eq(sorted, [1, 2, 3, 4, 5, 6, 7, 8])


func test_state_roundtrip() -> void:
	Rng.set_seed(99)
	Rng.randf(&"victims")
	Rng.randf(&"trials")
	var st := Rng.state()
	var expected := [Rng.randf(&"victims"), Rng.randf(&"trials"), Rng.randf(&"stall")]
	Rng.set_seed(12345)
	Rng.restore(JSON.parse_string(JSON.stringify(st)))
	assert_eq(Rng.master_seed(), 99)
	assert_eq([Rng.randf(&"victims"), Rng.randf(&"trials"), Rng.randf(&"stall")], expected)


func test_roll_matches_probability() -> void:
	Rng.set_seed(42)
	var hits := 0
	for i in 10000:
		if Rng.roll(&"trials", 0.5):
			hits += 1
	assert_almost_eq(hits / 10000.0, 0.5, 0.015)


## Stary zapis ma strumienie systemow usunietych z gry – pomijane bez bledu.
func test_restore_skips_removed_streams() -> void:
	Rng.set_seed(5)
	var d := Rng.state()
	var next := Rng.randf(&"gamble")
	d["streams"]["envelopes"] = {"seed": "1", "state": "2"}
	Rng.restore(d)
	assert_eq(Rng.randf(&"gamble"), next)
	assert_false((Rng.state()["streams"] as Dictionary).has("envelopes"))
