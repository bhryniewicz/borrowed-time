# Naczelnik pieczeci (chain_brute): WALNIECIE PIESCIA W PODLOGE. Cykl: WAIT (idzie) -> WINDUP (staje, unosi piesc) ->
# fala po posadzce: Maszyny w wave_px staja na stun_s, a stwory w sali przez rush_s ida szybciej. Bez Maszyny w zasiegu
# fali czeka. Maszyny dalej niz wave_px od drogi bossa dzialaja bez przerwy. Bez losowosci.
# Liczby: data/boss_abilities/chain_brute.json. Zdarzenia (boss_ability_fired.ability): floor_slam.
extends RefCounted

const Clock := preload("res://scripts/systems/boss_abilities/_clock.gd")
const WAIT := "wait"
const WINDUP := "windup"
const ABILITY := "floor_slam"
const PERCENT := 100.0
const EPS := 0.0001

var ctx: Dictionary = {}
var cfg: Dictionary = {}
var phase: String = WAIT
var left_s: float = 0.0
## Maszyny trafione ostatnia fala.
var hit: Array = []
## Sekundy od ostatniego uderzenia; -1 = jeszcze nie bylo.
var since_s: float = -1.0
var fired: int = 0


func setup(p_ctx: Dictionary, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg
	left_s = float(cfg["every_s"])


func preview() -> Array:
	return [
		{"icon": cfg["icon_slam"], "text_key": cfg["preview_slam_text_key"],
			"args": {"every": cfg["every_s"], "lead": cfg["lead_s"], "s": cfg["stun_s"]}},
		{"icon": cfg["icon_rush"], "text_key": cfg["preview_rush_text_key"],
			"args": {"pct": _rush_pct(), "s": cfg["rush_s"]}},
	]


func on_fight_start() -> void:
	phase = WAIT
	left_s = float(cfg["every_s"])
	hit = []
	since_s = -1.0
	fired = 0


func tick(dt: float) -> void:
	left_s = maxf(0.0, Clock.down(left_s, dt))
	if since_s >= 0.0:
		since_s = Clock.down(since_s, -dt)
	if left_s > EPS:
		return
	if phase == WINDUP:
		_slam()
	elif not _in_wave().is_empty():
		_wind_up()


## Dla UI. targets = id Maszyn: w windup te w zasiegu fali, w wait trafione ostatnio (dopoki stoja).
func snapshot() -> Dictionary:
	var targets: Array = []
	if phase == WINDUP:
		targets = _in_wave()
	elif since_s >= 0.0 and since_s < float(cfg["stun_s"]):
		targets = hit.duplicate()
	return {"phase": phase, "next_in_s": left_s, "phase_s": cfg["lead_s"] if phase == WINDUP else cfg["every_s"],
		"waiting": phase == WAIT and left_s <= EPS, "targets": targets, "since_s": since_s, "wave_px": cfg["wave_px"],
		"stun_s": cfg["stun_s"], "rush_s": cfg["rush_s"], "fired": fired}


func to_dict() -> Dictionary:
	return {"phase": phase, "left_s": left_s, "hit": hit.duplicate(), "since_s": since_s, "fired": fired}


func from_dict(d: Dictionary) -> void:
	phase = str(d.get("phase", phase))
	left_s = float(d.get("left_s", left_s))
	hit = Array(d.get("hit", [])).map(func(id: Variant) -> int: return int(id))
	since_s = float(d.get("since_s", -1.0))
	fired = int(d.get("fired", 0))


# --- wewnetrzne ------------------------------------------------------------------------------------------------

func _wind_up() -> void:
	phase = WINDUP
	left_s = float(cfg["lead_s"])
	since_s = -1.0
	ctx.set_boss_speed_mult.call(0.0, left_s)
	ctx.announce.call(cfg["warn_text_key"], {"ability": ABILITY, "count": _in_wave().size(), "s": cfg["stun_s"],
		"pct": _rush_pct(), "lead": cfg["lead_s"]}, left_s)


func _slam() -> void:
	phase = WAIT
	left_s = float(cfg["every_s"])
	since_s = 0.0
	fired += 1
	hit = _in_wave().filter(func(id: int) -> bool: return ctx.disable_machine.call(id, cfg["stun_s"]))
	ctx.set_creatures_speed_mult.call(cfg["rush_mult"], cfg["rush_s"])
	ctx.emit.call("floor_slam", {"machines": hit.duplicate(), "duration_s": cfg["stun_s"], "wave_px": cfg["wave_px"],
		"mult": cfg["rush_mult"], "rush_s": cfg["rush_s"]})


## Id dzialajacych Maszyn w zasiegu fali.
func _in_wave() -> Array:
	var at: Vector2 = ctx.boss_pos.call()
	var out: Array = []
	if not at.is_finite():
		return out
	for m: Dictionary in ctx.machines.call():
		if m["alive"] and at.distance_to(Vector2(m["x"], m["y"])) <= float(cfg["wave_px"]):
			out.append(int(m["index"]))
	return out


func _rush_pct() -> int:
	return roundi((float(cfg["rush_mult"]) - 1.0) * PERCENT)
