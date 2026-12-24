# ReelSkillRainShow – „Krwawy deszcz” (PROPOZYCJA, 24.12.2026), 5 s: z pól automatu chlusta krew przez całe pole gry,
# strop zaciąga się skrzepłą chmurą, leje skośny deszcz krwi, na posadzce rosną kałuże (odbijają ścianę), krople
# rozbryzgują się na kamieniu, Maszyny ociekają i błyszczą. Kałuże zostają najdłużej i wsiąkają na końcu.
# Opcja `ash` – wariant bez krwi: szara scena, czarny popiół, zaspy, popiół na krawędziach Maszyn (gra nie ma dziś
# ustawienia krwi ograniczonej – wariant czeka na nie). Dźwięk: `skill_rain_charge`, `skill_rain_cast`,
# `skill_rain_fall`; popiół: tylko wiatr `skill_rain_ash`.
extends ReelSkillShow

const LIGHT := preload("res://shaders/skill_rain_light.gdshader")
const FLOOR_MAT := preload("res://shaders/skill_rain_floor.gdshader")
const BLOOD := preload("res://shaders/skill_blood.gdshader")
const WET := preload("res://shaders/skill_wet.gdshader")
const GUSH_FPS := 30.0
const GUSH_N := 14
const SPLASH_FPS := 30.0
const SPLASH_N := 12
const SPLASHES := 210
const RAIN_ON := 0.35  # rozpędzanie ulewy
const RAIN_OFF := 2.75  # od tej chwili (s części na mapie) ulewa cichnie
const POOL_S := 2.5  # tyle rosną kałuże

var _ash := false
var _drops: Array[Dictionary] = []  # {t, pos, sc, k, flip}
var _played := false
var _seed := 0.0
var _splash: Control
var _gush: Control
var _wet: Control
var _pool: Control


func _init() -> void:
	sym = "rain"
	name_key = "UI_SKILL_RAIN"
	c_glow = Pal.BLOOD
	c_edge = Pal.BLOOD
	c_flash = Pal.BLOOD
	flash_a = 0.42
	torn = 26.0
	plate_hold = 0.92
	sfx_charge = "skill_rain_charge"
	sfx_cast = "skill_rain_cast"


func tape_ids() -> Array[StringName]:
	return [&"skill_rain_splash", &"skill_rain_gush"]


func light_material() -> ShaderMaterial:
	return fx.mat(LIGHT, _colors())


static func _colors() -> Dictionary:
	return {&"c_deep": Pal.SCAB_DARK, &"c_blood": Pal.BLOOD, &"c_hot": Pal.ALARM, &"c_bone": Pal.BONE,
		&"c_soot": Pal.VOID_DEEP, &"c_grey": Pal.ASH_LIGHT}


func build() -> void:
	_ash = bool(fx.opts().get("ash", false))
	tapes[&"white"] = ReelSkillTape.white()
	if _ash:
		c_glow = Pal.ASH_LIGHT
		c_edge = Pal.ASH_LIGHT
		c_flash = Pal.ASH_LIGHT
		sfx_charge = ""
		sfx_cast = ""
	var a := 1.0 if _ash else 0.0
	(fx.light_node().material as ShaderMaterial).set_shader_parameter(&"ash", a)
	_wet = fx.add_layer(_draw_wet, fx.mat(WET, {&"c_blood": Pal.BLOOD, &"c_deep": Pal.SCAB_DARK, &"c_shine": Pal.BONE,
		&"c_grey": Pal.ASH_LIGHT, &"ash": a}))
	_wet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pool = fx.add_floor(_draw_pool, fx.mat(FLOOR_MAT, _colors()))
	_pool.material.set_shader_parameter(&"ash", a)
	var blood := {&"c_deep": Pal.SCAB_DARK, &"c_blood": Pal.BLOOD, &"c_shine": Pal.BONE_SHADE}
	_splash = fx.add_layer(_draw_splash, fx.mat(BLOOD, blood))
	_gush = fx.add_layer(_draw_gush, fx.mat(BLOOD, blood), true)


func plan(field: Rect2, opts: Dictionary) -> void:
	var salt := int(opts.get("salt", 0))
	_seed = float(salt % 97) * 3.7
	_drops.clear()
	var area := Rect2(10.0, field.position.y, fx.field_w() - 90.0, field.size.y)
	var avoid: Array = opts.get("avoid", [])
	for i in SPLASHES:
		var at := area.position + area.size * Vector2(K.hash01(i, salt + 11), K.hash01(i, salt + 29))
		if avoid.any(func(r: Rect2) -> bool: return r.has_point(at)):  # nie w powietrzu na bryle Maszyny
			continue
		var depth := (at.y - area.position.y) / area.size.y
		_drops.append({"t": 0.10 + (map_s - 0.10) * (float(i) + K.hash01(i, 5)) / float(SPLASHES), "pos": at.round(),
			"sc": lerpf(0.42, 0.95, depth) * (0.65 + 0.6 * K.hash01(i, salt + 3)), "k": int(K.hash01(i, 71) * 3.0),
			"flip": K.hash01(i, 83) < 0.5})


func tick(ts: float) -> void:
	if ts >= -0.15 and not _played:
		_played = true
		AudioHub.play("skill_rain_ash" if _ash else "skill_rain_fall")


func dark_field() -> float:
	return lerpf(0.55, 0.30, fx.span(t_cast, t_map + 0.4))


## Siła ulewy 0…1.
func _rain(ts: float) -> float:
	if fx.still():
		return 0.8 * fx.fade()
	return K.smooth(clampf((ts + 0.12) / RAIN_ON, 0.0, 1.0)) * (1.0 - K.smooth(clampf((ts - RAIN_OFF) / 0.85, 0.0, 1.0)))


func light(m: ShaderMaterial, ts: float, f: float) -> void:
	var rm := fx.still()
	m.set_shader_parameter(&"amount", f * (1.0 if rm else K.smooth(fx.span(0.1, t_cast + 0.2))))
	m.set_shader_parameter(&"cloud", f * (0.9 if rm else 0.3 * fx.span(0.2, t_cast) + 0.7 * fx.span(t_cast, t_map + 0.3)))
	m.set_shader_parameter(&"rain", _rain(ts))
	m.set_shader_parameter(&"wet", f * (1.0 if rm else fx.span(t_cast, t_map + 0.7)))
	m.set_shader_parameter(&"glare", 0.0 if rm or fx.time() < t_cast else 2.0 * exp(-(fx.time() - t_cast) / 0.22))
	if rm:
		m.set_shader_parameter(&"time_s", 3.0)


func _draw_pool() -> void:
	var ts := fx.map_time()
	var grow := 0.72 if fx.still() else 0.80 * K.out_cubic(clampf((ts - 0.05) / POOL_S, 0.0, 1.0))
	var m := _pool.material as ShaderMaterial
	var vp := fx.light_node().size
	var area := Vector2(fx.field_w(), vp.y)
	m.set_shader_parameter(&"rect_px", area)
	m.set_shader_parameter(&"screen_px", vp)
	m.set_shader_parameter(&"top_y", fx.top_y())
	m.set_shader_parameter(&"amount", grow * fx.fade())  # na końcu brzeg się cofa – krew wsiąka w spoiny
	m.set_shader_parameter(&"rain", _rain(ts) * float(not fx.still()))
	m.set_shader_parameter(&"time_s", 3.0 if fx.still() else fx.time())
	m.set_shader_parameter(&"seed", _seed)
	_pool.draw_set_transform_matrix(_pool.get_global_transform_with_canvas().affine_inverse())
	_pool.draw_texture_rect(tapes[&"white"], Rect2(Vector2.ZERO, area), false)


func _draw_wet() -> void:
	(_wet.material as ShaderMaterial).set_shader_parameter(&"time_s", 3.0 if fx.still() else fx.time())
	var a := fx.fade() * (1.0 if fx.still() else fx.span(t_map, t_map + 0.8))
	for m in machines():
		draw_machine(_wet, m, Vector2.ZERO, Color(1, 1, 1, a))


func _draw_splash() -> void:
	if _ash or fx.still():
		return
	var ts := fx.map_time()
	for d in _drops:
		var u := ts - float(d["t"])
		if u < 0.0 or u * SPLASH_FPS >= float(SPLASH_N):
			continue
		var k := float(d["sc"])
		_splash.draw_set_transform(d["pos"], 0.0, Vector2(-k if bool(d["flip"]) else k, k))
		var c := 0.72 + 0.25 * k
		ReelSkillTape.draw_col(_splash, tapes, &"skill_rain_splash", int(d["k"]) * SPLASH_N + int(u * SPLASH_FPS),
			Vector2(-96, -118), Color(c, 0, 0, 1))
	_splash.draw_set_transform(Vector2.ZERO)


## Chlust: z każdego z trzech pól, środkowy największy.
func _draw_gush() -> void:
	if _ash or fx.still():
		return
	var t := fx.time() - t_cast
	for i in 3:
		var f := int((t - 0.03 * absf(i - 1)) * GUSH_FPS)
		if t < 0.0 or f < 0 or f >= GUSH_N:
			continue
		var at := fx.cell_mid(i)
		var k := at.x / 1400.0 * (1.12 if i == 1 else 0.70)
		_gush.draw_set_transform(at, [0.16, 0.0, -0.14][i], Vector2(k, k * (1.15 if i != 2 else -1.0)))
		ReelSkillTape.draw_col(_gush, tapes, &"skill_rain_gush", f, Vector2(-1400, -250), Color(1, 0, 0, 1))
	_gush.draw_set_transform(Vector2.ZERO)
