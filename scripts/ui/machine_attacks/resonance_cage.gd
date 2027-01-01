# Klatka rezonansu: naładowana łapie stwora w chwili wejścia na salę, zanim ma on figurę, więc uderzenie nie ma jeszcze
# celu na ekranie. Krok `script` z data/machine_attack_fx/resonance_cage.json czeka na figurę (najwyżej wait_s)
# i wtedy gra kroki `strike` na celu. Gdy cel był widoczny od razu, nic nie robi. Sam nic nie rysuje.
extends Control

var cast := {}  # wypełnia _hub.gd
var left := 0.0


func _ready() -> void:
	left = float(cast["step"].get("wait_s", 0.0))
	if not (cast["targets"] as Array).is_empty():
		queue_free()


func _process(delta: float) -> void:
	if is_queued_for_deletion():
		return
	left -= delta
	var hub: Control = cast["hub"]
	var view: MachineView = hub.floor_view.view(int(cast["machine"]))
	var goals := caught(hub)
	if view != null and not goals.is_empty():
		hub.cast(view, &"strike", target_steps(), goals)
		queue_free()
	elif view == null or left <= 0.0:
		queue_free()


## Złapani, którzy mają już figurę (snapshot Maszyny: fx_victims).
func caught(hub: Control) -> Array:
	for m: Dictionary in hub._machines:
		if int(m["id"]) == int(cast["machine"]):
			return hub.victims(m.get("fx_victims", []))
	return []


## Kroki `each: cast` (w tym ten) poszły już przy uderzeniu.
func target_steps() -> Array:
	return (cast["cfg"]["strike"] as Array).filter(
		func(s: Dictionary) -> bool: return str(s.get("each", "target")) == "target")
