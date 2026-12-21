# Cialo sondy automatu (ladowane przez tools/sim/reel_wild_probe.gd po starcie autoloadow).
extends RefCounted

var _seed := 1
var _spins := 100000
var _ovr: Dictionary = {}


func run(args: PackedStringArray) -> int:
	for a: String in args:
		if a.begins_with("--seed="):
			_seed = int(a.get_slice("=", 1))
		elif a.begins_with("--spins="):
			_spins = int(a.get_slice("=", 1))
		elif a.begins_with("--override="):
			var kv := a.trim_prefix("--override=")
			var path := kv.get_slice("=", 0)
			var raw := kv.substr(path.length() + 1)
			var parsed: Variant = JSON.parse_string(raw)
			var val: Variant = parsed if parsed != null else raw
			DB.balance.override(path, val)
			_ovr[path] = val
	Rng.set_seed(_seed)
	var ids := ReelSystem.symbol_ids()
	var weights := ReelSystem.symbol_weights()
	var n := ReelSystem.cols() * ReelSystem.rows()
	var surv_val := float(ReelSystem.survivor_souls_value())
	var schem_fb := 60.0
	var fb: Dictionary = ReelSystem.bonus_symbol_def("schematic").get("fallback", {})
	if not fb.is_empty():
		schem_fb = float(fb.get("amount", 60))
	var acc := {
		"spins": 0, "blood": 0, "souls": 0, "sand": 0.0, "survivors": 0, "hit_any": 0, "hit_line": 0,
		"scatter": 0, "scatter_with_wild": 0, "multi_line": 0, "bonus_trig": 0, "bonus_spins": 0,
		"bonus_blood": 0, "bonus_souls": 0, "bonus_sand": 0.0, "bonus_schem": 0, "bonus_triples": 0,
		"bonus_jackpots": 0, "spins_with_wild": 0, "lines": 0, "lines_wild": 0, "lines_all_wild": 0,
		"val_lines": 0.0, "val_lines_wild": 0.0, "val_lines_all_wild": 0.0, "hit_line_needs_wild": 0,
		"bonus_trig_wild": 0,
	}
	var hist := {}  # wartosc spinu (pkt, z bonusem) -> liczba
	var sym_lines := {}
	for _s in _spins:
		var g: Array[String] = []
		var wild_on_grid := false
		for _i in n:
			var v: Variant = Rng.pick_weighted(ReelSystem.STREAM, ids, weights)
			var sid := str(v) if v != null else ""
			g.append(sid)
			if not wild_on_grid and ReelWild.is_wild(sid):
				wild_on_grid = true
		var wins := ReelSystem.wins_for(g)
		var tot := ReelSystem.total_of(wins)
		var tier := ReelSystem.tier_of(wins)
		var trig := ReelSystem.bonus_triggered_by(wins, tier)
		acc["spins"] += 1
		if wild_on_grid:
			acc["spins_with_wild"] += 1
		acc["blood"] += int(tot["blood"])
		acc["souls"] += int(tot["souls"])
		acc["sand"] += float(tot["sand"])
		var surv := 0
		var line_n := 0
		var any_wild_in_wins := false
		for w: Variant in wins:
			var d := w as Dictionary
			var wc: Array = d.get("wild_cells", [])
			if not wc.is_empty():
				any_wild_in_wins = true
			if int(d["line"]) < 0:
				acc["scatter"] += 1
				if not wc.is_empty():
					acc["scatter_with_wild"] += 1
				continue
			line_n += 1
			var val := float(d["amount"]) * (surv_val if str(d["res"]) == ReelSystem.RES_SURVIVOR else 1.0)
			if str(d["res"]) == ReelSystem.RES_SURVIVOR:
				surv += int(d["amount"])
			acc["lines"] += 1
			acc["val_lines"] += val
			sym_lines[str(d["sym"])] = int(sym_lines.get(str(d["sym"]), 0)) + 1
			if not wc.is_empty():
				acc["lines_wild"] += 1
				acc["val_lines_wild"] += val
				if wc.size() == (d["cells"] as Array).size():
					acc["lines_all_wild"] += 1
					acc["val_lines_all_wild"] += val
		acc["survivors"] += surv
		if not wins.is_empty():
			acc["hit_any"] += 1
		if line_n > 0:
			acc["hit_line"] += 1
			# czy bez wildow (wild -> pusty symbol) linia tez by byla
			if wild_on_grid and _line_hits_without_wild(g) == 0:
				acc["hit_line_needs_wild"] += 1
		if line_n >= 2:
			acc["multi_line"] += 1
		var spin_val := float(tot["blood"]) + float(tot["souls"]) + float(tot["sand"]) + surv * surv_val
		if trig:
			acc["bonus_trig"] += 1
			if any_wild_in_wins:
				acc["bonus_trig_wild"] += 1
			for _b in ReelSystem.bonus_spins_cfg():
				var bg: Array[String] = []
				var bids := ReelSystem.bonus_symbol_ids()
				var bw: Array = []
				for id in bids:
					bw.append(float(ReelSystem.bonus_symbol_def(id).get("weight", 0.0)))
				for _r in ReelSystem.bonus_reel_count():
					var bv: Variant = Rng.pick_weighted(ReelSystem.STREAM_BONUS, bids, bw)
					bg.append(str(bv) if bv != null else "")
				acc["bonus_spins"] += 1
				var triple := ReelSystem.bonus_is_triple(bg)
				if triple:
					acc["bonus_triples"] += 1
					if bg[0] == str(DB.balance.get_value("reels.bonus.jackpot_sym", "")):
						acc["bonus_jackpots"] += 1
				for p: Variant in ReelSystem.bonus_prizes_for(bg):
					var pd := p as Dictionary
					match str(pd["res"]):
						"blood":
							acc["bonus_blood"] += int(pd["amount"])
							spin_val += float(pd["amount"])
						"souls":
							acc["bonus_souls"] += int(pd["amount"])
							spin_val += float(pd["amount"])
						"sand":
							acc["bonus_sand"] += float(pd["amount"])
							spin_val += float(pd["amount"])
						"schematic":
							acc["bonus_schem"] += int(pd["amount"])
							spin_val += float(pd["amount"]) * schem_fb * float(pd["mult"])
		var key := str(snappedf(spin_val, 0.01))
		hist[key] = int(hist.get(key, 0)) + 1
	var out := {
		"ok": true, "seed": _seed, "overrides": _ovr, "cost_sand": ReelSystem.cost_sand_s(),
		"surv_val": surv_val, "schem_fb": schem_fb, "acc": acc, "hist": hist, "sym_lines": sym_lines,
		"weights": weights, "ids": ids,
	}
	print(JSON.stringify(out))
	return 0


## Liczba linii trafionych, gdy kazdy wild zamienic na pusty symbol (linia z wildem nie trafia).
func _line_hits_without_wild(g: Array[String]) -> int:
	var g2: Array = []
	for s in g:
		g2.append("" if ReelWild.is_wild(s) else s)
	var n := 0
	for w: Variant in ReelSystem.wins_for(g2):
		if int((w as Dictionary)["line"]) >= 0:
			n += 1
	return n
