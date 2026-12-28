# Odliczanie w umiejetnosciach bossow. Suma tickow w sekundach (3 - 60 × 0.05) zostawia okruch, ktory ginie w zapisie
# JSON, a wtedy gra wczytana odpala skutek o tick wczesniej niz niewczytana – stad zaokraglenie.
extends RefCounted

const SNAP := 0.001


## Reszta czasu po ticku (moze zejsc ponizej zera).
static func down(left: float, dt: float) -> float:
	return snappedf(left - dt, SNAP)
