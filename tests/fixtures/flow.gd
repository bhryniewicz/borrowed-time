# Testy (M11, 21.12.2026): domyka plansze odblokowania postaci i Kregow (continue_unlock) miedzy zyciami – dopoki stoja,
# akcje Drzewa / begin_life sa niedostepne (StartFlow).
extends RefCounted


static func skip_unlocks() -> void:
	while StartFlow.unlock_pending():
		GameAPI.decide({"id": "continue_unlock"})
