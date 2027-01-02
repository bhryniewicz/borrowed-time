# Dym za bossem (prośba autora 2.01.2027: „trochę osobno od postaci”) · ROBOCZE. Kłęby rodzą się przy bossie, a dalej
# żyją na sali: unoszą się, odpływają do tyłu, rosną i rozwiewają, więc za idącym bossem zostaje smuga. Poza i taśmy
# figury ich nie ruszają. Jeden prostokąt za postacią, rysuje shaders/boss_mist.gdshader.
# Boss ma dym, gdy data/boss_fx/<id>.json ma sekcję `mist`; `mist_of` – dym innego bossa (ta sama figura). Pola:
#   shade, body, light – barwy: kontur, kłąb, oświetlony grzbiet; alpha – krycie; line_px, tone_px – kontur i pas tonów;
#   emit – miejsca narodzin po kolei: [x, y, unoszenie, wielkość]; x – część połowy szerokości figury (+ = przód),
#     y – część wysokości, reszta to mnożniki `rise` i `size_px`;
#   spread_px – rozrzut miejsca; seed – od którego numeru kłębu zacząć (inny układ u każdego bossa);
#   rate – kłębów na sekundę (rate × life_s najwyżej 40); life_s – życie kłębu;
#   size_px [od, do] – promień młodego i dojrzałego; rise – px/s w górę; back – px/s do tyłu; sway_px – falowanie;
#   end_size – jaka część promienia zostaje na końcu życia; fade_from – od jakiej części życia blednie;
#   thick_size – o ile rosną kłęby przy `thicken(1)`; thick_s, fade_s.
# `thicken()` woła skrypt efektów bossa (np. pełna kolba). „Ogranicz ruch”: nieruchoma chmura przy bossie.
extends Control

const SHADER := preload("res://shaders/boss_mist.gdshader")
const DATA := "res://data/boss_fx/%s.json"
const MAX := 40  # jak w shaderze
const JUMP := 160.0  # większy skok pozycji = boss przeniesiony, dym idzie z nim od razu
const PAD := 8.0

var layer := ColorRect.new()

var _cfg: Dictionary = {}
var _mat := ShaderMaterial.new()
var _px := Vector2.ZERO
var _at := Vector2.INF  # stopy bossa na sali
var _born_n := 0
var _due := 0.0  # ułamek następnego kłębu
var _puffs: Array[Dictionary] = []  # miejsce w tablicy shadera = numer kłębu % MAX
var _thick := 0.0
var _want := 0.0
var _gone_t := -1.0


## Sekcja `mist` bossa albo pusty słownik.
static func config(boss_id: String) -> Dictionary:
	var d := _data(boss_id)
	if d.has("mist_of"):
		d = _data(str(d["mist_of"]))
	return d.get("mist", {})


static func _data(boss_id: String) -> Dictionary:
	var path := DATA % boss_id
	if boss_id == "" or not FileAccess.file_exists(path):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}


func _init() -> void:
	name = "BossMist"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	layer.name = "Smoke"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat.shader = SHADER
	layer.material = _mat
	add_child(layer)


## Po dodaniu do figury. `px` – rozmiar figury na ekranie, stopy w (0,0) rodzica. Dym od razu w pełni rozwinięty.
func setup(cfg: Dictionary, px: Vector2) -> void:
	_cfg = cfg
	_px = px
	for k: String in ["shade", "body", "light"]:
		_mat.set_shader_parameter(StringName("c_" + k), Color(str(cfg[k])))
	for k: String in ["alpha", "line_px", "tone_px", "fade_from"]:
		_mat.set_shader_parameter(StringName(k), _num(k))
	_puffs.resize(MAX)
	_at = Vector2.ZERO
	_born_n = int(_num("seed"))
	var full := int(_num("rate") * _num("life_s"))
	for i in full:
		_born(1.0, (full - i) / _num("rate"))
	_show()


## 0–1, płynnie w `thick_s`.
func thicken(to: float) -> void:
	_want = clampf(to, 0.0, 1.0)


## Śmierć: nowy dym już nie powstaje, reszta się rozwiewa.
func scatter() -> void:
	_gone_t = 0.0


## Co klatkę z BossFigure; `at` – stopy na sali, `face` – strona, w którą patrzy.
func step(delta: float, at: Vector2, face := 1.0) -> void:
	var calm := Settings.reduce_motion
	if calm or _at.distance_to(at) > JUMP:
		for p in _puffs:
			if not p.is_empty():
				p["at"] += at - _at
	_at = at
	_thick = _want if calm else move_toward(_thick, _want, delta / maxf(0.01, _num("thick_s")))
	if _gone_t >= 0.0:
		_gone_t += delta
	if not calm:
		for p in _puffs:
			if not p.is_empty():
				p["age"] += delta
		_due += delta * _num("rate") * float(_gone_t < 0.0)
		while _due >= 1.0:
			_due -= 1.0
			_born(face, _due / _num("rate"))
	_show()


func _born(face: float, age: float) -> void:
	var emit: Array = _cfg["emit"]
	var e: Array = emit[_born_n % emit.size()]
	var k := float(_born_n)
	var off := Vector2(_hash(k) - 0.5, _hash(k + 0.37) - 0.5) * 2.0 * _num("spread_px")
	_puffs[_born_n % MAX] = {
		"at": _at + Vector2(float(e[0]) * face * _px.x * 0.5, -float(e[1]) * _px.y) + off,
		"go": Vector2(-face * _num("back"), -_num("rise") * float(e[2])) * (0.8 + 0.4 * _hash(k + 0.71)),
		"big": float(e[3]) * (0.8 + 0.4 * _hash(k + 0.19)),
		"turn": _hash(k + 0.53) * TAU,
		"age": age,
	}
	_born_n += 1


## Kłęby do shadera; kadr obejmuje tylko to, co widać.
func _show() -> void:
	var out: Array[Vector4] = []
	var box := Rect2()
	var life := _num("life_s")
	var size_px: Array = _cfg["size_px"]
	for p in _puffs:
		var u: float = 1.0 if p.is_empty() else p["age"] / life
		if u >= 1.0:
			out.append(Vector4.ZERO)
			continue
		var age: float = p["age"]
		var go: Vector2 = p["go"]
		var at: Vector2 = p["at"] - _at + go * age
		at.x += sin(age * TAU / life + float(p["turn"])) * _num("sway_px") * u
		var r: float = lerpf(float(size_px[0]), float(size_px[1]), 1.0 - (1.0 - u) * (1.0 - u)) * float(p["big"])
		r *= smoothstep(0.0, 0.12, u) * lerpf(1.0, _num("end_size"), smoothstep(0.5, 1.0, u))
		r *= 1.0 + _num("thick_size") * _thick
		out.append(Vector4(at.x, at.y, r, u))
		var one := Rect2(at, Vector2.ZERO).grow(r * 2.0 + PAD)
		box = one if box.size == Vector2.ZERO else box.merge(one)
	box = Rect2(box.position.floor(), box.size.ceil())
	layer.position = box.position
	layer.size = box.size
	_mat.set_shader_parameter(&"puffs", out)
	_mat.set_shader_parameter(&"size_px", box.size)
	_mat.set_shader_parameter(&"feet", -box.position)
	_mat.set_shader_parameter(&"gone", clampf(_gone_t / maxf(0.01, _num("fade_s")), 0.0, 1.0))


func _num(key: String) -> float:
	return float(_cfg.get(key, 0.0))


## Stały rozrzut 0–1 z numeru kłębu: sam wygląd, bez losowania.
static func _hash(k: float) -> float:
	return fposmod(sin(k * 12.9898) * 43758.5453, 1.0)
