# Petla pietra (phase.enabled) dla testow: start zycia z flaga i malymi planami, przewijanie do fazy.
extends RefCounted

const SEED := 11
## Male plany: szybkie testy bez zaleznosci od liczb z data/floors.json.
const PLANS := [
	[{"kind": "wave", "count": 3}, {"kind": "horde", "count": 2}, {"kind": "wave", "count": 1},
		{"kind": "horde", "count": 1}],
	[{"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}],
]


static func start(overrides: Dictionary = {}, plans: Array = PLANS, life_seed: int = SEED) -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	DB.floors = {"plans": plans.duplicate(true)}
	var o := {"phase.enabled": true, "phase.depths": plans.size(), "phase.boss.mini_hp": 2, "phase.boss.main_hp": 3}
	o.merge(overrides, true)
	GameAPI.start_life({"seed": life_seed, "overrides": o})


static func stop() -> void:
	if GameAPI.menu_open:
		GameAPI.decide({"id": "resume"})
	GameAPI.end_life(&"test")
	Hourglass.reset()
	DB.reset_overrides()
	Meta.reset()


static func act(id: StringName) -> bool:
	return bool(GameAPI.decide({"id": id})["ok"])


## Reczne polozenie pierwszej mozliwej ofiary.
static func act_place() -> bool:
	var a := action(&"place_victim")
	return not a.is_empty() and bool(GameAPI.decide({"id": a["id"], "params": a["params"]})["ok"])


## Tickuje do fazy (start fal i hordy od razu); po drodze bierze pierwszy perk nagrody;
## false = nie doszla w `max_s` sekund gry.
static func until(target: StringName, max_s: float = 400.0) -> bool:
	for i in DB.balance.s_to_ticks(max_s):
		if Run.phase.phase == target:
			return true
		if not Run.is_alive:
			return false
		for id: StringName in [PhaseSystem.ACTION_START_WAVE, PhaseSystem.ACTION_START_HORDE]:
			act(id)
			if Run.phase.phase == target:
				return true
		if Run.phase.phase == PhaseSystem.REWARD:
			take_reward()
			continue
		GameAPI.advance(1)
	return false


## Pierwszy perk z nagrody po hordzie.
static func take_reward() -> bool:
	var a := action(PhaseReward.ACTION_PICK)
	return not a.is_empty() and bool(GameAPI.decide({"id": a["id"], "params": a["params"]})["ok"])


static func action(id: StringName) -> Dictionary:
	for a in GameAPI.available_actions():
		if a["id"] == id:
			return a
	return {}
