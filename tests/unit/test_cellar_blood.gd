# AC M2 (D-004): krew ograniczona wylacza plamy – 0 wezlow w Scene/Decals po victim_died,
# krew pelna – plama jest. Scena Piwnicy instancjonowana naprawde (Grafik).
extends GutTest

const World := preload("res://tests/fixtures/m2_world.gd")
const CELLAR := preload("res://scenes/main/cellar.tscn")

var _blood_before: bool = true


func before_each() -> void:
	_blood_before = Settings.blood_full
	World.reset_world()


func after_each() -> void:
	Settings.blood_full = _blood_before
	World.restore_world()


func _cellar() -> Control:
	var c: Control = CELLAR.instantiate()
	add_child_autofree(c)
	return c


func _decals(c: Control) -> Node2D:
	return c.get_node("Scene/Decals") as Node2D


func test_limited_blood_leaves_no_decals() -> void:
	Settings.blood_full = false
	var c := _cellar()
	Events.victim_died.emit(&"victim_t", 0)
	Events.victim_died.emit(&"victim_u", 0)
	assert_eq(_decals(c).get_child_count(), 0, "krew ograniczona: Decals puste")


func test_full_blood_adds_stain() -> void:
	Settings.blood_full = true
	var c := _cellar()
	Events.victim_died.emit(&"victim_t", 0)
	assert_gt(_decals(c).get_child_count(), 0, "krew pelna: plama w Decals")
	var s := _decals(c).get_child(0) as Sprite2D
	assert_not_null(s)
	assert_eq(int(round(s.rotation_degrees)) % 90, 0, "obrot o wielokrotnosc 90")


func test_verdict_flow_full_vs_limited() -> void:
	Settings.blood_full = true
	var c := _cellar()
	assert_true(TrapSystem.request_build(0, World.PENDULUM))
	VictimSystem.start_life()
	assert_true(VictimSystem.admit(0))
	assert_true(ResolveSystem.pull_lever(0))
	assert_eq(_decals(c).get_child_count(), 1)
	# Przelaczenie na ograniczona usuwa plamy z podlogi.
	Settings.blood_full = false
	Settings.changed.emit()
	assert_eq(_decals(c).get_child_count(), 0)


func test_limited_blood_uses_clean_trap_sprite() -> void:
	Settings.blood_full = false
	var c := _cellar()
	TrapSystem.request_build(0, World.PENDULUM)
	VictimSystem.start_life()
	VictimSystem.admit(0)
	ResolveSystem.pull_lever(0)
	var view := c.get_node("Scene/Nests/Nest0/NestView") as NestView
	view._end_death()
	var trap := c.get_node("Scene/Nests/Nest0/Window/Content/Trap") as TextureRect
	assert_eq(trap.texture, Run.nest(0).trap().sprite_idle, "krew ograniczona: bez *Used")
