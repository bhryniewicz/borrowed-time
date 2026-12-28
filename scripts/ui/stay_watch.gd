# StayWatch – zegarek kieszonkowy na druku decyzji po fali (StayScreen): jasna część tarczy = ile czasu zostało na
# piętrze, reszta wypalona, w ostatniej części terminu czerwona. Warstwy: art/v3/three/clock, stoi w
# miejscu – decyzja zatrzymuje czas. Nic nie liczy: część pozostałą podaje wołający.
class_name StayWatch
extends Control

const SHADER := preload("res://shaders/clock_layer.gdshader")
const FRAME := Vector2(320, 320)  # kadr warstw 1:1
const PIVOT := Vector2(160, 168)  # oś wskazówki w kadrze
const BODY := Rect2(43, 2, 234, 283)  # sam zegarek z uszkiem w kadrze
const WELL_R := 112.0  # ciemne dno koperty
const HAND_SHADE := Vector2(4, 6)
const LAST_PART := 0.1  # czerwone pole na tarczy (część terminu)


## `left` – część czasu piętra, która została (0…1); `box` – pole, na którego środku stoi zegarek.
func _init(box: Rect2, left: float) -> void:
	name = "Watch"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = FRAME
	position = (box.get_center() - BODY.get_center()).round()
	draw.connect(func() -> void: draw_circle(PIVOT, WELL_R, Pal.VOID, true, -1.0, true))
	var dial := _layer(&"clock_dial_a_full").material as ShaderMaterial
	dial.set_shader_parameter(&"dial", true)
	dial.set_shader_parameter(&"center", PIVOT / FRAME)
	dial.set_shader_parameter(&"spent", UiAssets.texture(&"clock_dial_a_spent"))
	dial.set_shader_parameter(&"red", UiAssets.texture(&"clock_dial_a_alarm"))
	dial.set_shader_parameter(&"left_frac", left)
	dial.set_shader_parameter(&"red_amt", 1.0 if left <= LAST_PART else 0.0)
	for shade: bool in [true, false]:
		var hand := _layer(&"clock_hand_a")
		hand.pivot_offset = PIVOT
		hand.rotation = (1.0 - left) * TAU
		if shade:
			hand.position = HAND_SHADE
			hand.self_modulate = Color(Pal.INK, 0.42)
	_layer(&"clock_glass")
	_layer(&"clock_case")


func _layer(id: StringName) -> TextureRect:
	var t := LevelPaper.art(UiAssets.texture(id), Rect2(Vector2.ZERO, FRAME))
	var m := ShaderMaterial.new()
	m.shader = SHADER
	t.material = m
	add_child(t)
	return t
