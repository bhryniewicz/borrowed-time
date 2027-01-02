# Ataki Maszyn na stworze, który w chwili uderzenia nie ma jeszcze figury (wejście na salę): hub czeka na figurę
# i gra raz, zamiast gubić efekt. Dane: Klatka rezonansu, Kruszarka rogów.
extends GutTest

const HUB := preload("res://scripts/ui/machine_attacks/_hub.gd")
const VICTIM := 7


class LateWall:
	extends WallView
	var seen := false

	func victim_box(_id: int) -> Rect2:
		return Rect2(600, 200, 60, 120) if seen else Rect2()


func _stage(def: String, family: String) -> Control:
	var v := (load("res://scenes/ui/components/machine_view.tscn") as PackedScene).instantiate() as MachineView
	add_child_autofree(v)
	v.setup({"id": 1, "def": def, "family": family, "state": "idle", "working": false, "speed": 1.0, "interval_s": 1.0})
	var h := HUB.new()
	h.floor_view = FloorView.new()
	h.floor_view._views[1] = v
	h.wall = LateWall.new()
	for n: Node in [h.floor_view, h.wall, h._back, h._ground]:
		autofree(n)
	add_child_autofree(h)
	h.set_process(false)
	return h


func test_waits_for_figure() -> void:
	for id: Array in [["resonance_cage", "ecto"], ["horn_crusher", "mech"]]:
		var h := _stage(id[0], id[1])
		h._on_effect({"machine": 1, "victims": [VICTIM]})
		h._process(0.03)
		assert_eq(h.pieces().size(), 0, "%s: jeszcze nie ma kogo trafić" % id[0])
		h.wall.seen = true
		h._process(0.03)
		var n: int = h.pieces().size()
		assert_gt(n, 1, id[0])
		h._process(0.03)
		assert_eq(h.pieces().size(), n, "%s: raz" % id[0])


func test_gives_up_after_wait() -> void:
	var h := _stage("horn_crusher", "mech")
	h._on_effect({"machine": 1, "victims": [VICTIM]})
	h._process(10.0)
	h.wall.seen = true
	h._process(0.03)
	assert_eq(h.pieces().size(), 0)
