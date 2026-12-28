# Pan Nadgodzina (boss losowy 3): zegar w piersi. Wskazowka obraca sie w every_s i na dwunastej zabiera sekundy z zegara
# pietra – tym mniej, im wiecej zycia stracil od poprzedniego bicia; min_left_s na zegarze zawsze zostaje. W polowie
# drogi wahadlo dochodzi do skraju: na zmiane przyspiesza i zwalnia. Wskazowka stoi, gdy boss nie idzie (przytrzymany,
# ogluszony, jeszcze za wejsciem).
# Opis liczb: data/boss_abilities/overtime.json.
extends RefCounted

const BITE := "bite"
## Dokladnosc sekund wskazowki: bez zaokraglania suma tickow mija chwile dwa razy (3.99999 i 4.05).
const SNAP := 0.001
const PERCENT := 100.0

var ctx: Dictionary = {}
var cfg: Dictionary = {}
## Wskazowka: sekundy od ostatniego bicia i numer obrotu (wybiera strone wahadla).
var hand_s: float = 0.0
var turn: int = 0
## Zycie bossa przy ostatnim biciu i teraz.
var hp_mark: float = 0.0
var hp_now: float = 0.0
var hp_max: float = 0.0
## Zabrane w tej walce.
var bitten_s: float = 0.0
## Co juz zapowiedziane w tym obrocie i czy zapowiedz trzeba powtorzyc po postoju.
var told: Array = []
var stale: bool = false
var held: bool = true
## Ostatnie miejsce bossa: [] albo [x, y].
var at: Array = []


func setup(p_ctx: Dictionary, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func preview() -> Array:
	var rush: Dictionary = cfg["swings"][0]
	var drag: Dictionary = cfg["swings"][1]
	return [
		{"icon": cfg["icon_bite"], "text_key": cfg["preview_bite_text_key"], "args": {"every": _n(cfg["every_s"]),
			"s": _n(cfg["bite_s"]), "step": _n(cfg["step_s"]), "pct": _pct(cfg["step_pct"]), "cap": _n(cfg["cap_s"]),
			"min": _n(cfg["min_left_s"])}},
		{"icon": cfg["icon_hold"], "text_key": cfg["preview_hold_text_key"], "args": {}},
		{"icon": cfg["icon_swing"], "text_key": cfg["preview_swing_text_key"], "args": {
			"fast": _pct(rush["mult"]), "fast_s": _n(rush["s"]), "slow": _pct(drag["mult"]), "slow_s": _n(drag["s"])}},
	]


func on_fight_start() -> void:
	hand_s = 0.0
	turn = 0
	bitten_s = 0.0
	told = []
	stale = false
	held = true
	at = []
	hp_max = ctx.boss_hp_max.call()
	hp_now = ctx.boss_hp.call()
	hp_mark = hp_now


func tick(dt: float) -> void:
	held = not _moved()
	if held:
		stale = stale or not told.is_empty()
		return
	var before := hand_s
	hand_s = snappedf(hand_s + dt, SNAP)
	_warn(_swing()["ability"], float(cfg["swing_at_s"]), before)
	_warn(BITE, float(cfg["every_s"]), before)
	stale = false
	if _passed(float(cfg["swing_at_s"]), before):
		_do_swing()
	if _passed(float(cfg["every_s"]), before):
		_do_bite()


func on_hp_changed(hp: float, p_hp_max: float) -> void:
	hp_now = hp
	hp_max = p_hp_max


## state: phase wait | swing_warning | bite_warning | held, hand 0–1 (1 = dwunasta), next = to, co bedzie pierwsze.
func snapshot() -> Dictionary:
	var bite_in := float(cfg["every_s"]) - hand_s
	var swing_first := hand_s < float(cfg["swing_at_s"])
	var swing: Dictionary = _swing() if swing_first else _swing(1)
	var swing_in := float(cfg["swing_at_s"]) - hand_s + (0.0 if swing_first else float(cfg["every_s"]))
	var next: String = swing["ability"] if swing_first else BITE
	return {"phase": _phase(), "held": held, "hand": clampf(hand_s / float(cfg["every_s"]), 0.0, 1.0),
		"next": next, "next_in_s": swing_in if swing_first else bite_in, "bite_in_s": bite_in, "bite_s": bite_s(),
		"bite_max_s": cfg["bite_s"], "swing": swing["ability"], "swing_in_s": swing_in, "bitten_s": bitten_s,
		"cap_s": cfg["cap_s"], "targets": []}


func to_dict() -> Dictionary:
	return {"hand_s": hand_s, "turn": turn, "hp_mark": hp_mark, "hp_now": hp_now, "hp_max": hp_max,
		"bitten_s": bitten_s, "told": told.duplicate(), "stale": stale, "held": held, "at": at.duplicate()}


func from_dict(d: Dictionary) -> void:
	hand_s = float(d.get("hand_s", 0.0))
	turn = int(d.get("turn", 0))
	hp_mark = float(d.get("hp_mark", 0.0))
	hp_now = float(d.get("hp_now", 0.0))
	hp_max = float(d.get("hp_max", 0.0))
	bitten_s = float(d.get("bitten_s", 0.0))
	told = Array(d.get("told", []))
	stale = bool(d.get("stale", false))
	held = bool(d.get("held", true))
	at = Array(d.get("at", []))


## Ile sekund zabralaby wskazowka, gdyby wybila teraz.
func bite_s() -> float:
	var full := float(cfg["bite_s"])
	if hp_max > 0.0:
		var steps := floorf(maxf(0.0, hp_mark - hp_now) / (hp_max * float(cfg["step_pct"])))
		full = maxf(0.0, full - steps * float(cfg["step_s"]))
	return minf(minf(full, _cap_left()), maxf(0.0, float(ctx.time_left.call()) - float(cfg["min_left_s"])))


# --- wewnetrzne ------------------------------------------------------------------------------------------------

func _cap_left() -> float:
	return maxf(0.0, float(cfg["cap_s"]) - bitten_s)


## Czy boss zmienil miejsce od poprzedniego ticku.
func _moved() -> bool:
	var p: Vector2 = ctx.boss_pos.call()
	var now: Array = [p.x, p.y] if p.is_finite() else []
	var moved := not at.is_empty() and not now.is_empty() and now != at
	at = now
	return moved


func _passed(moment: float, before: float) -> bool:
	return before < moment and hand_s >= moment


func _swing(ahead: int = 0) -> Dictionary:
	var list: Array = cfg["swings"]
	return list[(turn + ahead) % list.size()]


## Zapowiedz skutku z chwili `moment`; po postoju w jej trakcie jeszcze raz, z tym, co zostalo.
func _warn(ability: String, moment: float, before: float) -> void:
	var left := moment - before
	if left <= 0.0 or left > float(cfg["lead_s"]) or (told.has(ability) and not stale):
		return
	if ability == BITE and _cap_left() <= 0.0:
		return
	if not told.has(ability):
		told.append(ability)
	var lead := ceili(snappedf(left, SNAP))
	if ability == BITE:
		ctx.announce.call(cfg["bite_text_key"], {"ability": BITE, "s": _n(bite_s()), "lead": lead}, left)
	else:
		var s := _swing()
		ctx.announce.call(s["text_key"], {"ability": ability, "pct": _pct(s["mult"]), "s": _n(s["s"]), "lead": lead},
			left)


func _do_swing() -> void:
	var s := _swing()
	told.erase(s["ability"])
	ctx.set_boss_speed_mult.call(float(s["mult"]), float(s["s"]))
	ctx.emit.call(s["ability"], {"mult": s["mult"], "duration_s": s["s"]})


func _do_bite() -> void:
	var want := bite_s()
	var had_cap := _cap_left() > 0.0
	told.erase(BITE)
	hand_s = 0.0
	turn += 1
	hp_mark = hp_now
	if not had_cap:
		return
	var lost: float = ctx.steal_time.call(want) if want > 0.0 else 0.0
	bitten_s += lost
	ctx.emit.call(BITE, {"asked_s": want, "lost_s": lost, "full_s": cfg["bite_s"], "total_s": bitten_s})


func _phase() -> String:
	if held:
		return "held"
	if told.has(BITE):
		return "bite_warning"
	return "wait" if told.is_empty() else "swing_warning"


## Liczba do tekstu: 30 zamiast 30.0.
static func _n(v: Variant) -> Variant:
	var f := float(v)
	return int(f) if f == floorf(f) else snappedf(f, SNAP)


static func _pct(v: Variant) -> int:
	return roundi(float(v) * PERCENT)
