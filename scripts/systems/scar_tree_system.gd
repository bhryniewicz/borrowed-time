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
	return def.base_cost + Meta.perks_owned.size() * int(DB.balance.get_value("scar_tree.price_step_per_perk", 1))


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
	Save.save_meta()
	if refund != 0:
		EventBus.emit(&"scars_changed", {"delta": refund, "scars": Meta.scars, "source": "tree_reset"})
	EventBus.emit(&"tree_reset", {"count": count, "refund": refund, "scars": Meta.scars})
	return {"count": count, "refund": refund}


## Pakty dzialajace w zyciu na Kregu `circle`: ponizej scar_tree.one_active_pact_from_circle – wszystkie wyryte;
## od tego Kregu tylko Meta.active_pact (o ile wyryty; wybor na ScreenPactChoice – M11).
static func active_pacts(circle: int) -> Array[StringName]:
	var out: Array[StringName] = []
	var from := int(DB.balance.get_value("scar_tree.one_active_pact_from_circle", 0))
	for id: StringName in Meta.perks_owned:
		var def := def_of(id)
		if def == null or not def.is_pact():
			continue
		if from > 0 and circle >= from and id != Meta.active_pact:
			continue
		out.append(id)
	return out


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
