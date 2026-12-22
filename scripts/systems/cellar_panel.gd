# Piwnica v3 J4 (autor 09.11.2026): linie stanu kart kategorii prawego panelu
# (NEXT WAVE usuniete 19.12.2026 – autor: licznik fali bez sensu; zegar fal zostaje wewnetrzny w ChuteSystem).
# Tylko odczyt z istniejacych systemow – bez nowych zasad, bez losowania, bez zdarzen. Snapshot: run.cellar_panel.
# Specyfikacja: docs/mechaniki/API.md §4 (cellar_panel). UI (Grafik) niczego nie liczy – bierze gotowe pola.
class_name CellarPanel
extends RefCounted

const DEMON_RESTOCK: StringName = &"counter_restock"


static func to_json() -> Dictionary:
	return {
		"build": build_json(), "schematics": schematics_json(), "helpers": helpers_json(), "demon": demon_json(),
		"scar_tree": scar_tree_json(),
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


## SCHEMATICS: nowe = schematy zdobyte w zyciu (bonus automatu, debug), jeszcze nieobejrzane (SchematicSystem.new_ids;
## schematics_mark_seen gasi); latest = ostatni zdobyty z nich. Stol i cele usuniete (decyzja autora 21.12.2026).
static func schematics_json() -> Dictionary:
	var sch := Run.schematics
	if sch == null or sch.new_ids.is_empty():
		return {"new_count": 0, "latest": {}, "alert": false}
	var lj := {}
	var latest := SchematicSystem.def_of(sch.new_ids.back())
	if latest != null:
		var md := DB.machine(latest.machine_id) as MachineDef
		lj = {"id": String(latest.id), "machine": String(latest.machine_id), "family": String(latest.family),
			"tier": latest.tier, "name_key": md.name_key if md != null else ""}
	return {"new_count": sch.new_ids.size(), "latest": lj, "alert": true}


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


## DEMON: odnowienie oferty Sklepu (kind counter_restock) i faza wygladu.
static func demon_json() -> Dictionary:
	var next := {}
	if Run.counter != null:
		next = {"kind": String(DEMON_RESTOCK),
			"left_s": DB.balance.ticks_to_s(maxi(0, Run.counter.restock_left_ticks))}
	return {"next": next, "phase": Run.demon.phase() if Run.demon != null else 1}


## PERK TREE: Blizny (Meta) i liczba perkow, na ktore stac. Drzewo w trakcie zycia tylko do odczytu – snapshot
## scar_tree jest zawsze; buy_perk / open_scar_tree tylko miedzy zyciami (bez zmiany zasad).
static func scar_tree_json() -> Dictionary:
	var afford := 0
	for d in ScarTreeSystem.all_defs():
		if bool(ScarTreeSystem.can_buy(d.id)["ok"]):
			afford += 1
	return {"scars": Meta.scars, "affordable": afford, "buy_in_life": false}
