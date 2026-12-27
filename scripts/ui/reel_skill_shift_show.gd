# ReelSkillShiftShow – „Nadgodziny” (PROPOZYCJA, 24.12.2026), 5 s, zimno i urzędowo: listwa światła odbija kartę przez
# całe pole gry, zapalają się pasy jarzeniówek, syrena zmiany, spod stropu zjeżdżają trzy lampy alarmowe i omiatają
# salę, Maszyny drżą w poświacie i pracują SPEED razy szybciej (tylko animacja `work` / `idle`).
# Zaraz po nazwie na środek pola pada stempel (bez słów: zegarek i strzałki „dalej”), pod nim wbija się „+MM:SS”,
# a potem czas zegarkami (ten sam symbol co na wielkim bębnie) leci do zegara w panelu: liczba pod stemplem maleje,
# `ReelSkillFx.time_paid` podaje, ile już doszło – licznik dolicza wołający (HourglassNiche.release_ticks).
# „Ogranicz ruch”: nazwa, po niej stempel i liczba przenikaniem, czas dolicza się naraz, bez lotu.
# Dźwięk: `skill_overtime_charge`, `_cast`, `_siren`, `_stamp` (także ciszej pod liczbą), `reel_count_tick` (dolot).
extends ReelSkillShow

const LIGHT := preload("res://shaders/skill_shift_light.gdshader")
const MACHINE := preload("res://shaders/skill_shift_machine.gdshader")
const STAMP := &"stamp_overtime"
const SPEED := 3.5
const LAMP := &"skill_shift_lamp"
const LAMP_AT: Array[float] = [0.17, 0.52, 0.86]  # w szerokości pola gry
const LAMP_PX := 3.0
const LAMP_LOW := 26.0  # tak nisko wisi góra lampy (px)
const LAMP_TURN := 1.55 * PI  # rad/s; snop w obie strony → ok. 1,5 przejścia na sekundę
## Doliczany czas (s) – JEDYNE miejsce tej wartości; makieta, do podpięcia pod dane maszyny bitewnej.
const ADD_S := 1500
# --- stempel i liczba (s części na mapie)
const STAMP_AT := 0.56
const STAMP_IN := 0.10
const STAMP_Y := 510.0  # środek odcisku; w poziomie środek pola gry
const STAMP_ROT := -0.085
const STAMP_PX := Vector2(800, 395)
const SUM_AT := 0.86
const SUM_IN := 0.09
const SUM_Y := 838.0  # środek cyfr
const SUM_PX := 128  # wielokrotność 8 px kroju
const SUM_CAP := 0.625
# --- lot czasu do zegara
const TOKEN := &"reel_drum_big_sand"
const TOKENS := 12
const FLY_AT := 1.65
const FLY_STEP := 0.075
const FLY_S := 0.62
const TOKEN_K := Vector2(0.95, 0.42)  # skala żetonu: wylot → dolot
const TRAIL := 7
const LAND_S := 0.30
const LAST_S := 0.55
const RM_PLATE_S := 1.4

var _spin: Array[float] = [0.0, 2.1, 4.4]
var _played := {}
var _hang: Control
var _glow: Control
var _body: Control
var _ink: Control
var _fly: Control
var _spark: Control


func _init() -> void:
	sym = "overtime"
	name_key = "UI_SKILL_OVERTIME"
	c_glow = Pal.BONE_SHADE
	c_edge = Pal.BONE_SHADE
	flash_a = 0.30
	torn = 0.0
	band_up = false
	map_s = 3.40
	fade_s = 0.65
	rm_plate_s = RM_PLATE_S
	rm_hold_s = 3.2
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
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_spark = fx.add_layer(_draw_spark, glow, true)
	_fly = fx.add_layer(_draw_fly, null, true)
	UiAssets.apply_filter(_fly, TOKEN)
	for c: Control in [_glow, _body, _hang]:
		c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func tick(ts: float) -> void:
	_speed(lerpf(1.0, SPEED, K.smooth(clampf((ts - 0.15) / 0.5, 0.0, 1.0))) if ts < map_s else 1.0)
	_once(&"siren", ts >= -0.1, "skill_overtime_siren")
	_once(&"stamp", ts >= STAMP_AT + STAMP_IN, "skill_overtime_stamp")
	_once(&"sum", ts >= SUM_AT + SUM_IN, "skill_overtime_stamp", {"volume_db": -7.0, "pitch": 1.35})
	for i in TOKENS:
		var last := i == TOKENS - 1
		_once(StringName("land%d" % i), ts >= land_at(i), "reel_count_tick",
			{"pitch": 0.80 if last else 1.0 + ReelHud.TICK_PITCH * (i % 4), "volume_db": 8.0 if last else 3.0})
	fx.pay(_paid_at(ts))


func tick_still(t: float) -> void:
	var on := t >= RM_PLATE_S + ReelSkillFx.RM_FADE_S
	_once(&"stamp", on, "skill_overtime_stamp")
	if on:
		fx.pay(1.0)


func _once(id: StringName, on: bool, sfx: String, o := {}) -> void:
	if on and not _played.has(id):
		_played[id] = true
		AudioHub.play(sfx, o)


## Chwila dolotu zegarka `i` (s części na mapie).
static func land_at(i: int) -> float:
	return FLY_AT + FLY_STEP * i + FLY_S


## Ile czasu już doszło do zegara: równo od pierwszego dolotu do ostatniego, żeby licznik szedł płynnie.
static func _paid_at(ts: float) -> float:
	return clampf((ts - land_at(0) + FLY_STEP) / (FLY_STEP * TOKENS), 0.0, 1.0)


## Ile czasu zostało w liczbie pod stemplem – schodzi razem z wylotami.
static func left_s(ts: float) -> int:
	return ceili(ADD_S * (1.0 - clampf((ts - FLY_AT) / (FLY_STEP * TOKENS), 0.0, 1.0)))


func _speed(k: float) -> void:
	for m: Dictionary in fx.opts().get("machines", []):
		if is_instance_valid(m.get("anim")):
			(m["anim"] as UiAnim).speed_scale = k


func end() -> void:
	_speed(1.0)


func dark_field() -> float:
	return lerpf(0.60, 0.38, fx.span(t_cast + 0.2, t_map + 0.6))


func shake(ts: float) -> float:
	var u := ts - STAMP_AT - STAMP_IN
	var v := ts - SUM_AT - SUM_IN
	return (0.0 if u < 0.0 else 0.9 * exp(-u / 0.10)) + (0.0 if v < 0.0 else 0.45 * exp(-v / 0.07))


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
	var c := _clock()
	m.set_shader_parameter(&"clock_px", Vector4(c.get_center().x, c.get_center().y, c.size.x * 0.5, c.size.y * 0.5))
	m.set_shader_parameter(&"clock_on", _shown() if rm else K.smooth(clampf((ts - FLY_AT + 0.35) / 0.5, 0.0, 1.0)))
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


## Obecność stempla i liczby.
func _shown() -> float:
	return fx.fade() * (fx.span(RM_PLATE_S, RM_PLATE_S + ReelSkillFx.RM_FADE_S) if fx.still() else 1.0)


func _mid(y: float) -> Vector2:
	return Vector2(roundf(fx.field_w() * 0.5), y + fx.top_y())


func _draw_stamp() -> void:
	var ts := FLY_AT if fx.still() else fx.map_time()
	var u := ts - STAMP_AT
	if u < 0.0:
		return
	var k := lerpf(1.7, 1.0, K.in_cubic(u / STAMP_IN))  # nie wchodzi na automat
	var a := clampf(u / 0.05, 0.0, 1.0) * _shown()
	var r := Rect2(-STAMP_PX * 0.5, STAMP_PX)
	var wet := 0.0 if fx.still() or u < STAMP_IN else 0.7 * exp((STAMP_IN - u) / 0.10)  # świeży tusz błyszczy
	_ink.draw_set_transform(_mid(STAMP_Y), STAMP_ROT, Vector2(k, k))
	_ink.draw_rect(r, Color(Pal.VOID_DEEP, 0.80 * a))
	_ink.draw_texture_rect(UiAssets.texture(STAMP, Vector2i(960, 474)), r, false, Color(Color.WHITE * (1.0 + wet), a))
	_ink.draw_set_transform(Vector2.ZERO)
	_draw_sum(ts)


## „+MM:SS” pod odciskiem: wbija się po stemplu, maleje z każdym wylotem, przy zerze gaśnie. Każdy znak ma stałą
## kratkę liczoną od prawej, więc cyfry nie skaczą, gdy liczba maleje.
func _draw_sum(ts: float) -> void:
	var u := ts - SUM_AT
	var gone := clampf((ts - FLY_AT - FLY_STEP * TOKENS) / 0.16, 0.0, 1.0)
	if u < 0.0 or gone >= 1.0:
		return
	var font := K.font()
	var cell := func(c: String) -> float:
		return font.get_string_size("0" if c.is_valid_int() else c, HORIZONTAL_ALIGNMENT_LEFT, -1, SUM_PX).x
	var full := 0.0
	for c in "+" + Hourglass.format_seconds(ADD_S):
		full += cell.call(c)
	var k := lerpf(2.0, 1.0, K.in_cubic(u / SUM_IN))
	var a := clampf(u / 0.04, 0.0, 1.0) * _shown() * (1.0 - gone)
	var hot := 0.0 if fx.still() or u < SUM_IN else exp((SUM_IN - u) / 0.12)
	var txt := "+" + Hourglass.format_seconds(ADD_S if fx.still() else left_s(ts))
	var pos: Array[Vector2] = []
	var x := full * 0.5
	for i in range(txt.length() - 1, -1, -1):
		x -= cell.call(txt[i])
		pos.push_front(Vector2(roundf(x), roundf(SUM_PX * SUM_CAP * 0.5)))
	_ink.draw_set_transform(_mid(SUM_Y), 0.0, Vector2(k, k))
	for i in txt.length():
		_ink.draw_string_outline(font, pos[i], txt[i], HORIZONTAL_ALIGNMENT_LEFT, -1, SUM_PX, 26, Color(Pal.VOID_DEEP, a))
	for i in txt.length():
		_ink.draw_string(font, pos[i] + Vector2(0, 8), txt[i], HORIZONTAL_ALIGNMENT_LEFT, -1, SUM_PX, Color(Pal.BLOOD, a))
		_ink.draw_string(font, pos[i], txt[i], HORIZONTAL_ALIGNMENT_LEFT, -1, SUM_PX,
			Color(Pal.BONE.lerp(Pal.ALARM, hot), a))
	_ink.draw_set_transform(Vector2.ZERO)


# --- lot zegarków ---

## Tabliczka czasu na ekranie (opcja `clock`; bez niej – slot `timer` ramy panelu).
func _clock() -> Rect2:
	var slot := SidePanelSlots.rect("timer")
	return fx.opts().get("clock", Rect2(slot.position + Vector2(fx.field_w(), fx.top_y()), slot.size))


## Miejsce zegarka `i`, u = 0…1: z liczby pod stemplem łukiem nad polem gry do tabliczki.
func _token_pos(i: int, u: float) -> Vector2:
	var e := K.smooth(clampf(u, 0.0, 1.0)) * 0.55 + pow(clampf(u, 0.0, 1.0), 2.2) * 0.45
	var a := _mid(SUM_Y) + Vector2((K.hash01(i, 3) - 0.5) * 420.0, (K.hash01(i, 4) - 0.5) * 50.0)
	var b := _clock().get_center()
	var c := a.lerp(b, 0.42) + Vector2(0, -(300.0 + 200.0 * K.hash01(i, 5)))
	return a * (1.0 - e) * (1.0 - e) + c * 2.0 * (1.0 - e) * e + b * e * e


func _draw_fly() -> void:
	if fx.still():
		return
	var ts := fx.map_time()
	var tex := UiAssets.texture(TOKEN)
	for i in range(TOKENS - 1, -1, -1):  # pierwszy na wierzchu
		var u := (ts - land_at(i)) / FLY_S + 1.0
		if u < 0.0 or u >= 1.0:
			continue
		for j in range(TRAIL, 0, -1):
			var uj := u - j * 0.022
			if uj > 0.0:
				var s := Vector2.ONE * roundf(lerpf(9.0, 3.0, float(j) / TRAIL))
				_fly.draw_rect(Rect2((_token_pos(i, uj) - s * 0.5).round(), s),
					Color(Pal.BONE_SHADE if j < 4 else Pal.BLOOD, 0.9 - 0.75 * float(j) / TRAIL))
		var pop := K.out_cubic(clampf(u / 0.12, 0.0, 1.0))  # wyskakuje z liczby
		var sz := tex.get_size() * lerpf(TOKEN_K.x, TOKEN_K.y, u) * lerpf(0.4, 1.0, pop)
		_fly.draw_texture_rect(tex, Rect2(_token_pos(i, u) - sz * 0.5, sz), false)


## Światło tabliczki czasu: żarzy się przez cały dolot, podbija przy każdym zegarku, przy ostatnim – mocny błysk.
func _draw_spark() -> void:
	if fx.still():
		return
	var ts := fx.map_time()
	var first := ts - land_at(0)
	var end := ts - land_at(TOKENS - 1)
	if first < 0.0 or end > LAST_S:
		return
	var c := _clock()
	var hit := exp(-fposmod(first, FLY_STEP) / 0.05) if end < 0.0 else 0.0
	var big := 0.0 if end < 0.0 else pow(1.0 - end / LAST_S, 2.0)
	var glow := 0.22 + 0.22 * hit if end < 0.0 else 0.95 * big
	var pad := Vector2(70, 46) * (1.0 + 0.9 * (0.0 if end < 0.0 else K.out_cubic(end / LAST_S)))
	_spark.draw_texture_rect(K.soft(&"round"), c.grow_individual(pad.x, pad.y, pad.x, pad.y), false,
		Color(Pal.ALARM.lerp(Pal.BONE, 0.35 + 0.5 * big), glow))
	_spark.draw_rect(c.grow(2.0), Color(Pal.BONE, 0.35 + 0.35 * hit if end < 0.0 else big), false, 3.0)
	if big > 0.0:
		_spark.draw_rect(c, Color(Pal.BONE, 0.22 * big * big))
	for i in TOKENS:  # odpryski przy dolocie
		var d := (ts - land_at(i)) / LAND_S
		if d < 0.0 or d >= 1.0:
			continue
		var n := 14 if i == TOKENS - 1 else 5
		for q in n:
			var ang := TAU * float(q) / n + K.hash01(i, 9) * TAU
			var far := lerpf(0.4, 1.0, K.out_cubic(d)) * (0.8 + 0.6 * K.hash01(i * 31 + q, 7))
			var p := c.get_center() + Vector2(cos(ang) * c.size.x * 0.72, sin(ang) * c.size.y * 1.05) * far
			var s := Vector2.ONE * (6.0 if d < 0.4 else 3.0)
			_spark.draw_rect(Rect2((p - s * 0.5).round(), s), Color(Pal.BONE if d < 0.5 else Pal.ALARM, 1.0 - d * d))
