# Automat bitewny (24.12.2026, FALA 2; dziala tylko w petli pietra – PhaseSystem, tryb battle). Akcja battle_pull:
# zdejmuje 1 ladunek (bez kosztu czasu), losuje siatke wagami battle_reels.symbols (strumien Rng battle_reels), linie –
# te same co w zwyklym automacie (reels.lines, bez wilda). Linia 3× symbol = zaklecie symbolu; n linii tego samego
# zaklecia w jednym kreceniu = jedno rzucenie n razy mocniejsze (na czas: dluzsze o n; natychmiastowe: n razy).
# Zaklecia to dane battle_reels.spells{id: {effect}} wykonywane przez EffectSystem (zrodlo spell:<id>); wzmacniaja
# Maszyny, nie zastepuja ich. Koniec trybu battle zdejmuje trwajace zaklecia.
# Ladunki: pelne przy wejsciu w tryb battle, potem +1 co charge_every_s do charges_max (stoi w pauzie).
# W trybie battle pull_lever i moc klasy sa wylaczone (battle_mode). Zdarzenia: battle_reels_spun, spell_cast.
class_name BattleReelSystem
extends RefCounted

const STREAM: StringName = &"battle_reels"
const KIND: StringName = &"battle"
const ACTION_PULL: StringName = &"battle_pull"
const WHY_BATTLE_MODE: StringName = &"battle_mode"
const WHY_NO_CHARGE: StringName = &"no_charge"
const SOURCE_PREFIX := "spell:"

var charges: int = 0
## Do nastepnego ladunku (0 = komplet).
var charge_left_ticks: int = 0
## Ostatnie krecenie: siatka (id symboli wierszami), linie (indeksy reels.lines), zaklecia [{id, count, lines}].
var grid: Array[String] = []
var last_lines: Array[int] = []
var last_spells: Array = []
## Krecenia w tym zyciu.
var spins: int = 0
var in_battle: bool = false


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


func tick(_ticks: int = 1) -> void:
	sync()
	if not in_battle or charges >= charges_max():
		return
	charge_left_ticks -= 1
	if charge_left_ticks <= 0:
		charges += 1
		charge_left_ticks = _charge_ticks() if charges < charges_max() else 0


# --- odczyt ----------------------------------------------------------------------------------------------------

static func enabled() -> bool:
	return PhaseSystem.on() and bool(_cfg("enabled", false))


## Automat bitewny zastepuje teraz zwykly.
static func active() -> bool:
	return enabled() and Run.phase.mode() == PhaseSystem.MODE_BATTLE


static func charges_max() -> int:
	return int(_cfg("charges_max", 0))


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


## Pozostaly czas dzialania zaklecia (0 = nie trwa) – z modow i boostow EffectSystem o jego zrodle.
static func spell_left_s(id: String) -> float:
	var until := 0
	for list: Array in [Run.effects.layer.mods, Run.effects.machine_boosts]:
		for m: Dictionary in list:
			if m["source"] == _source(id):
				until = maxi(until, int(m["until_tick"]))
	return DB.balance.ticks_to_s(maxi(0, until - Run.life_time_ticks))


func actions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not enabled():
		return out
	var why: StringName = &""
	if not active():
		why = PhaseSystem.WHY_WRONG_PHASE
	elif charges <= 0:
		why = WHY_NO_CHARGE
	out.append({"id": ACTION_PULL, "kind": KIND, "params": {}, "cost": {}, "enabled": why == &"",
		"why_disabled": why, "label_key": "ACTION_BATTLE_PULL"})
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
		"enabled": true, "grid": grid.duplicate(), "charges": charges, "charges_max": charges_max(),
		"next_charge_s": DB.balance.ticks_to_s(charge_left_ticks), "symbols": symbol_ids(), "spins": spins,
		"last": {"lines": last_lines.duplicate(), "spells": last_spells.duplicate(true)}, "active": running,
	}


# --- krecenie --------------------------------------------------------------------------------------------------

## Wejscie w tryb battle: komplet ladunkow; wyjscie: koniec trwajacych zaklec. Wola PhaseSystem przy zmianie fazy.
func sync() -> void:
	if in_battle == active():
		return
	in_battle = not in_battle
	charge_left_ticks = 0
	charges = charges_max() if in_battle else 0
	if not in_battle:
		Run.effects.remove_all(SOURCE_PREFIX)


## Akcja battle_pull (GameAPI.decide sprawdzil ladunek i tryb).
func pull() -> Dictionary:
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
	last_spells = spells_for(grid)
	last_lines = []
	for s: Dictionary in last_spells:
		last_lines.append_array(s["lines"])
	last_lines.sort()
	var payload := {"grid": grid.duplicate(), "lines": last_lines.duplicate(), "spells": last_spells.duplicate(true),
		"charges": charges}
	EventBus.emit(&"battle_reels_spun", payload)
	for s: Dictionary in last_spells:
		_cast(str(s["id"]), int(s["count"]))
	return payload


## applied false = zaklecie nie mialo na czym dzialac (np. Piorun bez pracujacej Maszyny).
func _cast(id: String, count: int) -> void:
	var effect := EffectSystem.resolve_numbers((_cfg("spells", {}) as Dictionary)[id]["effect"])
	var applied := false
	if effect.has("duration_s"):
		effect["duration_s"] = maxf(float(effect["duration_s"]) * count, spell_left_s(id))
		applied = Run.effects.apply_effect(effect, _source(id))
	else:
		for i in count:
			if i > 0:
				Run.phase.refill()  # Maszyny biora nastepnych, zanim zaklecie uderzy drugi raz
			applied = Run.effects.apply_effect(effect, _source(id)) or applied
	EventBus.emit(&"spell_cast", {"id": id, "count": count, "applied": applied, "duration_s": spell_left_s(id),
		"depth": Run.phase.depth, "wave": Run.phase.wave_idx + 1})


# --- pomocnicze ------------------------------------------------------------------------------------------------

static func _cfg(key: String, default: Variant) -> Variant:
	return DB.balance.get_value("battle_reels.%s" % key, default)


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
	if charges_max() < 1 or float(_cfg("charge_every_s", 0.0)) <= 0.0:
		out.append("balance.json battle_reels: charges_max >= 1 i charge_every_s > 0")
	var total := 0.0
	for s: Dictionary in _cfg("symbols", []):
		total += float(s.get("weight", 0.0))
		if str(s.get("id", "")) == "" or not spells.has(str(s.get("spell", ""))):
			out.append("balance.json battle_reels.symbols: symbol '%s' bez id albo znanego spell" % s.get("id", ""))
	if total <= 0.0:
		out.append("balance.json battle_reels.symbols: suma wag musi byc > 0")
	for id: String in spells:
		var effect: Dictionary = (spells[id] as Dictionary).get("effect", {})
		if not EffectSystem.is_implemented(StringName(str(effect.get("type", "")))):
			out.append("balance.json battle_reels.spells.%s: efekt nie jest implemented" % id)
	return out
