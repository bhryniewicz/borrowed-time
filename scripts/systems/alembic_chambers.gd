# Alembik – 3 komory (zyczenie autora 17.12.2026, ROBOCZE). Komora = kociol SurvivorSystem (Run.survivors.cauldrons;
# stan, zapis i tick zostaja tam). Komor zawsze survivors.alembic_cauldrons_start + len(alembic_cauldron_costs)
# (= cauldrons_max(), dzis 1 + 2 = 3): otwarte = kupione kotly, reszta "locked" (alembic_buy_cauldron otwiera
# nastepna). Ocalony trafia do pierwszego wolnego kotla prosto z automatu (reels_survivor_pick alembic; wkladanie
# z karty / Progu – alembic_insert – usuniete 22.12.2026). Gotowe naczynie: alembic_collect {cauldron}
# albo alembic_distill {cauldron} (AlembicDistill).
class_name AlembicChambers
extends RefCounted

const KIND_SURVIVOR: StringName = &"survivor"
const ACTION_COLLECT: StringName = &"alembic_collect"
## Klucz tr() nazwy Ocalonego w komorze.
const NAME_KEY := "ALEMBIC_OCCUPANT_SURVIVOR"
const ACTION_KIND: StringName = &"survivor"
const STATE_LOCKED: StringName = &"locked"
const STATE_EMPTY: StringName = &"empty"
const STATE_BREWING: StringName = &"brewing"
const STATE_READY: StringName = &"ready"


## Komory do wyboru (otwarte + zamkniete do kupienia) – cauldrons_max().
static func chambers_count(sv: SurvivorSystem) -> int:
	return maxi(sv.cauldrons_max(), sv.cauldrons.size())


## Dusze za wynik souls_x3 (od 24.12.2026 tylko stary zapis): wycena z chwili ocalenia × survivors.alembic_souls_mult.
static func souls_yield(s: SurvivorSystem.SurvivorInst) -> int:
	if s == null:
		return 0
	return ResolveSystem.round_currency(s.souls_value * float(DB.balance.get_value("survivors.alembic_souls_mult", 1)))


# --- wykonanie ----------------------------------------------------------------------------------------------------

## alembic_inserted {chamber, kind "survivor", id, table (common), time_s, from (reels)}.
static func emit_inserted(chamber: int, c: SurvivorSystem.Cauldron, from: String) -> void:
	EventBus.emit(&"alembic_inserted", {
		"chamber": chamber, "kind": String(KIND_SURVIVOR), "id": c.survivor.id, "table": String(c.table_kind()),
		"time_s": DB.balance.ticks_to_s(c.total_ticks), "from": from,
	})


# --- akcje i snapshot --------------------------------------------------------------------------------------------

## Komory: [{idx, state (locked|empty|brewing|ready), occupant {kind, id, name} | null,
##   progress 0..1, eta_s, total_s, table, yield_preview {table: {wynik: waga}, souls_x3} | null,
##   result, distill (tylko ready; AlembicDistill.to_json), unlock_cost (Dusze; tylko pierwsza zamknieta, inaczej -1)}]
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
		d["occupant"] = {"kind": String(KIND_SURVIVOR), "id": s.id, "name": NAME_KEY}
		d["total_s"] = DB.balance.ticks_to_s(c.total_ticks)
		d["eta_s"] = 0.0 if c.ready else DB.balance.ticks_to_s(maxi(0, c.left_ticks))
		d["progress"] = 1.0 if c.ready or c.total_ticks <= 0 else clampf(
			1.0 - float(c.left_ticks) / float(c.total_ticks), 0.0, 1.0)
		d["table"] = String(c.table_kind())
		d["yield_preview"] = {"table": sv.alembic_weights(c.table_kind()), "souls_x3": souls_yield(s)}
		if c.ready:
			d["result"] = String(c.result)
			d["distill"] = AlembicDistill.to_json(c)
	return out


## Akcje per otwarta komora, cost {}: alembic_collect {cauldron}, alembic_distill {cauldron}.
static func actions(sv: SurvivorSystem) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in sv.cauldrons.size():
		out.append(_act(ACTION_COLLECT, {"cauldron": i}, sv.can_collect(i), "ACTION_ALEMBIC_COLLECT"))
		out.append(AlembicDistill.action(sv, i))
	return out


static func _act(id: StringName, params: Dictionary, check: Dictionary, label_key: String) -> Dictionary:
	return {"id": id, "kind": ACTION_KIND, "params": params, "cost": {}, "enabled": bool(check["ok"]),
		"why_disabled": check["why"], "label_key": label_key}
