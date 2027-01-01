# Czytelność stworów na posadzce: wspólny materiał stwora i bossa (shaders/creature.gdshader) i płaski cień pod nogami.
# Jasność i cień: data/balance.json → ui.creature_look; kontur (jeden dla wszystkich) → ui.creature_outline.
# Nic się tu nie rusza, więc „Ogranicz ruch” nie ma wpływu.
extends RefCounted

const SHADER := preload("res://shaders/creature.gdshader")
const KEY := "ui.creature_look"
const OUTLINE := "ui.creature_outline"
const WANTED := "ui.creature_outline.wanted"
const LINE: Array[StringName] = [&"line_px", &"line_alpha", &"edge_px", &"edge_alpha", &"edge_low", &"halo_px",
	&"halo_alpha"]
const WINDOWS := 4  # tyle okien ma shader

static var _shadow: GradientTexture2D


static func number(key: StringName) -> float:
	return float(DB.balance.get_value("%s.%s" % [KEY, key], 0.0))


## `look` – jasność jednej figury z jej wpisu w data/assets.json (pole `look`: gain, gamma).
static func material(boss := false, look: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	_outline(m)
	m.set_shader_parameter(&"gain", number(&"boss_gain" if boss else &"gain"))
	m.set_shader_parameter(&"gamma", number(&"boss_gamma" if boss else &"gamma"))
	m.set_shader_parameter(&"window_alpha", number(&"window_alpha"))
	for k: String in look:
		m.set_shader_parameter(StringName(k), float(look[k]))
	return m


static func _outline(m: ShaderMaterial) -> void:
	var o: Dictionary = DB.balance.get_value(OUTLINE, {})
	m.set_shader_parameter(&"outline", bool(o.get("enabled", false)))
	m.set_shader_parameter(&"line_color", TabBackdrop.tok(o.get("line_color", "VOID")))
	m.set_shader_parameter(&"edge_color", TabBackdrop.tok(o.get("edge_color", "BONE")))
	for k in LINE:
		m.set_shader_parameter(k, float(o.get(String(k), 0.0)))


## Stwór z listu gończego: ten sam kontur z mocniejszą krawędzią (pola nadpisane w `ui.creature_outline.wanted`).
static func mark_wanted(m: ShaderMaterial, on: bool) -> void:
	_outline(m)
	if not on:
		return
	var o: Dictionary = DB.balance.get_value(WANTED, {})
	m.set_shader_parameter(&"edge_color", TabBackdrop.tok(o.get("edge_color", "GOLD")))
	for k in LINE:
		if o.has(String(k)):
			m.set_shader_parameter(k, float(o[String(k)]))


## Bez konturu: rozpad w popiół i kałuża krwi nie dostają obwódki.
static func no_outline(m: ShaderMaterial) -> void:
	m.set_shader_parameter(&"outline", false)


## Okna w figurze: środek i promienie w px węzła, puste = pełna figura.
static func open_windows(m: ShaderMaterial, at: Array[Vector4]) -> void:
	var out := at.slice(0, WINDOWS)
	while out.size() < WINDOWS:
		out.append(Vector4.ZERO)
	m.set_shader_parameter(&"windows", out)


## Płaski cień w dwóch stopniach (świat w macie, 1.01.2027): `half` = połowa szerokości, stopy w (0,0) węzła.
static func draw_shadow(c: CanvasItem, half: float) -> void:
	if _shadow == null:
		_shadow = GradientTexture2D.new()
		_shadow.gradient = Gradient.new()
		_shadow.gradient.offsets = PackedFloat32Array([0.0, 0.66, 0.69, 0.96, 1.0])
		_shadow.gradient.colors = PackedColorArray([Color(Pal.INK, 0.8), Color(Pal.INK, 0.8),
			Color(Pal.INK, 0.42), Color(Pal.INK, 0.42), Color(Pal.INK, 0.0)])
		_shadow.width = 256
		_shadow.height = 256
		_shadow.fill = GradientTexture2D.FILL_RADIAL
		_shadow.fill_from = Vector2(0.5, 0.5)
		_shadow.fill_to = Vector2(1.0, 0.5)
	var r := Vector2(half, half * number(&"shadow_flat"))
	c.draw_texture_rect(_shadow, Rect2(-r, r * 2.0), false, Color(1, 1, 1, number(&"shadow_alpha")))
