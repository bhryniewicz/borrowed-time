# Jedyne wejscie decyzji (wym. 4, 5): UI, pomocnicy, samouczek i boty wolaja tylko GameAPI.
# decide(action: Dictionary) -> {ok, reason, result} (D45); available_actions() -> pelny ksztalt akcji.
# Kontrakt akcji, zdarzen i snapshotu: docs/mechaniki/API.md.
# Stany (M3): in_life (Run.is_alive) / between_lives (po rozliczeniu albo przed pierwszym zyciem). Miedzy zyciami
# ekrany life_summary → (scar_tree) i akcje buy_perk, reset_tree, open/close_scar_tree, begin_life.
extends Node

const REASON_NOT_AVAILABLE: StringName = &"not_available"
const WHY_NO_LIFE: StringName = &"no_life"
const WHY_DEBUG_ONLY: StringName = &"debug_only"
const WHY_NO_SPEECH: StringName = &"no_speech"
const KIND_DEBUG: StringName = &"debug"
const KIND_WAIT: StringName = &"wait"
const KIND_UI: StringName = &"ui"
## Akcje otwierajace/zamykajace ekrany decyzji (pauza). BotBase.legal() pomija je domyslnie (M2 §7: boty w
## headless nie otwieraja ekranu Budowy – build_machine jest dostepne bezposrednio).
const KIND_SCREEN: StringName = &"screen"
const KIND_BUILD: StringName = &"build"
const KIND_PLACE: StringName = &"place"
const SCREEN_BUILD: StringName = &"build"
const WHY_SCREEN_OPEN: StringName = &"screen_open"
const WHY_NO_SCREEN: StringName = &"no_screen"
## M3: stany gry, ekrany miedzy zyciami, akcje Drzewa Blizn (kind meta – boty je widza).
const STATE_IN_LIFE: StringName = &"in_life"
const STATE_BETWEEN_LIVES: StringName = &"between_lives"
const SCREEN_LIFE_SUMMARY: StringName = &"life_summary"
const SCREEN_SCAR_TREE: StringName = &"scar_tree"
const KIND_META: StringName = &"meta"
const WHY_NO_PERKS: StringName = &"no_perks"

## > 0: advance() konczy zycie powodem &"max_ticks" po tylu tickach (runner: --max-ticks). 0 = bez limitu.
var max_ticks: int = 0
## true = advance() dozwolone takze w buildzie release (runner symulacji).
var sim_mode: bool = false
## Podsumowanie ostatniego rozliczonego zycia (life_settled).
var last_summary: Dictionary = {}
## Ekran miedzy zyciami: life_summary / scar_tree / "" (przed pierwszym zyciem albo w zyciu).
var between_screen: StringName = &""
## in_life / between_lives (tylko odczyt).
var state: StringName:
	get:
		return STATE_IN_LIFE if Run.is_alive else STATE_BETWEEN_LIVES


## Start zycia. opts: seed (brak = z zegara), character, circle, overrides {sciezka: wartosc} (DB.balance).
## Trwajace zycie jest najpierw konczone powodem &"restarted".
func start_life(opts: Dictionary = {}) -> Dictionary:
	if Run.is_alive:
		end_life(&"restarted")
	# Dymki demona przechodza na nowe zycie tylko po prawdziwej smierci (np. TUT_FIRST_DEATH przed „Again. Life n.”).
	# Q-034b: biezacy dymek konczy sie w starym zyciu zdarzeniem demon_speech_ended {reason: carried}, a w nowym
	# wraca demon_speech z carried: true (metryki dymkow licza tylko carried == false).
	var carry: Array = Run.demon.hand_over() if Run.demon != null and Run.end_reason == &"sand_out" else []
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
	between_screen = &""
	var perks: Array = []
	for p in Run.effects.apply_life_start():
		perks.append(String(p))
	Run.life.on_life_start()
	EventBus.emit(&"life_started", {
		"life": Run.life_index,
		"seed": life_seed,
		"character": String(Run.character),
		"circle": Run.circle,
		"tick_seconds": DB.balance.tick_seconds,
		"start_sand_s": Hourglass.sand_s(),
		"perks": perks,
	})
	Hourglass.announce()
	Run.start_floor()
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
	var debug := OS.is_debug_build() or sim_mode
	var dbg_ok := alive and debug
	var dbg_why: StringName = &"" if dbg_ok else (why if not alive else WHY_DEBUG_ONLY)
	var step: float = float(DB.balance.get_value("debug.sand_step_s", 0.0))
	out.append(_action(&"debug_add_sand", KIND_DEBUG, {"s": step}, {}, dbg_ok, dbg_why, "ACTION_DEBUG_ADD_SAND"))
	out.append(_action(&"debug_remove_sand", KIND_DEBUG, {"s": step}, {}, dbg_ok, dbg_why, "ACTION_DEBUG_REMOVE_SAND"))
	out.append(_action(&"debug_pause", KIND_DEBUG, {}, {}, dbg_ok, dbg_why, "ACTION_DEBUG_PAUSE"))
	out.append(_action(&"debug_end_life", KIND_DEBUG, {}, {}, dbg_ok, dbg_why, "ACTION_DEBUG_END_LIFE"))
	out.append(_action(&"debug_add_scars", KIND_DEBUG, {"n": int(DB.balance.get_value("debug.scars_step", 0))}, {},
		debug, &"" if debug else WHY_DEBUG_ONLY, "ACTION_DEBUG_ADD_SCARS"))
	if alive and Run.machines != null:
		_floor_actions(out)
	if not alive:
		_between_actions(out)
	return out


## M3, miedzy zyciami: begin_life, open/close_scar_tree, reset_tree, buy_perk (kazda definicja perka, takze
## wylaczone – tooltip). Akcje Drzewa nie wymagaja otwartego ekranu (boty go nie otwieraja).
func _between_actions(out: Array[Dictionary]) -> void:
	out.append(_action(&"begin_life", KIND_META, {}, {}, true, &"", "ACTION_BEGIN_LIFE"))
	var tree_open := between_screen == SCREEN_SCAR_TREE
	out.append(_action(&"open_scar_tree", KIND_SCREEN, {}, {}, not tree_open, WHY_SCREEN_OPEN if tree_open else &"",
		"ACTION_OPEN_SCAR_TREE"))
	out.append(_action(&"close_scar_tree", KIND_SCREEN, {}, {}, tree_open, &"" if tree_open else WHY_NO_SCREEN,
		"ACTION_CLOSE_SCAR_TREE"))
	var has_perks := not Meta.perks_owned.is_empty()
	var reset := _action(&"reset_tree", KIND_META, {}, {}, has_perks, &"" if has_perks else WHY_NO_PERKS,
		"ACTION_RESET_TREE")
	reset["preview"] = {"count": Meta.perks_owned.size(), "refund": ScarTreeSystem.refund_total()}
	out.append(reset)
	for def in ScarTreeSystem.all_defs():
		var can := ScarTreeSystem.can_buy(def.id)
		var a := _action(&"buy_perk", KIND_META, {"perk": String(def.id)}, {"scars": ScarTreeSystem.price(def.id)},
			bool(can["ok"]), can["why"], "ACTION_BUY_PERK")
		a["preview"] = ScarTreeSystem.node_json(def)
		out.append(a)


## M2: open_build, close_screen, build_machine (kazda definicja), dismantle (kazda Maszyna), place_victim (kazda
## para ofiara przy pierscieniu × wolna Maszyna; tylko enabled – pary z zajetymi Maszynami nie sa generowane).
func _floor_actions(out: Array[Dictionary]) -> void:
	var open := Run.screen() != &""
	out.append(_action(&"open_build", KIND_SCREEN, {}, {}, not open, WHY_SCREEN_OPEN if open else &"",
		"ACTION_OPEN_BUILD"))
	out.append(_action(&"close_screen", KIND_SCREEN, {}, {}, open, &"" if open else WHY_NO_SCREEN,
		"ACTION_CLOSE_SCREEN"))
	for def: Resource in DB.all(&"machines"):
		var md := def as MachineDef
		if md == null or not Run.machines.is_unlocked(md):
			continue
		var can := Run.machines.can_build(md.id)
		var a := _action(&"build_machine", KIND_BUILD, {"machine": String(md.id)}, Run.machines.build_cost(md),
			bool(can["ok"]), can["why"], "ACTION_BUILD_MACHINE")
		a["preview"] = {"family": String(md.family), "tier": md.tier, "slot_size": md.slot_size,
			"work_time_s": md.work_time_s}
		out.append(a)
	for m in Run.machines.instances:
		var cd := Run.machines.can_dismantle(m.id)
		var def := DB.machine(m.def_id) as MachineDef
		var a2 := _action(&"dismantle", KIND_BUILD, {"machine": m.id}, {}, bool(cd["ok"]), cd["why"],
			"ACTION_DISMANTLE")
		a2["preview"] = {"refund_scrap": Run.machines.dismantle_refund(def) if def != null else 0}
		out.append(a2)
	var idle := Run.machines.idle_machines()
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		for m in idle:
			var a3 := _action(&"place_victim", KIND_PLACE, {"victim": v.id, "machine": m.id}, {}, true, &"",
				"ACTION_PLACE_VICTIM")
			a3["preview"] = Run.resolve.preview(m, v)
			out.append(a3)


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
		&"debug_add_scars":
			var n := int(listed["params"]["n"])
			Meta.scars += n
			EventBus.emit(&"scars_changed", {"delta": n, "scars": Meta.scars, "source": "debug"})
			result = {"scars": Meta.scars}
		&"begin_life":
			var opts := {}
			for key: String in ["seed", "character", "circle"]:
				if params.has(key):
					opts[key] = params[key]
			result = start_life(opts)
		&"open_scar_tree":
			between_screen = SCREEN_SCAR_TREE
			EventBus.emit(&"screen_opened", {"id": String(SCREEN_SCAR_TREE), "machine": ""})
			result = {"screen": String(SCREEN_SCAR_TREE),
				"tutorial_key": TutorialSystem.trigger_meta(&"FIRST_SCAR_TREE")}
		&"close_scar_tree":
			between_screen = SCREEN_LIFE_SUMMARY if not last_summary.is_empty() else &""
			EventBus.emit(&"screen_closed", {"id": String(SCREEN_SCAR_TREE)})
			result = {"screen": String(between_screen)}
		&"buy_perk":
			var perk := StringName(str(listed["params"]["perk"]))
			var price := ScarTreeSystem.buy(perk)
			result = {"perk": String(perk), "price": price, "scars": Meta.scars,
				"tutorial_key": TutorialSystem.trigger_meta(&"FIRST_PERK")}
		&"reset_tree":
			result = ScarTreeSystem.reset()
			result["scars"] = Meta.scars
		&"open_build":
			Run.screens.append(SCREEN_BUILD)
			Hourglass.push_pause(SCREEN_BUILD)
			var focus := str(params.get("machine", ""))
			EventBus.emit(&"screen_opened", {"id": String(SCREEN_BUILD), "machine": focus})
			result = {"screen": String(SCREEN_BUILD)}
		&"close_screen":
			var top: StringName = Run.screens.pop_back()
			Hourglass.pop_pause(top)
			EventBus.emit(&"screen_closed", {"id": String(top)})
			result = {"screen": String(top)}
		&"build_machine":
			var m := Run.machines.build(StringName(str(listed["params"]["machine"])))
			result = {"machine": m.id if m != null else -1}
		&"dismantle":
			result = {"refund_scrap": Run.machines.dismantle(int(listed["params"]["machine"]))}
		&"place_victim":
			result = _place_victim(int(listed["params"]["victim"]), int(listed["params"]["machine"]))
	return {"ok": true, "reason": "", "result": result}


func _place_victim(victim_id: int, machine_id: int) -> Dictionary:
	var m := Run.machines.get_inst(machine_id)
	var ring := Run.chute.ring_of(victim_id)
	var v := Run.chute.take(victim_id)
	Run.victims.revalue(v)
	var def := DB.machine(m.def_id) as MachineDef
	EventBus.emit(&"victim_placed", {
		"victim": v.id, "machine": m.id, "def": String(m.def_id), "family": String(def.family), "ring": ring,
		"weight": String(v.weight_id), "sin": String(v.sin_id), "blood": v.blood, "souls": v.souls,
		"waited_s": DB.balance.ticks_to_s(Run.life_time_ticks - v.arrived_tick),
		"sin_match": ResolveSystem.sin_match(def, v), "placed_by": "player",
	})
	Run.machines.place_victim(m, v)
	return {"victim": v.id, "machine": m.id, "work_s": DB.balance.ticks_to_s(m.work_total_ticks)}


## Stan dla botow i UI: {state, screen, run, meta, summary, scar_tree, actions} (API.md §4).
func snapshot() -> Dictionary:
	return {
		"state": String(state), "screen": String(between_screen), "run": Run.snapshot(), "meta": Meta.to_dict(),
		"summary": last_summary.duplicate(true), "scar_tree": ScarTreeSystem.to_json(Run.circle),
		"actions": _actions_json(),
	}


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
		"kills": Run.kills,
		"spared": Run.spared,
		"blood_total": Run.blood_total_earned,
		"souls_total": Run.souls_total_earned,
		"machines_built": Run.machines.built_count if Run.machines != null else 0,
		"streak_max": Run.streak.max_reached if Run.streak != null else 0,
		"survivors": Run.survivors.survivors_total if Run.survivors != null else 0,
		"trophies": Run.trophies_pending,
		"scales": String(Run.profile.scales_state()) if Run.profile != null else "even",
		"perks": Meta.perks_owned.map(func(p: StringName) -> String: return String(p)),
	}
	# M3: Blizny, liczniki, premie, Meta (scars, lives_played, totals, best_life_s, machines_known) – LifeSystem.
	if Run.life != null:
		summary = Run.life.settle(summary)
	else:
		Meta.lives_played += 1
	Save.save_meta()
	last_summary = summary
	between_screen = SCREEN_LIFE_SUMMARY
	EventBus.emit(&"life_settled", summary.duplicate(true))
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
