# Petla pietra dla testow: start zycia z malymi planami, przewijanie do fazy.
extends RefCounted

const SEED := 11
## Male plany: szybkie testy bez zaleznosci od liczb z data/floors.json.
const PLANS := [
	[{"kind": "wave", "count": 3}, {"kind": "horde", "count": 2}, {"kind": "wave", "count": 1},
		{"kind": "horde", "count": 1}],
	[{"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}],
]


static func start(overrides: Dictionary = {}, plans: Array = PLANS, life_seed: int = SEED,
		opts: Dictionary = {}) -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	DB.floors = {"plans": plans.duplicate(true), "name_keys": DB.floors.get("name_keys", [])}
	var o := {"phase.floors.base": plans.size(), "phase.boss.mini_hp": 2, "phase.boss.main_hp": 3,
		"phase.reward.supplies": [],  # wyplaty zamiast perkow: test_deep_floors
		"phase.clock.runs_in_prep": true,  # zegar leci w przygotowaniu; stojacy: test_play_wait
		"reels.fuel": "time",  # wajcha za czas, bez monet na start; monety: test_reel_fuel
		"battle_reels.fuel": "currency",  # krecenie za Krew; Dusze: test_battle_fuel
		"phase.paths.enabled": false,  # gniazda, drogi i zasieg: test_room_layout, test_wave_paths, test_paths_walk
		"phase.paths.layout": "ring",  # losowanie ukladu: test_floor_layouts
		"phase.reach.enabled": false,  # wszystkie stwory bija Maszyny; reszta dzialan: test_reach_effects
		"phase.traps.abilities": false,  # umiejetnosci pulapek: ability_flow.gd
		"phase.route.shop_only_on_route": false,  # zakupy bez przystanku; blokada: test_phase_route
		"counter.reset_chance": 1.0,  # reset w kazdym sklepie; losowanie: test_shop_floors
		"phase.route.event.enabled": false,  # oferta obcej korporacji: test_side_deals
		"phase.route.choice.mystery.chance": 0.0,  # drzwi „?”: test_route_mystery
		"phase.boss_card.enabled": false,  # karta bossa: test_boss_card
		"phase.transitions.floor.pauses_sand": false}  # pauza zjazdu: test_transitions
	o.merge(overrides, true)
	if not o.has("phase.boss.random_hp"):  # losowy z konca pietra ma w testach tyle samo co mini
		o["phase.boss.random_hp"] = o["phase.boss.mini_hp"]
	GameAPI.start_life({"seed": life_seed, "overrides": o}.merged(opts))


static func stop() -> void:
	if GameAPI.menu_open:
		GameAPI.decide({"id": "resume"})
	GameAPI.end_life(&"test")
	Hourglass.reset()
	DB.reset_overrides()
	Meta.reset()


static func act(id: StringName) -> bool:
	return bool(GameAPI.decide({"id": id})["ok"])


## Z oproznionej sali dalej; w innej fazie nic nie robi.
static func go_on() -> void:
	if Run.phase.phase == PhaseSystem.CLEARED:
		act(PhaseSystem.ACTION_ADVANCE)


## Tickuje do fazy (start fal i hordy od razu); po drodze bierze pierwszy perk nagrody;
## false = nie doszla w `max_s` sekund gry.
static func until(target: StringName, max_s: float = 400.0) -> bool:
	for i in DB.balance.s_to_ticks(max_s):
		if Run.phase.phase == target:
			return true
		if not Run.is_alive:
			return false
		if Run.phase.is_fighting():  # w walce nie ma czego zaczac; sama lista akcji trwa dluzej niz tick
			GameAPI.advance(1)
			continue
		if Run.phase.phase == PhaseSystem.EVENT:
			act(&"side_deal_decline")
			continue
		if Run.phase.phase == PhaseSystem.CHOICE:
			GameAPI.decide({"id": PhaseSystem.RoomChoice.ACTION_PICK, "params": {"index": 0}})
			continue
		if Run.phase.phase == PhaseSystem.CLEARED:
			go_on()
			continue
		if Run.phase.phase == PhaseSystem.ENCOUNTER:
			act(PhaseSystem.Encounter.ACTION_LEAVE)
			continue
		if Run.phase.phase == PhaseSystem.SHOP:
			act(PhaseSystem.ACTION_LEAVE_SHOP)
			continue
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
