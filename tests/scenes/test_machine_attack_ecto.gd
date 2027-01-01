# Klatka rezonansu (scripts/ui/machine_attacks/resonance_cage.gd): cel bez figury w chwili uderzenia dostaje wiązkę,
# gdy figura się pojawi, i tylko raz.
extends GutTest

const WAIT := preload("res://scripts/ui/machine_attacks/resonance_cage.gd")
const LOOK := preload("res://scripts/ui/machine_attacks/_look.gd")


class FakeHub:
	extends Control
	var floor_view: FloorView
	var seen := false
	var casts: Array = []
	var _machines: Array = [{"id": 1, "fx_victims": [7]}]

	func victims(ids: Array) -> Array:
		return ids.map(func(id: Variant) -> Dictionary: return {"victim": id}) if seen else []

	func cast(_v: MachineView, part: StringName, steps: Array, goals: Array) -> void:
		casts.append([part, steps, goals])


func _wait(hub: FakeHub, targets: Array) -> Control:
	var cfg: Dictionary = LOOK.of("resonance_cage", "ecto")
	var step: Dictionary = (cfg["strike"] as Array).filter(
		func(s: Dictionary) -> bool: return s["kind"] == "script")[0]
	var n: Control = WAIT.new()
	n.cast = {"hub": hub, "machine": 1, "targets": targets, "step": step, "cfg": cfg, "still": false}
	hub.add_child(n)
	n.set_process(false)
	return n


func _hub() -> FakeHub:
	var hub := FakeHub.new()
	hub.floor_view = FloorView.new()
	hub.floor_view._views[1] = (load("res://scenes/ui/components/machine_view.tscn") as PackedScene).instantiate()
	autofree(hub.floor_view._views[1])
	autofree(hub.floor_view)
	add_child_autofree(hub)
	return hub


func test_waits_for_figure() -> void:
	var hub := _hub()
	var n := _wait(hub, [])
	n._process(0.03)
	assert_eq(hub.casts.size(), 0, "jeszcze nie ma kogo łapać")
	hub.seen = true
	n._process(0.03)
	n._process(0.03)
	assert_eq(hub.casts.size(), 1, "raz")
	var kinds: Array = hub.casts[0][1].map(func(s: Dictionary) -> String: return s["kind"])
	assert_eq(kinds, ["beam", "place"], "tylko kroki na celu")
	assert_eq(hub.casts[0][2][0]["victim"], 7)


func test_visible_target_or_timeout_ends() -> void:
	var hub := _hub()
	assert_true(_wait(hub, [{"victim": 7}]).is_queued_for_deletion(), "cel był widoczny od razu")
	var n := _wait(hub, [])
	n._process(10.0)
	assert_true(n.is_queued_for_deletion(), "nikt się nie pojawił")
	assert_eq(hub.casts.size(), 0)
