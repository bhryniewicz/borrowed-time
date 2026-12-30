# Dzial umow (dawna Godzina na kredyt): dodatkowy czas za JEDNA z kar umownych. Od 30.12.2026 (decyzja autora) to
# spotkanie `contracts` w pokoju „?” (encounters/contracts.gd): bez oferty w sali, bez timera i bez zakladu o umorzenie.
# Tu sa tylko reguly bez stanu: lista kar, czy gracza na kare stac, pobranie kary i doliczenie czasu.
# Kary: blood (monety), crystal (najtanszy posiadany z zapasu ogolnego), shackle (losowe Kajdany zakladane od razu).
# Liczby: balance.json -> credit (ROBOCZE).
class_name CreditSystem
extends RefCounted

const KIND_BLOOD: StringName = &"blood"
const KIND_CRYSTAL: StringName = &"crystal"
const KIND_SHACKLE: StringName = &"shackle"
const KINDS: Array[StringName] = [KIND_BLOOD, KIND_CRYSTAL, KIND_SHACKLE]
const WHY_NO_CRYSTAL: StringName = &"no_crystal"
const LABEL_PREFIX := "UI_CREDIT_TERM_"


## Czas z umowy w sekundach.
static func sand_s() -> float:
	return float(DB.balance.get_value("credit.sand_s", 0.0))


static func terms() -> Array:
	return DB.balance.get_value("credit.terms", [])


static func label_key(t: Dictionary) -> String:
	return LABEL_PREFIX + str(t.get("kind", "")).to_upper()


## Krysztal do oddania: crystal_id z danych albo (puste) najtanszy w zapasie ogolnym (krysztaly „tylko do Maszyn” nie sa
## waluta) – najnizsza rzadkosc, remis – id. &"" = brak albo za malo.
static func crystal_for(t: Dictionary) -> StringName:
	var fixed := StringName(str(t.get("crystal_id", "")))
	var best: CrystalDef = null
	for res: Resource in DB.all(&"crystals"):
		var d := res as CrystalDef
		if d == null or (fixed != &"" and d.id != fixed) or int(Run.crystals.get(d.id, 0)) < int(t.get("amount", 1)):
			continue
		if best == null or d.rarity < best.rarity:
			best = d
	return best.id if best != null else &""


## Powod, dla ktorego tej kary nie da sie teraz poniesc (&"" = da sie).
static func term_why(t: Dictionary) -> StringName:
	match StringName(str(t.get("kind", ""))):
		KIND_BLOOD:
			return &"" if Run.blood >= int(t.get("amount", 0)) else CounterSystem.WHY_NO_CURRENCY
		KIND_CRYSTAL:
			return &"" if crystal_for(t) != &"" else WHY_NO_CRYSTAL
		KIND_SHACKLE:
			return &"" if Run.years_sys.wearable().size() >= int(t.get("amount", 1)) else YearsSystem.WHY_NO_SHACKLE
	return CounterSystem.WHY_UNKNOWN


## Pobiera kare `t` i dolicza czas. Zwraca {term, kind, amount, crystal ("" albo id), shackles, sand_s}.
static func settle(t: Dictionary, source: StringName) -> Dictionary:
	var kind := StringName(str(t.get("kind", "")))
	var amount := int(t.get("amount", 0))
	var out := {"term": str(t.get("id", "")), "kind": String(kind), "amount": amount, "crystal": "", "shackles": [],
		"sand_s": sand_s()}
	match kind:
		KIND_BLOOD:
			Run.spend(&"blood", amount, source)
		KIND_CRYSTAL:
			var c := crystal_for(t)
			out["crystal"] = String(c)
			for _i in amount:
				Run.take_crystal_general(c, source)
		KIND_SHACKLE:
			for _i in amount:
				(out["shackles"] as Array).append(String(Run.years_sys.wear_random(source)))
	Hourglass.add_sand(DB.balance.s_to_ticks(sand_s()), source)
	return out


## Bledy sekcji credit (DB.validate).
static func validate(keys: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var seen := {}
	if terms().is_empty():
		out.append("balance.json credit.terms: pusta lista")
	for t: Variant in terms():
		if not t is Dictionary:
			out.append("balance.json credit.terms: wpis nie jest obiektem")
			continue
		var d: Dictionary = t
		var id := str(d.get("id", ""))
		var kind := str(d.get("kind", ""))
		if id == "" or seen.has(id):
			out.append("balance.json credit.terms: puste albo zdublowane id '%s'" % id)
		seen[id] = true
		if not KINDS.has(StringName(kind)):
			out.append("balance.json credit.terms '%s': nieznany kind '%s'" % [id, kind])
		elif not keys.has(label_key(d)):
			out.append("balance.json credit.terms '%s': brak klucza %s w strings.csv" % [id, label_key(d)])
		if int(d.get("amount", 0)) <= 0:
			out.append("balance.json credit.terms '%s': amount musi byc > 0" % id)
		var cid := str(d.get("crystal_id", ""))
		if cid != "" and DB.crystal(StringName(cid)) == null:
			out.append("balance.json credit.terms '%s': brak krysztalu '%s'" % [id, cid])
	if sand_s() <= 0.0:
		out.append("balance.json credit.sand_s musi byc > 0")
	return out
