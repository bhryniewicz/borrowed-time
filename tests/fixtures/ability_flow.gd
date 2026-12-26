# Testy umiejetnosci pulapek: trwajaca fala, na ktorej nic samo nie spada; dziala tylko umiejetnosc `trap`
# (phase.traps.abilities_only), wiec sasiednie pulapki nie mieszaja. stop() w after_each.
extends RefCounted

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Ability := preload("res://scripts/systems/trap_abilities/base.gd")
const PLANS := [[{"kind": "wave", "count": 5}, {"kind": "horde", "count": 1}]]
const HP := 1000.0


static func start(trap: String, overrides: Dictionary = {}) -> void:
	Flow.start({"phase.creature.walk_s": 0, "phase.traps.abilities": true, "phase.traps.abilities_only": [trap]}
		.merged(overrides, true), PLANS)
	Flow.act(&"start_wave")
	Run.phase.spawn_left_ticks = DB.balance.s_to_ticks(9999.0)
	Run.phase.to_spawn = 1  # fala trwa, ale nic nowego nie spada


static func stop() -> void:
	Flow.stop()


## Stawia pulapki w miejscach 0, 1, 2… (zamiast startowej); sasiedzi = numery obok siebie.
static func build(ids: Array) -> Array:
	for m in Run.machines.instances.duplicate():
		Run.machines.dismantle(m.id, &"test")
	return ids.map(func(id: Variant) -> MachineSystem.MachineInst:
		return Run.machines.build(StringName(str(id)), true))


## Stwor na pierwszym wolnym pierscieniu: pierscien k stoi przy pulapce k modulo liczba dzialajacych.
static func creature(attack: float = 0.0, hp: float = HP) -> VictimSystem.VictimInst:
	var v := Run.victims.make_victim(&"medium", &"plain")
	v.attack = attack
	TrapSystem.set_hp(v, hp)
	Run.chute.land_victim(v)
	return v


static func seconds(s: float) -> void:
	GameAPI.advance(DB.balance.s_to_ticks(s))


## Umiejetnosc pulapki (po pierwszym ticku; wczesniej null).
static func ability(m: MachineSystem.MachineInst) -> Ability:
	return Run.traps.field.abilities.get(m.id, null)


## Laduje umiejetnosc do pelna i gra jeden tick: odpala sie, jesli ma cel. false = nadal czeka.
static func fire(m: MachineSystem.MachineInst) -> bool:
	GameAPI.advance(1)
	var a := ability(m)
	var before := a.casts
	a.ready = true
	GameAPI.advance(1)
	return a.casts > before


## Pola pulapki w snapshocie.
static func json(m: MachineSystem.MachineInst) -> Dictionary:
	for d: Dictionary in Run.snapshot()["machines"]:
		if int(d["id"]) == m.id:
			return d
	return {}
