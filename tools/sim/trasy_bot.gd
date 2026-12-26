# Bot do pomiaru losowych tras i ofert obcych firm (26.12.2026). Rozszerza bot_floor o:
#  - "deals": never | nimbus | sulphur | all – polityka drzwi i drukow (najwyzej jeden druk na przystanek),
#  - naprawy Maszyn (repair_below z profilu / BT_BOT_PARAMS; 0 = nie naprawia),
#  - wybor rozporzadzenia kontrolera od najlagodniejszego ("decrees_order").
# Losowania polityki maja wlasny generator (nie ruszaja Rng gry ani rng bota).
extends "res://scripts/sim/bots/bot_floor.gd"

const DECREE_ORDER: Array[String] = ["block_perk", "take_souls", "take_scrap", "take_crystal", "take_blood",
	"take_crystals", "take_machine", "take_best_machine", "end_floor"]

var deal_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _speed_depth: int = -1
var _speed_emitted: int = -1
var _speed_tick: int = -1
var _speed_phase: Dictionary = {}


func _init(bot_seed: int = 0) -> void:
	super(bot_seed)
	deal_rng.seed = bot_seed * 7919 + 17


func phase_step() -> void:
	super()
	var phases: Array = DB.balance.get_value("phase.repair.phases", [])
	if Run.is_alive and PhaseSystem.on() and phases.has(String(Run.phase.phase)):
		repair_below = float(params.get("repair_below", 0.7))
		if repair_below > 0.0:
			_repair_step()


func side_deal_step() -> void:
	if Run.phase.phase != PhaseSystem.EVENT:
		return
	var mode := str(params.get("deals", "never"))
	var doors := legal_of(PhaseSystem.SideDeals.ACTION_DOOR)
	if not doors.is_empty() and mode != "never":
		var pick: Array = doors.filter(func(a: Dictionary) -> bool:
			return mode == "all" or str(a["params"]["door"]) == mode)
		if not pick.is_empty():
			decide(pick[deal_rng.randi_range(0, pick.size() - 1)])
	var no := legal_of(PhaseSystem.SideDeals.ACTION_DECLINE)
	if no.is_empty():
		return
	var deals := legal_of(PhaseSystem.SideDeals.ACTION_ACCEPT)
	if mode != "never" and not deals.is_empty():
		decide(deals[deal_rng.randi_range(0, deals.size() - 1)])
	else:
		decide(no[0])


func years_step() -> void:
	if Run.years_sys.offer.is_empty():
		return
	for guard in OVERLAY_GUARD:
		var picks := legal_of(&"pick_shackle") if Run.is_alive else ([] as Array[Dictionary])
		if picks.is_empty():
			return
		var best: Dictionary = picks[0]
		var best_at := DECREE_ORDER.size()
		for a in picks:
			var at := DECREE_ORDER.find(str(a["params"]["shackle"]))
			if at >= 0 and at < best_at:
				best = a
				best_at = at
		decide(best)


# --- przyspieszenie pomiaru (te same decyzje, mniej liczenia snapshotu) ----------------------------------------

func _phase() -> Dictionary:
	if Run.phase.depth != _speed_depth or EventBus.emitted != _speed_emitted or Run.tick_count != _speed_tick:
		_speed_depth = Run.phase.depth
		_speed_emitted = EventBus.emitted
		_speed_tick = Run.tick_count
		_speed_phase = Run.phase.to_json()
	return _speed_phase


func _now() -> float:
	return DB.balance.ticks_to_s(Run.life_time_ticks)
