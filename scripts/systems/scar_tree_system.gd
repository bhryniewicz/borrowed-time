# Drzewo Blizn (B2–B3, L5): zakup perkow za Blizny miedzy zyciami, reset z pelnym zwrotem, aktywne Pakty.
# Stan wylacznie w Meta (perks_owned, perks_paid, scars, active_pact) – system nie ma wlasnego stanu ani ticku.
# Wolany tylko przez GameAPI (akcje buy_perk, reset_tree); UI nigdy nie zapisuje Meta (wym. 4).
# Cena = base_cost + perks_owned.size() × scar_tree.price_step_per_perk. Specyfikacja: mechaniki/00 §10, API.md.
class_name ScarTreeSystem
extends RefCounted

const STATE_CARVED: StringName = &"carved"
const STATE_OPEN: StringName = &"open"
const STATE_POOR: StringName = &"poor"
const STATE_LOCKED: StringName = &"locked"
## Powody why_disabled (WHY_* w strings.csv).
const WHY_UNKNOWN: StringName = &"unknown"
const WHY_PLACEHOLDER: StringName = &"placeholder"
const WHY_OWNED: StringName = &"owned"
const WHY_LOCKED: StringName = &"locked"
const WHY_NO_SCARS: StringName = &"no_scars"


static func def_of(id: StringName) -> PerkDef:
	return DB.get_def(&"perks", id) as PerkDef


## Wszystkie definicje perkow (kolejnosc: posortowane nazwy plikow – determinizm).
static func all_defs() -> Array[PerkDef]:
	var out: Array[PerkDef] = []
	for r: Resource in DB.all(&"perks"):
		if r is PerkDef:
			out.append(r as PerkDef)
	return out


static func price(id: StringName) -> int:
	var def := def_of(id)
	if def == null:
		return 0
	return price_for(def.base_cost, Meta.perks_owned.size())


## Z25 (D226): cena = round((base_cost + n × price_step_per_perk) × price_growth^n), n = wyryte perki
## (scar_tree.price_step_per_perk 1, price_growth 1.03 – ROBOCZE; zaokraglenie do 1).
static func price_for(base_cost: int, n: int) -> int:
	var b := DB.balance
	return roundi((base_cost + n * float(b.get_value("scar_tree.price_step_per_perk", 1))) \
		* pow(float(b.get_value("scar_tree.price_growth", 1.0)), n))


static func is_owned(id: StringName) -> bool:
	return Meta.perks_owned.has(id)


## Wymagania: requires_any = 0 → wszystkie z requires; > 0 → co najmniej tyle wyrytych z listy.
static func is_unlocked(id: StringName) -> bool:
	var def := def_of(id)
	if def == null:
		return false
	var have := 0
	for r in def.requires:
		if Meta.perks_owned.has(r):
			have += 1
	var need := def.requires.size() if def.requires_any <= 0 else def.requires_any
	return have >= need


## {ok, why}: unknown → placeholder → owned → locked → no_scars (w tej kolejnosci). waiting_for_effect NIE blokuje.
static func can_buy(id: StringName) -> Dictionary:
	var def := def_of(id)
	if def == null:
		return {"ok": false, "why": WHY_UNKNOWN}
	if def.status == &"placeholder":
		return {"ok": false, "why": WHY_PLACEHOLDER}
	if is_owned(id):
		return {"ok": false, "why": WHY_OWNED}
	if not is_unlocked(id):
		return {"ok": false, "why": WHY_LOCKED}
	if Meta.scars < price(id):
		return {"ok": false, "why": WHY_NO_SCARS}
	return {"ok": true, "why": &""}


## Stan wezla dla UI: carved / open (stac) / poor (odblokowany, za malo Blizn) / locked.
static func state(id: StringName) -> StringName:
	if is_owned(id):
		return STATE_CARVED
	if not is_unlocked(id):
		return STATE_LOCKED
	return STATE_OPEN if Meta.scars >= price(id) else STATE_POOR


## Wyrycie: Blizny w dol o cene, perk na zawsze, zaplacona cena do perks_paid (pelny zwrot przy resecie), zapis.
## Zwraca cene (−1 = nie wolno – sprawdz can_buy wczesniej).
static func buy(id: StringName) -> int:
	if not bool(can_buy(id)["ok"]):
		return -1
	var def := def_of(id)
	var cost := price(id)
	var carved_before := Meta.perks_owned.size()
	Meta.scars -= cost
	Meta.perks_owned.append(id)
	Meta.perks_paid[String(id)] = cost
	Save.save_meta()
	EventBus.emit(&"scars_changed", {"delta": -cost, "scars": Meta.scars, "source": "perk:%s" % id})
	EventBus.emit(&"perk_carved", {
		"perk": String(id), "price": cost, "base_cost": def.base_cost, "carved_before": carved_before,
		"branch": String(def.branch), "tier": def.tier, "status": String(def.status), "scars": Meta.scars,
		"perks_owned": Meta.perks_owned.size(),
	})
	return cost


## Suma do zwrotu przy resecie (zaplacone ceny).
static func refund_total() -> int:
	var sum := 0
	for k: Variant in Meta.perks_paid:
		sum += int(Meta.perks_paid[k])
	return sum


## Reset calego drzewa: zawsze darmowy, pelny zwrot (B3), active_pact czyszczony. Zwraca {count, refund}.
static func reset() -> Dictionary:
	var count := Meta.perks_owned.size()
	var refund := refund_total()
	Meta.scars += refund
	Meta.perks_owned.clear()
	Meta.perks_paid.clear()
	Meta.active_pact = &""
	# M11 (mechaniki/16 §2.1): Pakt zniknal – ekran wyboru Paktu wraca przy nastepnym starcie (>= 2 wyryte).
	Meta.pact_circle = 0
	Save.save_meta()
	if refund != 0:
		EventBus.emit(&"scars_changed", {"delta": refund, "scars": Meta.scars, "source": "tree_reset"})
	EventBus.emit(&"tree_reset", {"count": count, "refund": refund, "scars": Meta.scars})
	return {"count": count, "refund": refund}


## Kregi z jednym aktywnym Paktem (L5): circles.json one_active_pact (dziedziczone od Kregu V – mechaniki/16 §5;
## --override=circles.<n>.one_active_pact); gdy pola brak – scar_tree.one_active_pact_from_circle (0 = nigdy).
static func one_pact_rule(circle: int) -> bool:
	var c := DB.circle(circle)
	if c.has("one_active_pact"):
		return bool(c["one_active_pact"])
	var from := int(DB.balance.get_value("scar_tree.one_active_pact_from_circle", 0))
	return from > 0 and circle >= from


## Wyryte Pakty w kolejnosci kart ScreenPactChoice (scar_tree.pact_order; reszta po kolejnosci wyrycia).
static func carved_pacts() -> Array[StringName]:
	var owned: Array[StringName] = []
	for id: StringName in Meta.perks_owned:
		var def := def_of(id)
		if def != null and def.is_pact():
			owned.append(id)
	var out: Array[StringName] = []
	var order: Variant = DB.balance.get_value("scar_tree.pact_order", [])
	if order is Array:
		for o: Variant in order:
			if owned.has(StringName(str(o))):
				out.append(StringName(str(o)))
	for id2 in owned:
		if not out.has(id2):
			out.append(id2)
	return out


## M11 (D13, D13b, D13c): ekran wyboru Paktu potrzebny przed zyciem na Kregu `circle` – regula jednego Paktu,
## >= 2 wyryte i brak wyboru dla tego Kregu (Meta.pact_circle) albo wybrany Pakt juz niewyryty (reset drzewa).
static func pact_choice_needed(circle: int) -> bool:
	if not one_pact_rule(circle):
		return false
	var carved := carved_pacts()
	if carved.size() < int(DB.balance.get_value("scar_tree.pact_choice_min_carved", 0)):
		return false
	if Meta.pact_circle != circle:
		return true
	return Meta.active_pact != &"" and not carved.has(Meta.active_pact)


## Pakty dzialajace w zyciu na Kregu `circle` (efekty i ceny – EffectSystem.apply_life_start): ponizej Kregu
## z regula L5 – wszystkie wyryte; od niego Meta.active_pact (o ile wyryty; ScreenPactChoice – pact_choose),
## a przy dokladnie 1 wyrytym bez wyboru – ten jeden sam (D13c). NO PACT (&"") – zadne efekty i zadne ceny.
static func active_pacts(circle: int) -> Array[StringName]:
	var carved := carved_pacts()
	if not one_pact_rule(circle):
		return carved
	if Meta.active_pact != &"" and carved.has(Meta.active_pact):
		return [Meta.active_pact] as Array[StringName]
	if not carved.is_empty() and carved.size() < int(DB.balance.get_value("scar_tree.pact_choice_min_carved", 0)) \
			and Meta.pact_circle != circle:
		return carved
	return [] as Array[StringName]


## Dane wezla dla UI/botow (typy JSON) – tooltip: cena z rozbiciem, wymagania, status efektu.
static func node_json(def: PerkDef) -> Dictionary:
	var req: Array = []
	for r in def.requires:
		req.append({"perk": String(r), "carved": Meta.perks_owned.has(r)})
	var can := can_buy(def.id)
	return {
		"perk": String(def.id), "branch": String(def.branch), "tier": def.tier, "shape": String(def.shape),
		"state": String(state(def.id)), "price": price(def.id), "base_cost": def.base_cost,
		"carved_count": Meta.perks_owned.size(), "paid": int(Meta.perks_paid.get(String(def.id), 0)),
		"status": String(def.status), "waiting": def.status == &"waiting_for_effect",
		"effect_milestone": def.effect_milestone, "requires": req, "requires_any": def.requires_any,
		"pos": [def.pos.x, def.pos.y], "icon_id": String(def.icon_id), "name_key": def.name_key,
		"desc_key": def.desc_key, "can_buy": bool(can["ok"]), "why": String(can["why"]),
		"desc_args": TextFmt.args(def.desc_args, def),
	}


## Stan drzewa (snapshot.scar_tree): saldo, liczba wyrytych / wszystkich, zwrot resetu, wezly.
static func to_json(circle: int = 1) -> Dictionary:
	var nodes: Array = []
	for def in all_defs():
		nodes.append(node_json(def))
	var pacts: Array = []
	for p in active_pacts(circle):
		pacts.append(String(p))
	return {
		"scars": Meta.scars, "perks_count": Meta.perks_owned.size(), "perks_max": nodes.size(),
		"refund": refund_total(), "active_pact": String(Meta.active_pact), "active_pacts": pacts, "nodes": nodes,
	}
