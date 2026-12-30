# Zegarmistrz-oszust (zly event `clockmaker`, tylko pod „?”): losuje, o ile sekund krocej wystartuje zegar NASTEPNEGO
# pietra (cut_s.min–cut_s.max), i pokazuje te liczbe przed decyzja. Drogi wykup albo zgoda
# (PhaseSystem.next_floor_cut_s, odejmowane raz w _enter_floor). Na dnie przebiegu event sie nie trafia.
# data.penalty = {kind floor_cut, cut_s}; result.cut_s = o ile naprawde (0 po wykupie).
extends RefCounted

const Bad := preload("res://scripts/systems/encounters/bad_event.gd")
const ID := "clockmaker"
const PENALTY := "floor_cut"


## Jest jeszcze pietro nizej, na ktore gracz moze zejsc.
static func possible() -> bool:
	var next := PhaseSystem.Depth.ahead(Run.phase.depth, Run.phase.deep_open)
	return not next.is_empty() and not bool(next["locked"])


static func draw() -> Dictionary:
	if not possible():
		return {}
	var cut := Rng.randi_range(Bad.STREAM, int(Bad.value(ID, "cut_s.min")), int(Bad.value(ID, "cut_s.max")))
	return Bad.content(ID, {"kind": PENALTY, "cut_s": cut, "desc_args": {"n": cut}})


static func actions(data: Dictionary) -> Array[Dictionary]:
	return Bad.actions_for(data)


static func decide(data: Dictionary, params: Dictionary) -> Dictionary:
	var pays := bool(params.get("pay", false))
	var cut := 0 if pays else int(data["penalty"]["cut_s"])
	Run.phase.next_floor_cut_s += cut
	return Bad.settle(ID, data, pays).merged({"cut_s": cut})


static func validate(where: String, keys: Dictionary) -> Array[String]:
	var out := Bad.check(ID, where, keys)
	var low := int(Bad.value(ID, "cut_s.min"))
	var high := int(Bad.value(ID, "cut_s.max"))
	if Bad.price(ID) < 1:
		out.append(where + ".price: >= 1 (wykup)")
	if low < 1 or high < low or high >= int(DB.balance.get_value("phase.floor_time_s.min", 0)):
		out.append(where + ".cut_s: 1 <= min <= max < phase.floor_time_s.min")
	return out
