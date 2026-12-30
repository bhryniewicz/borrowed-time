# Ucieczka z kapsuly (zly event `capsule_escape`, tylko pod „?”): gracz placi albo jedno losowe zajete naczynie
# Alembiku (saczace albo gotowe) przepada z zawartoscia. Bez zajetego naczynia event sie nie trafia.
# Naczynie losuje sie dopiero przy decyzji (strumien encounter): data.penalty = {kind lose_vessel, random true, filled
# (ile naczyn jest zajetych)}, a result.vessel = {cauldron, survivor, kind, state (working|ready), crystal, amount}
# albo {} po wykupie.
extends RefCounted

const Bad := preload("res://scripts/systems/encounters/bad_event.gd")
const ID := "capsule_escape"
const PENALTY := "lose_vessel"


static func possible() -> bool:
	return not _filled().is_empty()


static func _filled() -> Array:
	var list := Run.survivors.cauldrons
	return range(list.size()).filter(func(i: int) -> bool: return list[i].occupied())


static func draw() -> Dictionary:
	return Bad.content(ID, {"kind": PENALTY, "random": true, "filled": _filled().size()}) if possible() else {}


static func actions(data: Dictionary) -> Array[Dictionary]:
	return Bad.actions_for(data)


static func decide(data: Dictionary, params: Dictionary) -> Dictionary:
	var pays := bool(params.get("pay", false))
	var out := Bad.settle(ID, data, pays)
	var filled := _filled()
	out["vessel"] = {} if pays or filled.is_empty() \
		else Run.survivors.escape(filled[Rng.randi_range(Bad.STREAM, 0, filled.size() - 1)])
	return out


static func validate(where: String, keys: Dictionary) -> Array[String]:
	var out := Bad.check(ID, where, keys)
	if Bad.price(ID) < 1:
		out.append(where + ".price: >= 1 (wykup)")
	return out
