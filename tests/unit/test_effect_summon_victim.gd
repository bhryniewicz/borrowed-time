extends GutTest

const M4 := preload("res://tests/fixtures/m4_cards.gd")

var es: Node
var _meta: Dictionary


func before_each() -> void:
	es = M4.envelopes(self)
	_meta = M4.reset(es)
	watch_signals(Events)


func after_each() -> void:
	M4.restore(es, _meta)


func test_summons_victim_with_def_and_sin() -> void:
	var vdef := DB.get_def(&"victims", &"mask") as VictimDef
	var sdef := DB.get_def(&"sins", &"greed") as SinDef
	var e := M4.summon(vdef, sdef)
	assert_eq(e.block_reason(), &"")
	assert_true(e.apply(Run, &"card:x"))
	assert_eq(Run.queue.size(), 1)
	assert_eq(Run.queue[0].def, &"mask")
	assert_eq(Run.queue[0].look, vdef.look)
	assert_eq(Run.queue[0].sin, &"greed")
	assert_signal_emitted(Events, "queue_changed")


func test_full_queue_blocks() -> void:
	var e := M4.summon()
	assert_true(e.apply(Run, &"card:x"))
	assert_true(VictimSystem.is_queue_full())
	assert_false(e.can_apply())
	assert_eq(e.block_reason(), &"queue_full")
	assert_false(e.apply(Run, &"card:x"))
	assert_eq(Run.queue.size(), 1)


func test_random_victim_warning() -> void:
	var p := M4.summon()._validate()
	assert_eq(p.size(), 1)
	assert_true(p[0].begins_with("UWAGA:"))
