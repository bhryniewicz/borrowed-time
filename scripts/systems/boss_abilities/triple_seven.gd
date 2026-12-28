# Potrojna Siodemka: boss co every_s kreci wlasnym automatem. Wynik (szanse odds, znane przed PLAY) widac lead_s przed
# skutkiem: coins – zabiera czesc monet, hammer – zatrzymuje najdrozsza (cel staly od pokazania), jackpot – boss
# sam obrywa mocniej. Przebicie: Dusze wydane w tym czasie na automat bojowy (battle_reels_spun) uniewazniaja zly
# wynik; kazde przebicie podnosi cene nastepnego. Jackpotu przebic sie nie da (jest na korzysc gracza).
# pause_to_raise: przy zlym wyniku, na ktory gracza stac, walka i zegar stoja (ctx.hold), az przebije albo odpusci
# (boss_pass); dopiero potem leci lead_s.
extends RefCounted

const Clock := preload("res://scripts/systems/boss_abilities/_clock.gd")
const COINS := "coins"
const HAMMER := "hammer"
const JACKPOT := "jackpot"
const RESULTS: Array[String] = [COINS, HAMMER, JACKPOT]
const WAIT := "wait"
const SHOWN := "shown"
const RAISE_CURRENCY := "souls"
const NO_TARGET := -1
const PERCENT := 100.0
## last.outcome: skutek zaszedl / nie mial w co trafic / gracz przebil.
const HIT := "hit"
const FIZZLED := "fizzled"
const CANCELED := "canceled"

var ctx: Dictionary = {}
var cfg: Dictionary = {}
## Do nastepnego krecenia i do skutku pokazanego wyniku.
var next_s: float = 0.0
var left_s: float = 0.0
## Pokazany wynik ("" = zaden).
var result: String = ""
## Maszyna pod mlotkiem (NO_TARGET = zadna).
var target: int = NO_TARGET
## Dusze wydane od pokazania wyniku i ile razy gracz juz przebil.
var paid: int = 0
var raises: int = 0
## Ostatnie krecenie: {result, outcome}.
var last: Dictionary = {}


func setup(p_ctx: Dictionary, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg
	next_s = float(cfg["first_s"])


func preview() -> Array:
	return [
		{"icon": cfg["icon_spin"], "text_key": cfg["spin_text_key"],
			"args": {"every": int(cfg["every_s"]), "s": int(cfg["lead_s"])}},
		{"icon": cfg["icon_coins"], "text_key": cfg["coins_text_key"],
			"args": {"chance": _chance(COINS), "pct": _pct(cfg["coins_pct"]), "max": int(cfg["coins_max"])}},
		{"icon": cfg["icon_hammer"], "text_key": cfg["hammer_text_key"],
			"args": {"chance": _chance(HAMMER), "s": int(cfg["hammer_s"])}},
		{"icon": cfg["icon_jackpot"], "text_key": cfg["jackpot_text_key"],
			"args": {"chance": _chance(JACKPOT), "pct": _bonus_pct(), "s": int(cfg["jackpot_s"])}},
		{"icon": cfg["icon_raise"], "text_key": cfg["raise_text_key"],
			"args": {"n": int(cfg["raise_cost"]), "step": int(cfg["raise_step"]), "max": int(cfg["raise_max"])}},
	]


func on_fight_start() -> void:
	next_s = float(cfg["first_s"])
	raises = 0
	last = {}
	_clear()


func tick(dt: float) -> void:
	next_s = Clock.down(next_s, dt)
	if result != "":
		left_s = Clock.down(left_s, dt)
		if left_s <= 0.0:
			_resolve()
	if next_s <= 0.0:
		next_s += float(cfg["every_s"])
		_spin()


func on_fight_end(_won: bool) -> void:
	_clear()


## Stan dla UI (run.phase.boss.ability.state).
func snapshot() -> Dictionary:
	var odds := {}
	for r in RESULTS:
		odds[r] = _chance(r)
	return {"phase": SHOWN if result != "" else WAIT, "next_in_s": maxf(0.0, next_s), "result": result,
		"effect_in_s": maxf(0.0, left_s), "targets": [target] if target != NO_TARGET else [],
		"coins": _coins_at_stake() if result == COINS else 0, "odds": odds,
		"raise": {"need": raise_need(), "paid": paid, "can": _can_raise(), "count": raises}, "last": last.duplicate()}


func to_dict() -> Dictionary:
	return {"next_s": next_s, "left_s": left_s, "result": result, "target": target, "paid": paid, "raises": raises,
		"last": last.duplicate()}


func from_dict(d: Dictionary) -> void:
	next_s = float(d.get("next_s", next_s))
	left_s = float(d.get("left_s", 0.0))
	result = str(d.get("result", ""))
	target = int(d.get("target", NO_TARGET))
	paid = int(d.get("paid", 0))
	raises = int(d.get("raises", 0))
	last = (d.get("last", {}) as Dictionary).duplicate()


## Ile Dusz trzeba teraz wydac na automat bojowy, zeby uniewaznic wynik.
func raise_need() -> int:
	return mini(int(cfg["raise_cost"]) + raises * int(cfg["raise_step"]), int(cfg["raise_max"]))


# --- wewnetrzne ------------------------------------------------------------------------------------------------

func _spin() -> void:
	_clear()
	var weights: Array = RESULTS.map(func(r: String) -> float: return float(cfg["odds"][r]))
	result = str(ctx.rng.pick_weighted(RESULTS.duplicate(), weights))
	left_s = float(cfg["lead_s"])
	if result == HAMMER:
		target = _priciest()
	ctx.emit.call("spin", {"result": result, "machine": target, "lead_s": left_s, "raise_need": raise_need()})
	ctx.announce.call(cfg[result + "_soon_text_key"], {"ability": result, "s": int(cfg["lead_s"]),
		"n": raise_need(), "coins": _coins_at_stake(), "duration": int(cfg["hammer_s"]), "pct": _bonus_pct()}, left_s)
	if bool(cfg["pause_to_raise"]) and _worth_raising() and _can_pay():
		ctx.hold.call()


func _resolve() -> void:
	var data := {}
	var done := false
	match result:
		COINS:
			var took: int = ctx.take_coins.call(_coins_at_stake())
			done = took > 0
			data = {"coins": took}
		HAMMER:
			done = target != NO_TARGET and bool(ctx.disable_machine.call(target, float(cfg["hammer_s"])))
			data = {"machine": target, "duration_s": cfg["hammer_s"]}
		JACKPOT:
			done = ctx.set_damage_taken_mult.call(float(cfg["jackpot_mult"]), float(cfg["jackpot_s"]))
			data = {"mult": cfg["jackpot_mult"], "duration_s": cfg["jackpot_s"]}
	var what := result
	last = {"result": what, "outcome": HIT if done else FIZZLED}
	_clear()
	ctx.emit.call(what, data.merged({"applied": done}))


## Gracz zakrecil automatem bojowym: Dusze licza sie do przebicia tylko przy pokazanym zlym wyniku.
func on_reels_spun(p: Dictionary) -> void:
	if not _can_raise():
		return
	paid += int((p["cost"] as Dictionary).get(RAISE_CURRENCY, 0))
	if paid < raise_need():
		return
	var data := {"result": result, "paid": paid, "need": raise_need()}
	ctx.cancel_announce.call(result)
	last = {"result": result, "outcome": CANCELED}
	raises += 1
	ctx.unhold.call()
	_clear()
	ctx.emit.call("raised", data.merged({"next_need": raise_need()}))
	ctx.announce.call(cfg["canceled_text_key"], {"ability": "raised", "n": raise_need()}, float(cfg["canceled_show_s"]))


## Wynik cos zabierze (monety sa, Maszyna jest).
func _worth_raising() -> bool:
	return result == HAMMER and target != NO_TARGET or result == COINS and _coins_at_stake() > 0


## Gracza stac na cale przebicie.
func _can_pay() -> bool:
	var need: int = ctx.spins_cost.call(raise_need() - paid)
	return need > 0 and int(ctx.souls.call()) >= need


## Postoj bez ekranu (hub): nastepne krecenie; {} = odpuszcza.
func hold_action() -> Dictionary:
	return {"id": "battle_pull"} if _can_raise() and _can_pay() else {}


func _can_raise() -> bool:
	return result != "" and result != JACKPOT


func _clear() -> void:
	result = ""
	left_s = 0.0
	target = NO_TARGET
	paid = 0


## Najdrozsza dzialajaca Maszyna; remis = ta, ktora stoi dluzej (nizszy id).
func _priciest() -> int:
	var best: Dictionary = {}
	for m: Dictionary in ctx.machines.call():
		if not m["alive"]:
			continue
		if best.is_empty() or m["cost"] > best["cost"] or (m["cost"] == best["cost"] and m["index"] < best["index"]):
			best = m
	return int(best.get("index", NO_TARGET))


## Ile monet zabralby teraz (gracz moze je wydac, zanim wynik zadziala).
func _coins_at_stake() -> int:
	return mini(ceili(int(ctx.coins.call()) * float(cfg["coins_pct"])), int(cfg["coins_max"]))


func _chance(r: String) -> int:
	return _pct(cfg["odds"][r])


func _bonus_pct() -> int:
	return _pct(float(cfg["jackpot_mult"]) - 1.0)


static func _pct(v: float) -> int:
	return roundi(v * PERCENT)
