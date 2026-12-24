# ReelSkillStormShow – „Burza” w ramie umiejętności (ReelSkillFx): wyładowania na polach i z automatu, światło
# piorunów, dym i osmalenia. Plan i rysowanie uderzeń: ReelSkillStorm. Barwa: kość + zimna poświata Pal.ASH_LIGHT.
# Dźwięk: `skill_bolt_charge` (start), `skill_bolt_cast` (błysk), `skill_bolt_strike`, `_2`, `_3` (na zmianę).
extends ReelSkillShow

const BOLT := preload("res://shaders/skill_bolt.gdshader")
const LIGHT := preload("res://shaders/skill_storm_light.gdshader")
const SCORCH := preload("res://shaders/skill_scorch.gdshader")
const SMOKE := preload("res://shaders/skill_smoke.gdshader")
const CRAWL_FPS := 24.0
const CRAWL_N := 12
const FLASH_LIGHT := 3.4  # ile razy błysk rozjaśnia samą scenę (mnożenie obrazu, nie mgła)
const STRIKE_SFX_GAP := 0.08
const STRIKE_SFX: Array[String] = ["skill_bolt_strike", "skill_bolt_strike_2", "skill_bolt_strike_3"]  # na zmianę

var _storm := ReelSkillStorm.new()
var _next := 0
var _sfx_t := -1.0
var _hits := -1  # ile uderzeń zagrało (numer wariantu dźwięku)
var _smoke: Control
var _bolts: Control
var _scorch: Control


func _init() -> void:
	name_key = "UI_SKILL_STORM"
	cell_at = [0.0, 0.36, 0.72]  # = trzy iskrzenia w skill_bolt_charge
	t_build = 0.6
	t_suck = 1.12
	t_cast = 1.27
	plate_hold = 1.02
	t_map = t_cast + 1.06
	fade_s = 1.6  # dym i stygnięcie
	sfx_charge = "skill_bolt_charge"
	sfx_cast = "skill_bolt_cast"


func tape_ids() -> Array[StringName]:
	return ReelSkillTape.IDS


func light_material() -> ShaderMaterial:
	return fx.mat(LIGHT, {&"c_cold": Pal.ASH_LIGHT, &"c_cloud": Pal.WALL_SEAM})


func build() -> void:
	tapes[&"white"] = ReelSkillTape.white()
	_smoke = fx.add_layer(_draw_smoke, fx.mat(SMOKE, {&"c_smoke": Pal.ASH_LIGHT, &"c_lit": Pal.BONE_SHADE}))
	_bolts = fx.add_layer(_draw_bolts, fx.mat(BOLT, {&"c_core": Pal.BONE, &"c_halo": Pal.ASH_LIGHT}), true)
	_scorch = fx.add_floor(_draw_scorch,
		fx.mat(SCORCH, {&"c_soot": Pal.VOID_DEEP, &"c_hot": Pal.BONE, &"c_ember": Pal.ALARM}))


func plan(field: Rect2, opts: Dictionary) -> void:
	var avoid: Array[Rect2] = []
	avoid.assign(opts.get("avoid", []))
	_storm.plan(field, avoid, int(opts.get("salt", 0)))
	map_s = _storm.end_s


func tick(ts: float) -> void:
	while _next < _storm.strikes.size():
		var s := _storm.strikes[_next]
		if ts < float(s["t"]) + ReelSkillStorm.HIT_AT:
			return
		_next += 1
		if ts - _sfx_t >= STRIKE_SFX_GAP:
			_sfx_t = ts
			_hits += 1
			AudioHub.play(STRIKE_SFX[_hits % STRIKE_SFX.size()], {"volume_db": 0.0 if bool(s["big"]) else -5.0})
		fx.struck.emit(s["pos"])


func dark_field() -> float:
	return lerpf(0.66, 0.60, fx.span(t_cast, t_map))


func shake(ts: float) -> float:
	return _storm.shake(ts)


func light(m: ShaderMaterial, ts: float, f: float) -> void:
	var rm := fx.still()
	m.set_shader_parameter(&"cold", f * (1.0 if rm else K.smooth(fx.span(0.2, t_cast))))
	m.set_shader_parameter(&"cloud",
		f * (0.8 if rm else 0.35 * fx.span(0.4, t_cast) + 0.65 * fx.span(t_cast, t_map)))
	var sheet := 0.0 if rm else _storm.sheet(ts)
	if not rm and fx.time() >= t_cast:
		sheet = maxf(sheet, FLASH_LIGHT * exp(-(fx.time() - t_cast) / 0.20))
	m.set_shader_parameter(&"sheet", sheet)
	var li := _still_lights(f) if rm else _storm.lights(ts)
	m.set_shader_parameter(&"lights", li[0])
	m.set_shader_parameter(&"bolts", li[1])
	m.set_shader_parameter(&"wave", Vector4.ZERO if rm else _wave(ts))


func _still_lights(f: float) -> Array[PackedVector4Array]:
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	for s in _storm.strikes:
		if int(s["i"]) % 4 == 0 and a.size() < ReelSkillStorm.MAX_LIGHTS:
			var p: Vector2 = s["pos"]
			a.append(Vector4(p.x, p.y, 1.1 * f, 150.0))
			b.append(Vector4(p.x + float(s["tilt"]) * p.y, p.x, p.y, 0.5 * f))
	while a.size() < ReelSkillStorm.MAX_LIGHTS:
		a.append(Vector4.ZERO)
		b.append(Vector4.ZERO)
	return [a, b]


## Fala w obrazie po ostatnim wielkim uderzeniu.
func _wave(ts: float) -> Vector4:
	var out := Vector4.ZERO
	for s in _storm.strikes:
		var u := ts - float(s["t"]) - ReelSkillStorm.HIT_AT
		if bool(s["big"]) and u >= 0.0 and u < 0.42:
			var p: Vector2 = s["pos"]
			out = Vector4(p.x, p.y, 40.0 + 900.0 * u, 13.0 * pow(1.0 - u / 0.42, 1.5))
	return out


func _draw_smoke() -> void:
	_storm.draw_smoke(_smoke, tapes, fx.map_time())


func _draw_scorch() -> void:
	_storm.draw_scorch(_scorch, tapes, 9.0 if fx.still() else fx.map_time(), fx.fade(), fx.still())


func _draw_bolts() -> void:
	var t := fx.time()
	if fx.still():
		_storm.draw_still(_bolts, tapes, 0.75 * fx.fade())
		return
	var step := int(t * 15.0)  # kształt przeskoków zmienia się 15 razy na sekundę
	if t < t_cast:
		_draw_charge(step)
	else:
		_draw_cast(step)
	_storm.draw_bolts(_bolts, tapes, fx.map_time())
	if t > t_map + 0.5 and t < total() - 0.5:
		_draw_leftover()


func _draw_charge(step: int) -> void:
	var t := fx.time()
	for i in 3:
		var h := fx.heat(i)
		if h > 0.0:
			fx.draw_sym(_bolts, i, clampf(h * 0.8 - 0.25, 0.0, 1.3))
			for j in 1 + int(t > 0.7):  # iskrzenie po krawędzi kamienia
				var q := step * 3 + i * 17 + j * 7
				if K.hash01(q, 4) < 0.45 + 0.4 * fx.span(0.5, t_suck):
					_spark(fx.cell_mid(i), q, h)
	if t >= t_suck:
		return
	for i in 3 - 1:
		var from := cell_at[i + 1] - 0.05
		if t < from:
			continue
		var fresh := exp(-(t - from) / 0.12)
		if fresh > 0.2 or K.hash01(step, i + 60) < 0.35 + 0.65 * fx.span(0.6, t_suck):
			for j in 1 + int(t > 0.85):
				ReelSkillTape.link(_bolts, tapes, &"skill_bolt_jump", (step * 5 + i * 3 + j * 7) % 16,
					fx.cell_mid(i), fx.cell_mid(i + 1), 0.75 + 0.6 * fresh + 0.3 * fx.span(0.6, t_suck), 1.6)


## Krótki łuk po krawędzi pola: od rogu wzdłuż boku.
func _spark(mid: Vector2, q: int, power: float) -> void:
	var half := fx.cell_half() + Vector2(4, 4)
	var side := int(K.hash01(q, 9) * 4.0)
	var d := Vector2.RIGHT.rotated(side * PI * 0.5)
	var n := d.orthogonal()
	var a := mid + d * half + n * half * (K.hash01(q, 21) * 1.6 - 0.8)
	ReelSkillTape.link(_bolts, tapes, &"skill_bolt_jump", q % 16, a, a + n * (34.0 if side % 2 == 0 else -34.0),
		0.55 * minf(power, 1.2), 1.3)


func _draw_cast(step: int) -> void:
	var t := fx.time()
	var f := int((t - t_cast) * CRAWL_FPS)
	var mid := fx.cell_mid(1)
	if f < CRAWL_N:
		var k := mid.x / 1400.0
		_bolts.draw_set_transform(mid, 0.0, Vector2(k, k))
		ReelSkillTape.draw(_bolts, tapes, &"skill_bolt_crawl", f, Vector2(-1400, -245), 1.25)
		_bolts.draw_set_transform(Vector2.ZERO)
	for i in 3:
		var h := fx.heat(i)
		if h > 0.05:
			fx.draw_sym(_bolts, i, h)
	if not fx.plate_on():
		return
	var w := fx.field_w()  # krawędzie pasa iskrzą
	var y := fx.plate_y()
	var h2 := ReelSkillFx.PLATE_H * fx.open() * 0.5 + 8.0
	var p := 0.55 + 0.6 * exp(-(t - fx.plate_in()) / 0.15) + 0.5 * fx.span(fx.plate_out(), fx.plate_out() + 0.20)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		for j in 2:
			var fr := (step * 3 + i * 5 + j * 9) % 7 + 8 * j
			var x0 := w * 0.5 * float(j) - 20.0
			ReelSkillTape.link(_bolts, tapes, &"skill_bolt_arc", fr, Vector2(x0, y + s * h2),
				Vector2(x0 + w * 0.5 + 40.0, y + s * h2), p, 0.5)


## Ostatnie iskry: krótkie łuki przy świeżych osmaleniach.
func _draw_leftover() -> void:
	var ts := fx.map_time()
	var step := int(fx.time() * 12.0)
	for s in _storm.strikes:
		var u := ts - float(s["t"])
		var i := int(s["i"])
		if u < 0.45 or u > 1.7 or K.hash01(step + i * 13, 31) > 0.30 * (1.0 - u / 1.7) + 0.04:
			continue
		var at: Vector2 = s["pos"]
		var an := K.hash01(step + i, 77) * TAU
		var d := Vector2(cos(an), sin(an) * 0.5) * (46.0 + 40.0 * K.hash01(step, i))
		ReelSkillTape.link(_bolts, tapes, &"skill_bolt_jump", (step + i * 5) % 16, at + d * 0.15, at + d,
			0.8 * (1.0 - u / 1.9), 0.9)
