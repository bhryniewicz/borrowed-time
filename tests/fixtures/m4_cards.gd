# Wspolne przygotowanie testow M4 (Koperty i Karty Losu) – nie jest testem (brak prefiksu test_).
# Karty i Koperty budowane w kodzie i wpinane do DB (nie z data/cards).
extends RefCounted

const World := preload("res://tests/fixtures/m2_world.gd")
const ENVELOPE_PATH := "res://scripts/systems/envelope_system.gd"


## EnvelopeSystem: autoload (Q5), a do czasu wpisu w project.godot – instancja skryptu dodana do drzewa testu
## (potrzebne _ready -> life_ended). Zwraca wezel.
static func envelopes(test: GutTest) -> Node:
	var root := (Engine.get_main_loop() as SceneTree).root
	var n := root.get_node_or_null("EnvelopeSystem")
	if n != null:
		return n
	n = load(ENVELOPE_PATH).new()
	test.add_child_autofree(n)
	return n


static func card(id: StringName, type: FateCardDef.Type, rarity: int, effect: CardEffect,
		timing := -1) -> FateCardDef:
	var c := FateCardDef.new()
	c.id = id
	c.type = type
	c.rarity = rarity
	c.timing = FateCardDef.default_timing(type) if timing < 0 else timing
	c.effect = effect
	return c


static func envelope(id: StringName, price_type: EnvelopeDef.PriceType, price: float, count: int,
		weights: Array[float], allowed: Array[FateCardDef.Type] = []) -> EnvelopeDef:
	var e := EnvelopeDef.new()
	e.id = id
	e.price_type = price_type
	e.price = price
	e.card_count = count
	e.rarity_weights = weights
	e.allowed_types = allowed
	return e


static func add_sand(amount: float) -> AddSand:
	var e := AddSand.new()
	e.amount = amount
	return e


static func speed(mult: float, duration: float) -> SandSpeedMult:
	var e := SandSpeedMult.new()
	e.mult = mult
	e.duration = duration
	return e


static func unlock_schematic(schematic: SchematicDef) -> UnlockSchematic:
	var e := UnlockSchematic.new()
	e.schematic = schematic
	return e


static func summon(victim: VictimDef = null, sin: SinDef = null) -> SummonVictim:
	var e := SummonVictim.new()
	e.victim = victim
	e.sin = sin
	return e


## Niestarterowy schemat testowy (kopia pendulum fixture z innym id).
static func locked_schematic(id: StringName) -> SchematicDef:
	var s := (load("res://tests/fixtures/schematic_test_pendulum.tres") as SchematicDef).duplicate() as SchematicDef
	s.id = id
	s.starter = false
	DB.register(&"schematics", s)
	return s


## Czysty swiat M2 + pusty DB kart/Kopert + czysta Meta. Zwraca snapshot Meta do przywrocenia.
static func reset(es: Node) -> Dictionary:
	var meta := Meta.to_dict()
	World.reset_world()
	Meta.reset()
	es.reset()
	for kind: StringName in [&"cards", &"envelopes"]:
		for res in DB.all(kind):
			(DB._defs[kind] as Dictionary).erase(res.id)
	return meta


static func restore(es: Node, meta: Dictionary) -> void:
	es.reset()
	World.restore_world()
	Meta.from_dict(meta)
