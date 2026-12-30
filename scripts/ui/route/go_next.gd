# Przejście do następnego przystanku trasy (autor 30.12.2026) – jedno miejsce dla obu sposobów, przełącznik
# `Settings.next_room` (Ustawienia → STEROWANIE):
#   route – klik w świecący następny przystanek na pasku trasy (RouteGate),
#   arrow – strzałka obok zegara (PlayButton na panelu, ClockArrow na ekranie oferty, który panel zasłania).
# Oba wykonują tę samą akcję: `advance_action` z logiki (opróżniona sala, Sklep, oferta firmy) i oba tylko wtedy, gdy
# `can_advance`. PLAY przed falą i hordą to nie przejście: zostaje zawsze.
# Bez paska trasy (`ui.route_bar` = false) działa strzałka.
extends RefCounted

const ARROW: StringName = &"arrow"
const ROUTE: StringName = &"route"


static func by_route() -> bool:
	return Settings.next_room == ROUTE and bool(DB.balance.get_value("ui.route_bar", false))


## Akcja przejścia w bieżącej fazie (&"" – teraz nie ma dokąd iść).
static func action() -> StringName:
	return Run.phase.play.advance_action() if Run.is_alive and Run.phase != null else &""


static func allowed() -> bool:
	return Run.is_alive and Run.phase != null and Run.phase.play.can_advance()


static func go() -> void:
	if not bool(GameAPI.decide({"id": action()}).get("ok", false)):
		AudioHub.play("ui_error")
