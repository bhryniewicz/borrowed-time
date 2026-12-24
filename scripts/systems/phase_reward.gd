# Nagroda po wygranej hordzie (24.12.2026, FALA 2; pole PhaseSystem.reward): wybor 1 z phase.reward.choices perkow
# (data/perks/) z puli phase.reward.pool, strumien Rng phase. Wybrany perk trafia do Run.perks i dziala od razu
# (EffectSystem.apply_perk), wiec w puli sa tylko perki, ktore maja sens w srodku biegu (nie „na start”).
# Bez oferty: pusta pula, komplet perkow (phase.reward.max_perks). Zdarzenia: reward_offered, reward_picked.
class_name PhaseReward
extends RefCounted

const ACTION_PICK: StringName = &"pick_reward"

## Perki do wyboru teraz ([] = nie ma oferty).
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


## Losuje oferte. false = nie ma czego dac.
func open() -> bool:
	choices = []
	if Run.perks.size() >= int(DB.balance.get_value("phase.reward.max_perks", 0)):
		return false
	var pool := candidates()
	Rng.shuffle(PhaseSystem.STREAM, pool)
	choices = pool.slice(0, int(DB.balance.get_value("phase.reward.choices", 0)))
	return not choices.is_empty()


func announce() -> void:
	EventBus.emit(&"reward_offered", {"choices": choices.map(func(c: StringName) -> String: return String(c)),
		"depth": Run.phase.depth, "wave": Run.phase.wave_idx + 1})


func pick(id: StringName) -> void:
	choices = []
	Run.perks.append(id)
	Run.effects.apply_perk(id)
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
	var def := DB.get_def(&"perks", id) as PerkDef
	return {"id": String(id), "name_key": def.name_key, "desc_key": def.desc_key, "icon_id": String(def.icon_id),
		"desc_args": TextFmt.args(def.desc_args, def)}


## Bledy phase.reward (DB.validate).
static func validate() -> Array[String]:
	var out: Array[String] = []
	for p: Variant in DB.balance.get_value("phase.reward.pool", []):
		if DB.get_def(&"perks", StringName(str(p))) == null:
			out.append("balance.json phase.reward.pool: nieznany perk '%s'" % p)
	return out
