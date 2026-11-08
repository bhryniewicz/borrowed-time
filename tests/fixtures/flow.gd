# Testy (M11): domyka plansze odblokowania postaci (continue_unlock) miedzy zyciami – po 2+ zyciach rozliczenie
# odblokowuje Rzeznika, a w stanie character_unlock akcje Drzewa / begin_life sa niedostepne (kamien M11 §7 p. 9).
extends RefCounted


static func skip_unlocks() -> void:
	while GameAPI.between_screen == GameAPI.SCREEN_CHARACTER_UNLOCK and not GameAPI.pending_unlocks.is_empty():
		GameAPI.decide({"id": "continue_unlock"})
