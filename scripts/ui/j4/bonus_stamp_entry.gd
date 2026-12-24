# BonusStampEntry – MAKIETA wejścia w bonus (25.12.2026, autor: „wybuchy muszą być, tylko stempel i coś się może innego
# dziać”). Nie wpięta w grę: podłącza ją sonda tests/scenes/bonus_stamp_probe.tscn, która chowa dzisiejszą planszę
# (ReelBonusBanner, ReelBigShot). Czasy bierze z nich, więc kurtyna krwi, wajcha i dźwięki grają bez zmian.
#   A „stamp”  – cień rośnie, żelazny stempel wali w środek pola, wybuch wychodzi spod gumy; zostaje odcisk bez słów;
#   B „name”   – to samo, pod odciskiem krótka nazwa krojem wygranych;
#   C „seal”   – pieczęć lakowa pęka od światła, wybucha; odłamki zawisają wokół wypalonego znaku bębna.
# Taśmy: art/v3/three/bonus_entry/ (three.js poza grą). „Ogranicz ruch”: sam odcisk.
class_name BonusStampEntry
extends Control

const DIR := "res://assets/sprites/v3/bonus_entry/"
const BLAST := preload("res://shaders/bonus_blast.gdshader")
const AURA := preload("res://shaders/bonus_aura.gdshader")
const SLAM := preload("res://shaders/premul_clamp.gdshader")

const LEAD_S := 0.87  # pokaz przed uderzeniem (od zalążka dzisiejszego wejścia do klatek uderzeniowych)
const HIT_F := 14
const HOLD_S := 0.05
const STAMP_PX := Vector2(860, 424)
const STAMP_DEG := -6.0
const MARK_PX := Vector2(640, 384)
const SEAL_PX := 1200.0  # płótno pieczęci w kawałkach
const SEAL_K := 0.47
const CENTER_Y := {"a": 510.0, "b": 392.0, "c": 470.0}
const NAME_Y := 745.0  # linia bazowa nazwy (środek łuku)
const NAME_AT := 0.30
const NAME_SIZE := 190.0
const TAPE_PX := Vector2(1600, 1200)
const OUT_S := 0.55
const DIM := 0.62
const SHAKE := Vector2(16, 0.34)

var variant := "a"
var sign_id := "drum"
var title := ""
var panel: Control
var shot: ReelBigShot
var banner: ReelBonusBanner
var _t := -INF
var _sent := {}
var _out := -1.0
var _tex := {}
var _slam_rows: Array = []
var _seal_rows: Array = []
var _word: TrialTitle.Word
var _dim: Control
var _aura: ColorRect
var _blast: Control
var _marks: Control
var _sparks: Control
var _slam: Control
var _flash: Control


func _ready() -> void:
	name = "BonusStampEntry"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1920, 1080)
	var seal := variant == "c"
	_tex = {
		"blast": UiAssets.texture(&"bonus_blast_seal" if seal else &"bonus_blast"),
		"slam": UiAssets.texture(&"bonus_wax" if seal else &"bonus_slam"),
		"mark": UiAssets.texture(&"bonus_mark_drum" if seal else StringName("bonus_stamp_" + sign_id)),
		"seal": UiAssets.texture(&"bonus_seal"), "whole": UiAssets.texture(&"bonus_seal_whole"),
	}
	_slam_rows = _json("bonus_wax.json" if seal else "bonus_slam.json")
	_seal_rows = _json("bonus_seal.json")
	if title != "":
		_word = TrialTitle.Word.new()
		_word.build(title, {"style": "big", "size": [NAME_SIZE, NAME_SIZE], "track": 2.0,
			"arc": Vector3(0, 0, 2400)})
	_dim = _layer(_draw_dim)
	_aura = ColorRect.new()
	_aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aura.material = _mat(AURA, ["dark", "violet", "scab", "blood", "alarm", "bone"])
	add_child(_aura)
	_blast = _layer(_draw_blast, _mat(BLAST, ["dark", "violet", "wine", "scab", "blood", "alarm", "bone"]))
	_marks = _layer(_draw_marks)
	_sparks = _layer(_draw_sparks)
	var sm := ShaderMaterial.new()
	sm.shader = SLAM
	_slam = _layer(_draw_slam, sm)
	_flash = _layer(_draw_flash)
	_flash.reparent.call_deferred(get_parent())  # błysk także na panelu automatu
	visible = false


func _json(f: String) -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string(DIR + f))


func _mat(sh: Shader, cols: Array) -> ShaderMaterial:
	var pal := {"dark": Pal.VOID_DEEP, "violet": Pal.WALL_SEAM, "wine": Pal.SCAB_DARK, "scab": Pal.SCAB,
		"blood": Pal.BLOOD, "alarm": Pal.ALARM, "bone": Pal.BONE}
	var m := ShaderMaterial.new()
	m.shader = sh
	for c: String in cols:
		m.set_shader_parameter("c_" + c, pal[c])
	return m


func _layer(f: Callable, mat: Material = null) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = size
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	c.material = mat
	c.draw.connect(f)
	add_child(c)
	return c


# --- czas (s od uderzenia; przed nim ujemny) ---

func _process(delta: float) -> void:
	var rm := Settings.reduce_motion
	if shot._active and shot._entry and shot._t < ReelBigShot.IMPACT_AT + 0.2:
		_t = shot._t - ReelBigShot.IMPACT_AT
		_out = -1.0
	elif rm and banner.active() and not visible:
		_t = 0.0
	elif _t > -INF:
		_t += delta
	if _t > 0.0 and banner._out_t >= 0.0 and _out < 0.0:
		_out = 0.0
	if _out >= 0.0:
		_out += delta
	visible = _t > -LEAD_S and _out < OUT_S
	_flash.visible = visible
	if _out >= OUT_S:
		_t = -INF
		_out = -1.0
	if visible:
		if variant == "c":
			_cue(-0.76, ReelBonusTime.BANNER_HIT_SND)  # pieczęć ląduje
		else:
			_cue(0.0, "stamp_hit")
		_apply()
	else:
		_sent.clear()


func _cue(at: float, snd: String) -> void:
	if _t >= at and not _sent.has(snd):
		_sent[snd] = true
		AudioHub.play(snd)


func _seg(a: float, b: float) -> float:
	return clampf((_t - a) / (b - a), 0.0, 1.0)


func _gone() -> float:
	return smoothstep(0.0, 1.0, clampf(_out / OUT_S, 0.0, 1.0)) if _out >= 0.0 else 0.0


func _field_w() -> float:
	return panel.position.x


func _c() -> Vector2:
	return Vector2(roundf(_field_w() * 0.5), CENTER_Y[variant])


func _apply() -> void:
	var rm := Settings.reduce_motion
	var sh := Vector2.ZERO
	if _t > HOLD_S and not rm:
		var k := pow(1.0 - _seg(HOLD_S, HOLD_S + SHAKE.y), 2.0)
		sh = Vector2(sin(_t * 71.0) * 0.6, cos(_t * 88.0)) * SHAKE.x * k
	position = sh
	var seal := variant == "c"
	var live := 1.0 - _gone()
	_aura.position = Vector2(-40, -40)
	_aura.size = Vector2(_field_w() + 80.0, 1160.0)
	var m := _aura.material as ShaderMaterial
	var pre := _seg(-LEAD_S, 0.0)
	var hit := _t >= 0.0
	m.set_shader_parameter(&"rect_px", _aura.size)
	m.set_shader_parameter(&"center_px", _c() - _aura.position)
	m.set_shader_parameter(&"box", Vector2(2.5, 2.5) if seal else STAMP_PX * 0.005)
	m.set_shader_parameter(&"tilt", 0.0 if seal else deg_to_rad(STAMP_DEG))
	m.set_shader_parameter(&"roundness", 1.0 if seal else 0.0)
	m.set_shader_parameter(&"time", maxf(_t, 0.0))
	m.set_shader_parameter(&"charge", 0.0 if hit else pre)
	m.set_shader_parameter(&"shadow", 0.0 if hit or seal else pow(pre, 1.6))
	m.set_shader_parameter(&"core", 0.0 if hit or not seal else pow(_seg(-0.68, 0.0), 1.8))
	m.set_shader_parameter(&"power", 0.0 if rm else smoothstep(0.12, 0.75, _t) * live)
	m.set_shader_parameter(&"scorch", (1.0 if rm else _seg(0.0, 0.12)) * live)
	for c: Control in [_dim, _blast, _marks, _sparks, _slam, _flash]:
		c.queue_redraw()


# --- rysowanie ---

func _draw_dim() -> void:
	var k := (1.0 if Settings.reduce_motion else _seg(-LEAD_S, -LEAD_S + 0.25)) * (1.0 - _gone())
	_dim.draw_rect(Rect2(-40, -40, _field_w() + 80.0, 1160), Color(Pal.VOID_DEEP, DIM * k))


## Klatka taśmy wybuchu wg jej osi (0…11 co 1/60 s, dalej co 1/30 s) z przenikaniem do następnej.
func _draw_blast() -> void:
	if _t < 0.0 or Settings.reduce_motion:
		return
	var f := _t * 60.0 if _t < 0.2 else 12.0 + (_t - 0.2) * 30.0
	if f >= 35.0:
		return
	var m := _blast.material as ShaderMaterial
	var i := int(f)
	m.set_shader_parameter(&"cell", Vector2.ONE / 6.0)
	m.set_shader_parameter(&"frame", Vector2(i % 6, i / 6))
	m.set_shader_parameter(&"frame2", Vector2((i + 1) % 6, (i + 1) / 6))
	m.set_shader_parameter(&"blend", f - i)
	m.set_shader_parameter(&"gain", lerpf(1.0, 0.75, _seg(0.0, 0.4)))
	var px := TAPE_PX * maxf(1.0, (1100.0 - _c().y) / (TAPE_PX.y * 0.5))  # sięga dołu pola także przy odcisku wyżej (B)
	_blast.draw_texture_rect(_tex["blast"], Rect2(_c() - px * 0.5, px), false,
		Color(Color.WHITE, 1.0 - smoothstep(30.0, 35.0, f)))


## Odcisk (gorący tuż po uderzeniu, potem stygnie), nazwa, pieczęć w kawałkach.
func _draw_marks() -> void:
	var live := 1.0 - _gone()
	if variant == "c":
		_draw_mark(MARK_PX, 0.0, live)
		_draw_seal(live)
		return
	_draw_mark(STAMP_PX, STAMP_DEG, live)
	if _word != null and _t >= NAME_AT:
		var u := _seg(NAME_AT, NAME_AT + 0.16)
		var k := 1.0 if Settings.reduce_motion else lerpf(1.7, 1.0, 1.0 - pow(1.0 - u, 3.0))
		k *= 1.0 + 0.04 * sin(_seg(NAME_AT + 0.16, NAME_AT + 0.34) * PI)
		var a := (1.0 if Settings.reduce_motion else minf(u * 2.0, 1.0)) * live
		_word.draw(_marks, Vector2(_c().x, NAME_Y), Vector2.ONE * k, Color(Color.WHITE, a))


func _draw_mark(px: Vector2, deg: float, live: float) -> void:
	if _t < 0.0:
		return
	var seal := variant == "c"
	var hot := 0.0 if Settings.reduce_motion else exp(-_t * (2.4 if seal else 3.4))
	var pulse := 0.0 if Settings.reduce_motion else 0.05 * sin(_t * 2.1)
	var col := Color(1.0 + hot * 0.2 + pulse, 1.0 + hot * 7.0, 1.0 + hot * 7.0, live)
	var k := 1.0 - 0.12 * _gone()
	if seal and not Settings.reduce_motion:
		k *= lerpf(0.72, 1.0, 1.0 - pow(1.0 - _seg(0.0, 0.3), 3.0))
	_marks.draw_set_transform(_c(), deg_to_rad(deg), Vector2.ONE * k)
	_marks.draw_texture_rect(_tex["mark"], Rect2(-px * 0.5, px), false, col)
	_marks.draw_set_transform(Vector2.ZERO)


## C: pieczęć spada, pęka od środka, wybucha; część odłamków leci w ekran, reszta zawisa wokół znaku.
func _draw_seal(live: float) -> void:
	if Settings.reduce_motion:
		return
	var c := _c()
	var crack := _seg(-0.62, 0.0)
	if _t < -0.62:
		var u := _seg(-LEAD_S, -LEAD_S + 0.13)
		var k := lerpf(1.55, 1.0, u * u) * SEAL_K * SEAL_PX
		_marks.draw_texture_rect(_tex["whole"], Rect2(c - Vector2(k, k) * 0.5, Vector2(k, k)), false,
			Color(Color.WHITE, minf(u * 2.0, 1.0)))
		return
	var drum_at := panel.position + Vector2(258, 405)
	for i in _seal_rows.size():
		var r: Array = _seal_rows[i]
		var off := Vector2(r[6], r[7]) * SEAL_K
		var dir := off.normalized() if off.length() > 4.0 else Vector2.from_angle(i * 2.4)
		var h := _h(i)
		var pos := c + off * (1.0 + 0.10 * pow(crack, 2.0))
		var rot := (h - 0.5) * 0.10 * crack * crack
		var k := SEAL_K
		var a := 1.0
		if _t < 0.0:
			pos += Vector2(sin(_t * 150.0 + i), cos(_t * 171.0 + i * 2.0)) * 3.0 * pow(crack, 3.0)
		else:
			var fly := i % 3 == 0  # co trzeci odłamek leci prosto w ekran i znika
			var e := 1.0 - exp(-_t * (5.0 if fly else 7.0))
			var ring := Vector2(1.45, 0.92) * (330.0 + 130.0 * h)
			var to := c + dir.rotated((h - 0.5) * 0.7) * (Vector2(1700, 1300) if fly else ring)
			pos = (c + off).lerp(to, e)
			rot += (h - 0.5) * (9.0 if fly else 5.0) * e + _t * (h - 0.5) * 0.25
			k *= lerpf(1.0, 2.8 if fly else 0.42 + 0.30 * h, e)
			pos += Vector2(sin(_t * 0.9 + i), cos(_t * 1.1 + i * 1.7)) * 9.0 * e
			a = 1.0 - _seg(0.25, 0.5) if fly else 1.0
			var g := _gone()  # wajcha pociągnięta – odłamki wciąga automat
			pos = pos.lerp(drum_at, g * g)
			k *= 1.0 - 0.6 * g
			a *= live
		if a <= 0.0:
			continue
		_marks.draw_set_transform(pos, rot, Vector2(k, k))
		var tint := Color(1.0 + exp(-maxf(_t, 0.0) * 5.0) * 0.5 * crack, 1.0, 1.0, a)
		_marks.draw_texture_rect_region(_tex["seal"], Rect2(r[4], r[5], r[2], r[3]), Rect2(r[0], r[1], r[2], r[3]), tint)
	_marks.draw_set_transform(Vector2.ZERO)


## Żar unoszący się znad odcisku; po pociągnięciu wajchy ciągnie do bębna.
func _draw_sparks() -> void:
	if _t < 0.05 or Settings.reduce_motion:
		return
	var drum_at := panel.position + Vector2(258, 405)
	for i in 70:
		var life := 1.1 + 1.6 * _h(i * 5 + 1)
		var n := _t / life + _h(i * 5 + 2)
		var u := fposmod(n, 1.0)
		var s := i * 5 + 97 * int(n)
		if _t < u * life:
			continue
		var x := (_h(s + 3) - 0.5) * 1100.0
		var p := _c() + Vector2(x + sin(_t * 1.7 + i) * 26.0 * u, 240.0 - (120.0 + 520.0 * _h(s + 4)) * u)
		p = p.lerp(drum_at, pow(_gone(), 2.0))
		var a := sin(u * PI) * (1.0 - _gone())
		var w := 1.5 + 3.0 * _h(s + 6)
		var col := Pal.BONE if _h(s + 8) > 0.85 else Pal.ALARM
		_sparks.draw_circle(p, w * 2.6, Color(Pal.BLOOD, 0.22 * a), true, -1.0, true)
		_sparks.draw_circle(p, w, Color(col, a), true, -1.0, true)


## Taśma stempla (A, B) albo odłamków laku (C).
func _draw_slam() -> void:
	if Settings.reduce_motion or _slam_rows.is_empty():
		return
	var last := _slam_rows.size() - 1
	var i := int(maxf(_t - HOLD_S, 0.0) * 60.0)
	if variant == "c":
		if _t < 0.0 or i > last:
			return
	else:
		i = HIT_F + int(floorf(_t * 60.0)) if _t < 0.0 else (last if _t < HOLD_S else HIT_F + i)
		if i < 0 or (i >= last and _t >= HOLD_S):
			return
	var f: Array = _slam_rows[i]
	var src := Rect2(f[0], f[1], f[2], f[3])
	# taśma ma wysokość ekranu: poza chwilą uderzenia leży na nim równo, żeby jej brzeg nie ucinał stempla
	var c := _c()
	c.y = lerpf(c.y, 540.0, pow(_seg(0.0, -0.2), 0.2) if _t < 0.0 else _seg(HOLD_S, 0.16))
	_slam.draw_texture_rect_region(_tex["slam"], Rect2(c + Vector2(f[4], f[5]) - Vector2(960, 540),
		src.size * float(f[6])), src)


## Kulminacja: krótki błysk całego ekranu (kość → krew), także na panelu.
func _draw_flash() -> void:
	if _t < 0.0 or Settings.reduce_motion:
		return
	var r := Rect2(-60, -60, 2040, 1200)
	var a := 1.0 - _seg(0.0, 0.05)
	if a > 0.0:
		_flash.draw_rect(r, Color(Pal.BONE, 0.42 * a))
	var b := 1.0 - _seg(0.03, 0.26)
	if b > 0.0:
		_flash.draw_rect(r, Color(Pal.ALARM, 0.20 * b * b))


func _h(i: int) -> float:
	return ReelBigShotParts.hash01(i, 77)
