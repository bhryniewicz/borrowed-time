# Komornik z dzwonami (boss losowy nr 4) – TRZY DZWONY. Gdy zycie bossa spadnie do progu dzwonu (bells[i].at_pct),
# dzwon jest zapowiedziany, a po lead_s bije: wola obstawe swoim stalym wejsciem (dzwon i = wejscie i, widac przed
# PLAY). Kilka progow naraz = dzwony bija po kolei. Boss zabity przed uderzeniem = dzwon milknie.
# Drobna cecha: po uderzeniu wszystkie stwory (takze te, ktore dopiero wejda) ida przez rush_s × rush_mult.
extends RefCounted

const Clock := preload("res://scripts/systems/boss_abilities/_clock.gd")
const WAITING := "waiting"
const QUEUED := "queued"
const RINGING := "ringing"
const RUNG := "rung"
const SILENCED := "silenced"

const PHASE_IDLE := "idle"
const PHASE_DONE := "done"
const RUSH_CALL := "set_creatures_speed_mult"
const WEIGHT_NAME := "WEIGHT_%s"
const PCT := 100.0

var ctx: Dictionary = {}
var cfg: Dictionary = {}
## Stan kazdego dzwonu, w kolejnosci cfg.bells.
var states: Array = []
var left_s: float = 0.0
var rush_left_s: float = 0.0


func setup(p_ctx: Dictionary, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg
	_reset()


func preview() -> Array:
	var out: Array = []
	for i in states.size():
		out.append({"icon": cfg["icon_bell"], "text_key": cfg["preview_bell_key"], "args": _args(i)})
	out.append({"icon": cfg["icon_silence"], "text_key": cfg["preview_silence_key"],
		"args": {"s": int(cfg["lead_s"])}})
	if _has_rush():
		out.append({"icon": cfg["icon_rush"], "text_key": cfg["preview_rush_key"],
			"args": {"pct": roundi((float(cfg["rush_mult"]) - 1.0) * PCT), "s": int(cfg["rush_s"])}})
	return out


func on_fight_start() -> void:
	_reset()


func tick(dt: float) -> void:
	rush_left_s = maxf(0.0, Clock.down(rush_left_s, dt))
	var now := states.find(RINGING)
	if now < 0:
		_announce(states.find(QUEUED))
		return
	left_s = maxf(0.0, Clock.down(left_s, dt))
	if left_s <= 0.0:
		_ring(now)


func on_hp_changed(hp: float, hp_max: float) -> void:
	for i in states.size():
		if states[i] == WAITING and hp <= hp_max * float(cfg["bells"][i]["at_pct"]):
			states[i] = QUEUED


## Dzwony, ktore nie zdazyly uderzyc, milkna.
func on_fight_end(won: bool) -> void:
	var silenced := 0
	for i in states.size():
		if states[i] != RUNG:
			states[i] = SILENCED
			silenced += 1
	left_s = 0.0
	rush_left_s = 0.0
	if won and silenced > 0:
		ctx.emit.call("bells_silenced", {"count": silenced})


## {phase, next_in_s, next_at_pct, rush_left_s, bells [], targets []} – opis pol dla UI: _bell_json, _phase.
func snapshot() -> Dictionary:
	var now := states.find(RINGING)
	var next := states.find(WAITING)
	var bells := range(states.size()).map(_bell_json)
	return {"phase": _phase(), "next_in_s": left_s if now >= 0 else -1.0,
		"next_at_pct": float(cfg["bells"][next]["at_pct"]) if next >= 0 else -1.0,
		"rush_left_s": rush_left_s, "bells": bells, "targets": [bells[now]] if now >= 0 else []}


func to_dict() -> Dictionary:
	return {"states": states.duplicate(), "left_s": left_s, "rush_left_s": rush_left_s}


func from_dict(d: Dictionary) -> void:
	var saved: Array = d.get("states", [])
	if saved.size() == states.size():
		states = saved.duplicate()
	left_s = float(d.get("left_s", 0.0))
	rush_left_s = float(d.get("rush_left_s", 0.0))


# --- wewnetrzne ------------------------------------------------------------------------------------------------

func _reset() -> void:
	states = []
	for _b: Dictionary in cfg["bells"]:
		states.append(WAITING)
	left_s = 0.0
	rush_left_s = 0.0


func _announce(i: int) -> void:
	if i < 0:
		return
	states[i] = RINGING
	left_s = float(cfg["lead_s"])
	ctx.announce.call(cfg["announce_key"], {"ability": "bell"}.merged(_args(i)), left_s)


func _ring(i: int) -> void:
	states[i] = RUNG
	var bell: Dictionary = cfg["bells"][i]
	var at := _entrance(i)
	var came: int = ctx.spawn_creatures.call(str(bell["weight"]), int(bell["count"]), int(at.get("index", -1)))
	if _has_rush():
		rush_left_s = float(cfg["rush_s"])
		ctx[RUSH_CALL].call(float(cfg["rush_mult"]), rush_left_s)
	ctx.emit.call("bell_rung", {"bell": i, "entrance": int(at.get("index", -1)), "path_id": str(at.get("path_id", "")),
		"weight": str(bell["weight"]), "count": came, "rush_s": rush_left_s})


func _has_rush() -> bool:
	return ctx.has(RUSH_CALL)


## Wejscie dzwonu i ({} = pietro bez drog).
func _entrance(i: int) -> Dictionary:
	var list: Array = ctx.entrances.call()
	return {} if list.is_empty() else list[i % list.size()]


func _args(i: int) -> Dictionary:
	var bell: Dictionary = cfg["bells"][i]
	var at := _entrance(i)
	var key := str((cfg["entrance_names"] as Dictionary).get("%s_key" % at.get("path_id", ""), ""))
	return {"n": i + 1, "pct": roundi(float(bell["at_pct"]) * PCT), "count": int(bell["count"]),
		"weight": tr(WEIGHT_NAME % str(bell["weight"]).to_upper()), "entrance": tr(key) if key != "" else "",
		"s": int(cfg["lead_s"])}


func _bell_json(i: int) -> Dictionary:
	var bell: Dictionary = cfg["bells"][i]
	var at := _entrance(i)
	return {"index": i, "state": states[i], "at_pct": float(bell["at_pct"]), "weight": str(bell["weight"]),
		"count": int(bell["count"]), "entrance": int(at.get("index", -1)), "path_id": str(at.get("path_id", "")),
		"x": float(at.get("x", 0.0)), "y": float(at.get("y", 0.0))}


func _phase() -> String:
	if states.has(RINGING):
		return RINGING
	return PHASE_IDLE if states.has(WAITING) or states.has(QUEUED) else PHASE_DONE
