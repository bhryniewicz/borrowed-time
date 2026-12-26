# Automat bitewny (24.12.2026; tylko petla pietra). Dziala w kazdej fali i hordzie (phase.battle_reel_every_wave,
# PhaseSystem.reel_battle), poza walka automat jest zwykly; zmiana = reel_mode_changed. Akcja battle_pull placi
# (battle_reels.pay: currency – slownik battle_reels.cost, charges – 1 ladunek, both), losuje siatke wagami
# battle_reels.symbols (strumien Rng battle_reels) i odpala zaklecia wg battle_reels.mode:
#  - collect (domyslny): wszystkie symbole siatki wpadaja do komor (meters, jedna na zaklecie); komora, ktora zbierze
#    spells.<id>.charge_need, rzuca zaklecie sama i traci prog (nadwyzka zostaje). Kolejnosc: lista symbols.
#    meters_persist: floor = komory do konca pietra, battle = zeruja sie po kazdej walce;
#  - lines: linia 3× symbol = zaklecie (linie te same co w zwyklym automacie, reels.lines, bez wilda).
# n progow albo n linii tego samego zaklecia w jednym kreceniu = jedno rzucenie n razy mocniejsze (na czas: dluzsze
# o n; natychmiastowe: n razy). Zaklecia to dane battle_reels.spells{id: {effect}} wykonywane przez EffectSystem
# (zrodlo spell:<id>); wzmacniaja Maszyny, nie zastepuja ich. Koniec trybu battle zdejmuje trwajace zaklecia.
# Stawka (battle_reels.stakes, tylko collect i platnosc waluta; akcja battle_set_stake {level}, darmowa): cost_mult ×
# koszt, gain_mult × symbole wpadajace do komor (ulamki zostaja w komorze), overload = komora, ktora w tym kreceniu
# przekroczy prog, rzuca o battle_reels.overload_count razy mocniej.
# Deszcz monet (blood_rain) wg reels.rain_mode: bounty = premia za zabite stwory do konca fali (KillBounty; n razy
# mocniej = wyzszy mnoznik), convert = zamiana pol zwyklego automatu po walce (ReelCoinRain; n razy wiecej krecen).
# Czyszczenie ogolne (cleanup): zielony dym na sali (hall_smoke.gd) rani w czasie i spowalnia.
# Ladunki (charges, both): komplet przy wejsciu w tryb battle, potem +1 co charge_every_s (stoi w pauzie).
# W trybie battle pull_lever i moc klasy sa wylaczone (battle_mode). Zdarzenia: battle_reels_spun, spell_cast.
class_name BattleReelSystem
extends RefCounted

const HallSmoke := preload("res://scripts/systems/hall_smoke.gd")
const STREAM: StringName = &"battle_reels"
const KIND: StringName = &"battle"
const ACTION_PULL: StringName = &"battle_pull"
const ACTION_STAKE: StringName = &"battle_set_stake"
const WHY_BATTLE_MODE: StringName = &"battle_mode"
const WHY_NO_CHARGE: StringName = &"no_charge"
const REEL_BATTLE: StringName = &"battle"
const REEL_CALM: StringName = &"calm"
const MODE_COLLECT := "collect"
const MODE_LINES := "lines"
const PAY_CURRENCY := "currency"
const PAY_CHARGES := "charges"
const PAY_BOTH := "both"
const PERSIST_FLOOR := "floor"
const PERSIST_BATTLE := "battle"
## Zrodlo zaklecia (spell_cast.source): komora albo linia.
const FROM_METER := "meter"
const FROM_LINE := "line"
## Waluty, ktorymi wolno placic (battle_reels.cost), i powod currency_changed.
const CURRENCIES: Array[String] = ["blood", "souls", "scrap"]
const SOURCE_PULL: StringName = &"battle_pull"
const SOURCE_PREFIX := "spell:"
## Stawka, gdy stawki nie dzialaja (linie, ladunki).
const FLAT_STAKE := {"cost_mult": 1, "gain_mult": 1, "overload": false}

## Poziom stawki (od 1; pozycja w battle_reels.stakes + 1).
var stake: int = 1
var charges: int = 0
## Do nastepnego ladunku (0 = komplet).
var charge_left_ticks: int = 0
## Komory: id zaklecia -> zebrane symbole, moze byc ulamek (tryb collect; brak klucza = 0).
var meters: Dictionary = {}
## Ostatnie krecenie: siatka (id symboli wierszami), linie (indeksy reels.lines), zaklecia [{id, count, lines}]
## i symbole dolozone do komor {id zaklecia: ile}.
var grid: Array[String] = []
var last_lines: Array[int] = []
var last_spells: Array = []
var last_gained: Dictionary = {}
## Krecenia w tym zyciu.
var spins: int = 0
var in_battle: bool = false
## Premia za zabite stwory (efekt kill_bounty; snapshot battle_reels.bounty).
var bounty: KillBounty = KillBounty.new()
## Dym na sali (efekt enemies_smoke_timed; snapshot battle_reels.smoke).
var smoke: HallSmoke = HallSmoke.new()


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


func tick(_ticks: int = 1) -> void:
	sync()
	smoke.tick()
	if not in_battle or charges >= charges_max():
		return
	charge_left_ticks -= 1
	if charge_left_ticks <= 0:
		charges += 1
		charge_left_ticks = _charge_ticks() if charges < charges_max() else 0


# --- odczyt ----------------------------------------------------------------------------------------------------

static func enabled() -> bool:
	return Run.phase != null and bool(_cfg("enabled", false))


## Automat bitewny zastepuje teraz zwykly.
static func active() -> bool:
	return enabled() and Run.phase.reel_battle()


## Tryb automatu dla UI (snapshot phase.reel_mode).
static func reel_mode() -> StringName:
	return REEL_BATTLE if active() else REEL_CALM


static func collects() -> bool:
	return str(_cfg("mode", MODE_COLLECT)) == MODE_COLLECT


## Pojemnosc ladunkow; 0, gdy krecenie placi sama waluta.
static func charges_max() -> int:
	return 0 if _pay() == PAY_CURRENCY else int(_cfg("charges_max", 0))


## Stawki dzialaja (komory i platnosc waluta).
static func has_stakes() -> bool:
	return collects() and _pay() != PAY_CHARGES


static func stake_def(level: int) -> Dictionary:
	var list: Array = _cfg("stakes", [])
	return list[clampi(level, 1, list.size()) - 1] if has_stakes() and not list.is_empty() else FLAT_STAKE


## Koszt krecenia na danym poziomie stawki {waluta: ile}; {} przy samych ladunkach.
static func cost(level: int) -> Dictionary:
	var out := {}
	if _pay() != PAY_CHARGES:
		var c: Dictionary = _cfg("cost", {})
		for k: String in c:
			out[k] = roundi(int(c[k]) * float(stake_def(level)["cost_mult"]))
	return out


static func stakes_json() -> Array:
	if not has_stakes():
		return []
	return range(1, (_cfg("stakes", []) as Array).size() + 1).map(func(level: int) -> Dictionary:
		var d := stake_def(level)
		return {"level": level, "cost": cost(level), "gain_mult": float(d["gain_mult"]),
			"overload": bool(d["overload"])})


static func charge_need(id: String) -> int:
	return maxi(1, int(_cfg("spells.%s.charge_need" % id, 1)))


## Zaklecia, ktore moga wypasc – kolejnosc komor i rzucania.
static func meter_ids() -> Array[String]:
	var out: Array[String] = []
	for sym in symbol_ids():
		var id := _spell_of(sym)
		if id != "" and not out.has(id):
			out.append(id)
	return out


func meters_json() -> Array:
	if not collects():
		return []
	return meter_ids().map(func(id: String) -> Dictionary:
		return {"id": id, "have": _whole(meters.get(id, 0)), "need": charge_need(id)})


## Symbole, ktore moga wypasc (waga > 0), w kolejnosci z danych.
static func symbol_ids() -> Array[String]:
	var out: Array[String] = []
	for s: Dictionary in _cfg("symbols", []):
		if float(s.get("weight", 0.0)) > 0.0:
			out.append(str(s["id"]))
	return out


## Zaklecia siatki: [{id, count (ile linii), lines}] w kolejnosci pierwszej linii.
static func spells_for(g: Array) -> Array:
	var by_id := {}
	var lines := ReelSystem.line_defs()
	for i in lines.size():
		var sym := _line_sym(g, lines[i])
		var id := _spell_of(sym)
		if id == "":
			continue
		if not by_id.has(id):
			by_id[id] = {"id": id, "count": 0, "lines": []}
		by_id[id]["count"] += 1
		(by_id[id]["lines"] as Array).append(i)
	return by_id.values()


## Efekt zaklecia: spells.<id>.effect_<reels.rain_mode>, gdy taki wpis jest, inaczej spells.<id>.effect.
static func spell_effect(id: String) -> Dictionary:
	var spec: Dictionary = (_cfg("spells", {}) as Dictionary).get(id, {})
	return spec.get("effect_" + ReelCoinRain.mode(), spec.get("effect", {}))


## Pozostaly czas dzialania zaklecia (0 = nie trwa) – z modow i boostow EffectSystem o jego zrodle
## albo z dymu.
static func spell_left_s(id: String) -> float:
	var until := 0
	for list: Array in [Run.effects.layer.mods, Run.effects.machine_boosts]:
		for m: Dictionary in list:
			if m["source"] == _source(id):
				until = maxi(until, int(m["until_tick"]))
	return DB.balance.ticks_to_s(maxi(Run.battle.smoke.left_of(_source(id)), until - Run.life_time_ticks))


func actions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not enabled():
		return out
	var why: StringName = &""
	if not active():
		why = PhaseSystem.WHY_WRONG_PHASE
	else:
		why = _pay_block()
	out.append({"id": ACTION_PULL, "kind": KIND, "params": {}, "cost": cost(stake), "enabled": why == &"",
		"why_disabled": why, "label_key": "ACTION_BATTLE_PULL"})
	for s: Dictionary in stakes_json():
		var chosen: StringName = GameAPI.WHY_CHOSEN if int(s["level"]) == stake else &""
		var block := PhaseSystem.WHY_WRONG_PHASE if not active() else chosen
		out.append({"id": ACTION_STAKE, "kind": KIND, "params": {"level": s["level"]}, "cost": {},
			"enabled": block == &"", "why_disabled": block, "label_key": "ACTION_BATTLE_SET_STAKE", "preview": s})
	return out


func to_json() -> Dictionary:
	if not enabled():
		return {"enabled": false}
	var running: Array = []
	for id: String in _cfg("spells", {}):
		var left := spell_left_s(id)
		if left > 0.0:
			running.append({"id": id, "left_s": left})
	return {
		"enabled": true, "mode": str(_cfg("mode", MODE_COLLECT)), "pay": _pay(), "cost": cost(stake),
		"stake": stake, "stakes": stakes_json(),
		"meters": meters_json(), "grid": grid.duplicate(), "charges": charges, "charges_max": charges_max(),
		"next_charge_s": DB.balance.ticks_to_s(charge_left_ticks), "symbols": symbol_ids(), "spins": spins,
		"last": _last_json(), "active": running, "spell_pause_s": _pauses_json(),
		"bounty": bounty.to_json(), "smoke": smoke.to_json(),
	}


# --- krecenie --------------------------------------------------------------------------------------------------

## Wejscie w tryb battle: komplet ladunkow; wyjscie: koniec trwajacych zaklec (i komor przy meters_persist battle).
## Wola PhaseSystem przy zmianie fazy.
func sync() -> void:
	if in_battle == active():
		return
	in_battle = not in_battle
	charge_left_ticks = 0
	charges = charges_max() if in_battle else 0
	if not in_battle:
		Run.effects.remove_all(SOURCE_PREFIX)
		bounty.stop()
		smoke.stop()
		if str(_cfg("meters_persist", PERSIST_FLOOR)) == PERSIST_BATTLE:
			meters = {}
	EventBus.emit(&"reel_mode_changed", {"mode": String(reel_mode()),
		"prev": String(REEL_CALM if in_battle else REEL_BATTLE), "phase": String(Run.phase.phase),
		"depth": Run.phase.depth, "wave": Run.phase.wave_idx + 1})


## PhaseSystem: nowe pietro zaczyna z pustymi komorami.
func enter_floor() -> void:
	meters = {}


## Akcje battle_pull i battle_set_stake (GameAPI.decide sprawdzil enabled).
func decide(id: StringName, params: Dictionary) -> Dictionary:
	if id == ACTION_PULL:
		return pull()
	var prev := stake
	stake = int(params["level"])
	EventBus.emit(&"battle_stake_changed", {"level": stake, "prev": prev, "cost": cost(stake)})
	return {"level": stake}


## Akcja battle_pull (GameAPI.decide sprawdzil zaplate i tryb).
func pull() -> Dictionary:
	var price := cost(stake)
	for k: String in price:
		Run.spend(StringName(k), int(price[k]), SOURCE_PULL)
	if charges_max() > 0:
		charges -= 1
		if charge_left_ticks <= 0:
			charge_left_ticks = _charge_ticks()
	spins += 1
	var ids: Array = []
	var weights: Array = []
	for s: Dictionary in _cfg("symbols", []):
		ids.append(str(s["id"]))
		weights.append(float(s.get("weight", 0.0)))
	grid = []
	for _i in ReelSystem.cols() * ReelSystem.rows():
		grid.append(str(Rng.pick_weighted(STREAM, ids, weights)))
	last_gained = {}
	last_spells = _collect() if collects() else spells_for(grid)
	last_lines = []
	for s: Dictionary in last_spells:
		last_lines.append_array(s["lines"])
	last_lines.sort()
	var payload := {"grid": grid.duplicate(), "charges": charges, "mode": str(_cfg("mode", MODE_COLLECT)),
		"stake": stake, "pay": _pay(), "cost": price, "meters": meters_json()}.merged(_last_json())
	EventBus.emit(&"battle_reels_spun", payload)
	for s: Dictionary in last_spells:
		_cast(str(s["id"]), int(s["count"]), bool(s.get("overload", false)))
	return payload


## Tryb collect: siatka × gain_mult stawki do komor, pelne komory oddaja prog -> zaklecia
## [{id, count (ile progow + przeladowanie), lines [], overload}].
func _collect() -> Array:
	var out: Array = []
	var bet := stake_def(stake)
	var extra := int(_cfg("overload_count", 0)) if bool(bet["overload"]) else 0
	for id in meter_ids():
		var hits := grid.filter(func(sym: String) -> bool: return _spell_of(sym) == id).size()
		var have := float(meters.get(id, 0)) + hits * float(bet["gain_mult"])
		last_gained[id] = _whole(have) - _whole(meters.get(id, 0))
		var need := charge_need(id)
		var fills := floori(have / need + ResolveSystem.EPS)
		meters[id] = maxf(0.0, have - fills * need)
		if fills > 0:
			out.append({"id": id, "count": fills + extra, "lines": [], "overload": extra > 0})
	return out


## applied false = zaklecie nie mialo na czym dzialac (np. Piorun bez pracujacej Maszyny).
func _cast(id: String, count: int, overload: bool = false) -> void:
	var effect := EffectSystem.resolve_numbers(spell_effect(id))
	var applied := false
	var type := StringName(str(effect["type"]))
	var rains := type == ReelCoinRain.EFFECT
	if rains:
		effect["spins"] = int(effect["spins"]) * count
		applied = Run.effects.apply_effect(effect, _source(id))
	elif type == KillBounty.EFFECT:
		effect["count"] = count
		applied = Run.effects.apply_effect(effect, _source(id))
	elif effect.has("duration_s"):
		effect["duration_s"] = maxf(float(effect["duration_s"]) * count, spell_left_s(id))
		applied = Run.effects.apply_effect(effect, _source(id))
	else:
		for i in count:
			if i > 0:
				Run.phase.refill()  # Maszyny biora nastepnych, zanim zaklecie uderzy drugi raz
			applied = Run.effects.apply_effect(effect, _source(id)) or applied
	EventBus.emit(&"spell_cast", {"id": id, "count": count, "overload": overload, "applied": applied,
		"duration_s": spell_left_s(id), "spins": Run.reels.rain.spins_left if rains else 0,
		"mult": bounty.mult if type == KillBounty.EFFECT else 0.0,
		"source": FROM_METER if collects() else FROM_LINE, "depth": Run.phase.depth, "wave": Run.phase.wave_idx + 1})


# --- pomocnicze ------------------------------------------------------------------------------------------------

static func _cfg(key: String, default: Variant) -> Variant:
	return DB.balance.get_value("battle_reels.%s" % key, default)


## Pelne symbole w komorze (ulamek z gain_mult czeka na nastepne krecenie).
static func _whole(v: float) -> int:
	return floori(v + ResolveSystem.EPS)


static func _pay() -> String:
	return str(_cfg("pay", PAY_CURRENCY))


## "" = stac na krecenie; inaczej no_charge / no_currency.
func _pay_block() -> StringName:
	if _pay() != PAY_CURRENCY and charges <= 0:
		return WHY_NO_CHARGE
	var price := cost(stake)
	for k: String in price:
		if Run.currency_value(StringName(k)) < int(price[k]):
			return CounterSystem.WHY_NO_CURRENCY
	return &""


## {id zaklecia: s} – ile UI ma zatrzymac gre na animacje zaklecia (spells.<id>.pause_s; logika sama nie pauzuje).
static func _pauses_json() -> Dictionary:
	var out := {}
	var spells: Dictionary = _cfg("spells", {})
	for id: String in spells:
		if (spells[id] as Dictionary).has("pause_s"):
			out[id] = float(spells[id]["pause_s"])
	return out


## Ostatnie krecenie (snapshot last i zdarzenie battle_reels_spun).
func _last_json() -> Dictionary:
	return {"lines": last_lines.duplicate(), "spells": last_spells.duplicate(true), "gained": last_gained.duplicate(),
		"fired": last_spells.map(func(s: Dictionary) -> String: return str(s["id"]))}


static func _charge_ticks() -> int:
	return maxi(1, DB.balance.s_to_ticks(float(_cfg("charge_every_s", 0.0))))


static func _source(id: String) -> StringName:
	return StringName(SOURCE_PREFIX + id)


## Symbol wypelniajacy cala linie ("" = nietrafiona).
static func _line_sym(g: Array, cells: Array) -> String:
	var sym := ""
	for c: int in cells:
		if c >= g.size() or (sym != "" and g[c] != sym):
			return ""
		sym = g[c]
	return sym


static func _spell_of(sym: String) -> String:
	for s: Dictionary in _cfg("symbols", []):
		if str(s["id"]) == sym:
			return str(s.get("spell", ""))
	return ""


## Bledy battle_reels.* (DB.validate).
static func validate() -> Array[String]:
	var out: Array[String] = []
	var spells: Dictionary = _cfg("spells", {})
	for rule: Array in [["mode", [MODE_COLLECT, MODE_LINES]], ["pay", [PAY_CURRENCY, PAY_CHARGES, PAY_BOTH]],
			["meters_persist", [PERSIST_FLOOR, PERSIST_BATTLE]]]:
		if not (rule[1] as Array).has(str(_cfg(rule[0], ""))):
			out.append("balance.json battle_reels.%s: dozwolone %s" % [rule[0], ", ".join(rule[1])])
	var price: Dictionary = _cfg("cost", {})
	for k: String in price:
		if not CURRENCIES.has(k) or int(price[k]) < 0:
			out.append("balance.json battle_reels.cost: '%s' – znana waluta i kwota >= 0" % k)
	if int(_cfg("charges_max", 0)) < 1 or float(_cfg("charge_every_s", 0.0)) <= 0.0:
		out.append("balance.json battle_reels: charges_max >= 1 i charge_every_s > 0")
	var stakes: Array = _cfg("stakes", [])
	if stakes.is_empty() or int(_cfg("overload_count", 0)) < 0:
		out.append("balance.json battle_reels: stakes – co najmniej jeden poziom, overload_count >= 0")
	for d: Dictionary in stakes:
		if float(d.get("cost_mult", 0.0)) <= 0.0 or float(d.get("gain_mult", 0.0)) <= 0.0 or not d.has("overload"):
			out.append("balance.json battle_reels.stakes: cost_mult > 0, gain_mult > 0 i overload")
	var total := 0.0
	for s: Dictionary in _cfg("symbols", []):
		total += float(s.get("weight", 0.0))
		if str(s.get("id", "")) == "" or not spells.has(str(s.get("spell", ""))):
			out.append("balance.json battle_reels.symbols: symbol '%s' bez id albo znanego spell" % s.get("id", ""))
	if total <= 0.0:
		out.append("balance.json battle_reels.symbols: suma wag musi byc > 0")
	for id: String in spells:
		if int((spells[id] as Dictionary).get("charge_need", 0)) < 1:
			out.append("balance.json battle_reels.spells.%s: charge_need musi byc >= 1" % id)
		var effects := [(spells[id] as Dictionary).get("effect", {}), spell_effect(id)]
		for effect: Dictionary in effects:
			var type := StringName(str(effect.get("type", "")))
			if not EffectSystem.is_implemented(type):
				out.append("balance.json battle_reels.spells.%s: efekt nie jest implemented" % id)
			if type == ReelCoinRain.EFFECT:
				for msg in ReelCoinRain.validate(effect):
					out.append("balance.json battle_reels.spells.%s: %s" % [id, msg])
			elif type == KillBounty.EFFECT:
				for msg in KillBounty.validate(effect):
					out.append("balance.json battle_reels.spells.%s: %s" % [id, msg])
			elif type == HallSmoke.EFFECT:
				for msg in HallSmoke.validate(effect):
					out.append("balance.json battle_reels.spells.%s: %s" % [id, msg])
	if not ReelCoinRain.MODES.has(ReelCoinRain.mode()):
		out.append("balance.json reels.rain_mode: dozwolone %s" % ", ".join(ReelCoinRain.MODES))
	return out
