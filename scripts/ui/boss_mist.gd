# Mgiełka-aura wokół bossa (prośba autora 29.12.2026) · ROBOCZE. Dwa prostokąty z jednym shaderem
# (shaders/boss_mist.gdshader): ten węzeł rysuje się za BossFigure, a `front` – rzadka mgła przy podstawie – przed nią.
# Boss ma mgiełkę, gdy data/boss_fx/<id>.json ma sekcję `mist`; bez niej węzła nie ma. Pola:
#   shade, body, light – barwy: mrok na brzegach, kłąb, oświetlony grzbiet;
#   tint – ile barwy kłębu (reszta to shade); shade_fill – ile mroku między kłębami;
#   alpha, front_alpha – najwyższe krycie za i przed postacią; density – ile kłębów (0–1);
#   base – siła mgły przy stopach; reach [x, y] – zasięg jako część szerokości i wysokości figury;
#   puff_px – wielkość kłębów; rise – px/s w górę; spin – rad/s krążenia;
#   trail – jaka część mgły zostaje na sali za idącym bossem; lag_s, lag_max – spóźnienie (s, px);
#   grain – px kratki; steps – progi krycia; thick_s – jak szybko gęstnieje; fade_s – rozwiewanie po śmierci.
#   mat – true: płaskie, okrągłe kłęby z konturem (shaders/boss_mist_mat.gdshader) zamiast szumu z rastrem.
#   shader – własny shader mgły bossa z tymi samymi polami (ścieżka res://), zamiast wspólnego.
# `thicken()` woła skrypt efektów bossa (np. pełna kolba). „Ogranicz ruch”: nieruchoma mgła, bez spóźniania.
extends Control

const SHADER := preload("res://shaders/boss_mist.gdshader")
const SHADER_MAT := preload("res://shaders/boss_mist_mat.gdshader")
const DATA := "res://data/boss_fx/%s.json"
const STILL_T := 7.0  # klatka przy „Ogranicz ruch”
const PLAIN: Array[String] = ["density", "base", "puff_px", "rise", "spin", "trail", "grain", "steps", "tint",
	"shade_fill"]
const JUMP := 160.0  # większy skok pozycji = boss przeniesiony, mgła idzie z nim od razu
const NOISE_PX := 256

static var _noise: NoiseTexture2D

var _cfg: Dictionary = {}
var _layers: Array[ColorRect] = []
var _t := 0.0
var _tail := Vector2.INF
var _thick := 0.0
var _want := 0.0
var _gone_t := -1.0


## Sekcja `mist` bossa albo pusty słownik.
static func config(boss_id: String) -> Dictionary:
	var path := DATA % boss_id
	if boss_id == "" or not FileAccess.file_exists(path):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return (d as Dictionary).get("mist", {}) if d is Dictionary else {}


func _init() -> void:
	name = "BossMist"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true


## Po dodaniu do figury, za jej postacią. `px` – rozmiar figury na ekranie, stopy w (0,0) rodzica.
func setup(cfg: Dictionary, px: Vector2) -> void:
	_cfg = cfg
	drop_layers()
	var part: Array = cfg["reach"]
	var reach := Vector2(px.x * 0.5 * float(part[0]), px.y * float(part[1]))
	var side := reach.x * 1.4 + _num("lag_max")
	var box := Rect2(-side, -reach.y * 1.3, side * 2.0, reach.y * 1.6)
	for front: bool in [false, true]:
		var m := ShaderMaterial.new()
		m.shader = SHADER_MAT if bool(cfg.get("mat", false)) else SHADER
		if cfg.has("shader"):
			m.shader = load(str(cfg["shader"])) as Shader
		m.set_shader_parameter(&"noise", _tile())
		for k: String in ["shade", "body", "light"]:
			m.set_shader_parameter(StringName("c_" + k), Color(str(cfg[k])))
		for k in PLAIN:
			m.set_shader_parameter(StringName(k), _num(k))
		m.set_shader_parameter(&"alpha", _num("front_alpha" if front else "alpha"))
		m.set_shader_parameter(&"front", front)
		m.set_shader_parameter(&"size_px", box.size)
		m.set_shader_parameter(&"feet", -box.position)
		m.set_shader_parameter(&"reach", reach)
		var c := ColorRect.new()
		c.name = "BossMistFront" if front else "Back"
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.material = m
		c.position = box.position
		c.size = box.size
		if front:
			get_parent().add_child(c)
		else:
			add_child(c)
		_layers.append(c)


func drop_layers() -> void:
	for c in _layers:
		c.free()
	_layers.clear()


## 0–1, płynnie w `thick_s`.
func thicken(to: float) -> void:
	_want = clampf(to, 0.0, 1.0)


## Śmierć: mgła rozchodzi się i rzednie.
func scatter() -> void:
	_gone_t = 0.0


## Co klatkę z BossFigure; `at` – stopy na sali.
func step(delta: float, at: Vector2) -> void:
	var calm := Settings.reduce_motion
	_t = STILL_T if calm else _t + delta
	if calm or _tail.distance_to(at) > JUMP:
		_tail = at
	_tail = at + ((_tail - at) * exp(-delta / maxf(0.01, _num("lag_s")))).limit_length(_num("lag_max"))
	_thick = _want if calm else move_toward(_thick, _want, delta / maxf(0.01, _num("thick_s")))
	if _gone_t >= 0.0:
		_gone_t += delta
	var gone := clampf(_gone_t / maxf(0.01, _num("fade_s")), 0.0, 1.0)
	for c in _layers:
		var m := c.material as ShaderMaterial
		m.set_shader_parameter(&"t", _t)
		m.set_shader_parameter(&"origin", at)
		m.set_shader_parameter(&"lag", _tail - at)
		m.set_shader_parameter(&"thick", _thick)
		m.set_shader_parameter(&"gone", gone)


func _num(key: String) -> float:
	return float(_cfg.get(key, 0.0))


static func _tile() -> NoiseTexture2D:
	if _noise == null:
		var f := FastNoiseLite.new()
		f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		f.frequency = 0.014
		f.fractal_octaves = 3
		_noise = NoiseTexture2D.new()
		_noise.width = NOISE_PX
		_noise.height = NOISE_PX
		_noise.seamless = true
		_noise.noise = f
	return _noise
