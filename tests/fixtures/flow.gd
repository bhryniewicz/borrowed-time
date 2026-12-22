# Testy (M11, 21.12.2026): domyka plansze odblokowania postaci i Kregow (continue_unlock) miedzy zyciami – dopoki stoja,
# akcje Drzewa / begin_life sa niedostepne (StartFlow).
extends RefCounted


## Czysty stan miedzy zyciami przed testem: plansza odblokowania zostawiona przez poprzedni plik blokowalaby
## begin_life i akcje Drzewa (StartFlow.unlock_pending) mimo Meta.reset(). Wolaj po GameAPI.end_life().
static func reset_between() -> void:
	GameAPI.pending_unlocks = []
	GameAPI.pending_circles = []
	GameAPI.pending_begin = {}
	GameAPI.last_summary = {}
	GameAPI.between_screen = &""


static func skip_unlocks() -> void:
	while StartFlow.unlock_pending():
		GameAPI.decide({"id": "continue_unlock"})
