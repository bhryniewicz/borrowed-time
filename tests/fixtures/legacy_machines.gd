# Dane sprzed 25.12.2026 (Maszyny na ofiary: Wyrok, Pokuta, Proba) dla testow dawnej gry: on() podmienia foldery
# DB, off() wraca do pulapek. Baza testow: legacy_test.gd.
extends RefCounted

const ARCHIVE := "res://data/_archiwum/machines_25_12"
const COPIES := "res://tests/fixtures/legacy_25_12"


static func on() -> void:
	DB.test_world = {
		&"machines": ARCHIVE + "/machines", &"schematics": ARCHIVE + "/schematics",
		&"characters": COPIES + "/characters", &"helpers": COPIES + "/helpers",
		"share_track": COPIES + "/share_track.json", "balance": {"machines.start_machine": "key_chest"},
	}
	DB.reset_overrides()


static func off() -> void:
	DB.test_world = {}
	DB.reset_overrides()
