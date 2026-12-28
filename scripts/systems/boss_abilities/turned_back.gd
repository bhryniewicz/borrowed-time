# Odwrocony (boss 8): przed PLAY numeruje gniazda (marks), a w walce co every_s celuje w nastepny numer i po lead_s
# wbija tam kolec. Liczy sie, co stoi w gniezdzie: pulapka = przygwozdzona (dziala wolniej), puste = oslona bossa
# (mniej obrazen). Numery sa stale, wiec przed PLAY mozna przeniesc wazna pulapke albo zastawic puste gniazdo tania.
# Kolec ma zycie = czesc zycia bossa: obrazenia bossa (z dowolnego zrodla) wyrywaja kolce od najstarszego. Drobna
# cecha: po wyrwaniu kolca boss staje na stagger_s. Zdarzenia (boss_ability_fired): spike_driven, spike_ripped.
extends RefCounted

const Clock := preload("res://scripts/systems/boss_abilities/_clock.gd")
const IDLE := "idle"
const WAIT := "wait"
const AIM := "aim"
## Wszystkie kolce wbite albo brak wolnego numeru: zegar nastepnego stoi.
const FULL := "full"
const MARKED := "marked"
const AIMED := "aimed"
const SPIKED := "spiked"
const NONE := -1
const PERCENT := 100.0

var ctx: Dictionary = {}
var cfg: Dictionary = {}
## Ponumerowane gniazda w kolejnosci wbijania.
var marks: Array[int] = []
## Wbite kolce od najstarszego: [{nest, hp}].
var spikes: Array[Dictionary] = []
var phase: String = IDLE
var left_s: float = 0.0
## Pozycja w marks: w co celuje i od czego szuka nastepnego.
var aim_at: int = NONE
var next_at: int = 0
var last_hp: float = 0.0
var hold_left_s: float = 0.0
## Maszyny spowolnione teraz kolcami.
var pinned: Array[int] = []


func setup(p_ctx: Dictionary, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg
	marks = _pick_marks()


func preview() -> Array:
	return [
		_row("marks", {"n": marks.size(), "every": cfg["every_s"], "lead": cfg["lead_s"], "nests": marks.duplicate()}),
		_row("trap", {"pct": _pct("trap_slow_pct")}),
		_row("empty", {"pct": _pct("armor_pct"), "cap": _pct("armor_cap_pct")}),
		_row("rip", {"pct": _pct("spike_hp_pct"), "s": cfg["stagger_s"], "max": cfg["max_spikes"]}),
	]


func on_fight_start() -> void:
	spikes = []
	pinned = []
	next_at = 0
	aim_at = NONE
	last_hp = ctx.boss_hp.call()
	_set_phase(WAIT, float(cfg["first_s"]))


func tick(dt: float) -> void:
	_tick_hold(dt)
	if phase == FULL or phase == IDLE:
		return
	left_s = maxf(0.0, Clock.down(left_s, dt))
	if left_s > 0.0:
		return
	if phase == AIM:
		_drive()
	else:
		_aim()


func on_hp_changed(hp: float, _hp_max: float) -> void:
	var harm := maxf(0.0, last_hp - hp)
	last_hp = hp
	var ripped := 0
	while harm > 0.0 and not spikes.is_empty():
		var first := spikes[0]
		var part := minf(harm, float(first["hp"]))
		first["hp"] = float(first["hp"]) - part
		harm -= part
		if float(first["hp"]) > 0.0:
			break
		spikes.pop_front()
		ripped += 1
		ctx.emit.call("spike_ripped", {"nest": first["nest"], "machine": _machine_at(first["nest"]),
			"spikes": spikes.size()})
	if ripped > 0:
		_after_rip()


func on_fight_end(_won: bool) -> void:
	spikes = []
	pinned = []
	aim_at = NONE
	_set_phase(IDLE, 0.0)


## Stan dla UI (run.phase.boss.ability.state).
func snapshot() -> Dictionary:
	return {
		"phase": phase,  # idle (przed PLAY i po walce) | wait | aim | full
		"next_in_s": left_s,  # wait: do celowania, aim: do wbicia
		"targets": _targets(),
		"spikes": spikes.size(),
		"spikes_max": int(cfg["max_spikes"]),
		"armor_pct": _armor(),  # 0–1: o tyle mniej obrazen dostaje boss
	}


func to_dict() -> Dictionary:
	return {"marks": marks.duplicate(), "spikes": spikes.duplicate(true), "phase": phase, "left_s": left_s,
		"aim_at": aim_at, "next_at": next_at, "last_hp": last_hp, "hold_left_s": hold_left_s,
		"pinned": pinned.duplicate()}


## Liczby z JSON wracaja jako float.
func from_dict(d: Dictionary) -> void:
	if d.is_empty():
		return
	marks.assign((d["marks"] as Array).map(func(n: float) -> int: return int(n)))
	spikes.assign((d["spikes"] as Array).map(func(s: Dictionary) -> Dictionary:
		return {"nest": int(s["nest"]), "hp": float(s["hp"])}))
	phase = str(d["phase"])
	left_s = float(d["left_s"])
	aim_at = int(d["aim_at"])
	next_at = int(d["next_at"])
	last_hp = float(d["last_hp"])
	hold_left_s = float(d["hold_left_s"])
	pinned.assign((d.get("pinned", []) as Array).map(func(n: float) -> int: return int(n)))


# --- przebieg --------------------------------------------------------------------------------------------------

func _aim() -> void:
	aim_at = _next_mark()
	if aim_at == NONE:
		_set_phase(FULL, 0.0)
		return
	_set_phase(AIM, float(cfg["lead_s"]))
	var nest := marks[aim_at]
	var machine := _machine_at(nest)
	var key: String = cfg["aim_empty_text_key"] if machine == NONE else cfg["aim_trap_text_key"]
	ctx.announce.call(key, {"ability": "spike", "n": aim_at + 1, "s": cfg["lead_s"], "nest": nest,
		"machine": machine}, left_s)


func _drive() -> void:
	var nest := marks[aim_at]
	next_at = (aim_at + 1) % marks.size()
	aim_at = NONE
	var hp := float(ctx.boss_hp_max.call()) * float(cfg["spike_hp_pct"])
	spikes.append({"nest": nest, "hp": hp})
	_set_phase(WAIT if _has_room() else FULL, float(cfg["every_s"]))
	ctx.emit.call("spike_driven", {"nest": nest, "machine": _machine_at(nest), "hp": hp, "spikes": spikes.size()})
	_hold()


func _after_rip() -> void:
	ctx.set_boss_speed_mult.call(0.0, cfg["stagger_s"])
	if phase == FULL:
		_set_phase(WAIT, float(cfg["every_s"]))
	_hold()


## Co hold_s odswieza oslone i sprawdza, co teraz stoi w gniazdach z kolcami.
func _tick_hold(dt: float) -> void:
	hold_left_s = Clock.down(hold_left_s, dt)
	if hold_left_s <= dt and not spikes.is_empty():
		_hold()


func _hold() -> void:
	var s := float(cfg["hold_s"])
	hold_left_s = s
	ctx.set_damage_taken_mult.call(1.0 - _armor(), s)
	var now: Array[int] = []
	for spike in spikes:
		var machine := _machine_at(spike["nest"])
		if machine != NONE:
			ctx.hold_machine.call(machine, cfg["trap_slow_pct"])
			now.append(machine)
	for machine in pinned:
		if not now.has(machine):
			ctx.restore_machine.call(machine)
	pinned = now


# --- odczyt ----------------------------------------------------------------------------------------------------

## Na zmiane: gniazdo pulapki (od najdrozszej; remis = ta postawiona wczesniej), puste gniazdo (od najblizszego
## najdrozszej pulapce). Gdy jednych braknie, reszta z drugich.
func _pick_marks() -> Array[int]:
	var traps: Array = ctx.machines.call().filter(func(m: Dictionary) -> bool: return m["alive"])
	traps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["index"] < b["index"] if a["cost"] == b["cost"] else a["cost"] > b["cost"])
	var empty: Array = ctx.free_nests.call()
	if not traps.is_empty():
		var key := Vector2(traps[0]["x"], traps[0]["y"])
		empty.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var da := key.distance_squared_to(Vector2(a["x"], a["y"]))
			var db := key.distance_squared_to(Vector2(b["x"], b["y"]))
			return a["index"] < b["index"] if is_equal_approx(da, db) else da < db)
	var out: Array[int] = []
	var want := mini(int(cfg["marks"]), traps.size() + empty.size())
	for i in want:
		if i < traps.size():
			out.append(int(traps[i]["nest"]))
		if i < empty.size():
			out.append(int(empty[i]["index"]))
	return out.slice(0, want)


func _next_mark() -> int:
	if _has_room():
		for i in marks.size():
			var at := (next_at + i) % marks.size()
			if _spike_at(marks[at]).is_empty():
				return at
	return NONE


func _has_room() -> bool:
	return spikes.size() < mini(int(cfg["max_spikes"]), marks.size())


func _spike_at(nest: int) -> Dictionary:
	for spike in spikes:
		if spike["nest"] == nest:
			return spike
	return {}


## Id Maszyny w gniezdzie, takze zepsutej (NONE = puste).
func _machine_at(nest: int) -> int:
	for m: Dictionary in ctx.machines.call():
		if m["nest"] == nest:
			return int(m["index"])
	return NONE


func _armor() -> float:
	var bare := spikes.filter(func(s: Dictionary) -> bool: return _machine_at(s["nest"]) == NONE).size()
	return minf(float(cfg["armor_cap_pct"]), bare * float(cfg["armor_pct"]))


## [{n (numer na gniezdzie), nest, machine (-1 = puste), state: marked|aimed|spiked, hp_pct (kolca, 0–1)}].
func _targets() -> Array:
	var full := float(ctx.boss_hp_max.call()) * float(cfg["spike_hp_pct"]) if not spikes.is_empty() else 0.0
	var out: Array = []
	for i in marks.size():
		var spike := _spike_at(marks[i])
		var state := AIMED if i == aim_at else MARKED
		if not spike.is_empty():
			state = SPIKED
		out.append({"n": i + 1, "nest": marks[i], "machine": _machine_at(marks[i]), "state": state,
			"hp_pct": float(spike["hp"]) / full if not spike.is_empty() and full > 0.0 else 0.0})
	return out


func _set_phase(to: String, s: float) -> void:
	phase = to
	left_s = s


func _row(what: String, args: Dictionary) -> Dictionary:
	return {"icon": cfg["icon_%s" % what], "text_key": cfg["%s_text_key" % what], "args": args}


func _pct(key: String) -> int:
	return roundi(float(cfg[key]) * PERCENT)
