# Spokojne zycie dla testow jednego systemu: pietro o stalym czasie, wszystkie zrodla czasu dozwolone, zegar leci takze
# przed fala (bez czekania na PLAY), wajcha za czas. Faza przygotowan trwa, az test ja zakonczy, wiec nic nie spada
# i nikt nie bije Maszyn. Tylko nadpisania w pamieci –
# w after_each wolaj DB.reset_overrides() albo DB.reload().
extends RefCounted

const FLOOR_S := 600.0
const SOURCES := ["reels", "battle_reels", "boss_kill", "boss_surplus", "kill", "perk", "counter", "crystal",
	"contracts", "regroup", "card", "blood_to_sand", "test"]


static func apply(floor_s: float = FLOOR_S) -> void:
	DB.balance.override("phase.floor_time_s.min", floor_s)
	DB.balance.override("phase.floor_time_s.max", floor_s)
	DB.balance.override("phase.time_sources", SOURCES)
	DB.balance.override("phase.clock.runs_in_prep", true)
	DB.balance.override("phase.route.shop_only_on_route", false)  # zakupy bez przystanku; blokada: test_phase_route
	DB.balance.override("reels.fuel", "time")  # bez monet na start; monety: test_reel_fuel


## Stwory od razu na wolnych pierscieniach (bez fali).
static func land(n: int) -> void:
	Run.chute.spawn_batch(n, false)
