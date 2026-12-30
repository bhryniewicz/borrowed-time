# ReelWinFxKit – wspólne klocki „wygranych v2” (gładka, mroczna prezentacja wygranych automatu; wzorzec:
# art/anim_v3/reels_bonus_src/wygrane_v2_podglad/ – lib.py, fx.py): krzywe ruchu bez sprężynowania, „los” z haszu
# (bez randi/randf – deterministycznie z numeru pociągnięcia), korpus tabliczki (zapas),
# miękkie tekstury poświaty. Kolory tylko Pal.* i przejścia między nimi (lerp, alfa).
class_name ReelWinFxKit
extends RefCounted

const FONT_PATH := "res://assets/fonts/elite_caps.tres"

static var _soft: Dictionary = {}  # klucz → GradientTexture2D
static var _font: Font


# --- krzywe ---

static func seg(t: float, a: float, b: float) -> float:
	if b <= a:
		return 1.0 if t >= a else 0.0
	return clampf((t - a) / (b - a), 0.0, 1.0)


static func out_expo(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 if x >= 1.0 else 1.0 - pow(2.0, -10.0 * x)


static func out_cubic(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)


static func in_cubic(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * x


static func smooth(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


## Uderzenie bez sprężynowania: skok o `amp` w `t0` i wykładniczy powrót.
static func punch(t: float, t0: float, amp: float, tau: float) -> float:
	return 0.0 if t < t0 else amp * exp(-(t - t0) / tau)


## Puls „lub-dub” (1,1 uderzenia/s) – ciężki, bez odbić.
static func heartbeat(t: float) -> float:
	if t < 0.0:
		return 0.0
	var ph := fmod(t * 1.1, 1.0)
	return exp(-pow(ph / 0.06, 2.0)) + 0.6 * exp(-pow((ph - 0.2) / 0.06, 2.0))


static func hash01(a: int, b: int) -> float:
	return ReelBigShotParts.hash01(a, b)


# --- zasoby ---

static func font() -> Font:
	if _font == null:
		_font = load(FONT_PATH) as Font
	return _font


## Miękka plama (biel → przezroczystość; barwa z modulate): &"round", &"square" (poświata pola), &"streak" (iskra).
static func soft(kind: StringName) -> Texture2D:
	if _soft.has(kind):
		return _soft[kind]
	var g := Gradient.new()
	var sq := kind == &"square"
	g.offsets = PackedFloat32Array([0.0, 0.62 if sq else 0.35, 1.0])
	g.colors = PackedColorArray([Color(Pal.BONE, 1.0), Color(Pal.BONE, 0.85 if sq else 0.5), Color(Pal.BONE, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_SQUARE if sq else GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 8 if kind == &"streak" else 64
	t.height = 32 if kind == &"streak" else 64
	_soft[kind] = t
	return t


## Materiał z shaderem `path` i barwami tokenów (`cols`: uniform → Color).
static func material(path: String, cols: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path) as Shader
	for k: String in cols:
		m.set_shader_parameter(k, cols[k])
	return m
