# Nagroda po wygranej hordzie (24.12.2026, FALA 2; pole PhaseSystem.reward): wybor 1 z phase.reward.choices perkow
# (data/perks/) z puli phase.reward.pool, strumien Rng phase. Wybrany perk trafia do Run.perks i dziala od razu
# (EffectSystem.apply_perk), wiec w puli sa tylko perki, ktore maja sens w srodku biegu (nie „na start”).
# Wolne miejsca (pula sie konczy, komplet phase.reward.max_perks) zajmuja wyplaty phase.reward.supplies: waluta od razu.
# Bez oferty: nie ma ani perkow, ani wyplat. Zdarzenia: reward_offered, reward_picked.
class_name PhaseReward
extends RefCounted

const ACTION_PICK: StringName = &"pick_reward"
const KIND_PERK := "perk"
const KIND_SUPPLY := "supply"
const SOURCE_FMT := "reward:%s"

## Perki i wyplaty (id) do wyboru teraz ([] = nie ma oferty).
var choices: Array[StringName] = []


## Perki z puli, ktorych gracz jeszcze nie ma.
static func candidates() -> Array[StringName]:
	var out: Array[StringName] = []
	for p: Variant in DB.balance.get_value("phase.reward.pool", []):
		var id := StringName(str(p))
		var def := DB.get_def(&"perks", id) as PerkDef
		if def != null and def.status == &"implemented" and not Run.perks.has(id) \
				and not EffectSystem.any_dead(def.effects):
			out.append(id)
	return out


## Perki, ktore mozna teraz dac: candidates(), a przy komplecie phase.reward.max_perks zadnego.
static func grantable() -> Array[StringName]:
	if Run.perks.size() >= int(DB.balance.get_value("phase.reward.max_perks", 0)):
		return []
	return candidates()


## Daje perk w biegu: dziala od razu i do konca zycia.
static func grant(id: StringName) -> void:
	Run.perks.append(id)
	Run.effects.apply_perk(id)


## Losuje oferte. false = nie ma czego dac.
func open() -> bool:
	choices = []
	var size := int(DB.balance.get_value("phase.reward.choices", 0))
	var pool := grantable()
	if not pool.is_empty():
		Rng.shuffle(PhaseSystem.STREAM, pool)
		choices = pool.slice(0, size)
	for s in supplies():
		if choices.size() < size:
			choices.append(StringName(str(s["id"])))
	return not choices.is_empty()


static func supplies() -> Array:
	return DB.balance.get_value("phase.reward.supplies", [])


## Wyplata o tym id ({} = to perk).
static func supply(id: StringName) -> Dictionary:
	for s: Dictionary in supplies():
		if str(s["id"]) == String(id):
			return s
	return {}


func announce() -> void:
	EventBus.emit(&"reward_offered", {"choices": choices.map(func(c: StringName) -> String: return String(c)),
		"depth": Run.phase.depth, "wave": Run.phase.wave_idx + 1})


func pick(id: StringName) -> void:
	choices = []
	var pay := supply(id)
	if pay.is_empty():
		grant(id)
	else:
		Run.earn(StringName(str(pay["currency"])), int(pay["amount"]), StringName(SOURCE_FMT % id))
	EventBus.emit(&"reward_picked", {"id": String(id), "depth": Run.phase.depth, "wave": Run.phase.wave_idx + 1})


func actions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in choices:
		out.append({"id": ACTION_PICK, "kind": PhaseSystem.KIND, "params": {"id": String(id)}, "cost": {},
			"enabled": true, "why_disabled": &"", "label_key": "ACTION_PICK_REWARD", "preview": _card(id)})
	return out


func to_json() -> Dictionary:
	return {"choices": choices.map(_card)} if not choices.is_empty() else {}


static func _card(id: StringName) -> Dictionary:
	var pay := supply(id)
	if not pay.is_empty():
		var key := "REWARD_%s_" % String(id).to_upper()
		return {"id": String(id), "kind": KIND_SUPPLY, "name_key": key + "NAME", "desc_key": key + "DESC",
			"icon_id": str(pay["icon_id"]), "desc_args": {"n": str(int(pay["amount"]))}}
	var def := DB.get_def(&"perks", id) as PerkDef
	return {"id": String(id), "kind": KIND_PERK, "name_key": def.name_key, "desc_key": def.desc_key,
		"icon_id": String(def.icon_id),
		"desc_args": TextFmt.args(def.desc_args, def)}


## Bledy phase.reward (DB.validate).
static func validate() -> Array[String]:
	var out: Array[String] = []
	for p: Variant in DB.balance.get_value("phase.reward.pool", []):
		if DB.get_def(&"perks", StringName(str(p))) == null:
			out.append("balance.json phase.reward.pool: nieznany perk '%s'" % p)
	for s: Dictionary in supplies():
		if not BattleReelSystem.CURRENCIES.has(str(s.get("currency", ""))) or int(s.get("amount", 0)) <= 0 \
				or str(s.get("id", "")) == "" or DB.get_def(&"perks", StringName(str(s["id"]))) != null:
			out.append("balance.json phase.reward.supplies: id inne niz perki, znana waluta, amount > 0 (%s)" % s)
	return out
