# Zniszczona pułapka (30.12.2026: tylko dwa stany – zwykła i zniszczona): nakładka wspólna dla wszystkich brył, gra
# taśmy `trap_dmg_*` z manifestu (three.js, art/v3/three/trap_damage/). Bryła bez świateł, czarna od sadzy, szczątki
# u stóp, dym, co parę sekund iskra, a na środku trójkątna pieczątka z wykrzyknikiem (`stamp_trap_broken`): do naprawy.
# Użycie: `bind(art, id)` raz, `set_broken(m.broken)` co snapshot. Dodawać za bryłą, przed paskiem życia. Rozmiar
# bierze z `art` (sala i karta), piksele równe pikselom bryły.
# „Ogranicz ruch”: dym stoi na klatce `still`, bez iskier i bez pulsu znaku. Nic nie liczy.
extends Control

const SHADER := preload("res://shaders/machine_damage.gdshader")
const ID := "trap_dmg_%s"
const SIGN := &"stamp_trap_broken"
const GRID := 120.0  # px sztuki w płótnie pułapki (plik 240 = ×2)
const FOOT := Vector2(60, 118)
## Dym wychodzi z pierwszego punktu, iskry z pozostałych.
const TARGETS: Array[Vector2] = [Vector2(47, 50), Vector2(78, 72), Vector2(66, 34), Vector2(36, 80), Vector2(88, 48)]
const GAP: Array[float] = [2.2, 4.6]  # przerwa między iskrami [od, do] s
const EMBER_HZ := 0.7
const SIGN_AT := Vector2(60, 68)  # środek znaku (px sztuki)
const SIGN_W := 62.0
const SIGN_TILT := -5.0
const PULSE_S := 1.6
const PULSE := 0.06  # o ile rośnie

static var _spots: Dictionary = {}  # tekstura → punkty na bryle (px sztuki)

var broken := false

var _art: TextureRect
var _seed := 0
var _skin := TextureRect.new()
var _fx := Control.new()
var _sign := TextureRect.new()
var _mat := ShaderMaterial.new()
var _t := 0.0
var _next := 0.0
var _count := 0
var _spark_t := INF
var _spark_at := 1


func _init() -> void:
	name = "DamageFx"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_priority = 10  # po UiAnim: kopia bierze bieżącą klatkę bryły
	for c: Control in [_skin, _fx, _sign]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.visible = false
		add_child(c)
	_skin.name = "Skin"
	_skin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_skin.material = _mat
	_fx.name = "Fx"
	_fx.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # taśmy w macie
	_fx.draw.connect(_draw_fx)
	_sign.name = "Sign"
	_sign.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sign.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sign.rotation_degrees = SIGN_TILT
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"soot_color", Pal.VOID_DEEP)
	_mat.set_shader_parameter(&"crack_color", Pal.INK)
	_mat.set_shader_parameter(&"ember_color", Pal.ALARM)


## `art` – bryła pułapki (TextureRect z bieżącą klatką), `id` – pułapka: inne miejsca i chwile iskier.
func bind(art: TextureRect, id: int) -> void:
	_art = art
	_seed = id
	_sign.texture = UiAssets.texture(SIGN)
	_mat.set_shader_parameter(&"mask", UiAssets.texture(&"trap_dmg_mask"))
	_mat.set_shader_parameter(&"mask_side", Vector2(-1, 1) if id % 2 else Vector2(1, 0))
	_t = 3.0 * _rnd(7)


func set_broken(on: bool) -> void:
	if on == broken:
		return
	broken = on
	_next = _t + 0.25 * GAP[0]
	_spark_t = INF


func _process(delta: float) -> void:
	var on := broken and _art != null and _art.texture != null and _art.is_visible_in_tree()
	for c: Control in [_skin, _fx, _sign]:
		c.visible = on
	if not on:
		return
	_t += delta
	_spark_t += delta
	if Settings.reduce_motion:
		_spark_t = INF
	elif _t >= _next:
		_count += 1
		_next = _t + lerpf(GAP[0], GAP[1], _rnd(_count))
		_spark_t = 0.0
		_spark_at = 1 + int(_rnd(_count + 120) * (TARGETS.size() - 1))
	_sync_skin()
	_sync_sign()
	_fx.queue_redraw()


func _sync_skin() -> void:
	_skin.texture = _art.texture
	_skin.flip_h = _art.flip_h
	_skin.position = _art.position
	_skin.size = _art.size
	_skin.pivot_offset = _art.pivot_offset
	_skin.rotation = _art.rotation
	_mat.set_shader_parameter(&"rect_size", _art.size)
	_mat.set_shader_parameter(&"ember",
		0.5 if Settings.reduce_motion else roundf((0.5 + 0.5 * sin(_t * TAU * EMBER_HZ)) * 3.0) / 3.0)


func _sync_sign() -> void:
	var px := _sign.texture.get_size()
	var w := SIGN_W / GRID * _art.size.x
	_sign.size = Vector2(w, w * px.y / px.x)
	_sign.pivot_offset = _sign.size * 0.5
	_sign.position = _art.position + SIGN_AT / GRID * _art.size - _sign.pivot_offset
	var k := 0.0 if Settings.reduce_motion else 0.5 - 0.5 * cos(_t * TAU / PULSE_S)
	_sign.scale = Vector2.ONE * (1.0 + PULSE * k)


func _draw_fx() -> void:
	if _art == null or _art.texture == null:
		return
	_blit(&"debris", 0, FOOT, _seed % 2 == 1)
	var e := _entry(&"wreck")
	_blit(&"wreck", int(e["still"]) if Settings.reduce_motion else int(_t * float(e["fps"])) % int(e["frames"]),
		_spot(0), false)
	var s := _entry(&"spark")
	var i := int(minf(_spark_t, 60.0) * float(s["fps"]))
	if i < int(s["frames"]):
		_blit(&"spark", i, _spot(_spark_at), _count % 2 == 1)


## Klatka taśmy kotwicą w punkcie bryły (px sztuki).
func _blit(tape: StringName, i: int, at: Vector2, flip: bool) -> void:
	var e := _entry(tape)
	var size_px: Array = e["size"]
	var cell := Vector2(float(size_px[0]), float(size_px[1]))
	var anchor: Array = e["anchor"]
	var k := _art.size.x / (GRID * 2.0)  # px pliku → ekran
	var pos := (_art.get_transform() * (at / GRID * _art.size)).round()
	var off := Vector2(float(anchor[0]), float(anchor[1]))
	if flip:
		off.x = cell.x - off.x
	var r := Rect2(pos - off * k, cell * k)
	if flip:
		r.size.x = -r.size.x
	_fx.draw_texture_rect_region(UiAssets.texture(StringName(ID % tape)), r, Rect2(Vector2(cell.x * i, 0), cell))


func _entry(tape: StringName) -> Dictionary:
	return UiAssets.entry(StringName(ID % tape))


## Punkt na bryle: najbliższy nieprzezroczysty celowi z TARGETS (dym i iskry nie wiszą w powietrzu).
func _spot(i: int) -> Vector2:
	var key := _art.texture.resource_path if _art.texture.resource_path != "" else str(_art.texture.get_instance_id())
	if _art.texture is AtlasTexture:
		key = (_art.texture as AtlasTexture).atlas.resource_path
	if not _spots.has(key):
		_spots[key] = _find_spots(_art.texture.get_image())
	var p: Vector2 = _spots[key][i]
	return Vector2(GRID - p.x, p.y) if _art.flip_h else p


static func _find_spots(img: Image) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for want in TARGETS:
		var best := want
		var near := INF
		if img != null and not img.is_empty() and not img.is_compressed():
			var k := img.get_width() / GRID
			for y in range(24, 104, 2):
				for x in range(12, 109, 2):
					var d := want.distance_squared_to(Vector2(x, y))
					if d < near and img.get_pixelv(Vector2i(Vector2(x, y) * k)).a > 0.9:
						near = d
						best = Vector2(x, y)
		out.append(best)
	return out


## Stały „los” iskry (bez Rng – tylko obraz).
func _rnd(i: int) -> float:
	return fposmod(sin((i + _seed * 17) * 12.9898) * 43758.5453, 1.0)
