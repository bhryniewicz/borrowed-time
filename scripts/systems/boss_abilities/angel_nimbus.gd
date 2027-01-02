# Upadly Aniol NIMB-u (angel_nimbus): POLISA. Co every_s zapowiada na lead_s jedno z dwojga, zaleznie od tego, czy ma
# obstawe: POLICY – najwyzej creatures_max najblizszych stworow w aura_px przez policy_s dostaje od pulapek o cover_pct
# mniej obrazen (zaklecia bija pelna sila), albo SUSPEND – nikogo przy nim nie ma, wiec wylacza na suspend_s najdrozsza
# dzialajaca Maszyne. Cele sa wybrane i pokazane od zapowiedzi; zabity przed czasem wypada. Idzie bez postojow.
# Bez losowosci. Liczby: data/boss_abilities/angel_nimbus.json. Zdarzenia (boss_ability_fired.ability): policy, suspend.
extends RefCounted

const Clock := preload("res://scripts/systems/boss_abilities/_clock.gd")
const GONE := "gone"
const WAIT := "wait"
const LEAD := "lead"
const POLICY := "policy"
const SUSPEND := "suspend"
const PCT := 100.0
const EPS := 0.0001

var ctx: Dictionary = {}
var cfg: Dictionary = {}
var phase: String = WAIT
var left_s: float = 0.0
## Co zapowiada albo co ostatnio zrobil: policy | suspend ("" = jeszcze nic).
var kind: String = ""
## Id stworow (policy) albo Maszyny (suspend).
var targets: Array = []
## Sekundy od ostatniego skutku; -1 = jeszcze nie bylo albo trwa nowa zapowiedz.
var since_s: float = -1.0
var fired: int = 0


func setup(p_ctx: Dictionary, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg
	left_s = float(cfg["every_s"])


func preview() -> Array:
	return [
		{"icon": cfg["icon_policy"], "text_key": cfg["preview_policy_text_key"],
			"args": {"every": float(cfg["every_s"]) + float(cfg["lead_s"]), "n": cfg["creatures_max"],
				"pct": _cover_pct(), "s": cfg["policy_s"]}},
		{"icon": cfg["icon_spell"], "text_key": cfg["preview_spell_text_key"], "args": {"lead": cfg["lead_s"]}},
		{"icon": cfg["icon_suspend"], "text_key": cfg["preview_suspend_text_key"], "args": {"s": cfg["suspend_s"]}},
	]


func on_fight_start() -> void:
	phase = WAIT
	left_s = float(cfg["every_s"])
	kind = ""
	targets = []
	since_s = -1.0
	fired = 0


func tick(dt: float) -> void:
	left_s = maxf(0.0, Clock.down(left_s, dt))
	if since_s >= 0.0:
		since_s = Clock.down(since_s, -dt)
	if left_s > EPS:
		return
	if phase == LEAD:
		_sign()
	else:
		_offer()


## Dla UI. creatures = objete polisa (w lead: wskazane), targets = Maszyna wskazana albo zawieszona; puste, gdy skutek
## juz minal. effect_left_s = ile jeszcze trwa polisa albo zawieszenie.
func snapshot() -> Dictionary:
	var left := _effect_left()
	var on := phase == LEAD or left > 0.0
	return {"phase": phase, "kind": kind if on else "", "next_in_s": left_s,
		"phase_s": cfg["lead_s"] if phase == LEAD else cfg["every_s"], "effect_left_s": left,
		"creatures": targets.filter(_lives) if on and kind == POLICY else [],
		"targets": targets.duplicate() if on and kind == SUSPEND else [], "aura_px": cfg["aura_px"],
		"cover_pct": _cover_pct(), "since_s": since_s, "fired": fired}


func to_dict() -> Dictionary:
	return {"phase": phase, "left_s": left_s, "kind": kind, "targets": targets.duplicate(), "since_s": since_s,
		"fired": fired}


func from_dict(d: Dictionary) -> void:
	phase = str(d.get("phase", phase))
	left_s = float(d.get("left_s", left_s))
	kind = str(d.get("kind", ""))
	targets = Array(d.get("targets", [])).map(func(id: Variant) -> int: return int(id))
	since_s = float(d.get("since_s", -1.0))
	fired = int(d.get("fired", 0))


# --- wewnetrzne ------------------------------------------------------------------------------------------------

func _offer() -> void:
	var at: Vector2 = ctx.boss_pos.call()
	if not at.is_finite():
		return
	kind = POLICY
	targets = _nearest(at)
	if targets.is_empty():
		kind = SUSPEND
		targets = _dearest()
	if targets.is_empty():
		kind = ""
		return
	phase = LEAD
	left_s = float(cfg["lead_s"])
	since_s = -1.0
	if kind == POLICY:
		ctx.announce.call(cfg["warn_policy_text_key"], {"ability": POLICY, "count": targets.size(),
			"pct": _cover_pct(), "s": cfg["policy_s"], "lead": cfg["lead_s"]}, left_s)
	else:
		ctx.announce.call(cfg["warn_suspend_text_key"], {"ability": SUSPEND, "s": cfg["suspend_s"],
			"lead": cfg["lead_s"]}, left_s)


func _sign() -> void:
	phase = WAIT
	left_s = float(cfg["every_s"])
	since_s = 0.0
	fired += 1
	if kind == POLICY:
		targets = targets.filter(_lives)
		ctx.insure_creatures.call(targets, 1.0 - float(cfg["cover_pct"]), float(cfg["policy_s"]))
		ctx.emit.call(POLICY, {"creatures": targets.duplicate(), "duration_s": cfg["policy_s"]})
	else:
		targets = targets.filter(func(id: int) -> bool: return ctx.disable_machine.call(id, float(cfg["suspend_s"])))
		ctx.emit.call(SUSPEND, {"machines": targets.duplicate(), "duration_s": cfg["suspend_s"]})


## Najblizsze stwory w aura_px od `at`; remis = mniejsze id.
func _nearest(at: Vector2) -> Array:
	var list: Array = ctx.creatures_near.call(at, float(cfg["aura_px"]))
	var far := {}
	for id: int in list:
		var c: Dictionary = ctx.creature.call(id)
		far[id] = at.distance_to(Vector2(c["x"], c["y"]))
	list.sort_custom(func(a: int, b: int) -> bool: return far[a] < far[b] or (far[a] == far[b] and a < b))
	return list.slice(0, int(cfg["creatures_max"]))


## [id] najdrozszej dzialajacej Maszyny; remis = wczesniej postawiona; [] = zadna nie dziala.
func _dearest() -> Array:
	var best: Dictionary = {}
	for m: Dictionary in ctx.machines.call():
		if m["alive"] and not m["disabled"] and (best.is_empty() or int(m["cost"]) > int(best["cost"])):
			best = m
	return [] if best.is_empty() else [int(best["index"])]


func _lives(id: int) -> bool:
	return str(ctx.creature.call(id)["state"]) != GONE


func _effect_left() -> float:
	if since_s < 0.0 or kind == "":
		return 0.0
	return maxf(0.0, Clock.down(float(cfg["policy_s" if kind == POLICY else "suspend_s"]), since_s))


func _cover_pct() -> int:
	return roundi(float(cfg["cover_pct"]) * PCT)
