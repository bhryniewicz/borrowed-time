# Inkasent pradu (storm_wraith): WYLADOWANIE. Cykl: WAIT (idzie) -> CHARGE (staje, laduje sie, cele juz wybrane) ->
# wyladowanie skacze po celach i wylacza je. Pierwszy cel = najblizsza Maszyna w reach_px, kazdy nastepny = najblizsza
# poprzedniej w jump_px, razem najwyzej targets_max. Maszyny stojace dalej od siebie niz jump_px przerywaja lancuch.
# Bez Maszyny w reach_px czeka naladowany. Bez losowosci. Liczby: data/boss_abilities/storm_wraith.json.
# Zdarzenia (boss_ability_fired.ability): discharge.
extends RefCounted

const Clock := preload("res://scripts/systems/boss_abilities/_clock.gd")
const WAIT := "wait"
const CHARGE := "charge"
const ABILITY := "discharge"
const EPS := 0.0001

var ctx: Dictionary = {}
var cfg: Dictionary = {}
var phase: String = WAIT
var left_s: float = 0.0
## Cele trwajacego ladowania, a po wyladowaniu trafione Maszyny – w kolejnosci skokow.
var chain: Array = []
## Sekundy od ostatniego wyladowania; -1 = jeszcze nie bylo.
var since_s: float = -1.0
var fired: int = 0


func setup(p_ctx: Dictionary, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg
	left_s = float(cfg["every_s"])


func preview() -> Array:
	return [
		{"icon": cfg["icon_discharge"], "text_key": cfg["preview_discharge_text_key"], "args": {"every": cfg["every_s"],
			"lead": cfg["lead_s"], "n": cfg["targets_max"], "s": cfg["disable_s"]}},
		{"icon": cfg["icon_chain"], "text_key": cfg["preview_chain_text_key"], "args": {"n": cfg["targets_max"]}},
	]


func on_fight_start() -> void:
	phase = WAIT
	left_s = float(cfg["every_s"])
	chain = []
	since_s = -1.0
	fired = 0


func tick(dt: float) -> void:
	left_s = maxf(0.0, Clock.down(left_s, dt))
	if since_s >= 0.0:
		since_s = Clock.down(since_s, -dt)
	if left_s > EPS:
		return
	if phase == CHARGE:
		_discharge()
		return
	var next := _find_chain()
	if not next.is_empty():
		_charge(next)


## Dla UI. targets = id Maszyn w kolejnosci skokow: w charge te, ktore dostana, w wait trafione ostatnio (dopoki sa
## wylaczone). waiting = naladowany, czeka na Maszyne w zasiegu.
func snapshot() -> Dictionary:
	var shown := phase == CHARGE or (since_s >= 0.0 and since_s < float(cfg["disable_s"]))
	return {"phase": phase, "next_in_s": left_s, "phase_s": cfg["lead_s"] if phase == CHARGE else cfg["every_s"],
		"waiting": phase == WAIT and left_s <= EPS, "targets": chain.duplicate() if shown else [],
		"since_s": since_s, "reach_px": cfg["reach_px"], "jump_px": cfg["jump_px"], "disable_s": cfg["disable_s"],
		"fired": fired}


func to_dict() -> Dictionary:
	return {"phase": phase, "left_s": left_s, "chain": chain.duplicate(), "since_s": since_s, "fired": fired}


func from_dict(d: Dictionary) -> void:
	phase = str(d.get("phase", phase))
	left_s = float(d.get("left_s", left_s))
	chain = Array(d.get("chain", [])).map(func(id: Variant) -> int: return int(id))
	since_s = float(d.get("since_s", -1.0))
	fired = int(d.get("fired", 0))


# --- wewnetrzne ------------------------------------------------------------------------------------------------

func _charge(next: Array) -> void:
	phase = CHARGE
	chain = next
	left_s = float(cfg["lead_s"])
	since_s = -1.0
	ctx.set_boss_speed_mult.call(0.0, left_s)
	ctx.announce.call(cfg["warn_text_key"], {"ability": ABILITY, "count": chain.size(), "s": cfg["disable_s"],
		"lead": cfg["lead_s"]}, left_s)


func _discharge() -> void:
	phase = WAIT
	left_s = float(cfg["every_s"])
	since_s = 0.0
	fired += 1
	chain = chain.filter(func(id: int) -> bool: return ctx.disable_machine.call(id, cfg["disable_s"]))
	ctx.emit.call("discharge", {"machines": chain.duplicate(), "duration_s": cfg["disable_s"]})


func _find_chain() -> Array:
	var from: Vector2 = ctx.boss_pos.call()
	var left: Array = ctx.machines.call().filter(func(m: Dictionary) -> bool: return m["alive"])
	var out: Array = []
	var reach := float(cfg["reach_px"])
	while from.is_finite() and out.size() < int(cfg["targets_max"]):
		var best := _nearest(left, from, reach)
		if best.is_empty():
			break
		left.erase(best)
		out.append(int(best["index"]))
		from = Vector2(best["x"], best["y"])
		reach = float(cfg["jump_px"])
	return out


static func _nearest(list: Array, from: Vector2, reach: float) -> Dictionary:
	var best: Dictionary = {}
	var near := reach
	for m: Dictionary in list:
		var far := from.distance_to(Vector2(m["x"], m["y"]))
		if far < near or (best.is_empty() and far <= near):
			best = m
			near = far
	return best
