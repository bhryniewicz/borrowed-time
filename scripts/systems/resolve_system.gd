# Rozstrzyganie cyklu Maszyny (M2, K1, O3, M10): Wyrok -> smierc (Krew), Pokuta -> przezycie (Dusze),
# Proba -> Rng "trials" z szansa p (lup ×trial_loot_mult). Ofiara jednej waluty w zlej Maszynie -> nic
# (bez Trofeum/Ocalonego); +1 s i Passa za zabojstwo zostaja. Trofeum/Ocalony: Rng "loot".
# Lup = round_currency(wycena × rodzina × def.loot_mult × (1 + Σ premii) × blood_mult[×_verdict]), min min_loot
# (gdy wycena > 0). Σ premii = Grzech (sin_match_bonus_pct) + Passa (tylko Krew) – jedna suma (mechaniki/02 §2.3).
# M4: krysztaly (mechaniki/04 §2.3) – Kwarc (Proba +pkt, Pokuta +s piasku), Granat (+% do sumy premii; Proba druga
# waluta), Onyks (Wyrok ×3 / odbicie; Proba – lepszy z rzutow), Opal (Wyrok +Dusze; Pokuta/Proba – Ocalony).
# Losowanie krysztalow: strumien Rng "crystals". Wartosci: CrystalDef → balance.json → crystals.
# Specyfikacja: docs/mechaniki/02_krew_i_dusze.md §2.2–2.4, 03_maszyny.md §2.1. Instancja: Run.resolve.
class_name ResolveSystem
extends RefCounted

const TRIALS: StringName = &"trials"
const LOOT: StringName = &"loot"
const CRYSTALS: StringName = &"crystals"
## Tolerancja zaokraglen (stala techniczna).
const EPS := 0.000001
const PCT := 100.0
const REASON_WRONG_CURRENCY: StringName = &"wrong_currency"

var effects: EffectSystem
var streak: StreakSystem
var profile: RunProfile
var survivors: SurvivorSystem


func _init(effect_system: EffectSystem, streak_system: StreakSystem, run_profile: RunProfile,
		survivor_system: SurvivorSystem) -> void:
	effects = effect_system
	streak = streak_system
	profile = run_profile
	survivors = survivor_system


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


## Nie tickuje – MachineSystem woluje resolve() na koncu cyklu.
func tick(_ticks: int = 1) -> void:
	pass


## Zaokraglenie walut do wielokrotnosci resolve.round_to (F8); jedno miejsce w kodzie.
## round_mode: nearest (polowki w gore) | up | down. 0 zostaje 0.
static func round_currency(value: float) -> int:
	var step := float(DB.balance.get_value("resolve.round_to", 1))
	if step <= 0.0 or value <= 0.0:
		return maxi(0, roundi(value))
	var q := value / step
	match str(DB.balance.get_value("resolve.round_mode", "nearest")):
		"up":
			q = ceilf(q - EPS)
		"down":
			q = floorf(q + EPS)
		_:
			q = floorf(q + 0.5 + EPS)
	return int(q * step)


## Czy grzech ofiary pasuje do tagu Grzech Maszyny (M10). M2: zadna Maszyna nie ma tagu.
static func sin_match(def: MachineDef, v: VictimSystem.VictimInst) -> bool:
	return v != null and def.has_tag(&"sin") and def.sin_id == v.sin_id


## Szansa przezycia w Probie (0–1): (baza + Grzech + pomocnik + krysztal + trial_survive_add + ofiara) / 100,
## przycieta do [resolve.trial_survive_min, trial_survive_cap] (F9 – ta sama liczba w UI).
## v = null -> szansa Maszyny bez ofiary (popup).
func trial_chance(m: MachineSystem.MachineInst, v: VictimSystem.VictimInst) -> float:
	var def := DB.machine(m.def_id) as MachineDef
	var pts := float(def.trial_base_survive) + effects.stat(&"trial_survive_add") + _helper_pts(m) + _crystal_pts(m)
	if v != null:
		pts += float(v.trial_points_add)
		if sin_match(def, v):
			pts += float(DB.balance.get_value("resolve.sin_match_trial_pts", 0))
	var p := clampf(pts / PCT, float(DB.balance.get_value("resolve.trial_survive_min", 0.0)),
		effects.stat(&"trial_survive_cap"))
	# Onyks (M4): n rzutow, liczy sie lepszy (przezycie) = 1 − (1 − p)^n, ucieta do capu (F9: jedna liczba w UI i rzucie).
	var rolls := _crystal(m, &"survive_rolls", 1.0)
	if rolls > 1.0:
		p = minf(1.0 - pow(1.0 - p, rolls), effects.stat(&"trial_survive_cap"))
	return p


## Podglad lupu dla akcji place_victim (UI/boty nie licza same): {blood, souls, nothing, sin_match, p_survive?}.
## Krew z Passa biezaca (jak przy zabojstwie teraz).
func preview(m: MachineSystem.MachineInst, v: VictimSystem.VictimInst) -> Dictionary:
	var def := DB.machine(m.def_id) as MachineDef
	var match_sin := sin_match(def, v)
	var out := {"sin_match": match_sin, "family": String(def.family), "crystal": String(m.crystal)}
	match def.family:
		&"verdict":
			out["blood"] = _blood(m, def, v, 1.0, match_sin)
			out["nothing"] = v.only == &"souls"
		&"penance":
			out["souls"] = _souls(m, def, v, 1.0, match_sin)
			out["nothing"] = v.only == &"blood"
		&"trial":
			var tm := effects.stat(&"trial_loot_mult")
			out["blood"] = _blood(m, def, v, tm, match_sin)
			out["souls"] = _souls(m, def, v, tm, match_sin)
			out["p_survive"] = trial_chance(m, v)
			out["nothing"] = false
	return out


## Rozstrzyga wszystkie ofiary w Maszynie (M2: jedna). Zwraca liste wynikow (typy JSON) i ustawia m.last_loot.
func resolve(m: MachineSystem.MachineInst) -> Array:
	var def := DB.machine(m.def_id) as MachineDef
	var outcomes: Array = []
	var loot := {"blood": 0, "souls": 0}
	for v: VictimSystem.VictimInst in m.victims:
		var o := _resolve_one(m, def, v)
		outcomes.append(o)
		loot["blood"] = int(loot["blood"]) + int(o.get("blood", 0)) + int(o.get("crystal_blood", 0))
		loot["souls"] = int(loot["souls"]) + int(o.get("souls", 0)) + int(o.get("crystal_souls", 0))
	m.last_loot = loot
	return outcomes


func _resolve_one(m: MachineSystem.MachineInst, def: MachineDef, v: VictimSystem.VictimInst) -> Dictionary:
	var match_sin := sin_match(def, v)
	match def.family:
		&"verdict":
			return _kill(m, def, v, 1.0, match_sin, false)
		&"penance":
			return _spare(m, def, v, 1.0, match_sin, false)
		&"trial":
			var p := trial_chance(m, v)
			var survived := Rng.roll(TRIALS, p)
			EventBus.emit(&"trial_resolved", {
				"machine": m.id, "def": String(def.id), "victim": v.id, "weight": String(v.weight_id),
				"sin": String(v.sin_id), "p_survive": p, "survived": survived, "sin_match": match_sin,
				"crystal": String(m.crystal),
			})
			var tm := effects.stat(&"trial_loot_mult")
			return _spare(m, def, v, tm, match_sin, true) if survived else _kill(m, def, v, tm, match_sin, true)
	return {}


func _kill(m: MachineSystem.MachineInst, def: MachineDef, v: VictimSystem.VictimInst, fam_mult: float,
		match_sin: bool, trial: bool) -> Dictionary:
	var level := streak.level
	var nothing := v.only == &"souls"
	var blood := 0 if nothing else _blood(m, def, v, fam_mult, match_sin)
	# Onyks w Wyroku (M4): z szansa lup ×3.
	var x3 := false
	var p_x3 := _crystal(m, &"loot_x3_chance")
	if blood > 0 and p_x3 > 0.0 and Rng.roll(CRYSTALS, p_x3):
		x3 = true
		blood = round_currency(blood * _crystal(m, &"loot_x3_mult", 1.0))
	Run.kills += 1
	profile.add(&"kill")
	if trial:
		profile.add(&"gamble")
	var bonus_s := Hourglass.kill_bonus()
	# Zla waluta (+0, ⊘) nie rusza Passy: ani nie podnosi, ani nie resetuje, ani nie odswieza okna
	# (decyzja autora 2026-11-02, Q20 = B; mechaniki/02 §2.4).
	if not nothing:
		streak.on_kill()
	var trophy := false
	if not nothing:
		Run.earn(&"blood", blood, &"machine", m.id)
		var chance := minf((float(def.trophy_chance) + effects.stat(&"trophy_chance_add")) / PCT,
			effects.stat(&"trophy_chance_cap"))
		if chance > 0.0:
			trophy = Rng.roll(LOOT, chance)
	var extra := _crystal_on_kill(m, v, trial)
	var o := {
		"victim": v.id, "machine": m.id, "def": String(def.id), "family": String(def.family), "tier": def.tier,
		"weight": String(v.weight_id), "sin": String(v.sin_id), "look": String(v.look), "outcome": "died",
		"blood": blood, "value_blood": v.blood, "trophy": trophy, "streak_level": level, "sin_match": match_sin,
		"trial": trial, "kill_bonus_s": bonus_s, "reason": String(REASON_WRONG_CURRENCY) if nothing else "",
		"crystal": String(m.crystal), "onyx_x3": x3, "crystal_souls": int(extra["souls"]),
		"backfire_s": extra["backfire_s"],
	}
	EventBus.emit(&"victim_died", o.duplicate())
	if trophy:
		Run.trophies_pending += 1
		EventBus.emit(&"trophy_dropped", {"machine": m.id, "victim": v.id, "kind": "common",
			"pending": Run.trophies_pending})
	return o


func _spare(m: MachineSystem.MachineInst, def: MachineDef, v: VictimSystem.VictimInst, fam_mult: float,
		match_sin: bool, trial: bool) -> Dictionary:
	var nothing := v.only == &"blood"
	var souls := 0 if nothing else _souls(m, def, v, fam_mult, match_sin)
	Run.spared += 1
	profile.add(&"spare")
	if trial:
		profile.add(&"gamble")
	var survivor := false
	if not nothing:
		Run.earn(&"souls", souls, &"machine", m.id)
		# M3 (Q-047): survivor_chance_mult (Pact of the Flock ×1.5, Opal ×2) na sumie punktow, potem twardy cap.
		# M4: Opal – Pokuta +pkt (survivor_points), Proba ×mult (survivor_mult); cap bez zmian (F9).
		var chance := minf((float(def.survivor_chance) + effects.stat(&"survivor_chance_add")
			+ _crystal(m, &"survivor_points")) / PCT * effects.stat(&"survivor_chance_mult")
			* _crystal(m, &"survivor_mult", 1.0), effects.stat(&"survivor_chance_cap"))
		if chance > 0.0:
			survivor = Rng.roll(LOOT, chance)
	var extra := _crystal_on_spare(m, v, trial)
	var o := {
		"victim": v.id, "machine": m.id, "def": String(def.id), "family": String(def.family), "tier": def.tier,
		"weight": String(v.weight_id), "sin": String(v.sin_id), "look": String(v.look), "outcome": "spared",
		"souls": souls, "value_souls": v.souls, "survivor": survivor, "sin_match": match_sin, "trial": trial,
		"reason": String(REASON_WRONG_CURRENCY) if nothing else "", "crystal": String(m.crystal),
		"crystal_blood": int(extra["blood"]), "crystal_sand_s": extra["sand_s"],
	}
	EventBus.emit(&"victim_spared", o.duplicate())
	if survivor:
		survivors.on_survivor(m, v)
	return o


func _blood(m: MachineSystem.MachineInst, def: MachineDef, v: VictimSystem.VictimInst, fam_mult: float,
		match_sin: bool) -> int:
	if v.blood <= 0:
		return 0
	var pct := streak.bonus() + _crystal(m, &"loot_bonus_pct")
	if match_sin:
		pct += effects.stat(&"sin_match_bonus_pct")
	var mult := effects.stat(&"blood_mult")
	if def.family == &"verdict":
		mult *= effects.stat(&"blood_mult_verdict")
	return _final(v.blood * fam_mult * def.loot_mult * (1.0 + pct) * mult)


func _souls(m: MachineSystem.MachineInst, def: MachineDef, v: VictimSystem.VictimInst, fam_mult: float,
		match_sin: bool) -> int:
	if v.souls <= 0:
		return 0
	var pct := (effects.stat(&"sin_match_bonus_pct") if match_sin else 0.0) + _crystal(m, &"loot_bonus_pct")
	var mult := effects.stat(&"souls_mult")
	if def.family == &"penance":
		mult *= effects.stat(&"souls_mult_penance")
	return _final(v.souls * fam_mult * def.loot_mult * (1.0 + pct) * mult)


func _final(value: float) -> int:
	return maxi(round_currency(value), int(DB.balance.get_value("resolve.min_loot", 0)))


## Pomocnik przy Maszynie (D16, M6): Spowiednik +10, Kat −10. M2: brak pomocnikow.
func _helper_pts(_m: MachineSystem.MachineInst) -> float:
	return 0.0


## Krysztal (M4): Kwarc w Probie +10 pkt.
func _crystal_pts(m: MachineSystem.MachineInst) -> float:
	return _crystal(m, &"trial_points")


## Wartosc efektu krysztalu Maszyny w jej rodzinie (0/default bez krysztalu).
func _crystal(m: MachineSystem.MachineInst, effect: StringName, default: float = 0.0) -> float:
	if m == null or m.crystal == &"":
		return default
	var c := DB.crystal(m.crystal) as CrystalDef
	return c.value(m.family, effect, default) if c != null else default


## Po zabojstwie: Opal (Wyrok) +Dusze, Granat (Proba) Dusze = pct × wycena Dusz,
## Onyks (Wyrok) odbicie (nie zabija – D83).
## {souls, backfire_s}.
func _crystal_on_kill(m: MachineSystem.MachineInst, v: VictimSystem.VictimInst, trial: bool) -> Dictionary:
	var souls := roundi(_crystal(m, &"souls_per_kill"))
	if trial and v.souls > 0:
		souls += round_currency(v.souls * _crystal(m, &"cross_currency_pct"))
	if souls > 0:
		Run.earn(&"souls", souls, StringName("crystal:%s" % m.crystal), m.id)
	var backfire := 0.0
	var p_back := _crystal(m, &"backfire_chance")
	if p_back > 0.0 and Rng.roll(CRYSTALS, p_back):
		# D83 (Q25 B): odbicie nie zabija – prog curse_floor_s jak przeklenstwo (E2); zrodlo zostaje crystal:<id>.
		var taken := Hourglass.remove_sand(DB.balance.s_to_ticks(_crystal(m, &"backfire_s")),
			StringName("crystal:%s" % m.crystal), DB.balance.s_to_ticks(Run.effects.stat(&"curse_floor_s")))
		backfire = DB.balance.ticks_to_s(taken)
	return {"souls": souls, "backfire_s": backfire}


## Po ocaleniu: Kwarc (Pokuta) +s piasku (nie zabojstwo – poza limitem C3), Granat (Proba) Krew = pct × wycena Krwi.
## {blood, sand_s}.
func _crystal_on_spare(m: MachineSystem.MachineInst, v: VictimSystem.VictimInst, trial: bool) -> Dictionary:
	var blood := 0
	if trial and v.blood > 0:
		blood = round_currency(v.blood * _crystal(m, &"cross_currency_pct"))
		if blood > 0:
			Run.earn(&"blood", blood, StringName("crystal:%s" % m.crystal), m.id)
	var sand_s := _crystal(m, &"sand_per_victim_s")
	if sand_s > 0.0:
		Hourglass.add_sand(DB.balance.s_to_ticks(sand_s), StringName("crystal:%s" % m.crystal))
	return {"blood": blood, "sand_s": sand_s}
