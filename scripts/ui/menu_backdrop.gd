# MenuBackdrop – tło ekranu startowego (Z16, D211; plan przeglądu §2 „Tło”). Warstwy od spodu:
#   1. Piwnica z ilustracji v3 (`cellar_wall` + `cellar_floor` + `cellar_chute` w lewym górnym rogu, D222), skala
#      „cover” na cały ekran (aspect expand), filtr liniowy; krew ograniczona – warianty `_reduced` (F4);
#   2. dalekie klepsydry (warstwa paralaksy 1 – leżą pod rozmyciem, więc są rozmyte jak Piwnica);
#   3. shader `menu_backdrop` – rozmycie, przyciemnienie `void`, czerwony fad `blood` od dołu, zielona poświata Dusz
#      `grace` nad Zsypem pulsująca co POWER_PERIOD s;
#   4. średnie i bliskie klepsydry (warstwy 2 i 3 – szybsze i większe, przyciemnione `modulate` z Pal).
# Klepsydry to taśmy Animatora `hourglass_rain_tumble_*` (koziołkowanie = podmiana klatek), opadają powoli w dół i
# wracają na górę; losowość kosmetyczna z własnego LCG (nie Rng – nie zaburza strumieni gry).
# „Ogranicz ruch”: klepsydry stoją (klatka 0), poświata stała – tło stoi. Nic nie liczy, nie czyta stanu gry.
class_name MenuBackdrop
extends Control

const WALL := &"cellar_wall"
const FLOOR := &"cellar_floor"
const CHUTE := &"cellar_chute"
const CHUTE_AT := Vector2(40, 18)  # px ilustracji Piwnicy (przed skalą „cover”)
const GLOW_PERIOD := 4.0
const GLOW_MIN := 0.16
const GLOW_MAX := 0.42
const GLOW_STILL := 0.3
const SHADER := preload("res://shaders/menu_backdrop.gdshader")
## warstwa: [id taśmy, liczba, wysokość px, prędkość px/s, wahanie px, nad rozmyciem]; przyciemnienie – _tint()
const LAYERS := [
	[&"hourglass_rain_tumble_small_far", 6, 64.0, 16.0, 10.0, false],
	[&"hourglass_rain_tumble_big_mid", 3, 112.0, 30.0, 16.0, true],
	[&"hourglass_rain_tumble_big_near", 2, 150.0, 44.0, 24.0, true],
]

var _cellar: Control
var _far: Control
var _veil: ColorRect
var _near: Control
var _parts: Array[Dictionary] = []
var _t := 0.0
var _seed := 29


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	var base := ColorRect.new()
	base.color = Pal.VOID
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	_cellar = _layer("Cellar")
	_far = _layer("FarHourglasses")
	_veil = ColorRect.new()
	_veil.name = "Veil"
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter(&"void_col", Pal.VOID)
	mat.set_shader_parameter(&"fade_col", Pal.BLOOD)
	mat.set_shader_parameter(&"glow_col", Pal.GRACE)
	_veil.material = mat
	add_child(_veil)
	_near = _layer("NearHourglasses")
	_build_cellar()
	_build_hourglasses()
	resized.connect(_layout)
	EventBus.settings_changed.connect(func(p: Dictionary) -> void:
		if str(p.get("key", "")) == "blood_mode":
			_build_cellar())
	_layout()
	_set_glow(GLOW_STILL)


func _layer(n: String) -> Control:
	var c := Control.new()
	c.name = n
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


## Przyciemnienie warstwy (modulate z Pal): daleka bez zmian (rozmywa ją shader), bliższe ciemniejsze – nie konkurują
## z przyciskami.
func _tint(layer: int) -> Color:
	return [Pal.BONE, Pal.FLESH, Pal.FLESH_DARK][clampi(layer, 0, 2)]


func _rnd() -> float:
	_seed = (_seed * 1103515245 + 12345) & 0x7fffffff
	return float(_seed) / float(0x7fffffff)


func _build_cellar() -> void:
	UiBits.clear(_cellar)
	for id: StringName in [WALL, FLOOR, CHUTE]:
		var vid := UiAssets.blood_variant(id)
		var r := TextureRect.new()
		r.name = String(id)
		r.texture = UiAssets.texture(vid)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiAssets.linear(r)
		_cellar.add_child(r)
	if is_node_ready():
		_layout()


func _build_hourglasses() -> void:
	for li in LAYERS.size():
		var l: Array = LAYERS[li]
		var id: StringName = l[0]
		var fs := UiAssets.anim_box(id, 1, 1.0)
		var h := float(l[2])
		var box := (Vector2(fs.x * h / maxf(1.0, fs.y), h)).round()
		var parent := _near if bool(l[5]) else _far
		for i in int(l[1]):
			var r := TextureRect.new()
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r.modulate = _tint(li)
			var a := UiAnim.new(r)
			a.speed_scale = 0.5
			parent.add_child(r)
			parent.add_child(a)
			UiAssets.show_in(r, a, id, box)
			UiAssets.linear(r)
			if a.frame_count() > 0:
				a.show_frame(floori(_rnd() * a.frame_count()))
			_parts.append({"node": r, "sp": float(l[3]), "sw": float(l[4]), "u": _rnd(), "v": _rnd(),
				"ph": _rnd() * TAU, "h": box.y})


## Piwnica „cover”: ściana u góry, posadzka pod nią, Zsyp w lewym górnym rogu – jedna skala na cały ekran.
func _layout() -> void:
	if _cellar == null:
		return
	var wall := _cellar.get_node_or_null(NodePath(String(WALL))) as TextureRect
	var flo := _cellar.get_node_or_null(NodePath(String(FLOOR))) as TextureRect
	var chute := _cellar.get_node_or_null(NodePath(String(CHUTE))) as TextureRect
	if wall == null or flo == null or chute == null:
		return
	var ws := wall.texture.get_size()
	var fl := flo.texture.get_size()
	var k := maxf(size.x / ws.x, size.y / (ws.y + fl.y))
	var ox := roundf((size.x - ws.x * k) * 0.5)
	wall.position = Vector2(ox, 0)
	wall.size = (ws * k).round()
	flo.position = Vector2(ox, roundf(ws.y * k))
	flo.size = (fl * k).round()
	chute.position = (Vector2(ox, 0) + CHUTE_AT * k).round()
	chute.size = (chute.texture.get_size() * k).round()
	var mat := _veil.material as ShaderMaterial
	if mat != null and size.x > 0.0 and size.y > 0.0:
		var c := chute.position + chute.size * 0.5
		mat.set_shader_parameter(&"glow_pos", Vector2(c.x / size.x, c.y / size.y))
		mat.set_shader_parameter(&"glow_r", Vector2(chute.size.x * 1.6 / size.x, chute.size.y * 1.9 / size.y))
	_place()


func _place() -> void:
	for p in _parts:
		var n := p["node"] as Control
		var span := size.y + float(p["h"]) * 2.0
		var y := fposmod(float(p["v"]) * span, span) - float(p["h"])
		var x := float(p["u"]) * (size.x - n.size.x) + sin(float(p["ph"])) * float(p["sw"])
		n.position = Vector2(roundf(x), roundf(y))


func _set_glow(v: float) -> void:
	var mat := _veil.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter(&"glow", v)


func _process(delta: float) -> void:
	if Settings.reduce_motion:
		_set_glow(GLOW_STILL)
		return
	_t += minf(delta, 0.25)
	var k := 0.5 - 0.5 * cos(TAU * _t / GLOW_PERIOD)
	_set_glow(lerpf(GLOW_MIN, GLOW_MAX, k))
	for p in _parts:
		var span := size.y + float(p["h"]) * 2.0
		p["v"] = float(p["v"]) + float(p["sp"]) * delta / maxf(1.0, span)
		p["ph"] = float(p["ph"]) + delta * 0.6
	_place()
