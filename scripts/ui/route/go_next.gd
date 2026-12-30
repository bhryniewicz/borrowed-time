# Przejście do następnego przystanku trasy (autor 30.12.2026): klik w świecący następny przystanek na pasku trasy
# (RouteGate). Akcja to `advance_action` z logiki (opróżniona sala, Sklep, spotkanie, oferta firmy), tylko gdy
# `can_advance`. Start fali i hordy to nie przejście – StartButton.
extends RefCounted


## Akcja przejścia w bieżącej fazie (&"" – teraz nie ma dokąd iść).
static func action() -> StringName:
	return Run.phase.play.advance_action() if Run.is_alive and Run.phase != null else &""


static func allowed() -> bool:
	return Run.is_alive and Run.phase != null and Run.phase.play.can_advance()


static func go() -> void:
	if not bool(GameAPI.decide({"id": action()}).get("ok", false)):
		AudioHub.play("ui_error")
