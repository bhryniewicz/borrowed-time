# Automat bitewny (24.12.2026; tylko petla pietra). Dziala w kazdej fali i hordzie (phase.battle_reel_every_wave,
# PhaseSystem.reel_battle), poza walka automat jest zwykly; zmiana = reel_mode_changed. Akcja battle_pull placi
# (battle_reels.pay: currency – paliwo wg battle_reels.fuel: Dusze albo cost, battle_fuel.gd; charges – ladunek, both),
# losuje siatke wagami battle_reels.symbols (strumien Rng battle_reels) i odpala zaklecia wg battle_reels.mode:
#  - collect (domyslny): wszystkie symbole siatki wpadaja do komor (meters, jedna na zaklecie); komora, ktora zbierze
#    spells.<id>.charge_need, rzuca zaklecie sama i jest pusta. Kolejnosc: lista symbols.
#    meters_persist: floor = komory do konca pietra, battle = zeruja sie po kazdej walce;
#  - lines: linia 3× symbol = zaklecie (linie te same co w zwyklym automacie, reels.lines, bez wilda).
# Magazyn (autor 29.12.2026): komora trzyma najwyzej storage.max_charges ladunkow (stat battle_spell_charges_max,
# bazowo 1 = bez ×2 i bez przeladowania), a symbole ponad prog przepadaja (storage.overflow true = zostaja w komorze).
# n ladunkow (do limitu) albo n linii tego samego zaklecia w jednym kreceniu = jedno rzucenie n razy mocniejsze
# (na czas: dluzsze o n; natychmiastowe: n razy). Sloty zaklec (8, ostatni zablokowany): battle_slots.gd.
# Zaklecia to dane battle_reels.spells{id: {effect}} wykonywane przez EffectSystem (zrodlo spell:<id>);
# wzmacniaja Maszyny, nie zastepuja ich. Koniec trybu battle zdejmuje trwajace zaklecia.
# Zaklecia do odblokowania (battle_reels.unlock): pool = nie wypadaja, dopoki nie ma ich w active; tyle samo wolnych
# slotow (slots.open) musi na nie czekac. Wyscig szczurow: hall_brawl.gd, Wspolna wina: shared_blame.gd, Burza mozgow:
# trap_abilities/field.gd precharge, Bomba zegarowa: hall_bomb.gd.
# Stawka (battle_reels.stakes, tylko collect i platnosc waluta; akcja battle_set_stake {level}, darmowa): cost_mult ×
# koszt, gain_mult × symbole wpadajace do komor (ulamki zostaja w komorze), overload = komora, ktora w tym kreceniu
# przekroczy prog, rzuca o battle_reels.overload_count razy mocniej (tylko przy limicie ladunkow > 1).
# Deszcz monet (blood_rain) wg reels.rain_mode: bounty = premia za zabite stwory do konca fali (KillBounty; n razy
# mocniej = wyzszy mnoznik), convert = zamiana pol zwyklego automatu po walce (ReelCoinRain; n razy wiecej krecen).
# Czyszczenie ogolne (cleanup): zielony dym na sali (hall_smoke.gd) rani w czasie i spowalnia.
# Ladunki (charges, both): komplet przy wejsciu w tryb battle, potem +1 co charge_every_s (stoi w pauzie).
# Kto rzuca (autor 27.12.2026): pelna komora rzuca sama; z obiema czesciami wyzwalacza czeka gotowa, az gracz ja kliknie
# (akcja battle_cast {spell}) – battle_trigger.gd. Po ostatniej walce pietra (boss) i na nowym pietrze komory sa puste.
# Zepsuty beben (ReelSystem.dud_next, event broken_drum): krecenie placi, ale nie laduje komor i nie rzuca zaklec.
# W trybie battle pull_lever i moc klasy sa wylaczone (battle_mode). Zdarzenia: battle_reels_spun, spell_cast.
class_name BattleReelSystem
extends RefCounted

const HallSmoke := preload("res://scripts/systems/hall_smoke.gd")
const BattleTrigger := preload("res://scripts/systems/battle_trigger.gd")
const BattleFuel := preload("res://scripts/systems/battle_fuel.gd")
const BattleSlots := preload("res://scripts/systems/battle_slots.gd")
const HallBrawl := preload("res://scripts/systems/hall_brawl.gd")
const SharedBlame := preload("res://scripts/systems/shared_blame.gd")
const HallBomb := preload("res://scripts/systems/hall_bomb.gd")
const EFFECT_PRECHARGE: StringName = &"trap_abilities_charge"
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
## Najwiecej ladunkow jednej komory (baza: battle_reels.storage.max_charges).
const STAT_CHARGES: StringName = &"battle_spell_charges_max"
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
## Bojka na sali i wspolna wina (snapshot battle_reels.brawl, battle_reels.blame).
var brawl: HallBrawl = HallBrawl.new()
var blame: SharedBlame = SharedBlame.new()
## Tykajace bomby (snapshot battle_reels.bomb).
var bomb: HallBomb = HallBomb.new()
## Tryb wyzwalania (snapshot battle_reels.trigger) i gotowe komory (meters[].ready).
var trigger: BattleTrigger = BattleTrigger.new()
## Otwarte sloty zaklec przy ostatnim battle_slots_changed (0 = jeszcze nie bylo).
var slots_known: int = 0


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


func tick(_ticks: int = 1) -> void:
	sync()
	sync_trigger()
	sync_slots()
	smoke.tick()
	brawl.tick()
	blame.tick()
	bomb.tick()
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


## Przeladowanie dziala tylko, gdy komora miesci wiecej niz jeden ladunek.
static func stake_def(level: int) -> Dictionary:
	var list: Array = _cfg("stakes", [])
	if not has_stakes() or list.is_empty():
		return FLAT_STAKE
	var d: Dictionary = (list[clampi(level, 1, list.size()) - 1] as Dictionary).duplicate()
	d["overload"] = bool(d["overload"]) and max_charges() > 1
	return d


## Ile ladunkow miesci komora = najwieksza sila jednego rzutu.
static func max_charges() -> int:
	return maxi(1, roundi(Run.effects.stat(STAT_CHARGES))) if Run.effects != null else 1


## Symbole ponad prog zostaja w komorze (false = przepadaja).
static func keeps_overflow() -> bool:
	return bool(_cfg("storage.overflow", false))


## Koszt krecenia na danym poziomie stawki {waluta: ile}; {} przy samych ladunkach.
static func cost(level: int) -> Dictionary:
	var out := {}
	if _pay() != PAY_CHARGES:
		var c := BattleFuel.base_cost()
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


## [{id, have, need, ready}]; gotowa komora ma have = need.
func meters_json() -> Array:
	if not collects():
		return []
	return meter_ids().map(func(id: String) -> Dictionary:
		var full := trigger.is_ready(id)
		return {"id": id, "have": charge_need(id) if full else _whole(meters.get(id, 0)), "need": charge_need(id),
			"ready": full})


## Zaklecie z puli do odblokowania, ktorego jeszcze nie wlaczono (battle_reels.unlock).
static func is_locked(id: String) -> bool:
	return (_cfg("unlock.pool", []) as Array).has(id) and not (_cfg("unlock.active", []) as Array).has(id)


## battle_reels.symbols z waga 0 przy zakleciach czekajacych na odblokowanie.
static func symbols() -> Array:
	return (_cfg("symbols", []) as Array).map(func(s: Dictionary) -> Dictionary:
		return s.merged({"weight": 0}, true) if is_locked(str(s.get("spell", ""))) else s)


## Symbole, ktore moga wypasc (waga > 0), w kolejnosci z danych.
static func symbol_ids() -> Array[String]:
	var out: Array[String] = []
	for s: Dictionary in symbols():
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


## Opis zaklecia z liczbami z danych ("" = zaklecie bez opisu).
static func spell_desc(id: String) -> String:
	var spec: Dictionary = (_cfg("spells", {}) as Dictionary).get(id, {})
	return TextFmt.text(spec) if spec.has("desc_key") else ""


## Pozostaly czas dzialania zaklecia (0 = nie trwa) – z modow i boostow EffectSystem o jego zrodle
## albo z dymu, bojki, wspolnej winy i lontu bomby.
static func spell_left_s(id: String) -> float:
	var until := 0
	for list: Array in [Run.effects.layer.mods, Run.effects.machine_boosts]:
		for m: Dictionary in list:
			if m["source"] == _source(id):
				until = maxi(until, int(m["until_tick"]))
	var hall := 0
	for o: RefCounted in [Run.battle.smoke, Run.battle.brawl, Run.battle.blame, Run.battle.bomb]:
		hall = maxi(hall, int(o.call(&"left_of", _source(id))))
	return DB.balance.ticks_to_s(maxi(hall, until - Run.life_time_ticks))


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
	if BattleTrigger.manual():
		for id in meter_ids():
			out.append(_cast_action(id))
	for s: Dictionary in stakes_json():
		var chosen: StringName = GameAPI.WHY_CHOSEN if int(s["level"]) == stake else &""
		var block := PhaseSystem.WHY_WRONG_PHASE if not active() else chosen
		out.append({"id": ACTION_STAKE, "kind": KIND, "params": {"level": s["level"]}, "cost": {},
			"enabled": block == &"", "why_disabled": block, "label_key": "ACTION_BATTLE_SET_STAKE", "preview": s})
	return out


## Akcja battle_cast jednej komory; preview = sila rzutu ({} przed zapelnieniem).
func _cast_action(id: String) -> Dictionary:
	var why: StringName = &"" if trigger.is_ready(id) else BattleTrigger.WHY_NOT_READY
	if not active():
		why = PhaseSystem.WHY_WRONG_PHASE
	return {"id": BattleTrigger.ACTION, "kind": KIND, "params": {"spell": id}, "cost": {}, "enabled": why == &"",
		"why_disabled": why, "label_key": "ACTION_BATTLE_CAST",
		"preview": (trigger.ready.get(id, {}) as Dictionary).duplicate()}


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
		"fuel": BattleFuel.to_json(cost(stake), cost(1)), "stake": stake, "stakes": stakes_json(),
		"meters": meters_json(), "slots": BattleSlots.to_json() if collects() else [],
		"spell_charges_max": max_charges(), "grid": grid.duplicate(), "charges": charges, "charges_max": charges_max(),
		"next_charge_s": DB.balance.ticks_to_s(charge_left_ticks), "symbols": symbol_ids(), "spins": spins,
		"last": _last_json(), "active": running, "spell_pause_s": _pauses_json(),
		"bounty": bounty.to_json(), "smoke": smoke.to_json(),
		"brawl": brawl.to_json(), "blame": blame.to_json(), "bomb": bomb.to_json(),
		"trigger": trigger.to_json(), "dud_next": Run.reels.dud_next,
	}


# --- krecenie --------------------------------------------------------------------------------------------------

## Wejscie w tryb battle: komplet ladunkow; wyjscie: koniec trwajacych zaklec (i komor po ostatniej walce pietra albo
## przy meters_persist battle).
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
		brawl.stop()
		blame.stop()
		bomb.stop()
		if str(_cfg("meters_persist", PERSIST_FLOOR)) == PERSIST_BATTLE or Run.phase.is_last_entry():
			reset_meters()
	EventBus.emit(&"reel_mode_changed", {"mode": String(reel_mode()),
		"prev": String(REEL_CALM if in_battle else REEL_BATTLE), "phase": String(Run.phase.phase),
		"depth": Run.phase.depth, "wave": Run.phase.wave_idx + 1})


## PhaseSystem: nowe pietro zaczyna z pustymi komorami.
func enter_floor() -> void:
	reset_meters()


## Ladunki i gotowe zaklecia znikaja.
func reset_meters() -> void:
	meters = {}
	trigger.ready = {}


## Zmiana czesci wyzwalacza (EffectSystem, tick): zdarzenie, a po powrocie do auto w walce gotowe komory leca od razu.
func sync_trigger() -> void:
	if trigger.announce() and active():
		_cast_all(trigger.take(meter_ids()), BattleTrigger.BY_AUTO)


## Zmiana liczby otwartych slotow (EffectSystem, tick).
func sync_slots() -> void:
	var now := BattleSlots.open_count()
	if now == slots_known:
		return
	var prev := slots_known
	slots_known = now
	if prev > 0:
		EventBus.emit(&"battle_slots_changed", {"open": now, "prev": prev, "total": BattleSlots.total()})


## Zycie z zapisu sprzed limitu ladunkow moze miec mocniejszy gotowy rzut.
func after_load() -> void:
	trigger.limit(max_charges())


## Akcja battle_cast: jedna gotowa komora.
func cast_ready(id: String) -> Dictionary:
	var ids: Array[String] = [id]
	var list := trigger.take(ids)
	_cast_all(list, BattleTrigger.BY_MANUAL)
	return {"spell": id, "count": int(list[0]["count"]), "overload": bool(list[0]["overload"])}


## Akcje battle_pull, battle_cast i battle_set_stake (GameAPI.decide sprawdzil enabled).
func decide(id: StringName, params: Dictionary) -> Dictionary:
	if id == ACTION_PULL:
		return pull()
	if id == BattleTrigger.ACTION:
		return cast_ready(str(params["spell"]))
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
	for s: Dictionary in symbols():
		ids.append(str(s["id"]))
		weights.append(float(s.get("weight", 0.0)))
	grid = []
	for _i in ReelSystem.cols() * ReelSystem.rows():
		grid.append(str(Rng.pick_weighted(STREAM, ids, weights)))
	last_gained = {}
	last_spells = []
	var dud := Run.reels.take_dud()
	if not dud:
		if not BattleTrigger.manual():
			last_spells = trigger.take(meter_ids())
		last_spells.append_array(_collect() if collects() else spells_for(grid))
	last_lines = []
	for s: Dictionary in last_spells:
		last_lines.append_array(s["lines"])
	last_lines.sort()
	var payload := {"grid": grid.duplicate(), "charges": charges, "mode": str(_cfg("mode", MODE_COLLECT)),
		"stake": stake, "pay": _pay(), "cost": price, "meters": meters_json(), "dud": dud,
		"fuel": BattleFuel.to_json(price, cost(1))}.merged(_last_json())
	EventBus.emit(&"battle_reels_spun", payload)
	Run.phase.ability.on_reels_spun(payload)
	_cast_all(last_spells, BattleTrigger.BY_AUTO)
	return payload


func _cast_all(list: Array, by: String) -> void:
	for s: Dictionary in list:
		_cast(str(s["id"]), int(s["count"]), bool(s.get("overload", false)), by)


## Tryb collect: siatka × gain_mult stawki do komor, pelne komory -> zaklecia do rzucenia od razu
## [{id, count (ile progow + przeladowanie, najwyzej max_charges), lines [], overload}]. Manual: zamiast tego komora
## staje sie gotowa, a gotowa nic juz nie zbiera. last_gained = symbole przyjete przez komore (bez przepadajacych).
func _collect() -> Array:
	var out: Array = []
	var bet := stake_def(stake)
	var extra := int(_cfg("overload_count", 0)) if bool(bet["overload"]) else 0
	for id in meter_ids():
		if trigger.is_ready(id):
			last_gained[id] = 0
			continue
		var hits := grid.filter(func(sym: String) -> bool: return _spell_of(sym) == id).size()
		var have := float(meters.get(id, 0)) + hits * float(bet["gain_mult"])
		var need := charge_need(id)
		var fills := floori(have / need + ResolveSystem.EPS)
		var kept := minf(have, need) if fills > 0 and not keeps_overflow() else have
		last_gained[id] = maxi(0, _whole(kept) - _whole(meters.get(id, 0)))
		meters[id] = maxf(0.0, kept - fills * need)
		if fills == 0:
			continue
		var count := mini(fills + extra, max_charges())
		if BattleTrigger.manual():
			trigger.hold(id, count, extra > 0)
		else:
			out.append({"id": id, "count": count, "lines": [], "overload": extra > 0})
	return out


## applied false = zaklecie nie mialo na czym dzialac (np. Piorun bez pracujacej Maszyny).
func _cast(id: String, count: int, overload: bool = false, by: String = BattleTrigger.BY_AUTO) -> void:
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
	var payload := {"id": id, "count": count, "overload": overload, "applied": applied,
		"duration_s": spell_left_s(id), "spins": Run.reels.rain.spins_left if rains else 0,
		"mult": bounty.mult if type == KillBounty.EFFECT else 0.0,
		"source": FROM_METER if collects() else FROM_LINE, "trigger": by,
		"depth": Run.phase.depth, "wave": Run.phase.wave_idx + 1}
	EventBus.emit(&"spell_cast", payload)
	Run.phase.ability.on_spell_cast(payload)


# --- pomocnicze ------------------------------------------------------------------------------------------------

static func _cfg(key: String, default: Variant) -> Variant:
	return DB.balance.get_value("battle_reels.%s" % key, default)


## Pelne symbole w komorze (ulamek z gain_mult czeka na nastepne krecenie).
static func _whole(v: float) -> int:
	return floori(v + ResolveSystem.EPS)


static func _pay() -> String:
	return str(_cfg("pay", PAY_CURRENCY))


## "" = stac na krecenie; inaczej no_charge / no_souls / no_currency.
func _pay_block() -> StringName:
	if _pay() != PAY_CURRENCY and charges <= 0:
		return WHY_NO_CHARGE
	return BattleFuel.block(cost(stake))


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


## Ikona zaklecia w data/assets.json: symbol bebna, ktory je laduje ("" = zaden).
static func spell_icon(id: String) -> String:
	for s: Dictionary in _cfg("symbols", []):
		if str(s.get("spell", "")) == id:
			return "reel_sym_%s" % s["id"]
	return ""


static func _spell_of(sym: String) -> String:
	for s: Dictionary in _cfg("symbols", []):
		if str(s["id"]) == sym:
			return str(s.get("spell", ""))
	return ""


static func _validate_unlock(spells: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var pool: Array = _cfg("unlock.pool", [])
	for id: String in pool:
		if not spells.has(id):
			out.append("balance.json battle_reels.unlock.pool: nieznane zaklecie '%s'" % id)
	for id: String in _cfg("unlock.active", []):
		if not pool.has(id):
			out.append("balance.json battle_reels.unlock.active: '%s' spoza pool" % id)
	return out


## Bledy battle_reels.* (DB.validate).
static func validate() -> Array[String]:
	var out: Array[String] = BattleTrigger.validate()
	out.append_array(BattleFuel.validate())
	out.append_array(BattleSlots.validate())
	if int(_cfg("storage.max_charges", 0)) < 1 or not _cfg("storage.overflow", null) is bool:
		out.append("balance.json battle_reels.storage: max_charges >= 1 i overflow true|false")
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
	out.append_array(_validate_unlock(spells))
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
			elif type == HallBrawl.EFFECT or type == SharedBlame.EFFECT:
				for msg in HallBrawl.validate(effect):
					out.append("balance.json battle_reels.spells.%s: %s" % [id, msg])
			elif type == HallBomb.EFFECT:
				for msg in HallBomb.validate(effect):
					out.append("balance.json battle_reels.spells.%s: %s" % [id, msg])
			elif type == EFFECT_PRECHARGE and (float(effect["value"]) <= 0.0 or float(effect["value"]) > 1.0):
				out.append("balance.json battle_reels.spells.%s: value od 0 do 1" % id)
			elif type == HallSmoke.EFFECT:
				for msg in HallSmoke.validate(effect):
					out.append("balance.json battle_reels.spells.%s: %s" % [id, msg])
	if not ReelCoinRain.MODES.has(ReelCoinRain.mode()):
		out.append("balance.json reels.rain_mode: dozwolone %s" % ", ".join(ReelCoinRain.MODES))
	return out
