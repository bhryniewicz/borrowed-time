extends RefCounted
## Testy mechanik sprzed przegladu 13.11 (Z24/Z25, D225–D226): wylacza skalowanie cen Maszyn i Drzewa Blizn –
## zeby test sprawdzal swoja mechanike, nie nowe dzwignie. Tylko nadpisania w pamieci (DB.balance.override);
## test musi wolac DB.reset_overrides() / DB.reload() w after_each.


static func apply() -> void:
	DB.balance.override("machines.same_tier_growth", 1.0)
	DB.balance.override("scar_tree.price_growth", 1.0)
