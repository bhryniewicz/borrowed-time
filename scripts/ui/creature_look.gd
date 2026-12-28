# Czytelność stworów na posadzce (27.12.2026): wspólny materiał stwora i bossa (shaders/creature.gdshader) i miękki cień
# pod nogami. Liczby: data/balance.json → ui.creature_look. Nic się tu nie rusza, więc „Ogranicz ruch” nie ma wpływu.
extends RefCounted

const SHADER := preload("res://shaders/creature.gdshader")
const KEY := "ui.creature_look"
const RIM: Array[StringName] = [&"rim_px", &"rim_alpha", &"rim_low", &"halo_px", &"halo_alpha"]
const WINDOWS := 4  # tyle okien ma shader

static var _shadow: GradientTexture2D


static func number(key: StringName) -> float:
	return float(DB.balance.get_value("%s.%s" % [KEY, key], 0.0))


## `look` – poprawki jednej figury z jej wpisu w data/assets.json (pole `look`: gain, gamma i klucze RIM).
static func material(boss := false, look: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter(&"rim_color", Pal.BONE)
	for k in RIM:
		m.set_shader_parameter(k, number(k))
	m.set_shader_parameter(&"gain", number(&"boss_gain" if boss else &"gain"))
	m.set_shader_parameter(&"gamma", number(&"boss_gamma" if boss else &"gamma"))
	m.set_shader_parameter(&"window_alpha", number(&"window_alpha"))
	for k: String in look:
		m.set_shader_parameter(StringName(k), float(look[k]))
	return m


## Bez konturu: rozpad w popiół i kałuża krwi nie dostają obwódki.
static func no_rim(m: ShaderMaterial) -> void:
	m.set_shader_parameter(&"rim_alpha", 0.0)
	m.set_shader_parameter(&"halo_alpha", 0.0)


## Okna w figurze: środek i promienie w px węzła, puste = pełna figura.
static func open_windows(m: ShaderMaterial, at: Array[Vector4]) -> void:
	var out := at.slice(0, WINDOWS)
	while out.size() < WINDOWS:
		out.append(Vector4.ZERO)
	m.set_shader_parameter(&"windows", out)


## Miękki cień: `half` = połowa szerokości, stopy w (0,0) węzła.
static func draw_shadow(c: CanvasItem, half: float) -> void:
	if _shadow == null:
		_shadow = GradientTexture2D.new()
		_shadow.gradient = Gradient.new()
		_shadow.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		_shadow.gradient.colors = PackedColorArray([Color(Pal.INK, 1.0), Color(Pal.INK, 0.72), Color(Pal.INK, 0.0)])
		_shadow.fill = GradientTexture2D.FILL_RADIAL
		_shadow.fill_from = Vector2(0.5, 0.5)
		_shadow.fill_to = Vector2(1.0, 0.5)
	var r := Vector2(half, half * number(&"shadow_flat"))
	c.draw_texture_rect(_shadow, Rect2(-r, r * 2.0), false, Color(1, 1, 1, number(&"shadow_alpha")))
