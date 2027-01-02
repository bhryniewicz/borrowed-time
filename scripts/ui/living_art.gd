# LivingArt – ożywia ilustrację w dowolnym TextureRect, nie zmieniając samego obrazu (autor 1.01.2027: „spróbujmy
# zanimować jedną z grafik na eventy”, potem: wszystkie eventy w tym samym stylu). Każda ilustracja ma własny plik
# data/living_art/<id ilustracji>.json (pola: art/v3/living_art/README.md), który nadpisuje wspólne liczby
# balance.json → ui.living_art, oraz własne mapy i wycinki `<maps>_…` z generatora art/v3/living_art/gen_<nazwa>.py.
# Obraz porusza shaders/living_art.gdshader, wycinki postaci i przedmiotów (`layers`) living_art_layer.gd nad
# domalowanym tłem `<maps>_plate`, dym living_art_smoke.gd, drobiny living_art_bits.gd.
#   LivingArt.attach(obraz, &"encounter_bad_escape_bg")  – null, gdy ilustracja nie ma pliku albo ruch jest wyłączony
# „Ogranicz ruch”: obraz bez materiału i bez warstw, dokładnie jak plik. Nic nie liczy, nie czyta stanu gry.
extends Control

const SHADER := preload("res://shaders/living_art.gdshader")
const MOVES := preload("res://scripts/ui/living_art_moves.gd")
const LAYER := preload("res://scripts/ui/living_art_layer.gd")
const SMOKE := preload("res://scripts/ui/living_art_smoke.gd")
const BITS := preload("res://scripts/ui/living_art_bits.gd")
const CFG := "ui.living_art"
const DIR := "res://data/living_art/%s.json"
const FOG := &"boss_splash_fog"
const PUFFS := &"living_art_puffs"  # wspólne kłęby, gdy ilustracja nie ma własnych
const BITS_SHEET := &"living_art_bits"
## Mapa, której ilustracja nie ma, to jednolity kolor: nic się nie rusza, dym widać wszędzie.
const NEUTRAL: Dictionary[String, Color] = {"depth": Color(0.4, 0.0, 0.0), "move": Color8(128, 128, 0),
	"light": Color(0.0, 0.0, 0.0), "smoke": Color(1.0, 1.0, 1.0), "rig": Color(0.0, 1.0, 1.0)}
const NUMBERS: Array[String] = ["loop_s", "breath_px", "breath_s", "sway_px", "sway_s", "flame_px", "flame_s",
	"flow_px", "flow_s", "mist", "mist_back", "glow", "glow_s", "shafts", "bubbles", "eye_glow", "blink_s"]
const LIGHTS := 8  # miejsca w shaderze obrazu; w wycinku LAYER_LIGHTS
const LAYER_LIGHTS := 4
const EYES := 4
const HALO := 0.35
## Migotanie świecy, gdy światło nie ma własnego `motion`: [okres, siła], i stały dodatek.
const CANDLE: Array[Vector2] = [Vector2(1.3, 0.36), Vector2(0.47, 0.24), Vector2(0.19, 0.2)]
const CANDLE_BASE := 0.25

## Zegar wspólny: po powrocie na ekran ruch idzie dalej.
static var clock := 0.0
static var _moved_in := -1  # klatka, w której zegar już ruszył: dwa obrazy naraz nie mogą go przyspieszyć
static var _blank: Dictionary[String, Texture2D] = {}

## Siła ruchu narasta od 0, więc na wejściu nic nie przeskakuje.
var amount := 0.0
## Sekundy od wejścia na ekran (wskazówki i koła ruszają z namalowanego miejsca).
var age := 0.0
## Dane ilustracji scalone ze wspólnymi.
var cfg: Dictionary
var layers: Array[LAYER] = []
var _pic: TextureRect
var _mat := ShaderMaterial.new()
var _moves: MOVES
var _look := Vector2.ZERO
var _emitters: Array[SMOKE] = []
var _sources: Array[Dictionary] = []


func _init(pic: TextureRect, values: Dictionary) -> void:
	name = "LivingArt"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pic = pic
	cfg = values
	_moves = MOVES.new(values)


## Ustawia zegar pętli (sondy).
static func seek(s: float) -> void:
	clock = s


## Dane ilustracji z jej pliku scalone ze wspólnymi; {} = ilustracja nieruchoma.
static func config(id: StringName) -> Dictionary:
	var path := DIR % id
	if not FileAccess.file_exists(path):
		return {}
	var own: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not own is Dictionary:
		push_warning("LivingArt: błąd w %s" % path)
		return {}
	var out: Dictionary = (DB.balance.get_value(CFG, {}) as Dictionary).merged(own, true)
	out["maps"] = str(out.get("maps", String(id).trim_suffix("_bg")))
	return out


## Id map i wycinków ilustracji (do wczytania w tle); puste = ilustracja nieruchoma.
static func art_ids(id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	var values := config(id) if bool(DB.balance.get_value(CFG + ".on", false)) else {}
	if values.is_empty():
		return out
	var tags := ["plate", "depth", "move", "light", "smoke", "rig", "puffs"]
	for l: Dictionary in values.get("layers", []):
		tags.append(str(l.get("file", "")))
	for tag: String in tags:
		var one := StringName("%s_%s" % [values["maps"], tag])
		if tag != "" and not one in out and UiAssets.has_file(one):
			out.append(one)
	return out


static func attach(pic: TextureRect, id: StringName) -> Node:
	if not bool(DB.balance.get_value(CFG + ".on", false)):
		return null
	var values := config(id)
	if values.is_empty():
		return null
	var n := new(pic, values)
	pic.add_child(n)
	return n


func _ready() -> void:
	_mat.shader = SHADER
	_fill(_mat)
	_mat.set_shader_parameter(&"light_map", _map("light"))
	_mat.set_shader_parameter(&"fog", UiAssets.texture(FOG))
	for k: String in ["flow_up", "flow_side"]:
		_mat.set_shader_parameter(StringName(k), _pair(k))
	for values: Dictionary in cfg.get("layers", []):
		_add_emitters(str(values["name"]))
		_add_layer(values)
	_add_emitters("")
	_process(0.0)


## Wspólne dla obrazu i wycinków.
func _fill(mat: ShaderMaterial) -> void:
	for m: String in ["depth", "move"]:
		mat.set_shader_parameter(StringName(m + "_map"), _map(m))
	mat.set_shader_parameter(&"plate", _map("plate"))
	mat.set_shader_parameter(&"art_px", _pic.texture.get_size())
	mat.set_shader_parameter(&"air_at", _pair("air_at"))
	for k in NUMBERS:
		mat.set_shader_parameter(StringName(k), float(cfg[k]))


func _add_layer(values: Dictionary) -> void:
	var node := LAYER.new(values, layer(str(values.get("parent", ""))), cfg.get("motions", {}), float(cfg["depth"]))
	layers.append(node)
	add_child(node)
	if not values.has("file"):
		return
	var id := StringName("%s_%s" % [cfg["maps"], values["file"]])
	_fill(node.mat)
	node.show_art(UiAssets.texture(id), values.get("box", UiAssets.entry(id).get("art_box", [])), _map("rig"))
	var eyes := PackedVector4Array()
	for e: Array in values.get("eyes", []):
		eyes.append(Vector4(e[0], e[1], e[2], e[3]))
	eyes.resize(EYES)
	node.mat.set_shader_parameter(&"eyes", eyes)
	if values.has("eye_rgb"):
		node.mat.set_shader_parameter(&"eye_tint", _tint(values["eye_rgb"]))


## Wycinek po nazwie z pliku danych; null, gdy go nie ma.
func layer(id: String) -> LAYER:
	for l in layers:
		if str(l.layer["name"]) == id:
			return l
	return null


## Źródła dymu i drobin rysowane pod wycinkiem `under`; "" = nad wszystkimi.
## Źródło bez `under` i `over` – za pierwszym wycinkiem.
func _add_emitters(under: String) -> void:
	var first := layers.is_empty() and under != ""
	for list: String in ["smoke", "bits"]:
		var all: Array = cfg.get(list, [])
		for i in all.size():
			var src: Dictionary = all[i]
			var place := "" if bool(src.get("over", false)) else str(src.get("under", "*"))
			if place == under or (place == "*" and (first or (cfg.get("layers", []) as Array).is_empty())):
				_add_emitter(list, src, int(src.get("seed", i)))


func _add_emitter(list: String, src: Dictionary, index: int) -> void:
	var uniforms := {&"smoke_map": _map("smoke"), &"plate": _map("plate"), &"art_px": _pic.texture.get_size(),
		&"air_at": _vec(src.get("air_at", cfg["air_at"]))}
	if src.has("rgb"):
		uniforms[&"own_air"] = _tint(src["rgb"])
	var node: SMOKE
	if list == "bits":
		node = BITS.new(UiAssets.texture(BITS_SHEET), src, index, _moves, uniforms)
	else:
		var own := StringName("%s_puffs" % cfg["maps"])
		node = SMOKE.new(UiAssets.texture(own if UiAssets.has_file(own) else PUFFS), src, index, _moves, uniforms)
	_emitters.append(node)
	_sources.append(src)
	add_child(node)


func _map(tag: String) -> Texture2D:
	var id := StringName("%s_%s" % [cfg["maps"], tag])
	if UiAssets.has_file(id):
		return UiAssets.texture(id)
	if tag == "plate":
		return _pic.texture  # nic nie jest wycięte
	if not _blank.has(tag):
		var img := Image.create(2, 2, false, Image.FORMAT_RGB8)
		img.fill(NEUTRAL[tag])
		_blank[tag] = ImageTexture.create_from_image(img)
	return _blank[tag]


func _process(delta: float) -> void:
	visible = not Settings.reduce_motion
	if Settings.reduce_motion:
		_pic.material = null
		amount = 0.0
		return
	_pic.material = _mat
	scale = _pic.size / _pic.texture.get_size()
	var loop_s := float(cfg["loop_s"])
	var frame := Engine.get_process_frames()
	if delta > 0.0 and frame != _moved_in:
		_moved_in = frame
		clock = fposmod(clock + delta, loop_s)
	age += delta
	_moves.clock = clock
	_moves.age = age
	amount = minf(amount + delta / maxf(float(cfg["fade_s"]), 0.01), 1.0)
	var view := _pic.get_viewport_rect().size
	var mouse := (_pic.get_viewport().get_mouse_position() / view * 2.0 - Vector2.ONE).clampf(-1.0, 1.0)
	_look = _look.lerp(-mouse, 1.0 - exp(-delta * float(cfg["look_ease"])))
	var turn := TAU * clock / _moves.every(float(cfg["drift_s"]))
	var look := _look * _pair("look_px") + Vector2(sin(turn), sin(turn * 2.0 + 0.8)) * _pair("drift_px")
	var hit := _hits()
	look += hit["shake"]
	var flash := float(hit["flash"]) * amount
	for l in layers:
		l.pose(_moves, amount)
	var mats: Array[ShaderMaterial] = [_mat]
	mats.append_array(layers.map(func(l: LAYER) -> ShaderMaterial: return l.mat))
	for mat in mats:
		mat.set_shader_parameter(&"loop", clock / loop_s)
		mat.set_shader_parameter(&"amount", amount)
		mat.set_shader_parameter(&"look", look)
		mat.set_shader_parameter(&"push", float(cfg["push"]) * (0.5 - 0.5 * cos(turn)))
		mat.set_shader_parameter(&"flash", flash)
	_light_up()
	for i in _emitters.size():
		var shift := Vector2.ZERO
		if _sources[i].has("on"):
			var from := _emitters[i].source_at()
			shift = layer(_sources[i]["on"]).carry_at(from) * from - from
		_emitters[i].show_at(float(cfg["smoke_force"]) * smoothstep(0.0, 1.0, amount), flash, shift * amount)


## Uderzenia zdarzeń: wstrząs kadru i rozbłysk sumują się, krąg i plama światła idą z ostatniego.
func _hits() -> Dictionary:
	var out := {"shake": Vector2.ZERO, "flash": 0.0}
	var last := -1.0
	for id: String in _moves.events:
		var e: Dictionary = _moves.events[id]
		var t := _moves.since_hit(id)
		if t < 0.0:
			continue
		out["flash"] += float(e.get("flash", 0.0)) * exp(-t * 3.4) * minf(t * 30.0, 1.0)
		out["shake"] += Vector2(sin(t * 61.0), cos(t * 47.0)) * float(e.get("shake_px", 0.0)) * exp(-t * 7.0)
		if e.has("at_px") and (last < 0.0 or t < last):
			last = t
			_mat.set_shader_parameter(&"hit_at", _vec(e["at_px"]))
			_mat.set_shader_parameter(&"flash_px", float(e.get("flash_px", 150.0)))
			_mat.set_shader_parameter(&"ripple_px", float(e.get("ripple_px", 0.0)))
	_mat.set_shader_parameter(&"hit_age", last)
	return out


## Źródła światła: świeci tło wokół (i wycinki z `lit`), a światło przyczepione do wycinka (`on`) jedzie z nim.
func _light_up() -> void:
	var on_art: Array[Array] = []
	var on_layer: Dictionary[String, Array] = {}
	var all: Array = cfg.get("lights", [])
	for i in all.size():
		var s: Dictionary = all[i]
		var at := _vec(s["at"])
		var power := float(s["force"]) * _level(s, i)
		var halo := HALO * float(s.get("halo", 1.0))
		var tint := Color(0, 0, 0, 2.0) if s.get("rgb") is String else _tint(s.get("rgb", []))
		var own := str(s.get("on", ""))
		var now := at
		if own != "":
			now = layer(own).carry_at(at) * at
			on_layer.get_or_add(own, []).append([Vector4(at.x, at.y, s["r"], power), tint, Vector2(halo, 1.0)])
		on_art.append([Vector4(now.x, now.y, s["r"], power), tint, Vector2(halo, 0.0 if own != "" else 1.0)])
		for id: String in s.get("lit", []):
			on_layer.get_or_add(id, []).append([Vector4(now.x, now.y, s["r"], power), tint, Vector2(halo, 0.0)])
	_put_lights(_mat, on_art, LIGHTS)
	for id in on_layer:
		_put_lights(layer(id).mat, on_layer[id], LAYER_LIGHTS)


func _level(s: Dictionary, index: int) -> float:
	var out := CANDLE_BASE
	if s.has("motion"):
		out = 0.0
		for m: Dictionary in s["motion"]:
			out += float(m.get("light", 1.0)) * _moves.value(m)
		return out
	var pace := float(s.get("pace", 1.0))
	for i in CANDLE.size():
		out += CANDLE[i].y * sin(TAU * (clock / _moves.every(CANDLE[i].x / pace) + index * 0.37 * (i + 1)))
	return out


static func _put_lights(mat: ShaderMaterial, rows: Array, places: int) -> void:
	var lights := PackedVector4Array()
	var tints := PackedVector4Array()
	var kinds := PackedVector2Array()
	for r: Array in rows:
		var c: Color = r[1]
		lights.append(r[0])
		tints.append(Vector4(c.r, c.g, c.b, c.a))
		kinds.append(r[2])
	lights.resize(places)
	tints.resize(places)
	kinds.resize(places)
	mat.set_shader_parameter(&"lights", lights)
	mat.set_shader_parameter(&"light_tint", tints)
	mat.set_shader_parameter(&"light_kind", kinds)


## [r, g, b] w 0–255 jak w programie graficznym; puste = barwa pary (a = 0).
static func _tint(rgb: Array) -> Color:
	return Color(rgb[0] / 255.0, rgb[1] / 255.0, rgb[2] / 255.0, 1.0) if rgb.size() == 3 else Color(0, 0, 0, 0)


func _pair(key: String) -> Vector2:
	return _vec(cfg[key])


static func _vec(v: Array) -> Vector2:
	return Vector2(v[0], v[1])
