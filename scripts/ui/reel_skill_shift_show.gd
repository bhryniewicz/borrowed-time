# ReelSkillShiftShow – „Nadgodziny” (PROPOZYCJA, 24.12.2026), 5 s, zimno i urzędowo: listwa światła odbija kartę przez
# całe pole gry, zapalają się pasy jarzeniówek, syrena zmiany, spod stropu zjeżdżają trzy lampy alarmowe i omiatają
# salę, Maszyny drżą w poświacie i pracują SPEED razy szybciej (tylko animacja `work` / `idle`), na końcu pada
# stempel przedłużenia (bez słów: klepsydra i strzałki), obok dopisek z godziną.
# Dźwięk: `skill_overtime_charge`, `_cast`, `_siren`, `_stamp`.
extends ReelSkillShow

const LIGHT := preload("res://shaders/skill_shift_light.gdshader")
const MACHINE := preload("res://shaders/skill_shift_machine.gdshader")
const STAMP := &"stamp_extended"
const SPEED := 3.5
const LAMP := &"skill_shift_lamp"
const LAMP_AT: Array[float] = [0.17, 0.52, 0.86]  # w szerokości pola gry
const LAMP_PX := 3.0
const LAMP_LOW := 26.0  # tak nisko wisi góra lampy (px)
const LAMP_TURN := 1.55 * PI  # rad/s; snop w obie strony → ok. 1,5 przejścia na sekundę
const STAMP_AT := 2.10  # s części na mapie
const STAMP_IN := 0.10
const STAMP_Y := 735.0
const STAMP_ROT := -0.085
const STAMP_PX := Vector2(600, 296)
const STAMP_HOUR := "25:00"  # dopisek obok odcisku – jak „×2” na aneksie premii (SummaryGambleAnnex)
const HOUR_PX := 84
const HOUR_GAP := 26.0

var _spin: Array[float] = [0.0, 2.1, 4.4]
var _played := {}
var _hang: Control
var _glow: Control
var _body: Control
var _ink: Control


func _init() -> void:
	sym = "overtime"
	name_key = "UI_SKILL_OVERTIME"
	c_glow = Pal.BONE_SHADE
	c_edge = Pal.BONE_SHADE
	flash_a = 0.30
	torn = 0.0
	band_up = false
	sfx_charge = "skill_overtime_charge"
	sfx_cast = "skill_overtime_cast"


func tape_ids() -> Array[StringName]:
	return [LAMP]


func light_material() -> ShaderMaterial:
	return fx.mat(LIGHT, {&"c_cold": Pal.ASH_LIGHT, &"c_beam": Pal.ALARM, &"c_bone": Pal.BONE})


func build() -> void:
	var cols := {&"c_glow": Pal.BONE_SHADE, &"c_shine": Pal.BONE}
	var add := fx.mat(MACHINE, cols)
	_glow = fx.add_layer(_draw_glow, add)
	_body = fx.add_layer(_draw_body, fx.mat(MACHINE, cols))
	_hang = fx.add_layer(_draw_lamps, null)
	_ink = fx.add_layer(_draw_stamp, null, true)
	for c: Control in [_glow, _body, _hang]:
		c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func tick(ts: float) -> void:
	_speed(lerpf(1.0, SPEED, K.smooth(clampf((ts - 0.15) / 0.5, 0.0, 1.0))) if ts < map_s else 1.0)
	_once(&"siren", ts >= -0.1, "skill_overtime_siren")
	_once(&"stamp", ts >= STAMP_AT + STAMP_IN * 0.8, "skill_overtime_stamp")


func _once(id: StringName, on: bool, sfx: String) -> void:
	if on and not _played.has(id):
		_played[id] = true
		AudioHub.play(sfx)


func _speed(k: float) -> void:
	for m: Dictionary in fx.opts().get("machines", []):
		if is_instance_valid(m.get("anim")):
			(m["anim"] as UiAnim).speed_scale = k


func end() -> void:
	_speed(1.0)


func dark_field() -> float:
	return lerpf(0.60, 0.38, fx.span(t_cast + 0.2, t_map + 0.6))


func shake(ts: float) -> float:
	var u := ts - STAMP_AT - STAMP_IN * 0.8
	return 0.0 if u < 0.0 else 0.9 * exp(-u / 0.10)


## Lampy zjechały: 0…1; na końcu wracają pod strop.
func _low() -> float:
	if fx.still():
		return 1.0
	return K.out_cubic(fx.span(t_map - 0.05, t_map + 0.30)) * (1.0 - K.in_cubic(fx.span(total() - 0.45, total())))


func _angle(i: int) -> float:
	var ts := 0.0 if fx.still() else maxf(0.0, fx.map_time())
	return _spin[i] + ts * LAMP_TURN * (1.0 if i != 1 else -1.0)


func _lamp_at(i: int) -> Vector2:
	return Vector2(roundf(fx.field_w() * LAMP_AT[i]), roundf(LAMP_LOW - 200.0 * (1.0 - _low())))


func light(m: ShaderMaterial, ts: float, f: float) -> void:
	var rm := fx.still()
	m.set_shader_parameter(&"cold", f * (1.0 if rm else K.smooth(fx.span(0.1, t_cast))))
	m.set_shader_parameter(&"beam", f * (0.8 if rm else K.smooth(clampf(ts / 0.45, 0.0, 1.0))))
	var li := PackedVector4Array()
	for i in LAMP_AT.size():
		var p := _lamp_at(i)
		li.append(Vector4(p.x, p.y + 78.0, _angle(i), 1.0))
	m.set_shader_parameter(&"lamps", li)
	var u := fx.time() - t_cast
	m.set_shader_parameter(&"glare", 0.0 if rm or u < 0.0 else 1.6 * exp(-u / 0.16))
	var tubes := Vector4.ZERO
	for i in 4:  # pasy zapalają się od automatu w lewo
		var at := u - 0.30 - 0.13 * (3 - i)
		tubes[i] = 0.5 * f if rm else (0.0 if at < 0.0 else (0.55 + 0.75 * exp(-at / 0.12)) * f)
	m.set_shader_parameter(&"tubes", tubes)
	var go := clampf(u / 0.34, 0.0, 1.0)  # listwa odbija kartę: od automatu do lewej krawędzi
	m.set_shader_parameter(&"scan", Vector2(lerpf(fx.field_w(), -120.0, go),
		0.0 if rm or u < 0.0 or go >= 1.0 else 1.0))


func _draw_lamps() -> void:
	for i in LAMP_AT.size():
		var f := posmod(int(_angle(i) / PI * 24.0) + 12, 24)
		_hang.draw_set_transform(_lamp_at(i) + Vector2(-28.0 * LAMP_PX, 0.0), 0.0, Vector2.ONE * LAMP_PX)
		if _low() > 0.0:
			_hang.draw_rect(Rect2(24, -40, 8, 41), Pal.VOID)
			ReelSkillTape.draw_col(_hang, tapes, LAMP, f, Vector2.ZERO, Color(1, 1, 1, fx.fade() if fx.still() else 1.0))
	_hang.draw_set_transform(Vector2.ZERO)


## Poświata Maszyn 0…1.
func _hot() -> float:
	return fx.fade() * (0.8 if fx.still() else K.smooth(fx.span(t_map, t_map + 0.5)))


func _draw_glow() -> void:
	var a := _hot()
	if a <= 0.0:
		return
	for m in machines():
		for r: float in [15.0, 9.0, 4.0]:
			for j in 8:
				draw_machine(_glow, m, Vector2.RIGHT.rotated(j * PI / 4.0) * r, Color(0, 1, 0, a * (0.045 if r > 5.0 else 0.16)))


func _draw_body() -> void:
	var a := _hot()
	if a <= 0.0:
		return
	var list := machines()
	for i in list.size():
		var t := fx.map_time() * 1.5 + i * 0.27
		var jit := Vector2.ZERO
		if not fx.still():  # rozpędzona Maszyna drży
			var q := int(fx.time() * 30.0) + i * 7
			jit = Vector2(roundf(K.hash01(q, 3) * 4.0 - 2.0), roundf(K.hash01(q, 9) * 2.0 - 1.0)) * a
		draw_machine(_body, list[i], jit, Color(0.4 if fx.still() else fposmod(t, 1.0), 0, 0, a))


## Odcisk i – od chwili uderzenia – dopisek obok. „Ogranicz ruch”: oba od razu, bez uderzenia.
func _draw_stamp() -> void:
	var u := STAMP_IN if fx.still() else fx.map_time() - STAMP_AT
	if u < 0.0:
		return
	var k := lerpf(2.3, 1.0, K.in_cubic(u / STAMP_IN))
	var a := clampf(u / 0.05, 0.0, 1.0) * fx.fade()
	var r := Rect2(-STAMP_PX * 0.5, STAMP_PX)
	_ink.draw_set_transform(Vector2(fx.field_w() * 0.5, STAMP_Y + fx.top_y()), STAMP_ROT, Vector2(k, k))
	_ink.draw_rect(r, Color(Pal.VOID_DEEP, 0.55 * a))
	_ink.draw_texture_rect(UiAssets.texture(STAMP, Vector2i(960, 474)), r, false, Color(1, 1, 1, a))
	if u >= STAMP_IN:
		var font := DocFont.BOLD
		var at := Vector2(r.end.x + HOUR_GAP, HOUR_PX * 0.35)
		_ink.draw_string_outline(font, at, STAMP_HOUR, HORIZONTAL_ALIGNMENT_LEFT, -1, HOUR_PX, 14, Color(Pal.VOID_DEEP, a))
		_ink.draw_string(font, at, STAMP_HOUR, HORIZONTAL_ALIGNMENT_LEFT, -1, HOUR_PX, Color(Pal.ALARM, a))
	_ink.draw_set_transform(Vector2.ZERO)
