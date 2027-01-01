# Roleta między pełnymi scenami trasy (scripts/ui/transitions/stop_shutter.gd): przejmuje i zwalnia starą scenę, druki
# nowej wjeżdżają i kończą na swoim miejscu, dwie zmiany pod rząd to jedno zamknięcie, mysz i klawisze zablokowane.
extends GutTest

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const SHUTTER := preload("res://scripts/ui/transitions/stop_shutter.gd")
const STOP := preload("res://scripts/ui/route/route_stop.gd")
const STEP := 1.0 / 30.0


class Scene extends Control:
	var row: Array = [Control.new(), Control.new()]

	func _init() -> void:
		var field := Control.new()
		field.name = "Field"
		add_child(field)
		ScreenBanner.attach(field, "SCREEN_TITLE_SHOP")
		for i in row.size():
			row[i].size = Vector2(300, 400)
			row[i].position = Vector2(900 + 400 * i, 200)
			add_child(row[i])

	func stop_sheets() -> Array:
		return row


var _s: SHUTTER


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = false
	Flow.start({}, [[{"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}]])
	_s = SHUTTER.new()
	add_child_autofree(_s)
	_s.set_process(false)
	await wait_process_frames(2)


func after_each() -> void:
	Flow.stop()
	Settings.reduce_motion = false


func _scene() -> Scene:
	var s := Scene.new()
	add_child_autofree(s)
	return s


func _run(s: float) -> void:
	for _i in ceili(s / STEP):
		_s._process(STEP)


func test_old_scene_leaves_and_new_sheets_land_in_place() -> void:
	var old := _scene()
	var fresh := _scene()
	var at: Vector2 = fresh.row[0].position
	_s.play(old)
	_s.enter(fresh)
	assert_true(_s.is_ancestor_of(old))
	_run(SHUTTER.s_of("lead_s"))
	assert_gt(old.row[1].offset_transform_position.x, 0.0, "druki odjeżdżają w prawo")
	assert_gt(fresh.row[0].offset_transform_position.x, _s.size.x - at.x, "nowe czekają za brzegiem")
	_run(_s._open_at() - _s._t - STEP)
	assert_true(old.is_queued_for_deletion(), "stara scena znika za zamkniętymi płytami")
	assert_true(_s.closing())
	assert_almost_eq(_s._top.position.y + _s._top.size.y, _s._low.position.y, 1.0)
	_run(3.0)
	assert_false(_s.active())
	for c: Control in fresh.row + [fresh.get_node("Field/ScreenBanner")]:
		assert_eq(c.offset_transform_position, Vector2.ZERO)
	assert_eq(fresh.row[0].position, at)


func test_two_changes_in_a_row_are_one_closing() -> void:
	_s.play(_scene())
	_run(0.1)
	var t := _s._t
	var doors := _scene()
	_s.play(null)
	_s.enter(doors)
	assert_eq(_s._t, t)
	assert_eq(_s._scene, doors)


func test_blocks_mouse_and_keys_only_while_it_lasts() -> void:
	assert_false(_s.visible)
	_s.play(_scene())
	assert_eq(_s.mouse_filter, Control.MOUSE_FILTER_STOP)
	assert_eq(_s._old.mouse_behavior_recursive, Control.MOUSE_BEHAVIOR_DISABLED)
	assert_eq(get_tree().root.get_child(-1), _s._lock, "przed ekranami gry")
	_s.finish()
	assert_false(_s.visible)


func test_new_life_cuts_it() -> void:
	_s.play(_scene())
	EventBus.emit(&"life_ended", {})
	assert_false(_s.active())


func test_reduced_motion_and_headless_do_not_roll() -> void:
	assert_false(TransitionLayer.rolls())
	assert_false(TransitionLayer.covers_stop())


## Wyjście z drzwi: ich pasek jest już schowany, a kopia i tak rusza z jego miejsca.
func test_bar_starts_where_the_hidden_one_was() -> void:
	var bar: Control = (load(SHUTTER.BAR) as PackedScene).instantiate()
	bar.on_stop = true
	add_child_autofree(bar)
	bar.position = Vector2(700, 16)
	bar.visible = false
	_s.play(_scene())
	assert_eq(_s._bar_from, Vector2(700, 16))
	assert_true(_s._bar.visible)


## Drzwi i pokój za nimi to jeden węzeł: wózek dojechał do drzwi, więc w Sklepie już stoi.
func test_cart_does_not_ride_twice_to_the_same_stop() -> void:
	assert_true(Flow.until(PhaseSystem.SHOP))
	var rides: Array[bool] = []
	for _i in 2:
		var stop: Control = STOP.new()
		add_child_autofree(stop)
		stop._process(0.0)
		rides.append(stop.bar.riding())
	assert_eq(rides, [true, false] as Array[bool])
