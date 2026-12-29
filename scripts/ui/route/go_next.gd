# Przejście do następnego przystanku trasy (autor 30.12.2026) – jedno miejsce dla obu sposobów, przełącznik
# `Settings.next_room` (Ustawienia → STEROWANIE):
#   route – klik w świecący następny przystanek na pasku trasy (RouteGate),
#   arrow – strzałka obok zegara (PlayButton na panelu, ClockArrow na ekranie oferty, który panel zasłania).
# Oba wykonują tę samą akcję GameAPI z ACTIONS. PLAY przed falą i hordą to nie przejście: zostaje zawsze.
# Bez paska trasy (`ui.route_bar` = false) działa strzałka.
extends RefCounted

const ARROW: StringName = &"arrow"
const ROUTE: StringName = &"route"
## Fazy, z których gracz sam idzie dalej. Pokój „?” ma fazę tego, co w nim jest.
const ACTIONS := {
	PhaseSystem.SHOP: PhaseSystem.ACTION_LEAVE_SHOP,
	PhaseSystem.EVENT: PhaseSystem.SideDeals.ACTION_DECLINE,
}


static func by_route() -> bool:
	return Settings.next_room == ROUTE and bool(DB.balance.get_value("ui.route_bar", false))


## Akcja przejścia w bieżącej fazie (&"" – teraz nie ma dokąd iść).
static func action() -> StringName:
	return ACTIONS.get(Run.phase.phase, &"") if Run.is_alive and Run.phase != null else &""


static func allowed() -> bool:
	var id := action()
	return id != &"" and GameAPI.available_actions().any(func(a: Dictionary) -> bool:
		return a["id"] == id and bool(a["enabled"]))


static func go() -> void:
	if not bool(GameAPI.decide({"id": action()}).get("ok", false)):
		AudioHub.play("ui_error")
