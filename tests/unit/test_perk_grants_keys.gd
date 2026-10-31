extends GutTest
# M8: perki nadajace klucze (PerkDef.grants_keys), podwojne zrodlo (perk + karta, KEY_OWNED),
# odnogi spoza siatki (PerkDef.requires_perk). docs/mechaniki/rooms.md.

const M5 := preload("res://tests/fixtures/m5_world.gd")
const PS := preload("res://scripts/systems/life_system.gd").PerkState


func before_each() -> void:
	M5.reset()
	watch_signals(Events)


func after_each() -> void:
	M5.restore()


func _key_perk(id: StringName, key: StringName, tier: int) -> PerkDef:
	var p := PerkDef.new()
	p.id = id
	p.name_key = "DEMON_NAME"
	p.desc_key = "DEMON_NAME"
	p.branch = PerkDef.Branch.KEYS
	p.tier = tier
	p.cost_scars = 5
	p.grants_keys = [key]
	DB.register(&"perks", p)
	return p


func _die(scars: int) -> void:
	assert_true(Hourglass.spend_sand(Hourglass.sand, &"test"))
	Meta.scars = scars


func test_buy_grants_key() -> void:
	_key_perk(&"test_k1", Rooms.CHAPEL, 1)
	_die(10)
	assert_true(LifeSystem.buy_perk(&"test_k1"))
	assert_true(Meta.has_key(Rooms.CHAPEL))
	assert_signal_emitted_with_parameters(Events, "key_unlocked", [Rooms.CHAPEL])
	assert_eq(LifeSystem.perk_state(&"test_k1"), PS.OWNED)


func test_apply_perks_fills_missing_keys_for_old_saves() -> void:
	_key_perk(&"test_k1", Rooms.WORKSHOP, 1)
	Meta.add_perk(&"test_k1")
	assert_false(Meta.has_key(Rooms.WORKSHOP))
	LifeSystem.start_new_life()
	assert_true(Meta.has_key(Rooms.WORKSHOP))
	assert_true(AutomationSystem.is_stage_unlocked(AutomationSystem.STAGE_WORKSHOP))


func test_key_from_card_makes_perk_key_owned_and_opens_next_tier() -> void:
	_key_perk(&"test_k1", Rooms.WORKSHOP, 1)
	_key_perk(&"test_k2", Rooms.ARCHIVE, 2)
	_die(10)
	assert_eq(LifeSystem.perk_state(&"test_k2"), PS.LOCKED)
	var card := UnlockKey.new()
	card.key_id = Rooms.WORKSHOP
	assert_true(card.apply(Run, &"card:test"))
	assert_eq(LifeSystem.perk_state(&"test_k1"), PS.KEY_OWNED)
	assert_false(LifeSystem.buy_perk(&"test_k1"), "nie placi sie drugi raz za ten sam klucz")
	assert_eq(Meta.scars, 10)
	assert_eq(LifeSystem.perk_state(&"test_k2"), PS.AVAILABLE, "kolejny tier dostepny")
	assert_true(LifeSystem.buy_perk(&"test_k2"))
	assert_true(Meta.has_key(Rooms.ARCHIVE))


func test_extra_perk_requires_parent_and_is_outside_grid() -> void:
	_key_perk(&"test_k1", Rooms.CHAPEL, 1)
	var x := M5.perk(&"test_extra", &"sacrifice_sand_per_part", 0.25)
	x.branch = PerkDef.Branch.KEYS
	x.requires_perk = &"test_k1"
	assert_true(x.is_extra())
	assert_false(DB.perks_in_branch(PerkDef.Branch.KEYS).has(x), "odnoga poza siatka")
	assert_true(LifeSystem.perk_extras(&"test_k1").has(x))
	_die(20)
	assert_eq(LifeSystem.perk_state(&"test_extra"), PS.LOCKED)
	assert_true(LifeSystem.buy_perk(&"test_k1"))
	assert_eq(LifeSystem.perk_state(&"test_extra"), PS.AVAILABLE)
	assert_true(LifeSystem.buy_perk(&"test_extra"))
	LifeSystem.start_new_life()
	assert_almost_eq(Run.stat(&"sacrifice_sand_per_part"), 0.25, 0.0001)


func test_validate_keys_and_requires() -> void:
	var p := PerkDef.new()
	p.id = &"x"
	p.name_key = "A"
	p.desc_key = "B"
	p.grants_keys = [&"no_room"]
	p.requires_perk = &"no_such_perk"
	var msgs := "\n".join(p._validate())
	assert_string_contains(msgs, "nie otwiera zadnego pomieszczenia")
	assert_string_contains(msgs, "requires_perk: perk 'no_such_perk'")
	p.grants_keys = [Rooms.CHAPEL]
	p.requires_perk = &""
	assert_eq(p._validate().size(), 0, "perk z samym kluczem bez UWAGI")
