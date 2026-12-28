# Obca firma na pietrze (autor 27.12.2026: na 1. pietrze nie ma firm, od from_floor na kazdym stoi DOKLADNIE JEDNA).
# Ktora – losuje waga dobra–zla przy wejsciu na pietro (PhaseSystem._enter_floor -> floor_firm): dobra to `good`, zla
# `evil`; bez umow szansa dobrej = good_chance, kazda podpisana umowa (uniewazniona tez) przesuwa ja o `step` w strone
# swojej firmy, w granicach min_chance … 1 − min_chance. Firma bez drukow nie wchodzi w gre.
# Jedna firma na przebieg (autor 28.12.2026; side_deals.one_firm_per_run): po pierwszym podpisie nizej stoi juz tylko
# ta firma (bound(), snapshot run.side_deals.bound), takze gdy kontroler uniewaznil umowe; gdy skoncza sie jej druki,
# nie ma zadnej. Przechyl `step` dziala wtedy tylko przy wylaczonym przelaczniku.
# Umowa to tylko pakt: nie zmienia sal ani cen. Z kim gracz trzyma: ally() – firma OSTATNIEJ waznej umowy (snapshot
# run.side_deals.ally, pieczec run.phase.offer.firm); zaczep pod pozniejsze sciezki, przedmioty i perki.
# Liczby: balance.json phase.route.firms.
extends RefCounted

const PATH := "phase.route.firms."
const STREAM: StringName = &"side_deal"
const MAX_MIN_CHANCE := 0.5


static func _num(key: String) -> float:
	return float(DB.balance.get_value(PATH + key, 0.0))


## Id firmy z danych: side = good | evil.
static func firm_of(side: String) -> String:
	return str(DB.balance.get_value(PATH + side, ""))


## Czy na pietrze `depth` stoi firma.
static func stands_on(depth: int) -> bool:
	return bool(DB.balance.get_value("phase.route.event.enabled", false)) and depth >= int(_num("from_floor"))


## Firma, z ktora gracz zwiazal sie w tym przebiegu; "" = nic nie podpisal albo przelacznik wylaczony.
## Wynika z podpisanych umow, wiec nie ma osobnego pola w zapisie.
static func bound() -> String:
	if not bool(DB.balance.get_value("side_deals.one_firm_per_run", false)):
		return ""
	var deals := Run.side_deals
	if not deals.signed.is_empty():
		return str(deals.signed[0]["firm"])
	return "" if deals.voided.is_empty() else str(deals.offer_def(deals.voided[0]).get("firm", ""))


## {firm, signatures (ile waznych umow z nia), because (id ostatniej)}; {} = brak waznych umow.
static func ally() -> Dictionary:
	var signed: Array[Dictionary] = Run.side_deals.signed
	if signed.is_empty():
		return {}
	var last: Dictionary = signed.back()
	var firm := str(last["firm"])
	return {"firm": firm, "because": str(last["id"]),
		"signatures": signed.filter(func(s: Dictionary) -> bool: return str(s["firm"]) == firm).size()}


## Szansa kazdej firmy na nastepnym losowaniu: {firma: 0–1}, suma 1; {} = zadna nie ma juz drukow.
static func chances() -> Dictionary:
	var good := firm_of("good")
	var evil := firm_of("evil")
	var only := bound()
	var good_left: bool = only != evil and Run.side_deals.has_papers(good)
	var evil_left: bool = only != good and Run.side_deals.has_papers(evil)
	if not good_left and not evil_left:
		return {}
	var p := 1.0 if good_left else 0.0
	if good_left and evil_left:
		var tilt: int = Run.side_deals.signed_with(good) - Run.side_deals.signed_with(evil)
		p = clampf(_num("good_chance") + _num("step") * tilt, _num("min_chance"), 1.0 - _num("min_chance"))
	return {good: p, evil: 1.0 - p}


## Szanse firm pietra `depth`; {} = na tym pietrze nie ma firmy.
static func chances_on(depth: int) -> Dictionary:
	return chances() if stands_on(depth) else {}


## Losuje firme pietra: {firm, chance (szansa, z jaka wypadla)}; {} = nie ma firmy.
static func roll(depth: int) -> Dictionary:
	var odds := chances_on(depth)
	if odds.is_empty():
		return {}
	var good := firm_of("good")
	var firm := good if Rng.roll(STREAM, float(odds[good])) else firm_of("evil")
	return {"firm": firm, "chance": odds[firm]}


## Bledy phase.route.firms (SideDealSystem.validate); `ids` – firmy z data/side_deals/deals.json.
static func validate(ids: Array) -> Array[String]:
	var out: Array[String] = []
	var where := "balance.json " + PATH
	if not ids.has(firm_of("good")) or not ids.has(firm_of("evil")) or firm_of("good") == firm_of("evil"):
		out.append(where + "good i evil: dwie rozne firmy z side_deals/deals.json")
	if _num("from_floor") < 1.0:
		out.append(where + "from_floor musi byc >= 1")
	if _num("min_chance") < 0.0 or _num("min_chance") > MAX_MIN_CHANCE:
		out.append(where + "min_chance: 0–0,5")
	if _num("good_chance") < 0.0 or _num("good_chance") > 1.0 or _num("step") < 0.0:
		out.append(where + "good_chance 0–1, step >= 0")
	return out
