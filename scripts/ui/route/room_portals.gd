# Portale na tle „Co dalej?” (RoomChoiceScreen). Przed wyborem to sama ilustracja: w każdym portalu tak samo kręci się
# mgła (shader room_portals), a resztą tła rusza LivingArt (data/living_art/room_choice_bg.json). Po wyborze kadr
# wchodzi w portal opcji (`enter`): tło rośnie wokół niego i zalewa je jego barwa. Który portal ma która opcja, mówi
# SLOTS; barwa portalu nic nie znaczy. Dziecko tła, więc rośnie razem z nim. Liczby: `ui.room_portals`.
# „Ogranicz ruch”: nakładki nie ma – sam plik ilustracji, bez wejścia w portal.
extends ColorRect

const SHADER := preload("res://shaders/room_portals.gdshader")
const PATH := "ui.room_portals."
const ART := Vector2(1672, 941)
const SLOTS := {1: [1], 2: [0, 1], 3: [0, 1, 2]}
## Łuk z ościeżem, w pikselach ilustracji.
const ARCH: Array[Rect2] = [Rect2(50, 90, 330, 530), Rect2(472, 212, 270, 458), Rect2(800, 292, 200, 398)]
const HEART: Array[Vector2] = [Vector2(250, 560), Vector2(610, 620), Vector2(922, 650)]
## Środek wiru i półosie portalu.
const WHIRL: Array[Vector4] = [Vector4(222, 400, 105, 190), Vector4(608, 475, 88, 170), Vector4(910, 515, 66, 150)]
const LOOK_Y := 0.62  # środek wejścia w portal: część wysokości łuku
const FLOOD_FROM := 0.35  # od tej części wejścia kadr zalewa barwa portalu

var _bg: TextureRect
var _mat := ShaderMaterial.new()
var _slots: Array = SLOTS[1]
var _t := 0.0


static func value(key: String) -> float:
	return float(DB.balance.get_value(PATH + key, 0.0))


func _init(bg: TextureRect) -> void:
	name = "Portals"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg = bg
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"art", bg.texture)
	_mat.set_shader_parameter(&"mask", UiAssets.texture(&"room_choice_portals_mask"))
	_mat.set_shader_parameter(&"art_px", ART)
	_mat.set_shader_parameter(&"heart", PackedVector2Array(HEART.map(func(p: Vector2) -> Vector2: return p / ART)))
	_mat.set_shader_parameter(&"whirl", PackedVector4Array(WHIRL))
	material = _mat


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func open(options: int) -> void:
	_slots = SLOTS[clampi(options, 1, SLOTS.size())]
	enter(0, 0.0)
	advance(0.0)


## Portal opcji `i` (0 – lewy).
func slot(i: int) -> int:
	return _slots[i]


func advance(delta: float) -> void:
	visible = not Settings.reduce_motion
	_t += delta
	_mat.set_shader_parameter(&"clock", _t)
	_mat.set_shader_parameter(&"mist", value("mist"))
	_mat.set_shader_parameter(&"turn_s", maxf(1.0, value("turn_s")))


## Wejście w portal opcji `i`, `u` 0…1: przybliżenie i zalanie barwą portalu; 0 – tło w spoczynku.
func enter(i: int, u: float) -> void:
	var s := slot(i)
	var pick := Vector3.ZERO
	pick[s] = 1.0
	_bg.pivot_offset = (ARCH[s].position + ARCH[s].size * Vector2(0.5, LOOK_Y)) * _bg.size / ART
	_bg.scale = Vector2.ONE * pow(maxf(1.0, value("zoom")), u * u)
	_mat.set_shader_parameter(&"chosen", pick)
	_mat.set_shader_parameter(&"flood", smoothstep(FLOOD_FROM, 1.0, u))
