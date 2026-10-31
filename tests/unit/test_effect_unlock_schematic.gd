# AC M4: Karta Schematu odblokowuje schemat na stale (Meta.schematics, przezywa LifeSystem.start_new_life).
extends GutTest

const M4 := preload("res://tests/fixtures/m4_cards.gd")
const ONLY_R3: Array[float] = [0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0]

var es: Node
var _meta: Dictionary


func before_each() -> void:
	es = M4.envelopes(self)
	_meta = M4.reset(es)
	watch_signals(Events)


func after_each() -> void:
	M4.restore(es, _meta)


func test_card_unlocks_schematic_permanently() -> void:
	var s := M4.locked_schematic(&"test_locked")
	DB.register(&"cards", M4.card(&"schem", FateCardDef.Type.SCHEMATIC, 3, M4.unlock_schematic(s)))
	DB.register(&"envelopes", M4.envelope(&"grey", EnvelopeDef.PriceType.BLOOD, 8.0, 1, ONLY_R3))
	assert_false(TrapSystem.is_schematic_available(&"test_locked"))
	Run.blood = 8
	assert_true(es.buy(&"grey"))
	assert_eq(es.reveal_next(), &"schem")
	assert_true(Meta.schematics.has(&"test_locked"), "PERMANENT przy odkryciu")
	assert_signal_emitted_with_parameters(Events, "schematic_unlocked", [&"test_locked"])
	assert_true(TrapSystem.is_schematic_available(&"test_locked"))
	es.close()
	LifeSystem.start_new_life()
	assert_true(Meta.schematics.has(&"test_locked"), "przezywa nowe zycie")
	assert_true(TrapSystem.is_schematic_available(&"test_locked"))
	assert_eq(Run.hand.size(), 0, "nie na rece")


func test_owned_schematic_is_redundant_and_leaves_pool() -> void:
	var s := M4.locked_schematic(&"test_locked")
	DB.register(&"cards", M4.card(&"schem", FateCardDef.Type.SCHEMATIC, 3, M4.unlock_schematic(s)))
	DB.register(&"envelopes", M4.envelope(&"grey", EnvelopeDef.PriceType.BLOOD, 8.0, 1, ONLY_R3))
	var e := M4.unlock_schematic(s)
	assert_false(e.is_redundant())
	assert_true(e.apply(Run, &"card:schem"))
	assert_true(e.is_redundant())
	assert_false(e.apply(Run, &"card:schem"), "drugi raz nic")
	assert_eq(es.card_pool(&"grey").size(), 0)
	assert_eq(es.buy_block_reason(&"grey"), &"empty")


func test_starter_schematic_is_redundant_warning() -> void:
	var s := (load("res://tests/fixtures/schematic_test_pendulum.tres") as SchematicDef).duplicate() as SchematicDef
	s.starter = true
	var e := M4.unlock_schematic(s)
	assert_true(e.is_redundant())
	var p := e._validate()
	assert_eq(p.size(), 1)
	assert_true(p[0].begins_with("UWAGA:"))
	assert_eq(UnlockSchematic.new()._validate().size(), 1)
