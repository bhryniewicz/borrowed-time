# Nakładka zniszczonej pułapki (machine_damage_fx.gd, 30.12.2026): taśmy i znak w manifeście, dwa stany,
# „Ogranicz ruch”.
extends GutTest

const FX := preload("res://scripts/ui/machine_damage_fx.gd")
const TAPES: Array[String] = ["spark", "wreck", "debris", "mask"]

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
	assert_true(UiAssets.has_file(FX.SIGN))


func test_two_states() -> void:
	_fx._process(0.1)
	assert_false(_fx._skin.visible or _fx._sign.visible, "zwykła – bez nakładki")
	_fx.set_broken(true)
	for i in 60:
		_fx._process(0.1)
	assert_true(_fx._skin.visible and _fx._sign.visible)
	assert_gt(_fx._count, 0, "iskry")
	_fx.set_broken(false)
	_fx._process(0.1)
	assert_false(_fx._skin.visible or _fx._sign.visible, "naprawiona – od razu czysta")


func test_sign_sits_in_the_middle() -> void:
	_fx.set_broken(true)
	_fx._process(0.1)
	var at: Vector2 = _fx._sign.position + _fx._sign.pivot_offset
	assert_almost_eq(at.x, _art.size.x * 0.5, 0.01)
	assert_true(_art.get_rect().encloses(_fx._sign.get_rect()))


func test_reduce_motion_stands_still() -> void:
	Settings.reduce_motion = true
	_fx.set_broken(true)
	for i in 60:
		_fx._process(0.1)
		assert_eq(_fx._sign.scale, Vector2.ONE)
	assert_eq(_fx._count, 0)
