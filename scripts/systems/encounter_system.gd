# Spotkania na trasie pietra (autor 30.12.2026): trzy rodzaje przystanku bez walki, ktore stoja przed mala sala jak
# Sklep, a moga tez byc w pokoju „?” (RoomChoice, mystery.weights). Jedna faza PhaseSystem.ENCOUNTER, pole
# PhaseSystem.encounter; rodzaj = rodzaj wezla trasy:
#   crystal – Krysztalarz: kilka wymian „oddajesz X, dostajesz krysztal”, najwyzej jedna (encounters/crystal_trade.gd);
#   gift – ktos daje jedna rzecz za darmo (encounters/gift.gd);
#   wager – diabel stawia czesc jednej z walut gracza na rzut moneta (encounters/wager.gd).
# Tresc losuje sie przy wejsciu (strumien encounter; rzut zakladu: wager) i siedzi w zwyklych slownikach (`data`,
# `result`), wiec zapis w srodku spotkania niczego nie losuje od nowa. Zegar stoi (nakladka i pauza encounter).
# Wyjscie zawsze wolne, takze przed decyzja: leave_encounter = przejscie dalej na pasku trasy (PlayWait.ADVANCE).
# Nieodebrany dar wpada wtedy sam. Miejsca na pietrze: FloorGen._put_encounters. Liczby: phase.route.encounters.
extends RefCounted

const Route := preload("res://scripts/systems/floor_route.gd")
const CrystalTrade := preload("res://scripts/systems/encounters/crystal_trade.gd")
const Gift := preload("res://scripts/systems/encounters/gift.gd")
const Wager := preload("res://scripts/systems/encounters/wager.gd")
const PATH := Route.ENCOUNTER_PATH
const STREAM := Route.ENCOUNTER_STREAM
const KIND: StringName = &"encounter"
const ACTION_LEAVE: StringName = &"leave_encounter"
const FROM_ROUTE := "route"
const FROM_MYSTERY := "mystery"
## Rodzaj -> czesc z draw() ({} = nie ma czego zaproponowac), actions(data), decide(data, params) i ACTION.
const PARTS := {Route.CRYSTAL: CrystalTrade, Route.GIFT: Gift, Route.WAGER: Wager}

## Rodzaj trwajacego spotkania ("" = zadne).
var kind: String = ""
var source: String = ""
## Wylosowana tresc (snapshot run.phase.encounter.data).
var data: Dictionary = {}
## Co sie stalo po decyzji gracza; {} = jeszcze nic.
var result: Dictionary = {}


static func _value(key: String, default: Variant = 0) -> Variant:
	return DB.balance.get_value(PATH + key, default)


## Czy to spotkanie ma teraz sens (pokoj „?”): wlaczone, nie bylo go jeszcze na pietrze, diabel ma o co grac.
static func can_open(what: String, plan: Array) -> bool:
	return Route.encounters_left(what, plan) and (what != Route.WAGER or not Wager.currencies().is_empty())


## Losuje tresc; false = przystanek jest pomijany.
func open(what: String, from: String) -> bool:
	close()
	var drawn: Dictionary = PARTS[what].draw()
	if drawn.is_empty():
		return false
	kind = what
	source = from
	data = drawn
	return true


func close() -> void:
	kind = ""
	source = ""
	data = {}
	result = {}


func announce(p: PhaseSystem) -> void:
	EventBus.emit(&"encounter_opened", {"depth": p.depth, "wave": p.wave_idx + 1, "kind": kind, "source": source,
		"data": data.duplicate(true)})


func actions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if result.is_empty() and kind != "":
		out.append_array(PARTS[kind].actions(data))
	out.append(action(ACTION_LEAVE, {}, {}, &""))
	return out


static func action(id: StringName, params: Dictionary, cost: Dictionary, why: StringName) -> Dictionary:
	return {"id": id, "kind": KIND, "params": params, "cost": cost, "enabled": why == &"", "why_disabled": why,
		"label_key": "ACTION_%s" % String(id).to_upper()}


## Decyzja gracza (jedna na spotkanie); spotkanie trwa dalej, az gracz pojdzie dalej.
func decide(params: Dictionary) -> Dictionary:
	result = PARTS[kind].decide(data, params)
	return result.duplicate(true)


## Gracz idzie dalej.
func leave(p: PhaseSystem) -> void:
	var used := not result.is_empty()
	if kind == Route.GIFT and not used:
		decide({})
	EventBus.emit(&"encounter_closed", {"depth": p.depth, "wave": p.wave_idx + 1, "kind": kind, "used": used})
	close()


## Snapshot run.phase.encounter; kind "" = nie ma spotkania.
func to_json() -> Dictionary:
	return {"kind": kind, "source": source, "done": not result.is_empty(), "data": data.duplicate(true),
		"result": result.duplicate(true)}


## Bledy phase.route.encounters (DB.validate).
static func validate(keys: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var where := "balance.json " + PATH
	var chance := float(_value("chance", -1.0))
	if not _value("enabled", null) is bool or chance < 0.0 or chance > 1.0 or int(_value("max_per_floor", -1)) < 0 \
			or int(_value("max_same_per_floor", -1)) < 0:
		out.append(where + "enabled true|false, chance 0–1, max_per_floor i max_same_per_floor >= 0")
	for what: String in Route.ENCOUNTERS:
		if float(_value("weights." + what, -1.0)) < 0.0:
			out.append("%sweights.%s: waga >= 0" % [where, what])
		check_keys(out, where + what, _value(what, {}), keys)
		out.append_array(PARTS[what].validate(where + what, keys))
	return out


## Dopisuje brakujace klucze tekstu name_key i desc_key.
static func check_keys(out: Array[String], where: String, d: Dictionary, keys: Dictionary) -> void:
	for k: String in ["name_key", "desc_key"]:
		if not keys.has(str(d.get(k, ""))):
			out.append("%s: klucz '%s' nie istnieje w strings.csv" % [where, d.get(k, "")])
