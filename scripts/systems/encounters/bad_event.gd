# Wspolna czesc zlych eventow (autor 30.12.2026): saboteur, capsule_escape, broken_drum, clockmaker. Trafiaja sie
# WYLACZNIE w pokoju „?” (RoomChoice.mystery_pool, grupa bad), nigdy jako jawny przystanek trasy.
# Akcje: encounter_accept – gracz przyjmuje, co go spotkalo; encounter_pay – wykup za monety, tylko tam, gdzie jest
# cena (phase.route.encounters.<id>.price > 0). Wyjscie bez decyzji = encounter_accept (EncounterSystem.leave).
# data = {name_key, desc_key, price (0 = bez wykupu), currency, penalty: {kind, desc_key, desc_args, ...}};
# result = {outcome: paid|accepted, currency, paid, ...}. Rodzaj (saboteur.gd…) ma possible(), draw(), actions(),
# decide() i validate(). Skrypt bez stanu: wszystko, co wylosowane, siedzi w data i result (EncounterSystem).
extends RefCounted

const Route := preload("res://scripts/systems/floor_route.gd")
const STREAM := Route.ENCOUNTER_STREAM
const ACTION: StringName = &"encounter_accept"
const ACTION_PAY: StringName = &"encounter_pay"
const CURRENCY: StringName = &"blood"
const WHY_NO_CURRENCY: StringName = &"no_currency"
const PAID := "paid"
const ACCEPTED := "accepted"


static func value(id: String, key: String, default: Variant = 0) -> Variant:
	return DB.balance.get_value("%s%s.%s" % [Route.ENCOUNTER_PATH, id, key], default)


static func price(id: String) -> int:
	return int(value(id, "price"))


## Tresc spotkania; `penalty` = opis kary (kind i liczby).
static func content(id: String, penalty: Dictionary) -> Dictionary:
	return {"name_key": str(value(id, "name_key", "")), "desc_key": str(value(id, "desc_key", "")),
		"price": price(id), "currency": String(CURRENCY) if price(id) > 0 else "",
		"penalty": {"desc_key": str(value(id, "penalty_key", "")), "desc_args": {}}.merged(penalty, true)}


static func actions_for(data: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = [PhaseSystem.Encounter.action(ACTION, {}, {}, &"")]
	var cost := int(data["price"])
	if cost > 0:
		out.append(PhaseSystem.Encounter.action(ACTION_PAY, {}, {String(CURRENCY): cost},
			&"" if Run.currency_value(CURRENCY) >= cost else WHY_NO_CURRENCY))
	for a in out:
		a["preview"] = data.duplicate(true)
	return out


## Pobiera cene, gdy gracz placi; zwraca wspolne pola wyniku.
static func settle(id: String, data: Dictionary, pays: bool) -> Dictionary:
	if pays:
		Run.spend(CURRENCY, int(data["price"]), StringName(id))
	return {"outcome": PAID if pays else ACCEPTED, "currency": data["currency"],
		"paid": int(data["price"]) if pays else 0}


static func check(id: String, where: String, keys: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if price(id) < 0:
		out.append(where + ".price: >= 0 (0 = bez wykupu)")
	if not keys.has(str(value(id, "penalty_key", ""))):
		out.append("%s.penalty_key: klucz '%s' nie istnieje w strings.csv" % [where, value(id, "penalty_key", "")])
	return out
