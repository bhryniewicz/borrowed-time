# Dzial umow (spotkanie `contracts`, tylko pod „?”; autor 30.12.2026): dodatkowy czas za JEDNA z kar umownych do wyboru
# albo odmowa (leave_encounter: bez kary i bez czasu). Bez losowania i bez zakladu. Czas, kary i ich pobranie:
# CreditSystem (balance.json -> credit). Spotkanie nie przychodzi, gdy gracz nie moze poniesc zadnej kary.
# data = {name_key, desc_key, seconds, terms: [{index, id, kind (blood|crystal|decree), amount, label_key, label_args,
# crystal ("" albo id tego, ktory przepadnie), affordable, why ({key, args}; key "" = mozna)}]};
# result = {index, term, kind, amount, crystal, sand_s}.
# Kara decree (autor 31.12.2026): podpis wzywa Kontrole (ControllerVisit.call_in) – ten sam pokaz, oferta i pick_shackle
# co po symbolu na automacie. Do wyboru Rozporzadzenia spotkanie trwa: encounter.waiting = "decree", leave_encounter
# wylaczone (pick_decree). Oferta: run.years_state.offer.
extends RefCounted

const Route := preload("res://scripts/systems/floor_route.gd")
const PATH := Route.ENCOUNTER_PATH + "contracts."
const ACTION: StringName = &"contracts_sign"
## Zrodlo czasu (phase.time_sources), wydanych monet, krysztalu i wezwanej Kontroli.
const SOURCE: StringName = &"contracts"
const WHY_PICK_DECREE: StringName = &"pick_decree"


## Gracz moze poniesc co najmniej jedna kare, a umowa moze doliczyc czas.
static func possible() -> bool:
	return PhaseSystem.time_allowed(SOURCE) and CreditSystem.terms().any(func(t: Dictionary) -> bool:
		return CreditSystem.term_why(t) == &"")


static func draw() -> Dictionary:
	if not possible():
		return {}
	var rows: Array = []
	for t: Dictionary in CreditSystem.terms():
		var why := CreditSystem.term_why(t)
		rows.append({"index": rows.size(), "id": str(t["id"]), "kind": str(t["kind"]), "amount": int(t["amount"]),
			"label_key": CreditSystem.label_key(t), "label_args": {"n": int(t["amount"])},
			"crystal": String(CreditSystem.crystal_for(t)) if t["kind"] == String(CreditSystem.KIND_CRYSTAL) else "",
			"affordable": why == &"",
			"why": {"key": "WHY_" + String(why).to_upper() if why != &"" else "", "args": {}}})
	return {"name_key": str(DB.balance.get_value(PATH + "name_key", "")),
		"desc_key": str(DB.balance.get_value(PATH + "desc_key", "")), "seconds": CreditSystem.sand_s(), "terms": rows}


static func actions(data: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row: Dictionary in data["terms"]:
		var a := PhaseSystem.Encounter.action(ACTION, {"index": row["index"]}, {row["kind"]: row["amount"]},
			CreditSystem.term_why(CreditSystem.terms()[int(row["index"])]))
		a["preview"] = row.merged({"seconds": data["seconds"]})
		out.append(a)
	return out


static func decide(_data: Dictionary, params: Dictionary) -> Dictionary:
	var index := int(params["index"])
	var out := {"index": index}.merged(CreditSystem.settle(CreditSystem.terms()[index], SOURCE))
	EventBus.emit(&"contract_signed", out.merged({"depth": Run.phase.depth}))
	return out


## Po zapisaniu wyniku spotkania: kara decree wzywa Kontrole.
static func signed(result: Dictionary) -> void:
	if result["kind"] == String(CreditSystem.KIND_DECREE):
		Run.years_sys.visit.call_in(SOURCE)


## Na co czeka podpisana umowa: "decree" = wybor Rozporzadzenia, "" = na nic.
static func waiting(result: Dictionary) -> String:
	var ys := Run.years_sys
	var decree := String(CreditSystem.KIND_DECREE)
	if result.get("kind", "") != decree or not (ys.visit.called or not ys.pending.is_empty()):
		return ""
	return decree


static func validate(where: String, _keys: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if not (DB.balance.get_value("phase.time_sources", []) as Array).has(String(SOURCE)):
		out.append("%s: brak '%s' w phase.time_sources" % [where, SOURCE])
	return out
