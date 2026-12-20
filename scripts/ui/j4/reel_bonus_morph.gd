# ReelBonusMorph – przemiana zwykłej maszyny w bonusową B „Krwawy ołtarz” i powrót (kontrakt:
# art/anim_v3/reels_bonus_src/przemiana/README.md – taśmy `reel_morph_*` z data/assets.json: `place` = lewy górny róg
# w px panelu, `start_frame` @30, `reveal_y` kurtyn). Rysuje na warstwach, które tworzy ReelBonus:
# * `low` (pod ramą bonusową odsłanianą od góry – pasmo [reveal, dół]): czaszka w łuku, oczy czaszek na bębnach,
#   szczeliny żaru (×3 NEAREST),
# * `patches` (w paśmie ramy bonusowej): łatki korony, kraty, tabliczki, łańcuchów; spoczynek – medalion i błyski,
# * `top` (nad całym panelem): żary lecące do łuku, kurtyna krwi (×3 NEAREST), błysk finału, kapanie krwi,
# * `backdrop` (scena na lewo od panelu): łuna `poswiata`, błysk na scenie.
# Czas: `t_in` (s od startu przemiany; −1 – brak), `t_out` (s od startu powrotu; −1 – brak), `idle_t` (spoczynek).
# Losowość błysków i kropli tylko wizualna – z hasha indeksu (nie z Rng gry).
class_name ReelBonusMorph
extends RefCounted

const EYE_ARCH := [Vector2(237, 120), Vector2(281, 120)]
const EMBER_CTRL_DX := [-90.0, -40.0, 90.0]
const EMBER_CTRL_DY := -140.0
const GLINTS := [Vector2(84, 41), Vector2(435, 41), Vector2(258, 9), Vector2(104, 234), Vector2(208, 234),
	Vector2(308, 234), Vector2(413, 234), Vector2(104, 350), Vector2(413, 350), Vector2(208, 458), Vector2(308, 458),
	Vector2(104, 578), Vector2(413, 578), Vector2(168, 640), Vector2(350, 640), Vector2(258, 83)]
const GLINT_PERIOD := Vector2(2.3, 4.2)
const DRIP_TIPS := [Vector2(109, 237), Vector2(125, 257), Vector2(147, 232), Vector2(159, 244), Vector2(192, 268),
	Vector2(208, 235), Vector2(238, 243), Vector2(271, 230), Vector2(283, 252), Vector2(315, 237), Vector2(337, 275),
	Vector2(367, 234), Vector2(382, 246), Vector2(405, 239)]
## 19.12.2026 (autor, wzór panelu bonusu): bez zacieków nad bębnami – listwa z kroplami zniknęła z ramy, więc nic
## nie kapie (dawniej [1, 4, 8, 10, 12]; czubki DRIP_TIPS zostają na wypadek powrotu)
const DRIP_USE := []
const DRIP_PERIOD := 2.6
const DRIP_PHASE := 0.57
const DRIP_FALL_S := 0.30
const DRIP_FLOOR := 349.0
const PANEL_H := 1080.0
const FLASH_FIELD_W := 380.0
const GLOW_IDLE := Vector3(0.60, 0.30, 1.4)  # alfa łuny: średnia, amplituda, okres
## łatki: [id, k0, krok, opóźnienie] – powrót wstecz: klatka max(0, k0 − krok·max(0, n − opóźnienie))
## 19.12.2026 (autor): bez łańcuchów zwisających po bokach bębnów – łatki `reel_morph_lancuch_p` / `_l` (taśmy zostają)
## nie są rysowane; rama bonusowa ich nie ma (art/v3/gen_reel_bonus_assets.py, retusz wg wzoru autora)
const PATCHES := [[&"reel_morph_korona", 38, 3, 0], [&"reel_morph_krata", 16, 2, 3],
	[&"reel_morph_tabliczka", 13, 2, 8]]

var frames: ReelBonusFrames
var t_in := -1.0
var t_out := -1.0
var idle_t := 0.0
## środki pól trafionych linii czaszek (px panelu) – oczy na łuku; zwykle pusta (wyzwala wielka wygrana)
var skull_pts: Array[Vector2] = []
## środki pól wszystkich trafionych linii – stąd lecą żary do łuku
var ember_pts: Array[Vector2] = []


static func _pos(id: StringName) -> Vector2:
	var p: Variant = (UiAssets.entry(id).get("place", {}) as Dictionary).get("pos", [0, 0])
	return Vector2(float(p[0]), float(p[1])) if p is Array and (p as Array).size() == 2 else Vector2.ZERO


static func _start(id: StringName) -> float:
	return float(UiAssets.entry(id).get("start_frame", 0)) / 30.0


static func _h(a: int, b: int) -> float:
	var h := (a * 73856093) ^ (b * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return float(posmod(h, 10007)) / 10007.0


func entering() -> bool:
	return t_in >= 0.0 and t_in < ReelBonusTime.MORPH_S


# --- pasmo odsłonięcia ramy bonusowej ---

## [y0, y1] pasma ramy bonusowej (px panelu); wejście – od góry do reveal_y, powrót – od reveal_y do dołu.
func band() -> Vector2:
	if Settings.reduce_motion:
		return Vector2(0, PANEL_H)
	if t_out >= 0.0:
		return Vector2(_reveal(&"reel_morph_kurtyna_wy", t_out, 0.0), PANEL_H)
	if t_in >= 0.0:
		return Vector2(0, _reveal(&"reel_morph_kurtyna_we", t_in, 0.0))
	return Vector2(0, PANEL_H)


func _reveal(id: StringName, t: float, before: float) -> float:
	var ry: Array = UiAssets.entry(id).get("reveal_y", [])
	var ts := t - _start(id)
	if ts < 0.0:
		return before
	if ry.is_empty():
		return PANEL_H
	var i := frames.index_at(id, ts)
	if i < 0:
		i = int(ts * 30.0)
	return float(ry[clampi(i, 0, ry.size() - 1)])


## Alfa całej ramy bonusowej przy „Ogranicz ruch” (przenikanie zamiast kurtyny).
func fade() -> float:
	if not Settings.reduce_motion:
		return 1.0
	if t_out >= 0.0:
		return 1.0 - clampf(t_out / ReelBonusTime.RM_FADE_OUT_S, 0.0, 1.0)
	if t_in >= 0.0:
		return clampf(t_in / ReelBonusTime.RM_FADE_IN_S, 0.0, 1.0)
	return 1.0


## Drżenie panelu (px).
func shake() -> Vector2:
	if Settings.reduce_motion or not Settings.screen_shake:
		return Vector2.ZERO
	if t_out >= 0.0:
		var t := t_out
		if t < 0.25:
			return Vector2(0, roundf(2.0 * sin(TAU * 25.0 * t)))
		if t >= 1.02 and t < 1.20:
			return Vector2(0, roundf(3.0 * (1.0 - (t - 1.02) / 0.18) * sin(TAU * 20.0 * t)))
		return Vector2.ZERO
	if t_in < 0.0:
		return Vector2.ZERO
	var a := 0.0
	var ti := t_in
	if ti >= 0.50 and ti < 0.90:
		a = lerpf(1.0, 4.5, (ti - 0.50) / 0.40)
	elif ti >= 0.90 and ti < 1.45:
		a = 7.0 * pow(1.0 - (ti - 0.90) / 0.55, 2.0)
	elif ti >= ReelBonusTime.FLASH_T and ti < ReelBonusTime.FLASH_T + 0.22:
		a = 4.0 * (1.0 - (ti - ReelBonusTime.FLASH_T) / 0.22)
	return Vector2(roundf(a * 0.45 * sin(TAU * 31.0 * ti)), roundf(a * sin(TAU * 23.0 * ti + 1.0)))


## Alfa łuny na scenie.
func glow() -> float:
	if Settings.reduce_motion:
		return GLOW_IDLE.x * fade()
	if t_out >= 0.0:
		return GLOW_IDLE.x * (1.0 - clampf(t_out / 0.45, 0.0, 1.0))
	if t_in >= 0.0 and t_in < ReelBonusTime.MORPH_S:
		var ti := t_in
		if ti >= ReelBonusTime.FLASH_T:
			var u := clampf((ti - ReelBonusTime.FLASH_T) / ReelBonusTime.GLOW_FLASH_S, 0.0, 1.0)
			return lerpf(1.0, ReelBonusTime.GLOW_LVL, u)
		var gi := ReelBonusTime.GLOW_IN
		return ReelBonusTime.GLOW_LVL * clampf((ti - gi.x) / (gi.y - gi.x), 0.0, 1.0)
	return GLOW_IDLE.x + GLOW_IDLE.y * sin(TAU * idle_t / GLOW_IDLE.z)


## Siła błysku finału 0..1.
func flash() -> float:
	if Settings.reduce_motion or t_in < 0.0 or t_out >= 0.0:
		return 0.0
	var d := t_in - ReelBonusTime.FLASH_T
	return 1.0 - d / ReelBonusTime.FLASH_S if d >= 0.0 and d < ReelBonusTime.FLASH_S else 0.0


# --- warstwy ---

## Pod ramą bonusową, nad zwykłymi bębnami (filtr liniowy).
func draw_low(ci: CanvasItem) -> void:
	if not entering() or Settings.reduce_motion:
		return
	var arch := &"reel_morph_luk_czaszka"
	var ts := t_in - ReelBonusTime.ARCH_T
	if ts >= 0.0:
		var tex := frames.frame(arch, ts) if ts < frames.length(arch) else \
			frames.frame(&"reel_morph_luk_czaszka_loop", ts - frames.length(arch), true)
		ReelBonusFrames.draw(ci, arch, tex, _pos(arch))
	var eyes := &"reel_morph_czaszka_oczy"
	for k in skull_pts.size():
		var te := t_in - ReelBonusTime.EYES_STEP_S * k
		if te < 0.0:
			continue
		var tex2 := frames.frame(eyes, te) if te < frames.length(eyes) else \
			frames.frame(&"reel_morph_czaszka_oczy_loop", te - frames.length(eyes), true)
		ReelBonusFrames.draw(ci, eyes, tex2, skull_pts[k])


## Pod ramą bonusową (×3 NEAREST): szczeliny żaru.
func draw_low_near(ci: CanvasItem) -> void:
	if not entering() or Settings.reduce_motion:
		return
	var cr := &"reel_morph_pekniecia"
	var ts := t_in - ReelBonusTime.CRACK_T
	if ts < 0.0:
		return
	var tex := frames.frame(cr, ts) if ts < frames.length(cr) else \
		frames.frame(&"reel_morph_pekniecia_loop", ts - frames.length(cr), true)
	ReelBonusFrames.draw(ci, cr, tex, Vector2.ZERO)


## Łatki na ramie bonusowej (w paśmie BonusClip) + spoczynek: medalion, błyski.
func draw_patches(ci: CanvasItem) -> void:
	if Settings.reduce_motion:
		return
	if t_in >= 0.0 and t_in < ReelBonusTime.MORPH_S + 0.5 and t_out < 0.0:
		for p: Array in PATCHES:
			var id: StringName = p[0]
			var ts := t_in - _start(id)
			var tex := frames.frame_n(id, 0) if ts < 0.0 else frames.frame(id, ts, false, true)
			ReelBonusFrames.draw(ci, id, tex, _pos(id))
		return
	if t_out >= 0.0:
		var n := int(t_out * 30.0)
		for p: Array in PATCHES:
			var id2: StringName = p[0]
			var k := maxi(0, int(p[1]) - int(p[2]) * maxi(0, n - int(p[3])))
			ReelBonusFrames.draw(ci, id2, frames.frame_n(id2, k), _pos(id2))
		return
	# spoczynek
	var med := &"reel_morph_idle_medalion"
	ReelBonusFrames.draw(ci, med, frames.frame(med, idle_t, true), _pos(med))
	var gl := &"reel_morph_idle_blysk"
	var gl_len := frames.length(gl)
	for i in GLINTS.size():
		var period := lerpf(GLINT_PERIOD.x, GLINT_PERIOD.y, _h(i, 1))
		var ph := fposmod(idle_t + _h(i, 2) * period, period)
		if ph < gl_len:
			ReelBonusFrames.draw(ci, gl, frames.frame(gl, ph), GLINTS[i])


## Nad panelem (filtr liniowy): żary do łuku, kapanie krwi w spoczynku.
func draw_top(ci: CanvasItem, resting: bool) -> void:
	if Settings.reduce_motion:
		return
	if entering():
		var ember := &"reel_morph_zar_lot"
		for k in ember_pts.size():
			var t0 := ReelBonusTime.EMBER_T0 + ReelBonusTime.EMBER_STEP_S * k
			var u := (t_in - t0) / ReelBonusTime.EMBER_FLY_S
			if u < 0.0 or u > 1.0:
				continue
			var a: Vector2 = ember_pts[k]
			var c := a + Vector2(float(EMBER_CTRL_DX[k % 3]), EMBER_CTRL_DY)
			var b: Vector2 = EYE_ARCH[k % 2]
			var tex := frames.frame(ember, t_in - t0, true)
			for g in range(ReelBonusTime.EMBER_TRAIL, -1, -1):
				var q := clampf(u * u - 0.07 * g, 0.0, 1.0)
				var pos := a.lerp(c, q).lerp(c.lerp(b, q), q)
				ReelBonusFrames.draw(ci, ember, tex, pos, 1.0 - 0.17 * g, false, Color(Color.WHITE, 1.0 - 0.2 * g))
	if resting:
		var dr := &"reel_morph_idle_kropla"
		var head := 8.0 / 15.0
		var tail := 6.0 / 15.0
		for j in DRIP_USE.size():
			var tip: Vector2 = DRIP_TIPS[int(DRIP_USE[j])]
			var ph := fposmod(idle_t - DRIP_PHASE * j, DRIP_PERIOD)
			if ph < head:
				ReelBonusFrames.draw(ci, dr, frames.frame(dr, ph), tip - Vector2(0, 2))
			elif ph < head + DRIP_FALL_S:
				var q := (ph - head) / DRIP_FALL_S
				var y := tip.y + 10.0 + (DRIP_FLOOR - tip.y - 10.0) * q * q
				ReelBonusFrames.draw(ci, dr, frames.frame_n(dr, 8), Vector2(tip.x, y))
			elif ph < head + DRIP_FALL_S + tail:
				var k2 := 9 + int((ph - head - DRIP_FALL_S) * 15.0)
				ReelBonusFrames.draw(ci, dr, frames.frame_n(dr, k2), Vector2(tip.x, DRIP_FLOOR + 2.0 - 20.0))


## Nad panelem (×3 NEAREST): kurtyna krwi i błysk finału.
func draw_top_near(ci: CanvasItem) -> void:
	if Settings.reduce_motion:
		return
	if t_out >= 0.0:
		var cw := &"reel_morph_kurtyna_wy"
		var ts := t_out - _start(cw)
		if ts >= 0.0:
			ReelBonusFrames.draw(ci, cw, frames.frame(cw, ts, false, true), Vector2.ZERO)
		return
	if not entering():
		return
	var cur := &"reel_morph_kurtyna_we"
	var tc := t_in - _start(cur)
	if tc >= 0.0:
		ReelBonusFrames.draw(ci, cur, frames.frame(cur, tc, false, true), Vector2.ZERO)
	var fin := &"reel_morph_final"
	var tf := t_in - _start(fin)
	if tf >= 0.0:
		ReelBonusFrames.draw(ci, fin, frames.frame(fin, tf, false, true), Vector2.ZERO)


## Scena na lewo od panelu (×3 NEAREST): łuna.
func draw_backdrop(ci: CanvasItem) -> void:
	var a := glow()
	if a <= 0.0:
		return
	var id := &"reel_morph_poswiata"
	ReelBonusFrames.draw(ci, id, UiAssets.texture(id), _pos(id), 1.0, false, Color(Color.WHITE, clampf(a, 0.0, 1.0)))


## Błysk (mieszanie addytywne): panel + pas sceny na lewo z kwadratowym zanikiem.
func draw_flash(ci: CanvasItem, panel_w: float) -> void:
	var f := flash()
	if f <= 0.0:
		return
	ci.draw_rect(Rect2(0, 0, panel_w, PANEL_H), Color(Pal.BONE, 0.30 * f))
	var steps := 8
	for i in steps:
		var x0 := -FLASH_FIELD_W * float(i + 1) / steps
		var k := pow(1.0 - float(i) / steps, 2.0)
		ci.draw_rect(Rect2(x0, 0, FLASH_FIELD_W / steps, PANEL_H), Color(Pal.BLOOD, 0.45 * f * k))
