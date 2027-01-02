# Portal zamiast drzwi drogi stworów (PRÓBA 02.01.2027, prośba autora): kamienny łuk z barwną mgłą w środku, przy dole
# sali krąg w posadzce. Włącza go `ui.road_doors.style` = portals, barwę daje `ui.road_doors.portals.color`. Grafiki
# `road_portal_<strona>` (data/assets.json, art/v3/three/portale_sal/) mają te same kadry i progi co `road_door_*`,
# mgłę rysuje shaders/road_portal.gdshader. Siła świecenia: zgasły po fali → uśpiony → zapowiedź → stwory wychodzą.
# „Ogranicz ruch”: mgła stoi, siła zmienia się od razu.
extends "res://scripts/ui/roads/road_door.gd"

const SHADER := preload("res://shaders/road_portal.gdshader")
const LOOK := CONFIG + ".portals."
const TONES: Array[String] = ["deep", "low", "mid", "high"]
const WRAP_S := 3600.0

var _mat := ShaderMaterial.new()
var _power := 0.0
var _goal := 0.0
var _clock := 0.0
var _used := false  # tą drogą ktoś już wyszedł w tej fali


func setup(id: String, start: Vector2) -> void:
	super.setup(id, start)
	_mat.shader = SHADER
	material = _mat
	_clock = position.x * 0.13  # sąsiednie portale nie falują tak samo
	paint(str(_look("color", "green")))
	_mat.set_shader_parameter(&"swirl", float(_look("swirl.bottom" if _art == art_of("s1") else "swirl.arch", 0.3)))
	for k: String in ["stone_light", "floor_light"]:
		_mat.set_shader_parameter(StringName(k), float(_look(k, 0.5)))
	_power = _level("asleep")
	_push()


## Barwa mgły: wpis z `portals.colors` – cztery tony od cienia do światła, każdy [token, token, ile drugiego].
func paint(color: String) -> void:
	var tones: Dictionary = _look("colors", {}).get(color, {})
	for k in TONES:
		var t: Array = tones.get(k, ["VOID", "VOID", 0.0])
		var c := (Pal.get(StringName(t[0])) as Color).lerp(Pal.get(StringName(t[1])) as Color, float(t[2]))
		_mat.set_shader_parameter(StringName(k), c)


func is_open() -> bool:
	return _goal == _level("open") and is_equal_approx(_power, _goal)


func sync(open: bool, delta: float, _next := false, _wave := false) -> void:
	_used = (_used or open) and _wave
	_goal = _level("open" if open else ("next" if _next else ("closed" if _used else "asleep")))
	if Settings.reduce_motion:
		_power = _goal
	else:
		var s := maxf(0.01, float(_look("rise_s" if _goal > _power else "fall_s", 1.0)))
		_power = move_toward(_power, _goal, delta / s)
		_clock = fmod(_clock + delta * float(_look("speed", 1.0)) * (0.4 + _power), WRAP_S)
	_push()


func _push() -> void:
	_mat.set_shader_parameter(&"power", _power)
	_mat.set_shader_parameter(&"clock", _clock)


func _level(state: String) -> float:
	return float(_look("power." + state, 0.0))


static func _look(key: String, fallback: Variant) -> Variant:
	return DB.balance.get_value(LOOK + key, fallback)
