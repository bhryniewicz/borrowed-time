# Dziennik (autor 28.12.2026): statystyki biezacego zlecenia i bestiariusz. Tylko slucha EventBus – nie zmienia walki,
# nie losuje, nie tickuje. Instancja: Run.journal (zapis zycia: SaveCodec, jak systemy). Snapshot: run.journal.
# Statystyki (stan tego obiektu): obrazenia i zabicia kazdej pulapki (trap_hit, razem z jej umiejetnoscia, takze gdy
#   pulapki juz nie ma) i kazdego zaklecia automatu bitewnego (effect "spell:<id>"); inne zrodla ida do other.
#   Obrazenia = punkty zycia, ktore naprawde ubyly.
# Bestiariusz (trwaly: Meta.bestiary, Meta.bestiary_new): stwor jest spotkany od pierwszego wejscia na sale
#   (victim_arrived), boss liczy sie jako boss z data/bosses.json, nie jako swoj rodzaj stwora. Klucz w Meta: id stwora
#   albo "boss:<id>". Grupy: data/bestiary.json (DB.bestiary). Zabici w trwajacym zleceniu czekaja w kills i ida do
#   Meta przy rozliczeniu – wczytanie wczesniejszego zapisu nie liczy ich dwa razy.
# Akcja journal_seen {} gasi „nowe”. Zdarzenia: journal_discovered, journal_seen.
extends RefCounted

const ACTION_SEEN: StringName = &"journal_seen"
const WHY_SEEN: StringName = &"nothing_new"
const KIND_CREATURE := "creature"
const KIND_BOSS := "boss"
const BOSS_PREFIX := "boss:"
const SPELL_NAME_FMT := "UI_SPELL_%s_NAME"
## Efekty zaklec, ktore zadaja obrazenia (reszta wspiera: w statystykach licza sie tylko rzucenia).
const DAMAGE_EFFECTS: Array[String] = ["enemies_damage_all", "enemies_smoke_timed", "enemies_brawl_timed",
	"trap_damage_shared_timed", "enemies_bomb_delayed"]

## id egzemplarza -> {def, damage, kills}; zostaje po rozbiorce i zniszczeniu.
var machines: Dictionary = {}
## id zaklecia -> {damage, kills, casts}.
var spells: Dictionary = {}
## Obrazenia bez wlasciciela (ani pulapka, ani zaklecie).
var other: int = 0
## Zabici w tym zleceniu: klucz bestiariusza -> ile (settle dolicza do Meta).
var kills: Dictionary = {}


func _init() -> void:
	EventBus.trap_hit.connect(_on_trap_hit)
	EventBus.spell_cast.connect(_on_spell_cast)
	EventBus.victim_arrived.connect(_on_victim_arrived)
	EventBus.enemy_killed.connect(_on_enemy_killed)


func dispose() -> void:
	for pair: Array in [[EventBus.trap_hit, _on_trap_hit], [EventBus.spell_cast, _on_spell_cast],
			[EventBus.victim_arrived, _on_victim_arrived], [EventBus.enemy_killed, _on_enemy_killed]]:
		var sig: Signal = pair[0]
		if sig.is_connected(pair[1]):
			sig.disconnect(pair[1])


# --- zbieranie ---------------------------------------------------------------------------------------------------

func _on_trap_hit(p: Dictionary) -> void:
	var damage := int(p["damage"])
	var row := _row_of(p)
	if row.is_empty():
		other += damage
		return
	row["damage"] = int(row["damage"]) + damage
	row["kills"] = int(row["kills"]) + int(bool(p["killed"]))


## Wiersz sprawcy uderzenia ({} = ani pulapka, ani zaklecie).
func _row_of(p: Dictionary) -> Dictionary:
	var id := int(p["machine"])
	if id != TrapSystem.NO_MACHINE:
		return machines.get_or_add(id, {"def": str(p["def"]), "damage": 0, "kills": 0})
	var effect := str(p["effect"])
	if effect.begins_with(BattleReelSystem.SOURCE_PREFIX):
		return _spell_row(effect.trim_prefix(BattleReelSystem.SOURCE_PREFIX))
	if effect.begins_with(TrapSystem.Field.EFFECT_PREFIX):
		return _gone_row(effect.trim_prefix(TrapSystem.Field.EFFECT_PREFIX))
	return {}


func _spell_row(id: String) -> Dictionary:
	return spells.get_or_add(id, {"damage": 0, "kills": 0, "casts": 0})


## Umiejetnosc dziala dluzej niz jej pulapka: ostatni egzemplarz tego rodzaju, ktorego juz nie ma na sali.
func _gone_row(ability: String) -> Dictionary:
	var out := {}
	for id: int in machines:
		var row: Dictionary = machines[id]
		if str(DB.balance.get_value("trap_abilities.%s.key" % row["def"], "")) == ability \
				and Run.machines.get_inst(id) == null:
			out = row
	return out


func _on_spell_cast(p: Dictionary) -> void:
	var row := _spell_row(str(p["id"]))
	row["casts"] = int(row["casts"]) + 1


func _on_victim_arrived(p: Dictionary) -> void:
	var who := _who(p)
	if Meta.bestiary.has(who["key"]):
		return
	Meta.bestiary[who["key"]] = 0
	Meta.bestiary_new.append(who["key"])
	EventBus.emit(&"journal_discovered", {"id": who["id"], "kind": who["kind"], "group": _group_of(who["kind"], who["id"]),
		"name_key": _name_key(who["kind"], who["id"]), "new_count": Meta.bestiary_new.size()})


func _on_enemy_killed(p: Dictionary) -> void:
	var key: String = _who(p)["key"]
	kills[key] = int(kills.get(key, 0)) + 1


## Koniec zlecenia (GameAPI, przed zapisem Meta).
func settle() -> void:
	for key: String in kills:
		Meta.bestiary[key] = int(Meta.bestiary.get(key, 0)) + int(kills[key])
	kills.clear()


## Kto to jest w bestiariuszu: {kind, id, key}.
static func _who(p: Dictionary) -> Dictionary:
	if str(p.get("boss", "")) == "":
		var id := str(p["weight"])
		return {"kind": KIND_CREATURE, "id": id, "key": id}
	var boss := str(Run.phase.boss_info()["id"])
	return {"kind": KIND_BOSS, "id": boss, "key": BOSS_PREFIX + boss}


# --- akcja -------------------------------------------------------------------------------------------------------

func action() -> Dictionary:
	var fresh := not Meta.bestiary_new.is_empty()
	return GameAPI._action(ACTION_SEEN, GameAPI.KIND_SCREEN, {}, {}, fresh, &"" if fresh else WHY_SEEN,
		"ACTION_JOURNAL_SEEN")


## Dziennik obejrzany: nic juz nie jest nowe. Na dysk idzie z najblizszym zapisem zycia.
func mark_seen() -> Dictionary:
	var n := Meta.bestiary_new.size()
	Meta.bestiary_new.clear()
	EventBus.emit(&"journal_seen", {"count": n})
	return {"count": n}


# --- odczyt ------------------------------------------------------------------------------------------------------

## Snapshot run.journal.
func to_json() -> Dictionary:
	return {"alert": not Meta.bestiary_new.is_empty(), "new_count": Meta.bestiary_new.size(), "stats": stats_json(),
		"bestiary": bestiary_json()}


## {total_damage, other_damage, machines: [egzemplarze], machine_kinds: [rodzaje], spells: []}; listy od najwiekszych
## obrazen; share = czesc total_damage (0–1).
func stats_json() -> Dictionary:
	var total := other
	for row: Dictionary in machines.values() + spells.values():
		total += int(row["damage"])
	var each := _machine_rows()
	var out := {"total_damage": total, "other_damage": other, "machines": each, "machine_kinds": _kind_rows(each),
		"spells": _spell_rows()}
	for key: String in ["machines", "machine_kinds", "spells"]:
		for row: Dictionary in out[key]:
			row["share"] = float(row["damage"]) / total if total > 0 else 0.0
		_sort(out[key])
	return out


## Stojace pulapki (takze bez obrazen) i te, ktorych juz nie ma, a cos zadaly.
func _machine_rows() -> Array:
	var out: Array = []
	var ids := machines.keys()
	for m in Run.machines.instances:
		if not ids.has(m.id):
			ids.append(m.id)
	for id: int in ids:
		var m := Run.machines.get_inst(id)
		var row: Dictionary = machines.get(id, {"damage": 0, "kills": 0})
		out.append({"id": id, "slot": m.cells[0] if m != null and not m.cells.is_empty() else -1, "standing": m != null,
			"damage": int(row["damage"]), "kills": int(row["kills"])}
			.merged(_machine_info(str(row["def"]) if m == null else String(m.def_id))))
	return out


static func _machine_info(def_id: String) -> Dictionary:
	var def := DB.machine(StringName(def_id)) as MachineDef
	return {"def": def_id, "name_key": def.name_key if def != null else "",
		"family": String(def.family) if def != null else "", "role": String(def.role) if def != null else "",
		"art_id": String(def.art_id) if def != null else "", "icon_id": String(def.icon_id) if def != null else ""}


## Suma egzemplarzy na rodzaj; id = id definicji, standing = ile stoi.
static func _kind_rows(each: Array) -> Array:
	var by := {}
	for row: Dictionary in each:
		var def := str(row["def"])
		var sum: Dictionary = by.get_or_add(def, {"id": def, "standing": 0, "damage": 0, "kills": 0}
			.merged(_machine_info(def)))
		sum["standing"] += int(bool(row["standing"]))
		sum["damage"] += int(row["damage"])
		sum["kills"] += int(row["kills"])
	return by.values()


func _spell_rows() -> Array:
	var out: Array = []
	for id: String in spells:
		out.append({"id": id, "name_key": SPELL_NAME_FMT % id.to_upper(), "icon": BattleReelSystem.spell_icon(id),
			"deals_damage": DAMAGE_EFFECTS.has(str(BattleReelSystem.spell_effect(id).get("type", "")))}
			.merged(spells[id]))
	return out


## Obrazenia malejaco; remis: zabicia, rzucenia, id.
static func _sort(rows: Array) -> void:
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		for key: String in ["damage", "kills", "casts"]:
			if int(a.get(key, 0)) != int(b.get(key, 0)):
				return int(a.get(key, 0)) > int(b.get(key, 0))
		return a["id"] < b["id"])


## {met, total, groups: [{id, name_key, met, total, entries: []}]} – kolejnosc z danych.
func bestiary_json() -> Dictionary:
	var groups: Array = []
	var met := 0
	var total := 0
	for g: Dictionary in DB.bestiary:
		var entries: Array = []
		for id: String in g.get("creatures", []):
			entries.append(_entry(KIND_CREATURE, id))
		for pool: String in g.get("boss_pools", []):
			for id: String in PhaseSystem.BossPool.ids(pool):
				entries.append(_entry(KIND_BOSS, id))
		var known := entries.filter(func(e: Dictionary) -> bool: return e["met"]).size()
		groups.append({"id": str(g["id"]), "name_key": str(g["name_key"]), "met": known, "total": entries.size(),
			"entries": entries})
		met += known
		total += entries.size()
	return {"met": met, "total": total, "groups": groups}


func _entry(kind: String, id: String) -> Dictionary:
	var key := id if kind == KIND_CREATURE else BOSS_PREFIX + id
	var def := DB.victim(StringName(id)) as VictimDef if kind == KIND_CREATURE else null
	return {"id": id, "kind": kind, "name_key": _name_key(kind, id),
		"art_id": String(def.art_id) if def != null else str(PhaseSystem.BossPool.info(id)["figure"]),
		"met": Meta.bestiary.has(key), "new": Meta.bestiary_new.has(key),
		"kills": int(Meta.bestiary.get(key, 0)) + int(kills.get(key, 0))}


static func _name_key(kind: String, id: String) -> String:
	if kind == KIND_BOSS:
		return str(PhaseSystem.BossPool.info(id)["name_key"])
	var def := DB.victim(StringName(id)) as VictimDef
	return def.name_key if def != null else ""


static func _group_of(kind: String, id: String) -> String:
	var pool := str(PhaseSystem.BossPool.info(id)["pool"]) if kind == KIND_BOSS else ""
	for g: Dictionary in DB.bestiary:
		var list: Array = g.get("creatures" if kind == KIND_CREATURE else "boss_pools", [])
		if list.has(id if kind == KIND_CREATURE else pool):
			return str(g["id"])
	return ""


## Bledy data/bestiary.json (DB.validate): kazdy stwor i kazda pula bossow w dokladnie jednej grupie.
static func validate(string_keys: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var ids: Array = []
	var creatures: Array = []
	var pools: Array = []
	for g: Dictionary in DB.bestiary:
		if ids.has(g.get("id", "")) or str(g.get("id", "")) == "":
			out.append("bestiary.json: puste albo powtorzone id grupy '%s'" % g.get("id", ""))
		ids.append(g.get("id", ""))
		if not string_keys.has(str(g.get("name_key", ""))):
			out.append("bestiary.json '%s': brak tekstu %s w strings.csv" % [g.get("id", ""), g.get("name_key", "")])
		creatures.append_array(g.get("creatures", []))
		pools.append_array(g.get("boss_pools", []))
	var known: Array = DB.all(&"victims").map(func(d: VictimDef) -> String: return String(d.id))
	out.append_array(_once_errors("stwor", creatures, known))
	out.append_array(_once_errors("pula bossow", pools, PhaseSystem.BossPool.POOLS))
	return out


static func _once_errors(what: String, listed: Array, known: Array) -> Array[String]:
	var out: Array[String] = []
	for id: String in known:
		if listed.count(id) != 1:
			out.append("bestiary.json: %s '%s' w %d grupach (ma byc w jednej)" % [what, id, listed.count(id)])
	for id: String in listed:
		if not known.has(id):
			out.append("bestiary.json: %s '%s' nie istnieje" % [what, id])
	return out
