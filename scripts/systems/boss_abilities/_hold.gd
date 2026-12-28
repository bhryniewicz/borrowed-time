# Postoj walki na decyzje gracza (28.12.2026; ctx.hold, ctx.unhold, ctx.held): zegar pietra, stwory i Maszyny stoja bez
# limitu czasu (pauza boss_hold), az umiejetnosc go skonczy albo gracz odpusci (akcja boss_pass). Bez ekranu rozstrzyga
# go od razu _hub.gd (decide_alone).
extends RefCounted


## false = walka juz stoi.
static func start() -> bool:
	if on():
		return false
	Hourglass.push_pause(Hourglass.PAUSE_BOSS_HOLD)
	return true


## false = nic nie stalo.
static func stop() -> bool:
	if not on():
		return false
	Hourglass.pop_pause(Hourglass.PAUSE_BOSS_HOLD)
	return true


static func on() -> bool:
	return Hourglass.is_paused_by(Hourglass.PAUSE_BOSS_HOLD)


## Ile Dusz trzeba miec, zeby kreceniami na najnizszej stawce wydac ich co najmniej n; -1 = krecenie nie bierze Dusz.
static func spins_cost(n: int) -> int:
	var one := int(BattleReelSystem.cost(1).get("souls", 0))
	return ceili(n / float(one)) * one if one > 0 else -1


## Stac gracza na krecenie automatem bojowym na najnizszej stawce.
static func can_spin() -> bool:
	return BattleReelSystem.BattleFuel.block(BattleReelSystem.cost(1)) == &""
