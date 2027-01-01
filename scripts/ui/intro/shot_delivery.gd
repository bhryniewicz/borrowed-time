# Ujęcie 5: wózek z kapsułą wjeżdża między Maszyny; kamera jedzie z nim, prasa uderza.
extends "res://scripts/ui/intro/intro_stage.gd"

const FRAMES := 12
const CYCLE_S := 1.0
const SPEED := 213.0  # px płótna na sekundę (stopy i koła się nie ślizgają)
const CART_K := 0.635
const ESCORT_K := 0.60
const FEET := Vector2(500, 863)
const HITS: Array[float] = [0.9, 2.5, 4.1]
const DROP_PX := 150.0

var _press: Sprite2D
var _cart: Sprite2D
var _escort: Sprite2D
var _fire: Sprite2D
var _red: Sprite2D
var _ecto: Sprite2D
var _lane := Vector2.ZERO
var _lane_b := Vector2.ZERO


func build() -> void:
	layer(&"intro_s5_bg")
	_fire = glow(Color(Pal.ALARM, 0.6), 900.0)
	_press = layer(&"intro_s5_press")
	_red = glow(Color(Pal.ALARM, 0.45), 1000.0)
	_escort = _man(&"intro_escort")
	_cart = _man(&"intro_cart")
	_ecto = glow(Color(Pal.GRACE, 0.45), 620.0)
	_lane = point(&"intro_s5_bg", "lane")
	_lane_b = point(&"intro_s5_bg", "back")
	layer(&"intro_s5_fg", 1.6)


func _man(id: StringName) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = String(id)
	s.centered = false
	s.texture = tex(id)
	s.hframes = 4
	s.vframes = 3
	s.offset = vec(UiAssets.entry(id).get("at", [0, 0])) - FEET
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(s)
	return s


func still() -> float:
	return 3.3


func apply(t: float) -> void:
	cue(t, 0.05, "intro_cart")
	var hit := Vector2.ZERO
	var drop := 0.0
	for at in HITS:
		cue(t, at, "intro_press")
		hit += shake(t, at, 13.0, 0.35)
		drop = maxf(drop, pow(seg(t, at - 0.14, at), 2.0) * (1.0 - soft(t, at + 0.12, at + 0.95)))
	cam(Vector2(lerpf(400.0, -395.0, seg(t, -0.4, seconds + 0.2)), -34.0) + hit, 1.0)
	nudge(_press, Vector2(0, DROP_PX * drop - 30.0))
	var x := 560.0 + SPEED * t
	var y := _lane_b.y - (_lane.y - _lane_b.y) * 0.7
	_place(_cart, Vector2(x, y), CART_K, t, 0)
	_place(_escort, Vector2(x + 410.0, y - 22.0), ESCORT_K, t, 4)
	_ecto.position = spot(Vector2(x + 113.0, y - 249.0))
	_fire.position = spot(point(&"intro_s5_bg", "fire"))
	_fire.modulate.a = 0.75 + 0.2 * sin(t * 9.0) * sin(t * 5.3)
	_red.position = spot(point(&"intro_s5_bg", "press"))
	_red.modulate.a = 0.35 + 0.65 * drop


func _place(s: Sprite2D, feet: Vector2, k: float, t: float, phase: int) -> void:
	s.position = spot(feet)
	s.scale = Vector2.ONE * k
	s.frame = (int(t / CYCLE_S * FRAMES) + phase) % FRAMES
