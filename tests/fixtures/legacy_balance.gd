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
