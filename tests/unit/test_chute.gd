# Zsyp demona (AutomationSystem, M6, D-023/D-052): czesci co chute_interval_s wg PartDef.chute_weight.
extends GutTest

const W6 := preload("res://tests/fixtures/m6_world.gd")

var au: Node


func before_each() -> void:
	W6.reset()
	var a := W6.automation()
	au = a[0]
	if a[1]:
		autofree(au)
	au.reset()
	watch_signals(Events)


func after_each() -> void:
	W6.restore()


func _total_parts() -> int:
	var t := 0
	for k: StringName in Run.parts:
		t += int(Run.parts[k])
	return t


func test_drops_on_interval() -> void:
	var before := _total_parts()
	var interval := Run.stat(&"chute_interval_s")
	au.tick(interval * 0.5)
	assert_signal_not_emitted(Events, "chute_dropped")
	assert_almost_eq(au.time_to_chute(), interval * 0.5, 0.001)
	au.tick(interval * 0.5)
	assert_signal_emit_count(Events, "chute_dropped", 1)
	assert_eq(_total_parts(), before + int(Run.stat(&"chute_parts")))


func test_deterministic_with_seed() -> void:
	Rng.set_seed(7)
	var a: Array = []
	for i in 20:
		a.append(au.drop_chute())
	Rng.set_seed(7)
	var b: Array = []
	for i in 20:
		b.append(au.drop_chute())
	assert_eq(a, b)


func test_distribution_matches_chance() -> void:
	Rng.set_seed(42)
	var counts := {}
	var n := 10000
	for i in n:
		var id: StringName = au.drop_chute()
		counts[id] = int(counts.get(id, 0)) + 1
	for p: PartDef in au.chute_parts():
		assert_almost_eq(float(counts.get(p.id, 0)) / n, au.chute_chance(p.id), 0.01, "szansa %s" % p.id)


func test_no_drop_when_count_zero() -> void:
	Run.add_modifier(W6.SRC, &"chute_parts", 0.0, 0.0)
	assert_eq(au.drop_chute(), &"")
