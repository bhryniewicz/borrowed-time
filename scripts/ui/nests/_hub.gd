# Gniazda w Piwnicy (27.12.2026): widok na posadzce (nest_view) i wskazywanie miejsca pod kupioną albo przenoszoną
# Maszynę (place_mode). Prośby przychodzą z zakładki MASZYNY przez PanelTabs (`place_requested`, `move_requested`),
# czyli dopiero po pieczątce; karta i spis się wtedy zamykają i widać salę.
extends Node

const VIEW := preload("res://scripts/ui/nests/nest_view.gd")
const MODE := preload("res://scripts/ui/nests/place_mode.gd")

var view := VIEW.new()
var mode := MODE.new()


## Widok leży na posadzce pod znakami i Maszynami, wskazywanie – na `top` (cały ekran, więc klik w panel to rezygnacja).
func setup(world: Control, ground: FloorView, top: Control, hud: PhaseHud, tabs: PanelTabs) -> void:
	name = "Nests"
	ground.add_child(view)
	ground.move_child(view, ground.decal_layer().get_index())
	top.add_child(mode)
	top.move_child(mode, 0)
	mode.setup(view, world, ground, hud)
	if tabs != null:
		tabs.place_requested.connect(mode.build)
		tabs.move_requested.connect(mode.move)
		tabs.tab_opened.connect(func(_id: StringName) -> void: mode.cancel())


## Co klatkę z Piwnicy: snapshot `run`.
func sync(snap: Dictionary, delta: float) -> void:
	view.sync((snap.get("floor", {}) as Dictionary).get("cells", []), Run.phase != null and Run.phase.is_fighting(),
		delta)
	mode.sync(snap, delta)
