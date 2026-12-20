# Sonda Analityka (scratchpad, NIE repo): sim_session + co 1 s próbka available_actions() przed botem.
# Env: PROBE_OUT (jsonl próbek), PROBE_REELS (""|"on"), PROBE_REELS_RESERVE (s piasku), PROBE_REELS_EVERY (s),
#      PROBE_REELS_PICK (executioner|confessor|alembic), PROBE_PLACE (""|value|first|random) – auto-kładzenie
#      zamiast bota (bot dostaje attention_s=1e12 przez BT_BOT_PARAMS z zewnątrz).
extends "res://scripts/sim/sim_session.gd"

const SKIP_KINDS := ["debug", "menu", "ui", "wait", "screen"]
var _out: FileAccess = null
var _rng := RandomNumberGenerator.new()
var _last_pull := -1.0e9


func _play_lives(bot: BotBase, base_seed: int) -> Dictionary:
	bot.allow_debug = false
	var reels := OS.get_environment("PROBE_REELS") == "on"
	bot.allow_reels = false
	var place_mode := OS.get_environment("PROBE_PLACE")
	var p := OS.get_environment("PROBE_OUT")
	if p != "":
		_out = FileAccess.open(p, FileAccess.WRITE)
	_rng.seed = base_seed * 7919 + 13
	var lives: Array = []
	var ticks_total := 0
	for i in int(_opts["lives"]):
		var params := {"seed": base_seed + i, "character": _opts["character"]}
		if int(_opts["circle"]) > 0:
			params["circle"] = _opts["circle"]
		bot.between_step()
		var started := GameAPI.decide({"id": "begin_life", "params": params})
		if not bool(started.get("ok", false)):
			printerr("probe: begin_life odrzucone: %s" % started)
			return {"ok": false}
		_last_pull = -1.0e9
		var step := DB.balance.s_to_ticks(STEP_S)
		while Run.is_alive:
			GameAPI.advance(maxi(1, step))
			if not Run.is_alive:
				break
			_sample(i)
			bot.tutorial_step()
			if Run.is_alive:
				bot.years_step()
			if Run.is_alive:
				bot.step()
			if Run.is_alive and place_mode != "":
				_auto_place(place_mode)
			if Run.is_alive:
				bot.envelope_step()
			if Run.is_alive:
				bot.economy_step()
			if Run.is_alive:
				bot.schematic_step()
			if Run.is_alive:
				bot.helper_step()
			if Run.is_alive:
				bot.trophy_step()
			if Run.is_alive:
				bot.upgrade_step()
			if Run.is_alive:
				bot.trough_step()
			if Run.is_alive and reels:
				_reels_step()
		var summary := GameAPI.last_summary.duplicate(true)
		bot.between_step()
		summary["perks_bought"] = bot.on_life_settled(GameAPI.last_summary.duplicate(true))
		summary["scars_left"] = Meta.scars
		lives.append(summary)
		ticks_total += int(summary.get("ticks", 0))
	if _out != null:
		_out.close()
	return {"ok": true, "lives": lives, "ticks_total": ticks_total}


func _enabled() -> Array:
	var out: Array = []
	for a: Dictionary in GameAPI.available_actions():
		if bool(a["enabled"]) and not SKIP_KINDS.has(String(a["kind"])):
			out.append(a)
	return out


func _sample(life_i: int) -> void:
	if _out == null:
		return
	var st := Run.snapshot()
	var ids := {}
	var kinds := {}
	var ci: Array = []
	var place := {}  # victim -> {families:{}, machines:n, values:[]}
	for a: Dictionary in _enabled():
		var id := String(a["id"])
		ids[id] = int(ids.get(id, 0)) + 1
		var k := String(a["kind"])
		kinds[k] = int(kinds.get(k, 0)) + 1
		if id == "buy_counter":
			ci.append(str(a["params"].get("item", "")))
		if id == "place_victim":
			var vid := str(a["params"].get("victim", -1))
			var pv: Dictionary = a.get("preview", {})
			if not place.has(vid):
				place[vid] = {"f": {}, "m": 0, "v": []}
			place[vid]["f"][String(pv.get("family", ""))] = true
			place[vid]["m"] += 1
			place[vid]["v"].append(float(pv.get("blood", 0)) + float(pv.get("souls", 0)))
	var pl: Array = []
	for vid: String in place:
		var vals: Array = place[vid]["v"]
		pl.append([place[vid]["f"].size(), place[vid]["m"], vals.min(), vals.max()])
	var nh := int((st.get("helpers", {}) as Dictionary).get("count", 0))
	var mach: Variant = st.get("machines", [])
	var row := {
		"l": life_i, "s": float(st.get("seconds", 0.0)), "sand": Hourglass.sand_s(),
		"b": int(st.get("blood", 0)), "so": int(st.get("souls", 0)), "sc": int(st.get("scrap", 0)),
		"y": float(st.get("years", 0.0)), "bt": int(st.get("blood_total", 0)), "st": int(st.get("souls_total", 0)),
		"nm": (mach as Array).size() if mach is Array else 0, "nh": nh,
		"ids": ids, "kinds": kinds, "pl": pl, "ci": ci,
		"ring": ((st.get("chute", {}) as Dictionary).get("rings", []) as Array).size(),
	}
	_out.store_line(JSON.stringify(row))


func _auto_place(mode: String) -> void:
	var guard := 0
	while guard < 32:
		guard += 1
		var acts: Array = []
		for a: Dictionary in GameAPI.available_actions():
			if String(a["id"]) == "place_victim" and bool(a["enabled"]):
				acts.append(a)
		if acts.is_empty():
			return
		var pick: Dictionary = acts[0]
		if mode == "random":
			pick = acts[_rng.randi_range(0, acts.size() - 1)]
		elif mode == "value":
			var best := -1.0
			for a: Dictionary in acts:
				var pv: Dictionary = a.get("preview", {})
				var v := float(pv.get("blood", 0)) + float(pv.get("souls", 0))
				if v > best:
					best = v
					pick = a
		var r := GameAPI.decide({"id": pick["id"], "params": pick["params"]})
		if not bool(r.get("ok", false)):
			return


func _reels_step() -> void:
	var every := float(OS.get_environment("PROBE_REELS_EVERY")) if OS.get_environment("PROBE_REELS_EVERY") != "" else 3.0
	var reserve := float(OS.get_environment("PROBE_REELS_RESERVE")) if OS.get_environment("PROBE_REELS_RESERVE") != "" else 60.0
	var pref := OS.get_environment("PROBE_REELS_PICK")
	var now := Run.seconds()
	for a: Dictionary in GameAPI.available_actions():
		if String(a["id"]) == "reels_survivor_pick" and bool(a["enabled"]):
			if pref == "" or String(a["params"].get("target", "")) == pref:
				GameAPI.decide({"id": a["id"], "params": a["params"]})
				return
	for a: Dictionary in GameAPI.available_actions():
		if String(a["id"]) == "reels_survivor_pick" and bool(a["enabled"]):
			GameAPI.decide({"id": a["id"], "params": a["params"]})
			return
	if now - _last_pull < every:
		return
	var bonus := Run.reels.mode == "bonus"
	if not bonus and Hourglass.sand_s() < reserve:
		return
	for a: Dictionary in GameAPI.available_actions():
		if String(a["id"]) == "pull_lever" and bool(a["enabled"]):
			GameAPI.decide({"id": a["id"], "params": a["params"]})
			_last_pull = now
			return
