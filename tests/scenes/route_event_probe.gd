# Sonda: pasek trasy po wejściu w drzwi obcej firmy (węzeł oferty ma znak firmy). Jak route_probe, wołać z --only=event.
#   godot … res://tests/scenes/route_event_probe.tscn -- --shots=<katalog> --only=event --lang=pl --depth=2 --seed=5
extends "res://tests/scenes/route_probe.gd"


func _step_event() -> void:
	_skip_to(PhaseSystem.EVENT, 1, int(_arg["depth"]))
	var firm := ""
	for n: Dictionary in Run.phase.to_json()["route"]:
		if n["kind"] == "event":
			firm = str(n["firm"])
	print("FIRMA ", firm, " ", GameAPI.decide({"id": "choose_event_door", "params": {"door": firm}}))
	await _shot("event_in_" + firm, 3.0)
	GameAPI.decide({"id": "side_deal_decline"})
	await _wait(4.0)
	print("PO ", Run.phase.phase, " ", _hud.route.states())
	await _shot("event_after_" + firm, 1.0)
