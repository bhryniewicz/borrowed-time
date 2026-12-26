# Rodzaje stworow per pietro (26.12.2026): data/floors.json creatures[i] = pietro i + 1 (kolejnosc jak name_keys),
# bottom_creatures = ostatnie pietro zycia (Otchlan). Wpis: {weights {id stwora: waga}, elite: rodzaj sal „elite”}.
# Losuje VictimSystem (strumien victims) z share_table; brak pul w danych = udzialy weight_share z data/victims.
extends RefCounted


## Od tego pietra wolno dac stwora z bomba (VictimDef.kill_time_s > 0).
static func bomb_from() -> int:
	return int(DB.floors.get("bomb_from_floor", 1))


## Pula pietra ({} = brak pul w danych); glebiej niz lista – ostatnia.
static func row(depth: int) -> Dictionary:
	var bottom: Dictionary = DB.floors.get("bottom_creatures", {})
	if not bottom.is_empty() and depth >= int(DB.balance.get_value("phase.depths", 1)):
		return bottom
	var rows: Array = DB.floors.get("creatures", [])
	return rows[clampi(depth, 1, rows.size()) - 1] if not rows.is_empty() else {}


## Waga kazdego stwora na pietrze (spoza puli = 0).
static func weights(depth: int) -> Dictionary:
	var pool: Dictionary = row(depth).get("weights", {})
	var out := {}
	for def: VictimDef in DB.all(&"victims"):
		out[def.id] = def.weight_share if pool.is_empty() else float(pool.get(String(def.id), 0.0))
	return out


## Rodzaj sal „elite”; bez puli – z szablonu.
static func elite(depth: int, fallback: String) -> String:
	return str(row(depth).get("elite", fallback))


## Bledy pul (DB.validate).
static func validate() -> Array[String]:
	var out: Array[String] = []
	var rows: Array = DB.floors.get("creatures", [])
	var names: Array = DB.floors.get("name_keys", [])
	if rows.size() != names.size():
		out.append("floors.json creatures: %d pul, a pieter z nazwa %d" % [rows.size(), names.size()])
	for i in rows.size():
		out.append_array(_row_errors(rows[i], "floors.json creatures[%d]" % i, i + 1))
	if rows.is_empty() != (DB.floors.get("bottom_creatures", {}) as Dictionary).is_empty():
		out.append("floors.json: creatures i bottom_creatures tylko razem")
	elif not rows.is_empty():
		out.append_array(_row_errors(DB.floors["bottom_creatures"], "floors.json bottom_creatures", bomb_from()))
	var seen := {}
	for i in rows.size():
		var key := JSON.stringify((rows[i] as Dictionary).get("weights", {}), "", true)
		if seen.has(key):
			out.append("floors.json creatures[%d]: ta sama pula co [%d]" % [i, seen[key]])
		seen[key] = i
	return out


static func _row_errors(e: Dictionary, where: String, depth: int) -> Array[String]:
	var out: Array[String] = []
	var pool: Dictionary = e.get("weights", {})
	var plain := 0.0
	for id: String in pool:
		var def := DB.victim(StringName(id)) as VictimDef
		var w := float(pool[id])
		if def == null:
			out.append("%s: nieznany stwor '%s'" % [where, id])
			continue
		if w <= 0.0:
			out.append("%s.%s: waga musi byc > 0" % [where, id])
		if def.kill_time_s <= 0.0:
			plain += w
		elif depth < bomb_from():
			out.append("%s.%s: stwor z bomba dopiero od pietra %d" % [where, id, bomb_from()])
	if plain <= 0.0:
		out.append("%s: potrzebny stwor bez bomby (boss i zwykla fala)" % where)
	if not pool.has(str(e.get("elite", ""))):
		out.append("%s: elite '%s' spoza puli" % [where, e.get("elite", "")])
	return out
