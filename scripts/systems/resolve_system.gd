# Rozstrzyganie cyklu Maszyny (M2, K1, O3, M10): Wyrok -> smierc (Krew), Pokuta -> przezycie (Dusze),
# Proba -> Rng "trials" z szansa p (lup ×trial_loot_mult). Ofiara jednej waluty w zlej Maszynie -> nic
# (bez Trofeum/Ocalonego); +1 s i Passa za zabojstwo zostaja. Trofeum/Ocalony: Rng "loot".
# Lup = round_currency(wycena × rodzina × def.loot_mult × (1 + Σ premii) × blood_mult[×_verdict]), min min_loot
# (gdy wycena > 0). Σ premii = stala premia Maszyny (MachineDef.loot_bonus_pct – Z09/D218 zamiast Grzechu) + Passa
# (tylko Krew) – jedna suma (mechaniki/02 §2.3).
# M4: krysztaly (mechaniki/04 §2.3) – Kwarc (Proba +pkt, Pokuta +s piasku), Granat (+% do sumy premii; Proba druga
# waluta), Onyks (Wyrok ×3 / odbicie; Proba – lepszy z rzutow), Opal (Wyrok +Dusze; Pokuta/Proba – Ocalony).
# Losowanie krysztalow: strumien Rng "crystals". Wartosci: CrystalDef → balance.json → crystals.
# M5 reguly szczegolne (MachineDef.special_rule, liczby balance.json → resolve.*): wheel_streak (kolejne zabojstwo
# w grupie Serii + wheel_series_step do sumy premii), cage_slow (po cyklu piasek × cage_slow_mult przez cage_slow_s –
# stat sand_rate_mult, zrodlo machine:<def>, to samo zrodlo odswieza), breath_survivor (szansa Ocalonego
# breath_survivor_pts na ofiare), coil_fixed (role wg kolejnosci wejscia: 3 → ginie/zyje/los, 2 → ginie/los,
# 1 → los), jar_backfire (3 wyniki: przezycie p, odbicie b = min(jar_backfire_pct, 1 − p), smierc reszta; odbicie =
# smierc z normalna Krwia + −jar_backfire_s piasku z progiem curse_floor_s – jak Onyks, D83). Wszystko strumien trials.
# M6: pomocnik przy Maszynie (HelperSystem.active_at – przypisany, nie UNPAID): Proba ±helpers.trial_points (D16,
# D91 – Spowiednik +, Kat −; w trial_chance – ta sama liczba w UI), Kat +(executioner_blood_mult − 1) do sumy premii
# Krwi w swojej Maszynie (Wyrok i Proba, takze ofiary gracza – ROBOCZE), +executioner_trophy_pts pkt Trofeum w Probie.
# Rzadki (Niewinny, Szczegolny) po przezyciu zawsze Ocalonym (K1; Szczegolny ROBOCZE – 02 §3).
# M7: model premii resolve.bonus_model (additive – jedna suma: Passa, Haki, Kat, premia Maszyny, Granat, Kolowrot;
# ROBOCZE;
# multiplicative – Π(1 + p) tylko do A/B). Haki: +TrophySystem.hooks_bonus() do sumy premii Krwi. Trofea do
# TrophySystem.add: Szczegolny – zawsze specjalne (VictimDef.trophy_special, bez rzutu), Naznaczony w Wyroku tier >=
# trophies.marked_min_tier – Klepsydra ZAMIAST zwyklego rzutu (ROBOCZE), inaczej rzut. Naznaczony: smierc (Wyrok
# i Proba – ROBOCZE) +victims.marked_kill_years (YearsSystem), ocalenie w Probie – strumien lat, Pokuta – nic
# (marked_resolved {outcome: lost}). Zla waluta: Lata tak (ROBOCZE, 05 §3), Trofeum nie.
# M9 (P-062 A, D83): Pokuta = te same raty co ocalenie w Probie (zrodlo marked_penance), gdy
# victims.marked_penance_spare true; false = dawne „Pokuta nic” (outcome lost).
# M8 (Karty Losu): trial_fixed_chance >= 0 (set – Dwie Strony Monety 0.5, Ostatnia Proba 0) = szansa dokladnie ta
# liczba (pomocnik, krysztaly, Laski, Kwarc, Onyks nie dzialaja – mechaniki/10 §2.9); card_loot_mult (stat_ctx z
# kontekstem {currency, family}) mnozy lup; po kazdej ofierze zuzycie ladunkow: trial (tylko rzut – role stale Cewki
# nie zuzywaja), loot (ofiara z lupem > 0 w swojej walucie) – EffectSystem.consume.
# M10 (drzewko Maszyny): DOUBLE – po lupie kazdej ofiary rzut Rng "upgrade" z szansa double_cycle_chance_pct ->
# lup ofiary ×2 (cycle_doubled; preview.double_chance).
# Feedback 14.11.2026: Z8 – co n-ty cykl Maszyny (stat cycle_double_every_n, m.cycles + 1) podwojny bez rzutu;
# double_cycle_sand_s – +s piasku za kazdy podwojny lup (Hourglass.add_kill_sand – limit zabojstw). Z9 –
# trial_death_souls_pct: smierc w Probie (takze odbicie Sloja) daje % Dusz z wyceny ofiary (premia lupu, nie szansy –
# F9). Z12 – helper_bonus_mult mnozy DODATNIE premie pomocnika (Kat: Krew i pkt Trofeum, Spowiednik: pkt Proby);
# kara Kata w Probie bez zmian; capy szans bez zmian.
# Specyfikacja: docs/mechaniki/02_krew_i_dusze.md §2.2–2.4, 03_maszyny.md §2.1, §2.9, §11, 08 §2.7.
# Instancja: Run.resolve.
class_name ResolveSystem
extends RefCounted

const TRIALS: StringName = &"trials"
const LOOT: StringName = &"loot"
const CRYSTALS: StringName = &"crystals"
## M10: strumien DOUBLE (drzewko Maszyny) i zrodlo doplaty.
const UPGRADE: StringName = &"upgrade"
const SOURCE_DOUBLE: StringName = &"double"
## Z9: zrodlo Dusz za smierc w Probie.
const SOURCE_TRIAL_DEATH: StringName = &"trial_death"
## Tolerancja zaokraglen (stala techniczna).
const EPS := 0.000001
const PCT := 100.0
const REASON_WRONG_CURRENCY: StringName = &"wrong_currency"
const RULE_WHEEL: StringName = &"wheel_streak"
const RULE_CAGE: StringName = &"cage_slow"
const RULE_BREATH: StringName = &"breath_survivor"
const RULE_COIL: StringName = &"coil_fixed"
const RULE_JAR: StringName = &"jar_backfire"
const ROLE_DIE: StringName = &"die"
const ROLE_LIVE: StringName = &"live"
const ROLE_ROLL: StringName = &"roll"
## Role Cewki Losu wg liczby ofiar w grupie (M5 §7 p. 8; dla 2 – ROBOCZE).
const COIL_ROLES := {1: [&"roll"], 2: [&"die", &"roll"], 3: [&"die", &"live", &"roll"]}
## P-101 B: zrodla rat Lat ocalonego Naznaczonego (victims.marked_spare_sources) i powody blokady.
const SRC_PENANCE := "penance"
const SRC_TRIAL := "trial"
const SPARE_BLOCK_SOURCE: StringName = &"source"
const SPARE_BLOCK_STREAK: StringName = &"streak"
const SPARE_BLOCK_PENANCE_OFF: StringName = &"penance_off"
## Q-325 (P-099 D2): raty zastapione Latami Naznaczonego w Chorze (victims.marked_choir_years_every_s > 0).
const SPARE_BLOCK_CHOIR: StringName = &"choir"

var effects: EffectSystem
var streak: StreakSystem
var profile: RunProfile
var survivors: SurvivorSystem
## M6: pomocnicy (ustawiane w Run.start po utworzeniu HelperSystem; null = brak premii).
var helpers: HelperSystem = null
## M7: Trofea (taca, Haki) i Lata (Naznaczeni) – ustawiane w Run.start; null = brak.
var trophies: TrophySystem = null
var years: YearsSystem = null
## P-100 A: Koryto (napelnianie zabojstwem, drenaz ocaleniem; null / trough.enabled false = nic).
var trough: TroughSystem = null
## P-099 D3: pierwsza Pokuta w zyciu juz rozstrzygnieta (survivors.first_contrite_survives).
var first_contrite_done: bool = false
## M5: kontekst biezacej ofiary w grupie (series_index, series_size, rule) – dopisywany do payloadu victim_died/spared.
var _ctx: Dictionary = {}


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


## Szansa przezycia w Probie (0–1): (baza + pomocnik + krysztal + trial_survive_add + ofiara) / 100,
## przycieta do [resolve.trial_survive_min, trial_survive_cap] (F9 – ta sama liczba w UI).
## v = null -> szansa Maszyny bez ofiary (popup).
func trial_chance(m: MachineSystem.MachineInst, v: VictimSystem.VictimInst) -> float:
	var fixed := effects.stat(&"trial_fixed_chance")
	if fixed >= 0.0:
		return minf(clampf(fixed, 0.0, 1.0), effects.stat(&"trial_survive_floor"))
	var def := DB.machine(m.def_id) as MachineDef
	var pts := float(def.trial_base_survive) + effects.stat(&"trial_survive_add") + helper_pts(m) + _crystal_pts(m)
	if v != null:
		pts += float(v.trial_points_add)
	var p := clampf(pts / PCT, float(DB.balance.get_value("resolve.trial_survive_min", 0.0)),
		effects.stat(&"trial_survive_cap"))
	# Onyks (M4): n rzutow, liczy sie lepszy (przezycie) = 1 − (1 − p)^n, ucieta do capu (F9: jedna liczba w UI i rzucie).
	var rolls := _crystal(m, &"survive_rolls", 1.0)
	if rolls > 1.0:
		p = minf(1.0 - pow(1.0 - p, rolls), effects.stat(&"trial_survive_cap"))
	# M9: Glusi Grzesznicy – kazda Proba najwyzej trial_survive_floor (1.0 = bez limitu).
	return minf(p, effects.stat(&"trial_survive_floor"))


## M9: Zamknieta Rzeznia (flaga verdict_disabled) – Wyrok bez lupu Krwi i lat; Proba-smierc bez zmian.
func verdict_closed(def: MachineDef, trial: bool) -> bool:
	return not trial and def.family == &"verdict" and effects.has_flag(&"verdict_disabled")


## Podglad lupu dla akcji place_victim (UI/boty nie licza same): {blood, souls, nothing, p_survive?}.
## Krew z Passa biezaca (jak przy zabojstwie teraz).
func preview(m: MachineSystem.MachineInst, v: VictimSystem.VictimInst) -> Dictionary:
	var def := DB.machine(m.def_id) as MachineDef
	var out := {"family": String(def.family), "crystal": String(m.crystal),
		"double_chance": effects.stat(&"double_cycle_chance_pct"),
		"trophy_chance": trophy_chance(m, def, def.family == &"trial") if def.family != &"penance" else 0.0,
		"survivor_chance": survivor_chance(m, def) if def.family != &"verdict" else 0.0}
	match def.family:
		&"verdict":
			out["blood"] = 0 if verdict_closed(def, false) else _blood(m, def, v, 1.0)
			out["nothing"] = v.only == &"souls"
			out["closed"] = verdict_closed(def, false)
		&"penance":
			out["souls"] = _souls(m, def, v, 1.0)
			out["nothing"] = v.only == &"blood"
		&"trial":
			var tm := effects.stat(&"trial_loot_mult")
			out["blood"] = _blood(m, def, v, tm)
			out["souls"] = _souls(m, def, v, tm)
			out["p_survive"] = trial_chance(m, v)
			out["nothing"] = false
	# M5: Seria – pozycja nowej ofiary w grupie; Cewka – rola i szansa wg roli; Sloj – trzy wyniki (F9).
	var idx := m.victims.size()
	out["series_index"] = idx
	out["series_size"] = def.series_size
	out["rule"] = String(def.special_rule)
	if def.special_rule == RULE_COIL:
		var role := coil_role(idx, def.series_size)
		out["role"] = String(role)
		out["p_survive"] = 0.0 if role == ROLE_DIE else (1.0 if role == ROLE_LIVE else float(out["p_survive"]))
	elif def.special_rule == RULE_JAR:
		var pb := jar_backfire_p(float(out["p_survive"]))
		out["p_backfire"] = pb
		out["p_die"] = die_p(float(out["p_survive"]), pb)
	elif def.special_rule == RULE_WHEEL:
		out["series_bonus_pct"] = float(DB.balance.get_value("resolve.wheel_series_step", 0.0)) * idx
	return out


## Rola Cewki Losu dla ofiary na pozycji idx przy grupie wielkosci n (role wg COIL_ROLES[n]; n > 3 – jak 3).
static func coil_role(idx: int, n: int) -> StringName:
	var roles: Array = COIL_ROLES.get(clampi(n, 1, COIL_ROLES.size()), [ROLE_ROLL])
	return roles[clampi(idx, 0, roles.size() - 1)]


## Szansa odbicia Sloja Krwi przy szansie przezycia p: min(jar_backfire_pct / 100, 1 − p).
func jar_backfire_p(p: float) -> float:
	return clampf(float(DB.balance.get_value("resolve.jar_backfire_pct", 0.0)) / PCT, 0.0, maxf(0.0, 1.0 - p))


## Szansa smierci przy trzech wynikach (Sloj Krwi): reszta do 1 po przezyciu p i odbiciu pb.
## Jedno zrodlo dla preview, trial_resolved i MachineSystem.to_json (Q-112).
static func die_p(p: float, pb: float) -> float:
	return maxf(0.0, 1.0 - p - pb)


## Rozstrzyga wszystkie ofiary w Maszynie (M2: jedna). Zwraca liste wynikow (typy JSON) i ustawia m.last_loot.
func resolve(m: MachineSystem.MachineInst) -> Array:
	var def := DB.machine(m.def_id) as MachineDef
	var outcomes: Array = []
	var loot := {"blood": 0, "souls": 0}
	var n := m.victims.size()
	var kills := 0
	for i in n:
		var v: VictimSystem.VictimInst = m.victims[i]
		var o := _resolve_one(m, def, v, i, n, kills)
		if str(o.get("outcome", "")) == "died":
			kills += 1
		outcomes.append(o)
		loot["blood"] = int(loot["blood"]) + int(o.get("blood", 0)) + int(o.get("crystal_blood", 0))
		loot["souls"] = int(loot["souls"]) + int(o.get("souls", 0)) + int(o.get("crystal_souls", 0))
	m.last_loot = loot
	if def.special_rule == RULE_CAGE:
		_cage_slow(def)
	return outcomes


## idx = pozycja w grupie (kolejnosc wejscia), n = wielkosc grupy, kills = zabojstwa wczesniej w tej grupie.
func _resolve_one(m: MachineSystem.MachineInst, def: MachineDef, v: VictimSystem.VictimInst, idx: int = 0,
		n: int = 1, kills: int = 0) -> Dictionary:
	var extra := float(DB.balance.get_value("resolve.wheel_series_step", 0.0)) * kills \
		if def.special_rule == RULE_WHEEL else 0.0
	_ctx = {"series_index": idx, "series_size": n, "rule": String(def.special_rule)}
	var o := {}
	match def.family:
		&"verdict":
			o = _kill(m, def, v, 1.0, false, extra)
		&"penance":
			o = _spare(m, def, v, 1.0, false)
		&"trial":
			o = _trial(m, def, v, idx, n, extra)
	_ctx = {}
	_double(m, def, v, o)
	var cur := "blood" if int(o.get("blood", 0)) > 0 else ("souls" if int(o.get("souls", 0)) > 0 else "")
	if cur != "":
		effects.consume(EffectSystem.ON_LOOT, {"currency": cur, "family": String(def.family)})
	return o


## M10 DOUBLE: rzut na strumieniu upgrade z szansa double_cycle_chance_pct (0 = bez rzutu – strumien stoi).
func roll_double() -> bool:
	var p := effects.stat(&"double_cycle_chance_pct")
	return p > 0.0 and Rng.roll(UPGRADE, p)


## Z8: ten cykl Maszyny jest podwojny z reguly co n-ty (cykl nr m.cycles + 1 – licznik rosnie po rozstrzygnieciu).
func every_n_double(m: MachineSystem.MachineInst) -> bool:
	var n := int(effects.stat(&"cycle_double_every_n"))
	return n > 0 and (m.cycles + 1) % n == 0


## M10 DOUBLE: lup ofiary (Krew/Dusze > 0) ×2 – doplata Run.earn zrodlem double, o.doubled -> cycle_doubled.
## Z8: co n-ty cykl bez rzutu (forced), +double_cycle_sand_s piasku (limit zabojstw).
func _double(m: MachineSystem.MachineInst, def: MachineDef, v: VictimSystem.VictimInst, o: Dictionary) -> void:
	var blood := int(o.get("blood", 0))
	var souls := int(o.get("souls", 0))
	if blood <= 0 and souls <= 0:
		return
	var forced := every_n_double(m)
	if not forced and not roll_double():
		return
	o["doubled"] = true
	if blood > 0:
		Run.earn(&"blood", blood, SOURCE_DOUBLE, m.id)
		o["blood"] = blood + blood
	if souls > 0:
		Run.earn(&"souls", souls, SOURCE_DOUBLE, m.id)
		o["souls"] = souls + souls
	var sand := 0.0
	var ds := effects.stat(&"double_cycle_sand_s")
	if ds > 0.0:
		sand = Hourglass.add_kill_sand(ds, SOURCE_DOUBLE)
	EventBus.emit(&"cycle_doubled", {
		"machine": m.id, "def": String(def.id), "family": String(def.family), "victim": v.id, "blood": blood,
		"souls": souls, "chance": effects.stat(&"double_cycle_chance_pct"), "forced": forced, "sand_s": sand,
	})


## Proba (M2) + Cewka Losu (role) i Sloj Krwi (trzy wyniki) – M5. Jeden rzut strumienia trials (role stale – bez rzutu).
func _trial(m: MachineSystem.MachineInst, def: MachineDef, v: VictimSystem.VictimInst, idx: int, n: int,
		extra: float) -> Dictionary:
	var p := trial_chance(m, v)
	var role := coil_role(idx, n) if def.special_rule == RULE_COIL else ROLE_ROLL
	var pb := jar_backfire_p(p) if def.special_rule == RULE_JAR else 0.0
	var survived := false
	var backfire := false
	match role:
		ROLE_DIE:
			p = 0.0
		ROLE_LIVE:
			p = 1.0
			survived = true
		_:
			var r := Rng.randf(TRIALS)
			survived = r < p
			backfire = not survived and r < p + pb
	var outcome := "survived" if survived else ("backfire" if backfire else "died")
	EventBus.emit(&"trial_resolved", {
		"machine": m.id, "def": String(def.id), "victim": v.id, "weight": String(v.weight_id),
		"p_survive": p, "survived": survived, "crystal": String(m.crystal), "outcome": outcome, "p_backfire": pb,
		"p_die": die_p(p, pb), "role": String(role), "rule": String(def.special_rule),
		"helper_pts": helper_pts(m), "helper_class": _helper_class(m),
	})
	var tm := effects.stat(&"trial_loot_mult")
	var o: Dictionary = {}
	if survived:
		o = _spare(m, def, v, tm, true)
	else:
		o = _kill(m, def, v, tm, true, extra)
		if backfire:
			_jar_backfire(m, def, v, o)
		_trial_death_souls(m, def, v, o)
	if role == ROLE_ROLL:
		effects.consume(EffectSystem.ON_TRIAL, {"family": String(def.family)})
	return o


## Z9: smierc w Probie -> round_currency(wycena Dusz × trial_death_souls_pct) Dusz (zrodlo trial_death; 0 = nic).
## Wliczone do o.souls (lup cyklu) -> trial_death_souls.
func _trial_death_souls(m: MachineSystem.MachineInst, def: MachineDef, v: VictimSystem.VictimInst,
		o: Dictionary) -> void:
	var pct := effects.stat(&"trial_death_souls_pct")
	if pct <= 0.0 or v.souls <= 0:
		return
	var n := round_currency(v.souls * pct)
	if n <= 0:
		return
	Run.earn(&"souls", n, SOURCE_TRIAL_DEATH, m.id)
	o["souls"] = int(o.get("souls", 0)) + n
	EventBus.emit(&"trial_death_souls", {"machine": m.id, "def": String(def.id), "victim": v.id, "souls": n,
		"pct": pct, "value_souls": v.souls})


## Odbicie Sloja Krwi: −jar_backfire_s piasku (prog curse_floor_s – nie zabija, jak Onyks D83) -> machine_backfired.
func _jar_backfire(m: MachineSystem.MachineInst, def: MachineDef, v: VictimSystem.VictimInst, o: Dictionary) -> void:
	var taken := Hourglass.remove_sand(
		DB.balance.s_to_ticks(float(DB.balance.get_value("resolve.jar_backfire_s", 0.0))),
		StringName("machine:%s" % def.id), DB.balance.s_to_ticks(effects.stat(&"curse_floor_s")))
	var removed := DB.balance.ticks_to_s(taken)
	o["backfire"] = true
	o["backfire_s"] = float(o.get("backfire_s", 0.0)) + removed
	EventBus.emit(&"machine_backfired", {
		"machine": m.id, "def": String(def.id), "victim": v.id, "removed_s": removed, "sand_s": Hourglass.sand_s(),
		"rule": String(RULE_JAR),
	})


## Klatka Wstydu: piasek × cage_slow_mult przez cage_slow_s (zeton SLOW SAND; to samo zrodlo odswieza – E6).
func _cage_slow(def: MachineDef) -> void:
	effects.add_mod(&"sand_rate_mult", &"mult", float(DB.balance.get_value("resolve.cage_slow_mult", 1.0)),
		StringName("machine:%s" % def.id),
		DB.balance.s_to_ticks(float(DB.balance.get_value("resolve.cage_slow_s", 0.0))),
		{"id": "slow_sand", "label_key": "CHIP_SLOW_SAND", "icon_id": "chip_slow_sand", "kind": "good"})


func _kill(m: MachineSystem.MachineInst, def: MachineDef, v: VictimSystem.VictimInst, fam_mult: float,
		trial: bool, extra_pct: float = 0.0) -> Dictionary:
	var level := streak.level
	var nothing := v.only == &"souls"
	# M9: Ostatnie Kajdany Zamknieta Rzeznia – Wyrok (nie Proba) bez Krwi i bez lat Naznaczonego.
	var closed := verdict_closed(def, trial)
	var blood := 0 if nothing or closed else _blood(m, def, v, fam_mult, extra_pct)
	# Onyks w Wyroku (M4): z szansa lup ×3.
	var x3 := false
	var p_x3 := _crystal(m, &"loot_x3_chance")
	if blood > 0 and p_x3 > 0.0 and Rng.roll(CRYSTALS, p_x3):
		x3 = true
		blood = round_currency(blood * _crystal(m, &"loot_x3_mult", 1.0))
	Run.kills += 1
	var bonus_s := Hourglass.kill_bonus()
	# Zla waluta (+0, ⊘) nie rusza Passy: ani nie podnosi, ani nie resetuje, ani nie odswieza okna
	# (decyzja autora 2026-11-02, Q20 = B; mechaniki/02 §2.4).
	if not nothing and not closed:
		streak.on_kill()
		# P-100 A: Koryto – zabojstwo z Krwia (stopien Passy po zabojstwie).
		if trough != null:
			trough.on_kill()
	var trophy := false
	var trophy_kind := &""
	if not nothing:
		Run.earn(&"blood", blood, &"machine", m.id)
		trophy_kind = _trophy_kind(def, v, trial)
		if trophy_kind != &"":
			trophy = true
		else:
			var chance := trophy_chance(m, def, trial)
			if chance > 0.0:
				trophy = Rng.roll(LOOT, chance)
			if trophy:
				trophy_kind = TrophySystem.KIND_COMMON
	var extra := _crystal_on_kill(m, v, trial)
	var o := {
		"victim": v.id, "machine": m.id, "def": String(def.id), "family": String(def.family), "tier": def.tier,
		"weight": String(v.weight_id), "look": String(v.look), "outcome": "died",
		"blood": blood, "value_blood": v.blood, "trophy": trophy, "streak_level": level,
		"machine_bonus_pct": def.loot_bonus_pct, "trial": trial, "kill_bonus_s": bonus_s,
		"reason": String(REASON_WRONG_CURRENCY) if nothing else "",
		"crystal": String(m.crystal), "onyx_x3": x3, "crystal_souls": int(extra["souls"]),
		"backfire_s": extra["backfire_s"], "series_bonus_pct": extra_pct,
		"helper_class": _helper_class(m), "placed_by": String(m.placed_by), "helper_bonus_pct": _helper_blood_pct(m),
		"trophy_helper_pts": _helper_trophy_pts(m) if trial else 0.0,
		"trophy_kind": String(trophy_kind), "rare_kind": String(v.rare_kind()), "special": String(v.special_id),
		"marked": v.marked, "hooks_bonus_pct": _hooks_pct(), "bonus_model": _bonus_model(), "closed": closed,
	}
	o.merge(_ctx)
	EventBus.emit(&"victim_died", o.duplicate())
	if v.marked and not closed:
		# Q-308: + stopien Passy w chwili zabojstwa (przed on_kill) × streak.marked_years_per_level (domyslnie 0).
		_marked_years(m, def, v, &"kill", StreakSystem.marked_years(float(DB.balance.get_value(
			"victims.marked_trial_death_years" if trial else "victims.marked_kill_years", 0.0)), level))
	if trophy:
		Run.trophies_pending += 1
		EventBus.emit(&"trophy_dropped", {"machine": m.id, "victim": v.id, "kind": String(trophy_kind),
			"pending": Run.trophies_pending, "family": String(def.family), "tier": def.tier})
		if trophies != null:
			trophies.add(trophy_kind, v, m.id)
	return o


## Szansa Trofeum zwyklego (0–1) przy zabojstwie: (def.trophy_chance + trophy_chance_add + Kat w Probie) / 100,
## max trophy_chance_cap. Jedno zrodlo dla rzutu i UI (F9; M10 drzewko TROPHY %).
func trophy_chance(m: MachineSystem.MachineInst, def: MachineDef, trial: bool) -> float:
	return minf((float(def.trophy_chance) + effects.stat(&"trophy_chance_add")
		+ (_helper_trophy_pts(m) if trial else 0.0)) / PCT, effects.stat(&"trophy_chance_cap"))


## Szansa Ocalonego (0–1) przy przezyciu zwyklej ofiary: (baza + survivor_chance_add + Opal pkt) / 100 ×
## survivor_chance_mult × Opal mult, max survivor_chance_cap. Jedno zrodlo dla rzutu i UI (F9; M10 SURVIVOR %).
func survivor_chance(m: MachineSystem.MachineInst, def: MachineDef) -> float:
	# M3 (Q-047): survivor_chance_mult (Pact of the Flock ×1.5, Opal ×2) na sumie punktow, potem twardy cap.
	# M4: Opal – Pokuta +pkt (survivor_points), Proba ×mult (survivor_mult); cap bez zmian (F9).
	var base_pts := float(DB.balance.get_value("resolve.breath_survivor_pts", 0.0)) \
		if def.special_rule == RULE_BREATH else float(def.survivor_chance)
	return minf((base_pts + effects.stat(&"survivor_chance_add")
		+ _crystal(m, &"survivor_points")) / PCT * effects.stat(&"survivor_chance_mult")
		* _crystal(m, &"survivor_mult", 1.0), effects.stat(&"survivor_chance_cap"))


## Rodzaj Trofeum bez rzutu: Szczegolny -> jego specjalne (zawsze); Naznaczony w Wyroku tier >= marked_min_tier ->
## Klepsydra (zamiast zwyklego – ROBOCZE). "" = zwykly rzut.
func _trophy_kind(def: MachineDef, v: VictimSystem.VictimInst, trial: bool) -> StringName:
	if v.special_id != &"":
		var vd := DB.victim(v.weight_id)
		var ts := StringName(str(vd.get(&"trophy_special"))) if vd != null else &""
		if ts != &"":
			return ts
	if v.marked and not trial and def.family == &"verdict" \
			and def.tier >= int(DB.balance.get_value("trophies.marked_min_tier", 0)):
		return TrophySystem.KIND_MARKED
	return &""


## Naznaczony rozstrzygniety: kill -> +years od razu; spare (Proba; od M9 tez Pokuta – P-062 A) -> raty;
## lost (Pokuta przy victims.marked_penance_spare false) -> nic.
func _marked_years(m: MachineSystem.MachineInst, def: MachineDef, v: VictimSystem.VictimInst, outcome: StringName,
		amount: float, block: StringName = &"") -> void:
	var stream := false
	match outcome:
		&"kill":
			if years != null:
				years.add_years(amount, &"marked_kill")
		&"spare":
			if SurvivorSystem.marked_choir_on():
				# Q-325 (P-103, P-099 D2): przelacznik wlaczony – ZAMIAST rat Lata daje Ocalony w Chorze
				# (SurvivorSystem._marked_choir_tick); marked_resolved {outcome spare, stream false, spare_block choir}.
				block = SPARE_BLOCK_CHOIR
			else:
				if years != null:
					years.add_stream(float(DB.balance.get_value("victims.marked_spare_years_each", 0.0)),
						float(DB.balance.get_value("victims.marked_spare_every_s", 0.0)),
						int(DB.balance.get_value("victims.marked_spare_count", 0)),
						&"marked_spare" if def.family == &"trial" else &"marked_penance", v.id)
				stream = true
	var d := {
		"victim": v.id, "machine": m.id, "def": String(def.id), "family": String(def.family), "tier": def.tier,
		"outcome": String(outcome), "years": amount if outcome == &"kill" else 0.0, "stream": stream,
		"stream_years": float(DB.balance.get_value("victims.marked_spare_years_each", 0.0))
			* int(DB.balance.get_value("victims.marked_spare_count", 0)) if stream else 0.0,
		"weight": String(v.weight_id),
	}
	# P-101 B: powod braku rat (source / streak) – tylko gdy zablokowal nowy przelacznik.
	if block != &"" and block != SPARE_BLOCK_PENANCE_OFF:
		d["spare_block"] = String(block)
	EventBus.emit(&"marked_resolved", d)


## P-101 B: czy ocalony Naznaczony dostaje raty Lat. "" = tak; source = zrodlo spoza
## victims.marked_spare_sources; streak = Passa > 0 przy marked_spare_requires_no_streak; penance_off = Pokuta przy
## victims.marked_penance_spare false (dawne „Pokuta nic”). at_level = stopien Passy przed zerowaniem ocaleniem.
static func marked_spare_block(trial: bool, at_level: int) -> StringName:
	if not trial and not bool(DB.balance.get_value("victims.marked_penance_spare", false)):
		return SPARE_BLOCK_PENANCE_OFF
	var sources: Variant = DB.balance.get_value("victims.marked_spare_sources", [SRC_PENANCE, SRC_TRIAL])
	var src := SRC_TRIAL if trial else SRC_PENANCE
	if sources is Array and not (sources as Array).has(src):
		return SPARE_BLOCK_SOURCE
	if bool(DB.balance.get_value("victims.marked_spare_requires_no_streak", false)) and at_level > 0:
		return SPARE_BLOCK_STREAK
	return &""


## P-099 D3: pierwsza Pokuta w zyciu (survivors.first_contrite_survives) – jeszcze nie rozstrzygnieta.
func _first_contrite(def: MachineDef, trial: bool) -> bool:
	return not trial and def.family == &"penance" and not first_contrite_done \
		and bool(DB.balance.get_value("survivors.first_contrite_survives", false))


func _spare(m: MachineSystem.MachineInst, def: MachineDef, v: VictimSystem.VictimInst, fam_mult: float,
		trial: bool) -> Dictionary:
	var nothing := v.only == &"blood"
	var souls := 0 if nothing else _souls(m, def, v, fam_mult)
	Run.spared += 1
	var level_before := streak.level
	# Q-308 (P-099): streak.break_on_spare true -> ocalenie zeruje Passe (reason "spare"); false (kanon) – nic.
	# Q-322 (P-102): zrodlo (Pokuta / przezyta Proba) filtrowane przez streak.break_on_spare_sources.
	streak.on_spare(StreakSystem.SOURCE_TRIAL if trial else StreakSystem.SOURCE_PENANCE)
	# P-100 A: Koryto – ocalenie drenuje (trough.spare_drain).
	if trough != null:
		trough.on_spare()
	var survivor := false
	var first_contrite := false
	if not nothing:
		Run.earn(&"souls", souls, &"machine", m.id)
		var chance := survivor_chance(m, def)
		if v.is_rare:
			survivor = true
		elif _first_contrite(def, trial):
			# P-099 D3: pierwsza Pokuta w zyciu zawsze Ocalony (bez rzutu).
			survivor = true
			first_contrite = true
		elif chance > 0.0:
			survivor = Rng.roll(LOOT, chance)
		if def.family == &"penance" and not trial:
			first_contrite_done = true
	var extra := _crystal_on_spare(m, v, trial)
	var o := {
		"victim": v.id, "machine": m.id, "def": String(def.id), "family": String(def.family), "tier": def.tier,
		"weight": String(v.weight_id), "look": String(v.look), "outcome": "spared",
		"souls": souls, "value_souls": v.souls, "survivor": survivor, "machine_bonus_pct": def.loot_bonus_pct,
		"trial": trial,
		"reason": String(REASON_WRONG_CURRENCY) if nothing else "", "crystal": String(m.crystal),
		"crystal_blood": int(extra["blood"]), "crystal_sand_s": extra["sand_s"],
		"helper_class": _helper_class(m), "placed_by": String(m.placed_by),
		"rare_kind": String(v.rare_kind()), "special": String(v.special_id), "marked": v.marked,
	}
	if first_contrite:
		o["first_contrite"] = true
	o.merge(_ctx)
	EventBus.emit(&"victim_spared", o.duplicate())
	if v.marked:
		var block := marked_spare_block(trial, level_before)
		_marked_years(m, def, v, &"spare" if block == &"" else &"lost", 0.0, block)
	if survivor:
		survivors.on_survivor(m, v)
	return o


func _blood(m: MachineSystem.MachineInst, def: MachineDef, v: VictimSystem.VictimInst, fam_mult: float,
		extra_pct: float = 0.0) -> int:
	if v.blood <= 0:
		return 0
	var parts: Array[float] = [streak.bonus(), _crystal(m, &"loot_bonus_pct"), extra_pct, _helper_blood_pct(m),
		_hooks_pct(), def.loot_bonus_pct]
	var mult := effects.stat(&"blood_mult") * effects.stat_ctx(&"card_loot_mult",
		{"currency": "blood", "family": String(def.family)})
	if def.family == &"verdict":
		mult *= effects.stat(&"blood_mult_verdict")
	return _final(v.blood * fam_mult * def.loot_mult * bonus_factor(parts) * mult)


func _souls(m: MachineSystem.MachineInst, def: MachineDef, v: VictimSystem.VictimInst, fam_mult: float) -> int:
	if v.souls <= 0:
		return 0
	var parts: Array[float] = [def.loot_bonus_pct, _crystal(m, &"loot_bonus_pct")]
	var mult := effects.stat(&"souls_mult") * effects.stat_ctx(&"card_loot_mult",
		{"currency": "souls", "family": String(def.family)})
	if def.family == &"penance":
		mult *= effects.stat(&"souls_mult_penance")
	return _final(v.souls * fam_mult * def.loot_mult * bonus_factor(parts) * mult)


## Wspolczynnik premii procentowych (mechaniki/02 §2.3, kamien M7 §2): additive = 1 + Σ p (ROBOCZE, domyslnie);
## multiplicative = Π (1 + p) – tylko do A/B Analityka (resolve.bonus_model).
static func bonus_factor(parts: Array[float]) -> float:
	if _bonus_model() == "multiplicative":
		var f := 1.0
		for p in parts:
			f *= 1.0 + p
		return f
	var sum := 0.0
	for p2 in parts:
		sum += p2
	return 1.0 + sum


static func _bonus_model() -> String:
	return str(DB.balance.get_value("resolve.bonus_model", "additive"))


## Haki (M7): + hook_bonus_each × powieszone do sumy premii Krwi.
func _hooks_pct() -> float:
	return trophies.hooks_bonus() if trophies != null else 0.0


func _final(value: float) -> int:
	return maxi(round_currency(value), int(DB.balance.get_value("resolve.min_loot", 0)))


## Pomocnik przy Maszynie (D16, D91, M6): Spowiednik +helpers.trial_points, Kat −. 0 bez pomocnika / UNPAID.
func helper_pts(m: MachineSystem.MachineInst) -> float:
	var def := _helper_def(m)
	if def == null:
		return 0.0
	var pts := def.trial_pts()
	return pts * _helper_mult() if pts > 0.0 else pts


## Z12: mnoznik dodatnich premii pomocnika (stat helper_bonus_mult; 1 = bez zmian).
func _helper_mult() -> float:
	return maxf(0.0, effects.stat(&"helper_bonus_mult"))


## Kat w swojej Maszynie: +(executioner_blood_mult − 1) do sumy premii Krwi (0 bez premii).
func _helper_blood_pct(m: MachineSystem.MachineInst) -> float:
	var def := _helper_def(m)
	if def == null or def.loot_mult_blood == "":
		return 0.0
	return (def.num(&"loot_mult_blood", 1.0) - 1.0) * _helper_mult()


## Kat w Probie: +executioner_trophy_pts pkt szansy Trofeum przy smierci.
func _helper_trophy_pts(m: MachineSystem.MachineInst) -> float:
	var def := _helper_def(m)
	return def.num(&"trophy_pts") * _helper_mult() if def != null else 0.0


func _helper_class(m: MachineSystem.MachineInst) -> String:
	var h := helpers.active_at(m.id) if helpers != null and m != null else null
	return String(h.def_id) if h != null else ""


func _helper_def(m: MachineSystem.MachineInst) -> HelperDef:
	var h := helpers.active_at(m.id) if helpers != null and m != null else null
	return HelperSystem.def_of(h.def_id) if h != null else null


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


## Po ocaleniu: Kwarc (Pokuta) +s piasku (nie zabojstwo – poza limitem C3; nadpisanie Analityka
## crystals.quartz_penance_capped = true -> w limicie C3, Q-142), Granat (Proba) Krew = pct × wycena Krwi.
## {blood, sand_s (faktycznie dodane)}.
func _crystal_on_spare(m: MachineSystem.MachineInst, v: VictimSystem.VictimInst, trial: bool) -> Dictionary:
	var blood := 0
	if trial and v.blood > 0:
		blood = round_currency(v.blood * _crystal(m, &"cross_currency_pct"))
		if blood > 0:
			Run.earn(&"blood", blood, StringName("crystal:%s" % m.crystal), m.id)
	var sand_s := _crystal(m, &"sand_per_victim_s")
	if sand_s > 0.0:
		var src := StringName("crystal:%s" % m.crystal)
		if bool(DB.balance.get_value("crystals.quartz_penance_capped", false)):
			sand_s = Hourglass.add_kill_sand(sand_s, src)
		else:
			Hourglass.add_sand(DB.balance.s_to_ticks(sand_s), src)
	return {"blood": blood, "sand_s": sand_s}
