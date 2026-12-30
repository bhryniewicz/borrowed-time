# Odczyt petli pietra dla UI, botow i zdarzen: run.phase (to_json), wpisy planu, oferta zejscia, podsumowanie zycia.
# Same funkcje czytajace – nic nie zmieniaja, nie losuja i nie emituja; `p` = PhaseSystem (Run.phase).
extends RefCounted

const Depth := preload("res://scripts/systems/run_depth.gd")
const FloorFirm := preload("res://scripts/systems/floor_firm.gd")


static func to_json(p: PhaseSystem) -> Dictionary:
	var b := DB.balance
	return {
		"enabled": true, "phase": String(p.phase), "mode": String(p.mode()), "depth": p.depth, "depths": p.depths_total,
		"floors": Depth.to_json(p.deep_open), "ahead": _ahead(p),
		"wave": p.wave_idx + 1, "waves": p.plan.size(), "untimed": p.is_untimed(), "clock": clock(),
		"room": p.wave_idx + 1, "rooms_on_floor": p.plan.size(), "transition": p.moves.to_json(),
		"boss_card": p.card.to_json(), "clock_start": p.clock.to_json(), "play": p.play.to_json(),
		"can_advance": p.play.can_advance(), "advance_action": String(p.play.advance_action()),
		"reel_mode": String(BattleReelSystem.reel_mode()),
		"plan": p.plan.map(func(e: Dictionary) -> String: return str(e.get("kind", ""))), "entries": entries(p),
		"route": p.route_nodes(), "choice": p.choice.to_json(),
		"encounter": p.encounter.to_json(), "floor_firm": p.floor_firm.duplicate(),
		"to_spawn": p.to_spawn, "queue": p.queue,
		"floor_boss": p.bosses.floor_info(), "floor_path": floor_path(p),
		"boss": p.boss_info().merged({"victim": p.boss_id, "kind": String(p.boss_kind), "hp": p.boss_hp,
			"hp_max": p.boss_hp_max, "limit_s": p.boss_limit_s,
			"path_id": String(p.boss_path), "ability": p.ability.to_json()}),
		"incoming": PhaseSystem.WavePaths.incoming_json(),
		"last_pay": p.last_pay.duplicate(true), "wave_loot": p.loot.totals(),
		"wanted": p.wanted.to_json(),
		"attackers": MachineHealth.attacks(),
		"offer": offer(p), "reward": p.reward.to_json(), "floor_time_s": b.ticks_to_s(p.floor_time_ticks),
		"next_floor_cut_s": p.next_floor_cut_s,
		"floor_elapsed_s": b.ticks_to_s(Run.life_time_ticks - p.floor_started_tick),
	}


## Caly uklad pietra dla UI: [{wave (od 1), kind: wave|mini|main, state: done|current|next, count}]. current = wpis,
## ktory trwa albo na ktory czekamy (przygotowania, przerwa); na REWARD, OFFER i CLEARED wygrany wpis jest juz done.
static func entries(p: PhaseSystem) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cleared := p.phase == PhaseSystem.REWARD or p.phase == PhaseSystem.OFFER \
		or p.phase == PhaseSystem.CLEARED or p.won
	for i in p.plan.size():
		var state := PhaseSystem.ENTRY_NEXT
		if i < p.wave_idx or (i == p.wave_idx and cleared):
			state = PhaseSystem.ENTRY_DONE
		elif i == p.wave_idx:
			state = PhaseSystem.ENTRY_CURRENT
		out.append({"wave": i + 1, "kind": p.entry_kind(i), "state": state, "count": int(p.plan[i].get("count", 0))})
	return out


## Oferta zejscia teraz: {} poza OFFER.
static func offer(p: PhaseSystem) -> Dictionary:
	if p.phase != PhaseSystem.OFFER or p.won:
		return {}
	var last := p.is_last_entry()
	var next: Dictionary = {} if last else p.plan[p.wave_idx + 1]
	var ahead := Depth.ahead(p.depth, p.deep_open)
	var paths := p.paths.options(p.depth + 1)
	var goal: Dictionary = ahead.get("goal", {})
	if paths.size() == 1 and paths[0]["boss"] != "":  # wiadomo na pewno, kto stoi na dnie
		goal["boss_name"] = paths[0]["boss_name"]
	return {
		"can_close": p.depth >= p.depths_total, "next_name": str(ahead.get("name", "")),
		"next_boss": str(ahead.get("boss", "")), "goal": goal, "paths": paths,
		"chance": p.descend_offers_used, "chances": roundi(_num("descend_offers_max")), "final": last, "can_stay": not last,
		"next_depth": p.depth + 1, "next_time_min_s": _time_s("min"), "next_time_max_s": _time_s("max"),
		"next_wave": _next_wave(p, next),
		"firm": str(FloorFirm.ally().get("firm", "")),
	}


## Co czeka po „Zostaje”: {kind: wave|horde, count}; przed pokojem „?” kind mystery i count 0 – nic nie zdradza.
static func _next_wave(p: PhaseSystem, next: Dictionary) -> Dictionary:
	if PhaseSystem.Route.stops_before(p.plan, p.wave_idx + 1, p.depth).has(PhaseSystem.Route.MYSTERY):
		return {"kind": PhaseSystem.Route.MYSTERY, "count": 0}
	return {"kind": str(next.get("kind", "")), "count": int(next.get("count", 0))}


## Jedyny licznik gry, w kazdej fazie ten sam: reszta czasu pietra (u bossa glownego jego czas). running = teraz leci
## (samo przygotowanie nie zmienia wygladu licznika), runs_in_prep = przelacznik z danych.
static func clock() -> Dictionary:
	return {"left_s": Hourglass.sand_s(), "running": Run.is_alive and not Hourglass.is_paused(),
		"runs_in_prep": PhaseSystem.PlayWait.clock_runs()}


## Pole phase podsumowania zycia (life_settled).
static func summary(p: PhaseSystem) -> Dictionary:
	return {"depth": p.depth, "depths": p.depths_total, "phase": String(p.phase), "wave": p.wave_idx + 1,
		"waves": p.plan.size(), "bosses": p.bosses_killed, "sand_left_s": Hourglass.sand_s(),
		"main_bosses": p.main_bosses.duplicate()}


## Rodzaj biezacego pietra: {id, name_key, walked [rodzaje pieter pod base, od gory]}; id "" = pietra do base.
static func floor_path(p: PhaseSystem) -> Dictionary:
	var id := p.paths.current()
	return {"id": id, "name_key": PhaseSystem.FloorPath.name_key(id), "walked": p.paths.walked.duplicate()}


## Co czeka pietro nizej (Depth.ahead) + firms {firma: szansa 0–1} ({} = tam nie ma firmy) + paths (FloorPath.options:
## rodzaje tego pietra z szansami, gdyby zejsc teraz; [] = bez rodzaju albo glebia zamknieta); {} = to juz dno.
static func _ahead(p: PhaseSystem) -> Dictionary:
	var out := Depth.ahead(p.depth, p.deep_open)
	return out if out.is_empty() else out.merged({"firms": FloorFirm.chances_on(p.depth + 1),
		"paths": [] if bool(out["locked"]) else p.paths.options(p.depth + 1)})


## Granica losowanego czasu nastepnego pietra (po stacie floor_time_mult, zaokragleniu i skroceniu – tyle,
## ile pokaze licznik).
static func _time_s(edge: String) -> float:
	var s := _num("floor_time_s.%s" % edge) * Run.effects.stat(&"floor_time_mult")
	var ticks := PhaseSystem.FloorClock.round_start(DB.balance.s_to_ticks(s))
	return DB.balance.ticks_to_s(PhaseSystem.FloorClock.cut(ticks, Run.phase.next_floor_cut_s))


static func _num(key: String) -> float:
	return float(DB.balance.get_value("phase.%s" % key, 0.0))
