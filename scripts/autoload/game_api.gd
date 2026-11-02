# Jedyne wejscie decyzji (wym. 4, 5): UI, pomocnicy, samouczek i boty wolaja tylko GameAPI.
# decide(action: Dictionary) -> {ok, reason, result} (D45); available_actions() -> pelny ksztalt akcji.
# Kontrakt akcji, zdarzen i snapshotu: docs/mechaniki/API.md.
extends Node

const REASON_NOT_AVAILABLE: StringName = &"not_available"
const WHY_NO_LIFE: StringName = &"no_life"
const WHY_DEBUG_ONLY: StringName = &"debug_only"
const WHY_NO_SPEECH: StringName = &"no_speech"
const KIND_DEBUG: StringName = &"debug"
const KIND_WAIT: StringName = &"wait"
const KIND_UI: StringName = &"ui"

## > 0: advance() konczy zycie powodem &"max_ticks" po tylu tickach (runner: --max-ticks). 0 = bez limitu.
var max_ticks: int = 0
## true = advance() dozwolone takze w buildzie release (runner symulacji).
var sim_mode: bool = false
## Podsumowanie ostatniego rozliczonego zycia (life_settled).
var last_summary: Dictionary = {}


## Start zycia. opts: seed (brak = z zegara), character, circle, overrides {sciezka: wartosc} (DB.balance).
## Trwajace zycie jest najpierw konczone powodem &"restarted".
func start_life(opts: Dictionary = {}) -> Dictionary:
	if Run.is_alive:
		end_life(&"restarted")
	# Dymki demona przechodza na nowe zycie tylko po prawdziwej smierci (np. TUT_FIRST_DEATH przed „Again. Life n.”).
	var carry: Array = Run.demon.carry_over() if Run.demon != null and Run.end_reason == &"sand_out" else []
	var overrides: Variant = opts.get("overrides", {})
	if overrides is Dictionary:
		for path: Variant in overrides:
			DB.balance.override(str(path), overrides[path])
	var life_seed: int = int(opts["seed"]) if opts.has("seed") else Rng.random_seed()
	Rng.set_seed(life_seed)
	Hourglass.reset()
	Run.start({
		"seed": life_seed,
		"life_index": Meta.lives_played + 1,
		"character": opts.get("character", Meta.DEFAULT_CHARACTER),
		"circle": opts.get("circle", 1),
		"demon_carry": carry,
	})
	last_summary = {}
	Run.effects.apply_life_start()
	Run.life.on_life_start()
	EventBus.emit(&"life_started", {
		"life": Run.life_index,
		"seed": life_seed,
		"character": String(Run.character),
		"circle": Run.circle,
		"tick_seconds": DB.balance.tick_seconds,
		"start_sand_s": Hourglass.sand_s(),
	})
	Hourglass.announce()
	Run.life.after_life_started()
	return {"ok": true, "life": Run.life_index, "seed": life_seed}


## Koniec zycia -> life_ended -> rozliczenie -> life_settled(summary). Zwraca summary (pusty, gdy nie bylo zycia).
func end_life(reason: StringName = &"sand_out") -> Dictionary:
	if not Run.is_alive:
		return {}
	Run.is_alive = false
	Run.end_reason = reason
	EventBus.emit(&"life_ended", {
		"life": Run.life_index, "reason": String(reason), "ticks": Run.tick_count,
		"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks),
	})
	return _settle()


## Tylko headless/debug: n krokow stalych bez czekania. Pilnuje max_ticks.
func advance(ticks: int) -> void:
	if not (OS.is_debug_build() or sim_mode):
		push_error("GameAPI.advance: tylko w buildzie debug albo w trybie symulacji")
		return
	for i in ticks:
		if not Run.is_alive:
			return
		if max_ticks > 0 and Run.tick_count >= max_ticks:
			end_life(&"max_ticks")
			return
		Run.tick()
	if Run.is_alive and max_ticks > 0 and Run.tick_count >= max_ticks:
		end_life(&"max_ticks")


## Wszystkie akcje w pelnym ksztalcie: {id, kind, params, cost, enabled, why_disabled, label_key}.
## Akcje kind "debug" tylko w buildzie debug albo w symulacji; boty je pomijaja (BotBase.legal, Q-019b).
func available_actions() -> Array[Dictionary]:
	var alive := Run.is_alive
	var why: StringName = &"" if alive else WHY_NO_LIFE
	var out: Array[Dictionary] = []
	out.append(_action(&"noop", KIND_WAIT, {}, {}, alive, why, "ACTION_NOOP"))
	var has_speech := alive and Run.demon != null and not Run.demon.current.is_empty()
	out.append(_action(&"dismiss_speech", KIND_UI, {}, {}, has_speech,
		&"" if has_speech else (why if not alive else WHY_NO_SPEECH), "ACTION_DISMISS_SPEECH"))
	var dbg_ok := alive and (OS.is_debug_build() or sim_mode)
	var dbg_why: StringName = &"" if dbg_ok else (why if not alive else WHY_DEBUG_ONLY)
	var step: float = float(DB.balance.get_value("debug.sand_step_s", 0.0))
	out.append(_action(&"debug_add_sand", KIND_DEBUG, {"s": step}, {}, dbg_ok, dbg_why, "ACTION_DEBUG_ADD_SAND"))
	out.append(_action(&"debug_remove_sand", KIND_DEBUG, {"s": step}, {}, dbg_ok, dbg_why, "ACTION_DEBUG_REMOVE_SAND"))
	out.append(_action(&"debug_pause", KIND_DEBUG, {}, {}, dbg_ok, dbg_why, "ACTION_DEBUG_PAUSE"))
	out.append(_action(&"debug_end_life", KIND_DEBUG, {}, {}, dbg_ok, dbg_why, "ACTION_DEBUG_END_LIFE"))
	return out


## Wykonuje akcje z listy available_actions() (id + params zgodne, enabled). Inaczej {ok: false, reason: not_available}.
func decide(action: Dictionary) -> Dictionary:
	var id := StringName(str(action.get("id", "")))
	var params: Dictionary = action.get("params", {}) if action.get("params", {}) is Dictionary else {}
	var listed := _find_listed(id, params)
	if listed.is_empty() or not bool(listed.get("enabled", false)):
		var why: String = String(listed.get("why_disabled", &"")) if not listed.is_empty() else "unlisted"
		EventBus.emit(&"action", {"id": String(id), "params": params, "ok": false, "reason": why})
		return {"ok": false, "reason": String(REASON_NOT_AVAILABLE), "result": {"why_disabled": why}}
	EventBus.emit(&"action", {"id": String(id), "params": params, "ok": true})
	var result: Dictionary = {}
	match id:
		&"noop":
			pass
		&"dismiss_speech":
			result = {"dismissed": Run.demon.dismiss()}
		&"debug_add_sand":
			Hourglass.add_sand(DB.balance.s_to_ticks(float(listed["params"]["s"])), &"debug")
			result = {"sand_s": Hourglass.sand_s()}
		&"debug_remove_sand":
			var taken := Hourglass.remove_sand(DB.balance.s_to_ticks(float(listed["params"]["s"])), &"debug")
			result = {"sand_s": Hourglass.sand_s(), "removed_s": DB.balance.ticks_to_s(taken)}
		&"debug_pause":
			if Hourglass.is_paused_by(&"debug"):
				Hourglass.pop_pause(&"debug")
			else:
				Hourglass.push_pause(&"debug")
			result = {"paused": Hourglass.is_paused()}
		&"debug_end_life":
			result = end_life(&"end_life_action")
	return {"ok": true, "reason": "", "result": result}


## Stan dla botow: {run, meta, actions}.
func snapshot() -> Dictionary:
	return {"run": Run.snapshot(), "meta": Meta.to_dict(), "actions": _actions_json()}


func _settle() -> Dictionary:
	var seconds := Run.seconds()
	var summary := {
		"life": Run.life_index,
		"seed": Run.run_seed,
		"character": String(Run.character),
		"circle": Run.circle,
		"ticks": Run.tick_count,
		"seconds": seconds,
		"reason": String(Run.end_reason),
		"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks),
		"scars_gained": 0,
	}
	Meta.lives_played += 1
	Meta.totals["lives"] = int(Meta.totals.get("lives", 0)) + 1
	Meta.totals["time_s"] = int(Meta.totals.get("time_s", 0)) + floori(seconds)
	Save.save_meta()
	last_summary = summary
	EventBus.emit(&"life_settled", summary.duplicate())
	EventBus.flush()
	return summary


func _action(
	id: StringName, kind: StringName, params: Dictionary, cost: Dictionary,
	enabled: bool, why_disabled: StringName, label_key: String
) -> Dictionary:
	return {
		"id": id, "kind": kind, "params": params, "cost": cost,
		"enabled": enabled, "why_disabled": why_disabled, "label_key": label_key,
	}


## Akcja z listy o tym id, ktorej kazdy klucz params zgadza sie z podanymi.
func _find_listed(id: StringName, params: Dictionary) -> Dictionary:
	for a in available_actions():
		if a["id"] != id:
			continue
		var listed_params: Dictionary = a["params"]
		var same := true
		for key: Variant in listed_params:
			if not params.has(key) or params[key] != listed_params[key]:
				same = false
				break
		if same:
			return a
	return {}


func _actions_json() -> Array:
	var out: Array = []
	for a in available_actions():
		var d := a.duplicate(true)
		d["id"] = String(d["id"])
		d["kind"] = String(d["kind"])
		d["why_disabled"] = String(d["why_disabled"])
		out.append(d)
	return out
