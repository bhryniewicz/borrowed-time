# Alembik – 3 komory (zyczenie autora 17.12.2026, ROBOCZE). Komora = kociol SurvivorSystem (Run.survivors.cauldrons;
# stan, zapis i tick zostaja tam). Komor zawsze survivors.alembic_cauldrons_start + len(alembic_cauldron_costs)
# (= cauldrons_max(), dzis 1 + 2 = 3): otwarte = kupione kotly, reszta "locked" (alembic_buy_cauldron otwiera
# nastepna). Do pustej otwartej komory gracz wklada Ocalonego z karty albo Progu – akcja alembic_insert
# {chamber, kind "survivor", id} (ta sama sciezka co survivor_alembic, tylko z wyborem komory). Odbior bez zmian:
# alembic_collect {cauldron}. Zdarzenie alembic_inserted przy kazdym wlozeniu (tez survivor_alembic, trasa domyslna,
# automat). Wkladanie Potepionych z pierscienia – NIE (decyzja autora 17.12.2026: „przekladanie ofiar nie ma sensu”,
# research w toku); kind zostaje w parametrach, zeby rozszerzenie nie zmienialo ksztaltu akcji.
class_name AlembicChambers
extends RefCounted

const KIND_SURVIVOR: StringName = &"survivor"
const ACTION_INSERT: StringName = &"alembic_insert"
const ACTION_COLLECT: StringName = &"alembic_collect"
const ACTION_KIND: StringName = &"survivor"
const STATE_LOCKED: StringName = &"locked"
const STATE_EMPTY: StringName = &"empty"
const STATE_BREWING: StringName = &"brewing"
const STATE_READY: StringName = &"ready"
const WHY_LOCKED: StringName = &"chamber_locked"
const WHY_BUSY: StringName = &"chamber_busy"


## Komory do wyboru (otwarte + zamkniete do kupienia) – cauldrons_max().
static func chambers_count(sv: SurvivorSystem) -> int:
	return maxi(sv.cauldrons_max(), sv.cauldrons.size())


## Dusze za wynik souls_x3: wycena z chwili ocalenia × survivors.alembic_souls_mult.
static func souls_yield(s: SurvivorSystem.SurvivorInst) -> int:
	if s == null:
		return 0
	return ResolveSystem.round_currency(s.souls_value * float(DB.balance.get_value("survivors.alembic_souls_mult", 1)))


# --- sprawdzenie i wykonanie -------------------------------------------------------------------------------------

## {ok, why} dla komory: chamber_locked (niekupiona / poza zakresem) / chamber_busy.
static func can_use_chamber(sv: SurvivorSystem, chamber: int) -> Dictionary:
	if chamber < 0 or chamber >= sv.cauldrons.size():
		return {"ok": false, "why": WHY_LOCKED}
	if sv.cauldrons[chamber].occupied():
		return {"ok": false, "why": WHY_BUSY}
	return {"ok": true, "why": &""}


## Dispatch z GameAPI.decide (sprawdzone na liscie akcji): alembic_insert {chamber, kind, id} -> SurvivorSystem.decide
## (alembic, komora) {chamber, kind, id, time_s}; alembic_collect {cauldron} -> SurvivorSystem.collect.
static func decide(sv: SurvivorSystem, action_id: StringName, params: Dictionary) -> Dictionary:
	if action_id == ACTION_COLLECT:
		return sv.collect(int(params["cauldron"]))
	var chamber := int(params["chamber"])
	var id := int(params["id"])
	sv.decide(id, SurvivorSystem.CHOICE_ALEMBIC, chamber)
	return {"chamber": chamber, "kind": String(KIND_SURVIVOR), "id": id,
		"time_s": DB.balance.ticks_to_s(sv.cauldrons[chamber].total_ticks)}


## alembic_inserted {chamber, kind "survivor", id, table (common|innocent|special), time_s,
## from (card|threshold|reels), weight, rare_kind}.
static func emit_inserted(chamber: int, c: SurvivorSystem.Cauldron, from: String) -> void:
	EventBus.emit(&"alembic_inserted", {
		"chamber": chamber, "kind": String(KIND_SURVIVOR), "id": c.survivor.id, "table": String(c.table_kind()),
		"time_s": DB.balance.ticks_to_s(c.total_ticks), "from": from, "weight": String(c.survivor.weight),
		"rare_kind": String(c.survivor.kind),
	})


# --- akcje i snapshot --------------------------------------------------------------------------------------------

## Kandydaci do wlozenia – Ocaleni na karcie i Progu:
## [{kind "survivor", id, name (klucz tr), where (card|threshold), rank (waga), rare_kind (common|innocent|special),
##   table, time_s, souls_x3 (Dusze przy wyniku souls_x3)}]
static func candidates_json(sv: SurvivorSystem) -> Array:
	var out: Array = []
	for s in sv.pending_all():
		out.append({
			"kind": String(KIND_SURVIVOR), "id": s.id, "name": name_key(s), "where": String(s.state),
			"rank": String(s.weight), "rare_kind": String(s.kind), "table": String(s.kind),
			"time_s": DB.balance.ticks_to_s(sv.alembic_ticks()), "souls_x3": souls_yield(s),
		})
	return out


## Komory: [{idx, state (locked|empty|brewing|ready), occupant {kind, id, name, rank, rare_kind} | null,
##   progress 0..1, eta_s, total_s, table, yield_preview {table: {wynik: waga}, souls_x3} | null,
##   result (tylko ready), unlock_cost (Dusze; tylko pierwsza zamknieta, inaczej -1)}]
static func chambers_json(sv: SurvivorSystem) -> Array:
	var out: Array = []
	for i in chambers_count(sv):
		var d := {"idx": i, "state": String(STATE_LOCKED), "occupant": null, "progress": 0.0, "eta_s": 0.0,
			"total_s": 0.0, "table": "", "yield_preview": null, "unlock_cost": -1}
		out.append(d)
		if i >= sv.cauldrons.size():
			if i == sv.cauldrons.size():
				d["unlock_cost"] = sv.next_cauldron_cost()
			continue
		var c := sv.cauldrons[i]
		if not c.occupied():
			d["state"] = String(STATE_EMPTY)
			continue
		var s := c.survivor
		d["state"] = String(STATE_READY if c.ready else STATE_BREWING)
		d["occupant"] = {"kind": String(KIND_SURVIVOR), "id": s.id, "name": name_key(s), "rank": String(s.weight),
			"rare_kind": String(s.kind)}
		d["total_s"] = DB.balance.ticks_to_s(c.total_ticks)
		d["eta_s"] = 0.0 if c.ready else DB.balance.ticks_to_s(maxi(0, c.left_ticks))
		d["progress"] = 1.0 if c.ready or c.total_ticks <= 0 else clampf(
			1.0 - float(c.left_ticks) / float(c.total_ticks), 0.0, 1.0)
		d["table"] = String(c.table_kind())
		d["yield_preview"] = {"table": sv.alembic_weights(c.table_kind()), "souls_x3": souls_yield(s)}
		if c.ready:
			d["result"] = String(c.result)
	return out


## Klucz tr() nazwy Ocalonego: Szczegolny – VICTIM_SPECIAL_<ID>_NAME, inaczej WEIGHT_<WAGA>, bez wagi (automat) –
## ALEMBIC_OCCUPANT_SURVIVOR.
static func name_key(s: SurvivorSystem.SurvivorInst) -> String:
	if s.special != &"":
		return "VICTIM_SPECIAL_%s_NAME" % String(s.special).to_upper()
	if s.weight != &"":
		return "WEIGHT_%s" % String(s.weight).to_upper()
	return "ALEMBIC_OCCUPANT_SURVIVOR"


## Akcje: alembic_collect {cauldron} (per otwarta komora) + alembic_insert {chamber, kind, id} (kazdy kandydat ×
## kazda komora, takze zamknieta; why chamber_locked / chamber_busy), cost {},
## preview {table, time_s, souls_x3, where, name, rank}.
static func actions(sv: SurvivorSystem) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in sv.cauldrons.size():
		out.append(_act(ACTION_COLLECT, {"cauldron": i}, sv.can_collect(i), "ACTION_ALEMBIC_COLLECT"))
	var cands := candidates_json(sv)
	for i in chambers_count(sv):
		var cu := can_use_chamber(sv, i)
		for cand: Dictionary in cands:
			var a := _act(ACTION_INSERT, {"chamber": i, "kind": cand["kind"], "id": cand["id"]}, cu,
				"ACTION_ALEMBIC_INSERT")
			a["preview"] = {"table": sv.alembic_weights(StringName(str(cand["table"]))), "time_s": cand["time_s"],
				"souls_x3": cand["souls_x3"], "where": cand["where"], "name": cand["name"], "rank": cand["rank"]}
			out.append(a)
	return out


static func _act(id: StringName, params: Dictionary, check: Dictionary, label_key: String) -> Dictionary:
	return {"id": id, "kind": ACTION_KIND, "params": params, "cost": {}, "enabled": bool(check["ok"]),
		"why_disabled": check["why"], "label_key": label_key}
