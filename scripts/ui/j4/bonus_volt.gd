# Skórka elektryczna automatu w bonusie (autor 26.12.2026: „maszyna w bonusie w naszym stylu, elektryczna, z fajną
# przemianą”) – obudowa „kondensator” (three.js poza grą: art/v3/three/roj_25_12/bonus_volt_c). Przełącznik
# `reels.bonus_skin` ("volt" / "old" – dawny krwawy ołtarz) i czasy `reels.bonus_volt` w data/balance.json.
# Przemiana: czoło łuku schodzi z góry na dół, nad nim montują się i ładują kondensatory; powrót – ta sama taśma od
# końca (łuk idzie w górę, za nim wraca zwykły automat). Rama, bęben, mur, wajcha i kaptur trzymają się `band()`.
# Spoczynek: łuk w szklanej bańce i w ośmiu bankach. Tylko obraz – stany i dźwięki prowadzi ReelBonus.
extends RefCounted

const FRAME_IDS := [&"bonus_volt_top", &"bonus_volt_fill", &"bonus_volt_bottom"]
const WALL := &"bonus_volt_wall"
const LEVER_ROD := &"bonus_volt_lever"
const LEVER_KNOB := &"bonus_volt_lever_knob"
const KNOB_GLOW := &"bonus_volt_knob_glow"
const MORPH := &"bonus_volt_morph"
const MORPH_FX := &"bonus_volt_morph_fx"
const IDLE := &"bonus_volt_idle"
const JAR := &"bonus_volt_jar"
const IDS_MORPH := [MORPH, MORPH_FX]
const IDS_KEEP := [IDLE, JAR, KNOB_GLOW]
## dźwięki [id, początek pliku (s), głośność dB]: stycznik i narastające buczenie, potem wyładowanie na końcu przemiany
const SND_CHARGE := ["trap_tesla_repair", 0.0, 0.0]
const SND_BLAST := ["reel_battle_overload", 0.30, 0.0]
const SND_BLAST_PEAK_S := 0.18  # szczyt wyładowania po starcie od 0,30 s pliku
const SND_BACK := ["trap_tesla_break", 0.0, -2.0]
const PANEL_H := 1080.0
const TOP_H := 956.0  # wyższy ekran: cokół zjeżdża niżej, więc taśma kończy się na górnej części ramy
const FRONT_REACH := 85.0  # iskry czoła łuku nad jego linią (px) …
const FRONT_BELOW := 130.0  # … i pod nią
const GLOW := Vector3(0.55, 0.12, 1.9)  # łuna na polu gry: średnia, amplituda, okres (s)
const SHAKE_IN := Vector2(3.0, 0.25)  # [px, s] zapłon
const SHAKE_HIT := Vector2(4.0, 0.22)  # czoło łuku uderza w cokół

var frames: ReelBonusFrames


static func enabled() -> bool:
	return str(DB.balance.get_value("reels.bonus_skin", "volt")) == "volt"


static func in_s() -> float:
	return maxf(0.05, float(DB.balance.get_value("reels.bonus_volt.morph_in_s", 1.2)))


static func out_s() -> float:
	return maxf(0.05, float(DB.balance.get_value("reels.bonus_volt.morph_out_s", 1.0)))


## Miejsce na taśmie przemiany [0, liczba klatek] – ułamek = droga do następnej klatki; −1 – poza przemianą.
func _pos(t_in: float, t_out: float) -> float:
	var n := float(UiAssets.entry(MORPH).get("frames", 1))
	if t_out >= 0.0:
		return n * (1.0 - clampf(t_out / out_s(), 0.0, 1.0))
	if t_in >= 0.0 and t_in < in_s():
		return n * t_in / in_s()
	return -1.0


## Klatka taśmy przemiany; −1 – poza przemianą.
func index(t_in: float, t_out: float) -> int:
	var p := _pos(t_in, t_out)
	return -1 if p < 0.0 else mini(int(p), int(UiAssets.entry(MORPH).get("frames", 1)) - 1)


## Wysokość czoła łuku na klatce taśmy (px panelu).
static func _front(i: int) -> float:
	var ry: Array = UiAssets.entry(MORPH).get("reveal_y", [])
	return PANEL_H if ry.is_empty() else float(ry[clampi(i, 0, ry.size() - 1)])


## Pasmo nowej obudowy (px panelu): zawsze od góry do czoła łuku. Między klatkami taśmy (ok. 13/s, do 95 px skoku)
## czoło jedzie płynnie w tempie ekranu.
func band(t_in: float, t_out: float) -> Vector2:
	var i := index(t_in, t_out)
	if i < 0:
		return Vector2(0, PANEL_H)
	return Vector2(0, roundf(lerpf(_front(i), _front(i + 1), minf(_pos(t_in, t_out) - i, 1.0))))


func glow(t_in: float, t_out: float, idle_t: float) -> float:
	if t_out >= 0.0:
		return GLOW.x * (1.0 - clampf(t_out / out_s(), 0.0, 1.0))
	if t_in >= 0.0 and t_in < in_s():
		return GLOW.x * smoothstep(0.0, 1.0, t_in / in_s())
	return GLOW.x + GLOW.y * sin(TAU * idle_t / GLOW.z)


func shake(t_in: float, t_out: float) -> Vector2:
	if t_out >= 0.0 or t_in < 0.0 or t_in >= in_s():
		return Vector2.ZERO
	var a := SHAKE_IN.x * maxf(0.0, 1.0 - t_in / SHAKE_IN.y)
	var hit := t_in - (in_s() - SHAKE_HIT.y)
	if hit >= 0.0:
		a = SHAKE_HIT.x * (1.0 - hit / SHAKE_HIT.y)
	return Vector2(roundf(a * 0.45 * sin(TAU * 31.0 * t_in)), roundf(a * sin(TAU * 23.0 * t_in + 1.0)))


## Na nowej obudowie, w jej paśmie: montaż (przemiana) albo łuki w bańce i bankach (spoczynek).
func draw_frame(ci: CanvasItem, t_in: float, t_out: float, idle_t: float, panel_h: float) -> void:
	var i := index(t_in, t_out)
	if i >= 0:
		# następna klatka: jej własny łuk leży niżej niż pasmo, więc nad jadącym czołem widać samą obudowę
		var tex := frames.frame_n(MORPH, mini(i + 1, int(UiAssets.entry(MORPH).get("frames", 1)) - 1))
		if tex != null:
			var h := PANEL_H if panel_h <= PANEL_H else TOP_H
			var r := Rect2(0, 0, tex.get_width(), h)
			ci.draw_texture_rect_region(tex, r, r)
		return
	ReelBonusFrames.draw(ci, IDLE, frames.frame(IDLE, idle_t, true), _pt(_place(IDLE)))
	var e := UiAssets.entry(JAR)
	var pts: Array = e.get("points", [])
	var ph: Array = e.get("phases", [])
	for k in pts.size():
		var off := float(ph[k]) / float(e.get("fps", 10)) if k < ph.size() else 0.0
		ReelBonusFrames.draw(ci, JAR, frames.frame(JAR, idle_t + off, true), _pt(pts[k]))


## Nad całym panelem: czoło łuku – zakrywa granicę starej i nowej obudowy.
func draw_top(ci: CanvasItem, t_in: float, t_out: float) -> void:
	var i := index(t_in, t_out)
	if i < 0:
		return
	var y := _front(i)
	var dy := band(t_in, t_out).y - y
	var tex := frames.frame_n(MORPH_FX, i)
	if dy <= 0.0 or tex == null:
		ReelBonusFrames.draw(ci, MORPH_FX, tex, Vector2.ZERO)
		return
	# w drodze do następnej klatki jedzie sam pas czoła; iskry banków są na obudowie (MORPH)
	var top := maxf(0.0, y - FRONT_REACH)
	var r := Rect2(0, top, tex.get_width(), minf(PANEL_H, y + FRONT_BELOW) - top)
	ci.draw_texture_rect_region(tex, Rect2(r.position + Vector2(0, dy), r.size), r)


static func _place(id: StringName) -> Array:
	return (UiAssets.entry(id).get("place", {}) as Dictionary).get("pos", [0, 0])


static func _pt(p: Array) -> Vector2:
	return Vector2(float(p[0]), float(p[1]))
