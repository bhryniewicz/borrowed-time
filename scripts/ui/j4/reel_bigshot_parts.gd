# ReelBigShotParts – wspólny „los” wyglądu automatu z haszu dwóch liczb (deterministycznie, bez strumieni Rng: to
# tylko obraz – kierunek wstrząsu, rozrzut iskier). Używają: ReelBigShot, BonusStampEntry, ReelBonusPrize, ReelWinFx.
class_name ReelBigShotParts
extends RefCounted


## Liczba 0…1 z pary (a, b).
static func hash01(a: int, b: int) -> float:
	var h := (a * 73856093) ^ (b * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return float(posmod(h, 10007)) / 10007.0
