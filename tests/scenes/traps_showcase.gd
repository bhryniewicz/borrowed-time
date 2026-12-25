# Pokaz pułapek dla autora (19.11.2026, pułapki od 25.12.2026): wszystkie 16 na posadzce w walce – fale ruszają same,
# piasek i waluty dosypywane, a Maszyny odnawiane, żeby życie się nie skończyło. Miejsc jest 15, więc co SWAP_S
# najdłużej stojąca pułapka ustępuje tej, która czeka.
# Użycie: godot --path . res://tests/scenes/traps_showcase.tscn
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const DEFS: Array[StringName] = [&"exorcism_bell", &"horn_crusher", &"relic_mill", &"salt_pump",
	&"fear_condenser", &"penance_clock", &"sacred_light", &"sigil_projector",
	&"ecto_still", &"mist_compressor", &"resonance_cage", &"soul_separator",
	&"cleansing_furnace", &"curse_splitter", &"seal_generator", &"sin_archive"]
const REFILL_S := 1.0
const SWAP_S := 12.0

var _t := 0.0
var _swap_t := 0.0
var _waiting: Array[StringName] = []
var _ready_run := false


func _ready() -> void:
	Save.enabled = false
	Settings.persist = false
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 3})
	Run.slots_total = 99
	Run.blood = 999
	Run.souls = 999
	for m in Run.machines.instances.duplicate():
		Run.machines.dismantle(m.id, &"debug")
	for d: StringName in DEFS:
		if Run.machines.build(d, true) == null:
			_waiting.append(d)
	_ready_run = true


func _process(delta: float) -> void:
	if not _ready_run or not Run.is_alive:
		return
	_t += delta
	_swap_t += delta
	if _t < REFILL_S:
		return
	_t = 0.0
	Run.blood = 999
	Run.souls = 999
	if Hourglass.sand_s() < 600.0:
		Hourglass.add_sand(DB.balance.s_to_ticks(600.0), &"showcase")
	Run.phase.health.repair_all()
	if _swap_t >= SWAP_S and not _waiting.is_empty():
		_swap_t = 0.0
		var old: MachineSystem.MachineInst = Run.machines.instances[0]
		_waiting.append(old.def_id)
		Run.machines.dismantle(old.id, &"debug")
		Run.machines.build(_waiting.pop_front(), true)
	for id: StringName in [PhaseSystem.ACTION_START_WAVE, PhaseSystem.ACTION_START_HORDE]:
		GameAPI.decide({"id": id})
	if Run.phase.phase == PhaseSystem.REWARD:
		GameAPI.decide({"id": PhaseReward.ACTION_PICK, "params": {"id": String(Run.phase.reward.choices[0])}})
	elif Run.phase.phase == PhaseSystem.OFFER:
		GameAPI.decide({"id": PhaseSystem.ACTION_STAY})
