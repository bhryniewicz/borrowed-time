# Drobiny ożywionej ilustracji (LivingArt): kurz, iskry, krople, kartki, popiół – jedno źródło z listy `bits`.
# Rozkład w czasie ten sam co dymu (living_art_smoke.gd), obrazki ze wspólnego arkusza `living_art_bits` (4 × 2).
# Pola: art/v3/living_art/README.md.
extends "res://scripts/ui/living_art_smoke.gd"

const BITS := preload("res://shaders/living_art_bits.gdshader")
const CELLS := Vector2(4, 2)
const KINDS: Dictionary[String, Array] = {"dust": [0], "spark": [1], "drop": [2], "splash": [3], "paper": [4, 5],
	"ash": [6], "glow": [7]}
const HANG := 0.45  # część życia kropli, gdy zbiera się na krawędzi
const LAND := 0.8  # w tej chwili życia kropla uderza


func _shader() -> Shader:
	return BITS


func _puff(src: Dictionary, u: float, key: float) -> void:
	if str(src["kind"]) == "drop":
		_drop(src, u)
		return
	var a := _hash(key)
	var b := _hash(key + 0.37)
	var c := _hash(key + 0.71)
	var go: Array = src.get("go", [0, 0])
	var fall: Array = src.get("fall", [0, 0])
	var big: Array = src["size"]
	var roam := float(src.get("roam_px", 0.0))
	var spread := Vector2(src["from"][2] * (a - 0.5), src["from"][3] * (b - 0.5)) * 2.0
	var pull := lerpf(0.7, 1.3, c)
	var fan := deg_to_rad(float(src.get("fan_deg", 0.0))) * (a * 2.0 - 1.0)  # iskry rozchodzą się wachlarzem
	var way := Vector2(go[0], go[1]).rotated(fan) * pull
	var drop := Vector2(fall[0], fall[1])
	var at := source_at() + spread + way * u + drop * u * u + _shift * (1.0 - u)
	at += Vector2(sin(TAU * (u * 1.3 + a)), 0.5 * cos(TAU * (u * 1.7 + b))) * roam
	var fade := smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.7, 1.0, u))
	var alpha := float(src["alpha"]) * fade
	var r := lerpf(big[0], big[1], u) * lerpf(0.7, 1.3, b)
	var x := Vector2.from_angle(TAU * (a + u * float(src.get("turns", 0.0)) * (1.0 if b > 0.5 else -1.0))) * r
	var y := x.orthogonal() * -1.0
	match str(src["kind"]):
		"spark":
			x = (way + drop * 2.0 * u).normalized() * r * float(src.get("stretch", 3.0))
			y = x.normalized().orthogonal() * -r
			alpha *= 0.65 + 0.35 * sin(TAU * (u * 9.0 + c))
		"paper", "ash":
			y *= cos(TAU * (u * float(src.get("flips", 1.5)) + c))  # kartka obraca się bokiem
		"dust":
			alpha *= 0.6 + 0.4 * sin(TAU * (u * 2.0 + c))
	var cells: Array = KINDS[str(src["kind"])]
	_quad(at, x, y, cells[int(c * cells.size()) % cells.size()], alpha, src)


## Kropla zbiera się, odrywa, spada do `to_y` i rozpryskuje w krąg.
func _drop(src: Dictionary, u: float) -> void:
	var at := source_at()
	var r := float(src["size"][0])
	var alpha := float(src["alpha"])
	if u < LAND:
		var hang := smoothstep(0.0, HANG, u)
		var t := maxf(u - HANG, 0.0) / (LAND - HANG)
		at = at + _shift * (1.0 - t) if u > HANG else at + _shift
		at.y = lerpf(at.y, float(src["to_y"]), t * t)
		_quad(at, Vector2(r * hang, 0.0), Vector2(0.0, r * hang * (1.0 + 1.2 * t)), KINDS["drop"][0], alpha, src)
		return
	var w := (u - LAND) / (1.0 - LAND)
	var big := lerpf(r, float(src["size"][1]), 1.0 - pow(1.0 - w, 2.0))
	_quad(Vector2(at.x, float(src["to_y"])), Vector2(big, 0.0), Vector2(0.0, big * 0.35), KINDS["splash"][0],
		alpha * (1.0 - w), src)


func _quad(at: Vector2, x: Vector2, y: Vector2, cell: int, alpha: float, src: Dictionary) -> void:
	var col := Color(float(src.get("light", 1.0)), float(src.get("out", 1.0)), float(src.get("add", 0.0)), alpha * _force)
	var step := Vector2.ONE / CELLS
	var uv := Vector2(cell % int(CELLS.x), floorf(cell / CELLS.x)) * step
	_points.append_array([at - x - y, at + x - y, at + x + y, at - x + y])
	_colors.append_array([col, col, col, col])
	_uvs.append_array([uv, uv + Vector2(step.x, 0), uv + step, uv + Vector2(0, step.y)])
