# Ujęcie 2: drzwi pękają, w świetle staje dwóch pracowników firmy; na pierwszym planie plecy demona.
extends "res://scripts/ui/intro/intro_stage.gd"

const OPEN_AT := 0.55
const FRAMES := 12
const EYE_Z := 4.6  # kamera renderu s2 i dwa punkty podłogi (z = far, near) – skala idących
const FAR_Z := -8.0
const NEAR_Z := -2.4
const PX_M := 1632.0  # px na metr × odległość w kadrze s2
const WALK_M := 382.0  # px na metr w taśmie chodu
const FEET := Vector2(380, 831)  # stopy na płótnie taśmy

var _dark: Sprite2D
var _lit: Sprite2D
var _doors: Sprite2D
var _flare: Sprite2D
var _haze: Sprite2D
var _men: Array[Sprite2D] = []
var _fg: Sprite2D
var _far := Vector2.ZERO
var _near := Vector2.ZERO


func build() -> void:
	_dark = layer(&"intro_s2_dark")
	_lit = layer(&"intro_s2_lit")
	_doors = layer(&"intro_s2_door")
	_flare = glow(Color(Pal.BONE, 0.5), 1100.0)
	for id: StringName in [&"intro_walkb", &"intro_walka"]:
		var e := UiAssets.entry(id)
		var s := Sprite2D.new()
		s.name = String(id)
		s.centered = false
		s.texture = tex(id)
		s.hframes = 4
		s.vframes = 3
		s.offset = vec(e.get("at", [0, 0])) - FEET
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(s)
		_men.append(s)
	_haze = glow(Color(Pal.STEEL, 0.35), 1900.0)
	_fg = layer(&"intro_s2_fg", 1.9)
	_far = point(&"intro_s2_lit", "far")
	_near = point(&"intro_s2_lit", "near")


func still() -> float:
	return seconds - 0.5


func apply(t: float) -> void:
	cue(t, OPEN_AT, "intro_door")
	cue(t, OPEN_AT + 0.7, "intro_steps")
	cam(Vector2(-22.0 + 9.0 * t, 4.0) + shake(t, OPEN_AT, 16.0), 1.0 + 0.013 * t)
	var u := seg(t, OPEN_AT, OPEN_AT + 0.34)
	_doors.frame = mini(3, int(out_c(u) * 3.99))
	_lit.modulate.a = soft(t, OPEN_AT, OPEN_AT + 0.22)
	_doors.modulate = Color.WHITE
	var door := (_far + Vector2(0, -240))
	_flare.position = spot(door)
	_flare.modulate.a = _lit.modulate.a * (0.5 + 0.5 * (1.0 - soft(t, OPEN_AT + 0.1, OPEN_AT + 0.9)))
	_haze.position = spot(door + Vector2(0, 120))
	_haze.modulate.a = _lit.modulate.a * 0.5
	var z := lerpf(FAR_Z - 0.5, NEAR_Z - 0.4, seg(t, OPEN_AT + 0.25, seconds + 0.3))
	_walk(_men[1], t, z + 0.25, -0.62, 0)
	_walk(_men[0], t, z - 0.55, 0.50, 5)
	# demon: oddycha, przy otwarciu drzwi odrzuca go w bok
	var jolt := out_c(seg(t, OPEN_AT + 0.05, OPEN_AT + 0.45))
	nudge(_fg, Vector2(-250.0 + 46.0 * jolt - 6.0 * t, 8.0 * sin(t * 3.0) - 22.0 * jolt))


## Idący `side` metrów od osi kadru, na głębokości `z`.
func _walk(s: Sprite2D, t: float, z: float, side: float, phase: int) -> void:
	var d := EYE_Z - z
	var k := (1.0 / d - 1.0 / (EYE_Z - FAR_Z)) / (1.0 / (EYE_Z - NEAR_Z) - 1.0 / (EYE_Z - FAR_Z))
	var p := _far + (_near - _far) * k + Vector2(side * PX_M / d, 0)
	s.visible = t > OPEN_AT + 0.1
	s.position = spot(p)
	s.scale = Vector2.ONE * PX_M / d / WALK_M * mag()
	s.frame = (int(t * 11.0) + phase) % FRAMES
	s.modulate.a = soft(t, OPEN_AT + 0.1, OPEN_AT + 0.45)
