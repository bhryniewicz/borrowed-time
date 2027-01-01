# Ataki klasy „mech”: szczęki Kruszarki rogów (skrypt) dotykają celu na czas, wracają i znikają; „Ogranicz ruch”
# pokazuje je od razu zwarte. Reszta klasy idzie z pliku – sprawdza ją test_machine_attacks.gd.
extends GutTest

const LOOK := preload("res://scripts/ui/machine_attacks/_look.gd")
const HUB := preload("res://scripts/ui/machine_attacks/_hub.gd")
const VIEW := preload("res://scenes/ui/components/machine_view.tscn")
const MACHINES: Array[StringName] = [&"horn_crusher", &"salt_pump", &"exorcism_bell", &"relic_mill"]

var _rm: bool


func before_each() -> void:
	_rm = Settings.reduce_motion


func after_each() -> void:
	Settings.reduce_motion = _rm


func _jaws() -> Control:
	var v := VIEW.instantiate() as MachineView
	add_child_autofree(v)
	v.position = Vector2(300, 300)
	v.setup({"id": 1, "def": "horn_crusher", "family": "mech", "state": "idle", "working": false, "speed": 1.0,
		"interval_s": 4.0})
	var h := HUB.new()
	h.floor_view = FloorView.new()
	h.floor_view._views[1] = v
	h.wall = WallView.new()
	for n: Node in [h.floor_view, h.wall, h._back, h._ground]:
		autofree(n)
	add_child_autofree(h)
	h.set_process(false)
	var steps: Array = LOOK.of("horn_crusher", "mech")["strike"]
	h.cast(v, &"strike", steps, [h._geom(Rect2(700, 200, 60, 120))])
	var out: Control = null
	for n: Node in h.pieces():
		if n.has_method("reach"):
			out = n
	out.set_process(false)
	return out


func test_every_machine_has_own_attack() -> void:
	for id in MACHINES:
		var part := &"aura" if id == &"relic_mill" else &"strike"
		assert_true(LOOK.has_part(id, "mech", part), id)


func test_jaws_hit_in_time_and_leave() -> void:
	Settings.reduce_motion = false
	var j := _jaws()
	assert_eq(j.frame(), j.OPEN)
	j._process(LOOK.common("max_lag_s"))
	assert_almost_eq(j.reach(), 1.0, 0.001, "chwyt najpóźniej po max_lag_s")
	assert_true(j.frame() in [j.SNAP, j.SHUT])
	j._process(j.life_s())
	assert_true(j.is_queued_for_deletion())


func test_reduce_motion_shows_shut_jaws() -> void:
	Settings.reduce_motion = true
	var j := _jaws()
	assert_eq(j.frame(), j.SHUT)
	assert_eq(j.reach(), 1.0)
