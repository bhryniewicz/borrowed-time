# Wyjście stwora z portalu (02.01.2027, prośba autora): figura rusza z wnętrza otworu, przycięta do niego (kamienny łuk
# zostaje przed nią), mała i zalana barwą mgły, po czym rośnie, odzyskuje swoje barwy i staje przed progiem; z kręgu
# w posadzce podnosi się od dołu. Strzępy mgły lecą za nią. Sam obraz: logika podaje miejsce na drodze, a ten węzeł
# dodaje do niego przesunięcie (`shift`), które znika po `way_px` przebytej drogi. Otwór: pola `sill` (próg otworu, px
# kadru), `mouth` (gdzie stają stopy), `pit` wpisów `road_portal_*` w data/assets.json; przycięcie i mgła na figurze:
# shaders/creature.gdshader. Liczby: balance.json `ui.road_doors.portals.emerge`.
# „Ogranicz ruch”: figura tylko przenika, pełnej wielkości i bez strzępów.
extends Control

const DOOR := preload("res://scripts/ui/roads/road_door.gd")
const PORTAL := preload("res://scripts/ui/roads/road_portal.gd")
const LAYOUT := preload("res://scripts/systems/room_layout.gd")
const CONFIG := DOOR.CONFIG + ".portals.emerge"
const PANES := 3.0  # pola w pliku portalu

static var _puff: GradientTexture2D

var _d: Dictionary = {}
var _fig: Control
var _mat: ShaderMaterial  # null – figura bez przycinania (boss większy niż otwór)
var _entry: Dictionary = {}
var _art := &""
var _sill_at := Vector2.ZERO  # lewy górny róg kadru portalu (px świata)
var _k := 1.0
var _mouth := Vector2.ZERO
var _off := Vector2.INF  # przesunięcie na starcie
var _way := 0.0
var _t := 0.0
var _seed := 0
var _from := 1.0
var _calm := false
var _boss := false


## Portale z nowym wyjściem; stwór, który już odszedł od wejścia (wczytana gra), pojawia się po dawnemu.
static func wanted(v: Dictionary) -> bool:
	return DOOR.portals() and v.has("dist") and int(v.get("lap", 0)) == 0 and LAYOUT.on() \
		and bool(DB.balance.get_value(CONFIG + ".on", false)) \
		and float(v["dist"]) < float(DB.balance.get_value(CONFIG + ".near_px", 0.0))


## Węzeł doczepia się do figury; `mat` – jej materiał (creature.gdshader) albo null dla bossa.
func begin(fig: Control, mat: ShaderMaterial, path_id: String, seed_id: int) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	name = "Emerge"
	_d = DB.balance.get_value(CONFIG, {})
	_fig = fig
	_mat = mat
	_boss = mat == null
	_seed = seed_id
	_calm = Settings.reduce_motion
	_art = DOOR.art_of(path_id)
	_entry = UiAssets.entry(_art)
	_k = UiAssets.display_scale(_art)
	var foot := Vector2(float(_entry["anchor"][0]), float(_entry["anchor"][1]))
	var first: Array = LAYOUT.layout()["entries"][path_id]["points"][0]
	_sill_at = DOOR.threshold(path_id, Vector2(float(first[0]), float(first[1]))) - foot * _k
	_mouth = _sill_at + Vector2(float(_entry["mouth"][0]), float(_entry["mouth"][1])) * _k
	_from = 1.0 if _calm else _num("boss_scale" if _boss else "scale")
	if _mat != null and not _calm:
		_open_gate()
	fig.add_child(self)
	_pose()


## Przesunięcie figury względem drogi: `at` – miejsce z logiki, `moved` – px od poprzedniej klatki.
func shift(at: Vector2, moved: float) -> Vector2:
	if _off == Vector2.INF:
		_off = _mouth - at
	else:
		_way += moved
	var out := _off * (1.0 - clampf(_way / maxf(1.0, _num("way_px")), 0.0, 1.0))
	if bool(_entry.get("pit", false)) and not _calm:
		out.y += _num("sink_px") * (1.0 - _out(_u())) * (0.0 if _boss else 1.0)
	return out


func _process(delta: float) -> void:
	_t += delta
	_pose()
	queue_redraw()
	if _u() >= 1.0 and _way >= _num("way_px") and _t >= _num("wisp_s") * 2.0:
		queue_free()


func _u() -> float:
	return clampf(_t / maxf(0.01, _num("boss_s" if _boss else "s")), 0.0, 1.0)


func _pose() -> void:
	var u := _u()
	var fog := 0.0 if _calm else _num("fog") * (1.0 - smoothstep(_num("fog_hold"), 1.0, u))
	var size_k := lerpf(_from, 1.0, _out(u))
	_fig.scale = Vector2.ONE * size_k
	scale = Vector2.ONE / size_k  # strzępy mgły nie rosną z figurą
	_fig.self_modulate.a = smoothstep(0.35, 0.9, u)  # cień na posadzce
	if _boss:
		_fig.modulate = Color(Color.WHITE.lerp(PORTAL.tone("mid"), fog), _fig.modulate.a)
		return
	if _t <= _num("fade_s") * 1.5:
		_fig.modulate.a = smoothstep(0.0, _num("fade_s"), _t)
	if _calm or _mat == null:
		return
	_mat.set_shader_parameter(&"gate", 1.0 - smoothstep(_num("clip_from"), _num("clip_to"), u))
	_mat.set_shader_parameter(&"fog", fog)
	_map_gate()


func _open_gate() -> void:
	var px := Vector2(UiAssets.frame_size(_art))
	var s: Array = _entry["sill"]
	_mat.set_shader_parameter(&"gate_tex", UiAssets.texture(_art))
	_mat.set_shader_parameter(&"gate_pit", bool(_entry.get("pit", false)))
	_mat.set_shader_parameter(&"gate_sill", Vector4(float(s[0]) / px.x, float(s[1]) / px.y,
		float(s[2]) / px.x, float(s[3]) / px.y))
	_mat.set_shader_parameter(&"fog_low", PORTAL.tone("deep"))
	_mat.set_shader_parameter(&"fog_high", PORTAL.tone("mid"))


## Kadr portalu w px ekranu: pole świata bywa przeskalowane i przesunięte.
func _map_gate() -> void:
	var world := (_fig.get_parent() as CanvasItem).get_global_transform()
	var from := world * _sill_at
	var span := (world * (_sill_at + Vector2(UiAssets.frame_size(_art)) * _k) - from).max(Vector2.ONE)
	_mat.set_shader_parameter(&"gate_map", Vector4(from.x, from.y, 1.0 / span.x, 1.0 / span.y))


## Kłęby i iskry wychodzą z otworu za figurą; rozrzut stały wg id stwora.
func _draw() -> void:
	if _calm:
		return
	var life := maxf(0.01, _num("wisp_s"))
	var big := _num("boss_wisp") if _boss else 1.0
	var go := (-_off).limit_length(1.0) if _off != Vector2.INF else Vector2.ZERO
	if bool(_entry.get("pit", false)):
		go = Vector2.UP
	var home := _mouth - _fig.position
	var n := int(_num("wisps"))
	for i in n + int(_num("sparks")):
		var spark := i >= n
		var u := (_t - _rnd(i, 1) * life * 0.6) / (life * (0.7 + 0.5 * _rnd(i, 2)))
		if u <= 0.0 or u >= 1.0:
			continue
		var wide := Vector2(_rnd(i, 3) * 2.0 - 1.0, _rnd(i, 4))
		var run := _out(u) * (_num("spark_px") if spark else _num("wisp_px")) * (0.5 + 0.7 * _rnd(i, 5))
		var at := home + (Vector2(wide.x * 30.0, -wide.y * 42.0) + (go + Vector2(wide.x * 0.9, -0.25)) * run) * big
		if spark:
			var r := (1.2 + 1.8 * _rnd(i, 6)) * (1.0 - u * 0.6) * big
			draw_circle(at, r, Color(PORTAL.tone("high"), 1.0 - u * u), true, -1.0, true)
		else:
			var half := Vector2(1.0, 0.72) * lerpf(13.0, 30.0, u) * (0.7 + 0.6 * _rnd(i, 6)) * big
			draw_texture_rect(_puff_tex(), Rect2(at - half, half * 2.0), false,
				Color(PORTAL.tone("mid"), _num("wisp_alpha") * sin(PI * sqrt(u))))


func _rnd(i: int, k: int) -> float:
	return fposmod(sin(float(_seed * 13 + i * 7 + k * 31) * 12.9898) * 43758.5453, 1.0)


static func _out(u: float) -> float:
	return 1.0 - (1.0 - u) * (1.0 - u)


func _num(key: String) -> float:
	return float(_d.get(key, 0.0))


static func _puff_tex() -> GradientTexture2D:
	if _puff == null:
		_puff = GradientTexture2D.new()
		_puff.gradient = Gradient.new()
		_puff.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		_puff.gradient.colors = PackedColorArray([Color(Pal.BONE, 0.9), Color(Pal.BONE, 0.5), Color(Pal.BONE, 0.0)])
		_puff.width = 64
		_puff.height = 64
		_puff.fill = GradientTexture2D.FILL_RADIAL
		_puff.fill_from = Vector2(0.5, 0.5)
		_puff.fill_to = Vector2(1.0, 0.5)
	return _puff
