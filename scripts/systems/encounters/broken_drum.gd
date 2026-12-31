# Zepsuty beben (zly event `broken_drum`, tylko pod „?”; autor 30.12.2026: bez wykupu): nastepne platne krecenie na
# automacie – przygotowawczym albo bojowym, ktorekolwiek bedzie pierwsze – kosztuje normalnie, ale nic nie daje
# i nie uruchamia bonusu (ReelSystem.dud_next, take_dud). Darmowego krecenia (beben bonusowy, moc klasy)
# nie psuje. Gdy zepsuty beben juz czeka, event sie nie trafia.
extends RefCounted

const Bad := preload("res://scripts/systems/encounters/bad_event.gd")
const ID := "broken_drum"
const PENALTY := "dud_spin"


static func possible() -> bool:
	return not Run.reels.dud_next


## Czy krecenie, ktore wajcha zrobilaby teraz, bedzie zepsute (darmowe nigdy).
static func spoils_next_pull() -> bool:
	var r := Run.reels
	var free := r.mode == ReelSystem.MODE_BONUS or r.class_power.armed == ReelClassPower.FX_FREE_SPIN
	return r.dud_next and (BattleReelSystem.active() or not free)


static func draw() -> Dictionary:
	return Bad.content(ID, {"kind": PENALTY, "spins": 1}) if possible() else {}


static func actions(data: Dictionary) -> Array[Dictionary]:
	return Bad.actions_for(data)


static func decide(data: Dictionary, _params: Dictionary) -> Dictionary:
	Run.reels.dud_next = true
	return Bad.settle(ID, data, false).merged({"dud_next": true})


static func validate(where: String, keys: Dictionary) -> Array[String]:
	var out := Bad.check(ID, where, keys)
	if Bad.price(ID) != 0:
		out.append(where + ".price: 0 (bez wykupu)")
	return out
