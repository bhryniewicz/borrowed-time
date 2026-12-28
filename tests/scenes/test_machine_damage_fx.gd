# Nakładka uszkodzonej pułapki (machine_damage_fx.gd, 29.12.2026): taśmy w manifeście, stopnie,
# naprawa, „Ogranicz ruch”.
extends GutTest

const FX := preload("res://scripts/ui/machine_damage_fx.gd")
const TAPES: Array[String] = ["spark", "arc_a", "arc_b", "arc_c", "wisp", "smoke", "wreck", "debris", "mask", "repair"]

var _art: TextureRect
var _fx: Control
var _rm := false


func before_each() -> void:
	_rm = Settings.reduce_motion
	Settings.reduce_motion = false
	_art = TextureRect.new()
	_art.texture = UiAssets.texture(&"machine_salt_pump")
	_art.size = Vector2(120, 120)
	add_child_autofree(_art)
	_fx = FX.new()
	add_child_autofree(_fx)
	_fx.bind(_art, 3)


func after_each() -> void:
	Settings.reduce_motion = _rm


func test_tapes_match_manifest() -> void:
	for t in TAPES:
		var e := UiAssets.entry(StringName("trap_dmg_" + t))
		assert_false(e.is_empty(), t)
		var tex := UiAssets.texture(StringName("trap_dmg_" + t))
		assert_eq(tex.get_width(), int(e["size"][0]) * int(e["frames"]), t)
		assert_lt(int(e["still"]), int(e["frames"]), t)


func test_levels() -> void:
	_fx._process(0.1)
	assert_false(_fx._skin.visible, "sprawna – bez nakładki")
	for l: StringName in [&"light", &"heavy", &"broken"]:
		_fx.set_level(l)
		for i in 60:
			_fx._process(0.1)
		assert_true(_fx._skin.visible, l)
		assert_gt(_fx._count, 0, "przeskoki: %s" % l)
		_fx._count = 0
	_fx.set_level(&"none")
	_fx._process(0.1)
	assert_false(_fx._skin.visible)


func test_repair_wipes_then_ends() -> void:
	_fx.set_level(&"broken")
	_fx.repair()
	_fx.set_level(&"none")
	_fx._process(0.1)
	assert_true(_fx.repairing())
	assert_eq(_fx._mat.get_shader_parameter(&"dead"), 1.0, "do przejścia pasa wygląd sprzed naprawy")
	for i in 12:
		_fx._process(0.1)
	assert_false(_fx.repairing())
	assert_false(_fx._skin.visible)


func test_reduce_motion_has_no_flashes() -> void:
	Settings.reduce_motion = true
	_fx.set_level(&"heavy")
	for i in 60:
		_fx._process(0.1)
		assert_eq(_fx.tremble(), 0.0)
	assert_eq(_fx._count, 0)
	assert_eq(_fx._mat.get_shader_parameter(&"dim"), 0.0)
