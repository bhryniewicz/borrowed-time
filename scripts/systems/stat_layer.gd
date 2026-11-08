# Warstwa statow: baza z data/stats.json (pole `balance` -> DB.balance, wiec --override dziala) + modyfikatory.
# Wzor (perki/00 §5.3, D43):  value = clamp((base + Σ add) × (1 + Σ pct) × Π layer, min, max)
#   add – dodawane do bazy; mult – odchylenie od 1 sumowane (×0.95 -> −0.05, E6);
#   layer – mnozone (tylko nazwane warstwy z perki/00 §5.3).
#   set (M8) – wartosc statu = value (ostatni set wygrywa, po clamp) – trial_fixed_chance (Dwie Strony Monety).
# M8: mod z polem where {currency?, family?} liczy sie tylko w pasujacym kontekscie value(id, ctx) – bez kontekstu
#   (ctx pusty) jest pomijany (karty na ladunki: card_loot_mult tylko dla Krwi z Wyroku itp.).
# Czysta arytmetyka bez zegara i zdarzen – EffectSystem pilnuje czasu trwania i ogłasza zmiany.
class_name StatLayer
extends RefCounted

const OPS: Array[StringName] = [&"add", &"mult", &"layer", &"set"]
## M12 (zapis zycia, SaveCodec): rejestr statow odtwarza Run.start – nie trafia do zapisu.
const SAVE_SKIP: Array[StringName] = [&"defs"]

## id statu -> wpis rejestru {id, default, min, max, kind, owner, balance?}
var defs: Dictionary = {}
## id statu -> baza nadpisana (np. postac – M11)
var base_overrides: Dictionary = {}
## Aktywne modyfikatory: {stat, op, value, source, until_tick (0 = bez konca)}
var mods: Array[Dictionary] = []


## registry: lista wpisow jak w stats.json (domyslnie DB.stats).
func _init(registry: Array = []) -> void:
	for e: Variant in registry:
		if e is Dictionary and (e as Dictionary).has("id"):
			defs[StringName(str(e["id"]))] = e


func has_stat(id: StringName) -> bool:
	return defs.has(id)


## Baza statu: nadpisanie > balance.json (sciezka `balance`) > `default` z rejestru.
func base(id: StringName) -> float:
	if base_overrides.has(id):
		return float(base_overrides[id])
	var d: Dictionary = defs.get(id, {})
	var fallback := float(d.get("default", 0.0))
	var path: Variant = d.get("balance", null)
	if path is String and path != "" and DB.balance != null:
		return float(DB.balance.get_value(path, fallback))
	return fallback


func value(id: StringName, ctx: Dictionary = {}) -> float:
	var add := 0.0
	var pct := 0.0
	var layer := 1.0
	var has_set := false
	var set_v := 0.0
	for m in mods:
		if m["stat"] != id or not where_ok(m, ctx):
			continue
		match m["op"]:
			&"set":
				has_set = true
				set_v = float(m["value"])
			&"add":
				add += float(m["value"])
			&"mult":
				pct += float(m["value"]) - 1.0
			&"layer":
				layer *= float(m["value"])
	var v := (base(id) + add) * (1.0 + pct) * layer
	var d: Dictionary = defs.get(id, {})
	if d.get("min", null) != null:
		v = maxf(v, float(d["min"]))
	if d.get("max", null) != null:
		v = minf(v, float(d["max"]))
	if has_set:
		v = set_v
		if d.get("min", null) != null:
			v = maxf(v, float(d["min"]))
		if d.get("max", null) != null:
			v = minf(v, float(d["max"]))
	return v


## Mod bez where liczy sie zawsze; z where – tylko gdy kazdy klucz where jest w ctx z ta sama wartoscia.
static func where_ok(m: Dictionary, ctx: Dictionary) -> bool:
	var w: Variant = m.get("where", {})
	if not w is Dictionary or (w as Dictionary).is_empty():
		return true
	for k: Variant in w:
		if not ctx.has(k) or str(ctx[k]) != str((w as Dictionary)[k]):
			return false
	return true
