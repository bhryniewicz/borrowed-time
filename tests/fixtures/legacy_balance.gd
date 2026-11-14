extends RefCounted
## Testy mechanik sprzed przegladu 13.11 (Z24/Z25, D225–D227): wylacza Danine, skalowanie cen Maszyn, Drzewa Blizn
## i fal oraz przywraca Lata z czasu – zeby test sprawdzal swoja mechanike, nie nowe dzwignie. Tylko nadpisania
## w pamieci (DB.balance.override); test musi wolac DB.reset_overrides() / DB.reload() w after_each.

const OLD_TIME_RATES := [[0, 1.0], [600, 1.5], [1200, 2.0]]


static func apply(time_years: bool = true) -> void:
	DB.balance.override("tribute.enabled", false)
	DB.balance.override("machines.same_tier_growth", 1.0)
	DB.balance.override("scar_tree.price_growth", 1.0)
	DB.balance.override("chute.years_wave_max", 0)
	if time_years:
		DB.balance.override("years.time_rates", OLD_TIME_RATES)


## Feedback 14.11.2026: Krag I mial 4 etapy Niepokoju 25/50/75/90% (Kajdany 1/1/2/2), faza demona [1, 1, 2, 2, 3],
## Drobny Druk +15 pp na etap. Testy Pieczeci przy 2 Kajdanach i starej kolejnosci etapow – w pamieci.
static func four_stages() -> void:
	DB.balance.override("circles.1", {"stage_pcts": [0.25, 0.5, 0.75, 0.9], "stage_counts": [1, 1, 2, 2]})
	DB.balance.override("demon.phase_by_stage", [1, 1, 2, 2, 3])
	DB.balance.override("envelopes.seals3_unrest_pp", 15)
