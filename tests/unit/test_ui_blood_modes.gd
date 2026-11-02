extends GutTest
## Q-052 (3), czesc Mechanika (z zywym zyciem i Maszyna na posadzce): rozbryzg na klatce wyniku nie powstaje przy
## blood_mode = reduced ani przy reduce_motion; ofiara nie idzie do Maszyny przy reduce_motion. Plamy, kafle i petle
## animacji – test Grafika tests/scenes/test_ui_blood_motion.gd (w tests/run.gd od M3, Q-054).

const FLOOR := preload("res://scenes/cellar/floor.tscn")

var _blood: StringName
var _motion: bool


func before_each() -> void:
	_blood = Settings.blood_mode
	_motion = Settings.reduce_motion
	Settings.set_value(&"blood_mode", &"full")
	Settings.set_value(&"reduce_motion", false)
	Meta.reset()
	GameAPI.start_life({"seed": 4})


func after_each() -> void:
	Settings.set_value(&"blood_mode", _blood)
	Settings.set_value(&"reduce_motion", _motion)
	GameAPI.end_life(&"test")
	Meta.reset()


func _floor() -> FloorView:
	var f := FLOOR.instantiate() as FloorView
	add_child_autofree(f)
	var snap := Run.snapshot()
	f.sync(snap["floor"], snap["machines"], 0.0)
	return f


func _first_machine() -> int:
	return int(Run.machines.instances[0].id)


func test_floor_fx_and_splash_hidden_when_reduced() -> void:
	var f := _floor()
	var fx: Control = f.get(&"_fx")
	assert_true(fx.visible)
	Settings.set_value(&"blood_mode", &"reduced")
	assert_false(fx.visible, "warstwa rozbryzgow ukryta")
	var n := fx.get_child_count()
	f.add_splash(_first_machine())
	assert_eq(fx.get_child_count(), n, "przy krwi ograniczonej rozbryzg nie powstaje")
	Settings.set_value(&"blood_mode", &"full")
	f.add_splash(_first_machine())
	assert_eq(fx.get_child_count(), n + 1, "przy krwi pelnej rozbryzg jest")


func test_floor_no_motion_when_reduce_motion() -> void:
	var f := _floor()
	var fx: Control = f.get(&"_fx")
	Settings.set_value(&"reduce_motion", true)
	var n := fx.get_child_count()
	f.add_splash(_first_machine())
	assert_eq(fx.get_child_count(), n, "Ogranicz ruch – bez rozbryzgu")
	var victim := {"id": 1, "weight": "light", "look": "plain", "sin": "sloth", "blood": 5, "souls": 15}
	f.walk(victim, Vector2(100, 100), _first_machine())
	assert_eq(fx.get_child_count(), n, "Ogranicz ruch – ofiara nie idzie (pojawia sie od razu w Maszynie)")
