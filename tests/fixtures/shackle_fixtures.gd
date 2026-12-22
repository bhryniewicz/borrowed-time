# M9: Kajdany (11 + 6 dawnych Ostatnich) jako fixture testow – niezalezne od zawartosci data/shackles/
# (Projektant). install() podmienia kategorie shackles w DB; DB.reset_overrides() (after_each) wczytuje data/.
extends RefCounted

const DIR := "res://tests/fixtures/shackles"


static func install() -> void:
	DB.scan(DIR, &"shackles")
