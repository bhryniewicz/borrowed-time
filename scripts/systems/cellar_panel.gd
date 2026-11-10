# Piwnica v3 J4 (autor 09.11.2026): linie stanu 6 kart kategorii prawego panelu, drzwi Zaplecza i NEXT WAVE.
# Tylko odczyt z istniejacych systemow – bez nowych zasad, bez losowania, bez zdarzen. Snapshot: run.cellar_panel.
# Specyfikacja: docs/mechaniki/API.md §4 (cellar_panel). UI (Grafik) niczego nie liczy – bierze gotowe pola.
class_name CellarPanel
extends RefCounted

const DEMON_FINE_PRINT: StringName = &"fine_print"
const DEMON_SCHEMATIC: StringName = &"schematic_offer"
const DEMON_RESTOCK: StringName = &"counter_restock"


static func to_json() -> Dictionary:
	return {
		"build": build_json(), "schematics": schematics_json(), "helpers": helpers_json(), "demon": demon_json(),
		"envelopes": envelopes_json(), "scar_tree": scar_tree_json(), "backroom": backroom_json(),
		"next_wave": next_wave_json(),
	}


## BUILD: sloty posadzki (11/12) i czy jest co zbudowac (czerwony znacznik = can_build > 0).
static func build_json() -> Dictionary:
	var n := 0
	if Run.machines != null:
		for def: Resource in DB.all(&"machines"):
			var md := def as MachineDef
			if md != null and Run.machines.is_unlocked(md) and bool(Run.machines.can_build(md.id)["ok"]):
				n += 1
	return {"slots_used": Run.slots_used, "slots_total": Run.slots_total,
		"slots_free": maxi(0, Run.slots_total - Run.slots_used), "can_build": n, "alert": n > 0}


## SCHEMATICS: nowe = schematy dostepne do kupienia na Stole (state available, niekupione, tier II+);
## latest = ostatni, ktory doszedl do celu (kolejnosc schematic_goal_met) albo ostatni dostepny.
static func schematics_json() -> Dictionary:
	var sch := Run.schematics
	if sch == null:
		return {"new_count": 0, "latest": {}, "alert": false}
	var ready: Array[SchematicDef] = []
	for d in SchematicSystem.all_defs():
		if d.tier >= SchematicSystem.TIER_II and sch.state(d.id) == SchematicSystem.STATE_AVAILABLE:
			ready.append(d)
	var latest: SchematicDef = null
	for k: Variant in sch.goal_met_seen.keys():
		for d2 in ready:
			if d2.id == StringName(str(k)):
				latest = d2
	if latest == null and not ready.is_empty():
		latest = ready.back()
	var lj := {}
	if latest != null:
		var md := DB.machine(latest.machine_id) as MachineDef
		lj = {"id": String(latest.id), "machine": String(latest.machine_id), "family": String(latest.family),
			"tier": latest.tier, "name_key": md.name_key if md != null else "",
			"can_buy": bool(sch.can_buy(latest.id)["ok"])}
	return {"new_count": ready.size(), "latest": lj, "alert": not ready.is_empty()}


## HELPERS: najblizsze zdarzenie pomocnika z czasem. W mechanice nie ma rozmowy („TALK” z makiety) – najblizszy
## odpowiednik to utrzymanie (upkeep co upkeep_every_s, Kat Krew / Spowiednik Dusze); alert = nieoplacony.
static func helpers_json() -> Dictionary:
	var hs := Run.helpers
	if hs == null or hs.list.is_empty():
		return {"count": 0, "next": {}, "alert": false}
	var best := {}
	var unpaid := false
	for h: Dictionary in (hs.to_json()["list"] as Array):
		unpaid = unpaid or bool(h.get("unpaid", false))
		var up: Dictionary = h.get("upkeep", {})
		if best.is_empty() or float(up.get("next_s", 0.0)) < float(best["left_s"]):
			best = {"kind": "upkeep", "helper": int(h["id"]), "class": str(h["class"]),
				"left_s": float(up.get("next_s", 0.0)), "currency": str(up.get("currency", "")),
				"amount": float(up.get("amount", 0.0))}
	return {"count": hs.list.size(), "next": best, "alert": unpaid}


## DEMON: najblizsze zdarzenie demona z czasem. Demon nie pobiera utrzymania („UPKEEP” z makiety) – najblizsze
## odpowiedniki: oferta Drobnego Druku, oferta schematu, odnowienie oferty Lady. kind = fine_print |
## schematic_offer | counter_restock; offer_open = oferta wlasnie wisi (dymek z przyciskiem).
static func demon_json() -> Dictionary:
	var cands: Array = []
	if Run.envelopes != null and Run.envelopes.fp_next_tick > 0 \
			and not (Run.effects != null and Run.effects.has_flag(&"envelopes_disabled")):
		cands.append([DEMON_FINE_PRINT, DB.balance.ticks_to_s(maxi(0, Run.envelopes.fp_next_tick - Run.life_time_ticks))])
	if Run.schematics != null and Run.schematics.next_offer_tick > 0:
		cands.append([DEMON_SCHEMATIC,
			DB.balance.ticks_to_s(maxi(0, Run.schematics.next_offer_tick - Run.life_time_ticks))])
	if Run.counter != null:
		cands.append([DEMON_RESTOCK, DB.balance.ticks_to_s(maxi(0, Run.counter.restock_left_ticks))])
	var next := {}
	for c: Array in cands:
		if next.is_empty() or float(c[1]) < float(next["left_s"]):
			next = {"kind": String(c[0]), "left_s": float(c[1])}
	var offer: Dictionary = Run.demon.state_json()["offer"] if Run.demon != null else {}
	return {"next": next, "offer_open": not offer.is_empty(), "offer": offer,
		"phase": Run.demon.phase() if Run.demon != null else 1}


## ENVELOPES: typ i numer Koperty – otwarta sesja (numer otwarcia), inaczej ostatnio kupiona (numer nastepnego
## zakupu), inaczej pierwsza dostepna w sklepie; free = darmowe z Talii.
static func envelopes_json() -> Dictionary:
	var env := Run.envelopes
	if env == null:
		return {"envelope": "", "n": 0, "free": 0, "alert": false}
	var id: StringName = &""
	var n := 0
	var open := not env.session.is_empty()
	if open:
		id = env.session["envelope"]
		n = int(env.opened.get(id, 0))
	elif env.last_bought != &"":
		id = env.last_bought
		n = int(env.bought.get(id, 0)) + 1
	else:
		for e in EnvelopeSystem.shop_defs():
			if bool(env.can_buy(e.id)["ok"]):
				id = e.id
				break
		if id == &"" and not EnvelopeSystem.shop_defs().is_empty():
			id = EnvelopeSystem.shop_defs()[0].id
		n = int(env.bought.get(id, 0)) + 1
	var d := EnvelopeSystem.env_def(id) if id != &"" else null
	return {"envelope": String(id), "n": n, "name_key": d.name_key if d != null else "", "open": open,
		"free": Run.free_envelopes, "alert": Run.free_envelopes > 0 or env.fine_print_active()}


## PERK TREE: Blizny (Meta) i liczba perkow, na ktore stac. Drzewo w trakcie zycia tylko do odczytu – snapshot
## scar_tree jest zawsze; buy_perk / open_scar_tree tylko miedzy zyciami (bez zmiany zasad).
static func scar_tree_json() -> Dictionary:
	var afford := 0
	for d in ScarTreeSystem.all_defs():
		if bool(ScarTreeSystem.can_buy(d.id)["ok"]):
			afford += 1
	return {"scars": Meta.scars, "affordable": afford, "buy_in_life": false}


## Drzwi BACKROOM n: rzeczy czekajace na decyzje/odbior na Zapleczu – Ocaleni na Progu, nowe Trofea (od wizyty
## w Hakowni), gotowe kotly Alembiku. count = suma; skladniki osobno.
static func backroom_json() -> Dictionary:
	var thr := Run.survivors.threshold.size() if Run.survivors != null else 0
	var tro := Run.trophies.unseen if Run.trophies != null else 0
	var alc := 0
	if Run.survivors != null:
		for c: Dictionary in (Run.survivors.alembic_json()["cauldrons"] as Array):
			if c.has("result"):
				alc += 1
	return {"count": thr + tro + alc, "threshold": thr, "trophies": tro, "alembic_ready": alc}


## NEXT WAVE: czas do nastepnej fali Zsypu i interwal (pasek).
static func next_wave_json() -> Dictionary:
	if Run.chute == null:
		return {"left_s": 0.0, "interval_s": 0.0}
	return {"left_s": Run.chute.next_wave_s(), "interval_s": DB.balance.ticks_to_s(Run.chute.interval_ticks())}
