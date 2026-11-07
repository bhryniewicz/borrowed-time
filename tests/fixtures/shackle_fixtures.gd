# M9: 18 Kajdan (12 + 6 Ostatnich – Q-166 p. 6) jako fixture testow – niezalezne od zawartosci data/shackles/
# (Projektant). install() podmienia kategorie shackles w DB; DB.reset_overrides() (after_each) wczytuje data/.
extends RefCounted

const DIR := "res://tests/fixtures/shackles"


static func install() -> void:
	DB.scan(DIR, &"shackles")
