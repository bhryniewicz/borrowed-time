# ReelModeSwap – wrota przejścia panel przygotowań ↔ panel bojowy (27.12.2026; wcześniej roleta na oknie bębnów).
# Dwa stalowe skrzydła zasłaniają cały prawy panel, pod nimi BattleSkin podmienia wygląd – dlatego działa tak samo dla
# każdego wariantu panelu. Czasy: `ui.reel_mode_swap` w data/balance.json (`enter` / `leave`, s od startu).
# * WEJŚCIE: skrzydła wjeżdżają z boków i zatrzaskują się na zębach (iskry, para) → koło zamka się obraca, ektoplazma
#   wlewa się do walców, potem do szkła zamka, cewki się ładują → skrzydła się rozchodzą, a między elektrodami ciągną
#   się łuki, aż pękną (cewki nowego panelu odpala wtedy BattleSkin).
# * POWRÓT (krótszy): zatrzask, koło w drugą stronę, szkło się opróżnia, rozejście bez łuków.
# Sama nic nie wie o grze: BattleSkin podaje czas, wygląd i to, czy tabliczka trybu ma wisieć (dziś nie wisi).
# Grafika: art/v3/three/przejscie_panelu/ (px panelu 519×1080). Wyższe okno: cokół skrzydeł powtarza się w dół.
class_name ReelModeSwap
extends Control

const PATH := "ui.reel_mode_swap.%s"
const DOORS: Array[StringName] = [&"battle_swap_door_l", &"battle_swap_door_r"]
const GEAR := &"battle_swap_gear"
const STEAM := &"reel_mode_swap_steam"
const BADGE_BATTLE := &"reel_mode_swap_badge_battle"
const BADGE_CALM := &"reel_mode_swap_badge_calm"
enum Cell { BASE, VOLT, GLOW, ECTO }  # klatki arkusza skrzydła

const PANEL := Vector2(519, 1080)
const AXIS := 259.5  # szew
const LOCK := Vector2(AXIS, 405)
const GEAR_R := 108.0
const GEAR_ARC := 24  # wierzchołki półkola
const AWAY := 292.0  # skrzydło całkiem za krawędzią panelu
const TILE := Vector2(960, 120)  # powtarzalny cokół: od y, wysokość
const REBOUND := Vector2(7, 0.09)  # odskok po zatrzaśnięciu: px, s
const TURN := Vector2(150, -100)  # obrót koła zamka: wejście, powrót (stopnie)
const TURN_OVER := 0.12  # koło przelatuje cel o tyle drogi
## Szkło: walce [połowa szerokości, środek od szwu, góra, dół] i kula zamka [promień].
const TUBE := Vector4(30, 96, 634, 850)
const GLASS_R := 56.0
const TUBES_DONE := 0.62  # część napełniania na walce, reszta na kulę
const MENISCUS := 3.0
## Pary elektrod [odległość od szwu, y]; ostatnie dwie – krawędzie zamka.
const RODS: Array[Vector2] = [Vector2(8, 134), Vector2(8, 906), Vector2(2, 300), Vector2(2, 512)]
const ARC_FPS := 18.0
const ARC_STEP := 13.0  # px na odcinek łuku
const ARC_AMP := 0.12  # wychylenie jako część długości
const ARC_AMP_MAX := 26.0
const ARC_FAT: Array[Vector2] = [Vector2(20, 0.1), Vector2(11, 0.22), Vector2(6, 0.85)]  # [grubość, krycie] poświaty
const SPARKS := 22
const SPARK_S := 0.26
const STEAM_FPS := 11.0

var _t := -1.0
var _enter := true
var _battle := false
var _badge := false
var _time := {}


func _init() -> void:
	name = "ModeSwap"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	clip_contents = true
	size = PANEL


static func enabled() -> bool:
	return bool(DB.balance.get_value(PATH % "on", false))


## Chwila przemiany (s): shut – zatrzask, swap – podmiana wyglądu, open – skrzydła ruszają, free – wajcha wolna, end.
static func at(enter: bool, what: String) -> float:
	return float(DB.balance.get_value(PATH % ("enter." if enter else "leave.") + what, 0.0))


## Przenikanie przy „Ogranicz ruch” (s).
static func fade_s() -> float:
	return float(DB.balance.get_value(PATH % "fade_s", 0.0))


## `t` – s od początku przemiany (−1 – nie trwa), `enter` – kierunek, `battle` – wygląd, `badge` – czy tabliczka wisi.
func pose(t: float, enter: bool, battle: bool, badge: bool) -> void:
	if t == _t and battle == _battle and badge == _badge:
		return
	if t >= 0.0 and (_t < 0.0 or enter != _enter):
		_time = DB.balance.get_value(PATH % ("enter" if enter else "leave"), {})
	_t = t
	_enter = enter
	_battle = battle
	_badge = badge
	size = Vector2(PANEL.x, maxf(PANEL.y, (get_parent() as Control).size.y))
	queue_redraw()


## Odsunięcie skrzydeł od szwu (px): 0 – zamknięte, AWAY – poza panelem.
func gap() -> float:
	if _t < 0.0 or _t >= _s("end"):
		return AWAY
	if _t < _s("shut"):
		var u := _t / _s("shut")
		return AWAY * (1.0 - u * u)
	if _t < _s("open"):
		var r := (_t - _s("shut")) / REBOUND.y
		return REBOUND.x * sin(PI * r) if r < 1.0 else 0.0
	var o := inverse_lerp(_s("open"), _s("end"), _t)
	return AWAY * o * o * (3.0 - 2.0 * o)


## Napełnienie szkła 0…1.
func charge() -> float:
	var u := _hold_part()
	return u if _enter else 1.0 - u


func battle_badge() -> bool:
	return _battle


func badge_shown() -> bool:
	return _badge


func badge_text() -> String:
	return tr("UI_REEL_MODE_BATTLE" if _battle else "UI_REEL_MODE_CALM")


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()


func _s(what: String) -> float:
	return float(_time.get(what, 0.0))


## Droga przez czas zamknięcia 0…1.
func _hold_part() -> float:
	return clampf(inverse_lerp(_s("shut"), _s("open"), _t), 0.0, 1.0)


# --- rysowanie -------------------------------------------------------------------------------------------------

func _draw() -> void:
	if _badge:
		_draw_badge()
	if _t < 0.0 or gap() >= AWAY:
		return
	var g := roundf(gap())
	for i in 2:
		_draw_door(i, g if i == 1 else -g)
	for i in 2:
		_draw_gear(i, g if i == 1 else -g)
	if _enter and _t >= _s("shut"):
		_draw_arcs(g)
	var since := _t - _s("shut")
	if since >= 0.0:
		_draw_sparks(since)
		_strip(STEAM, int(since * STEAM_FPS))


func _draw_door(i: int, dx: float) -> void:
	var cell := _v2(UiAssets.entry(DOORS[i])["cell_size"])
	var x := dx if i == 0 else PANEL.x - cell.x + dx
	var full := Rect2(Vector2.ZERO, cell)
	_part(i, Cell.BASE, full, x)
	var y := cell.y
	while y < size.y:  # wyższe okno
		var src := Rect2(0, TILE.x, cell.x, TILE.y)
		_part(i, Cell.BASE, src, x, Color.WHITE, y - TILE.x)
		y += TILE.y
	var u := charge()
	_part(i, Cell.GLOW, full, x, Color(Color.WHITE, u))
	var tube := clampf(u / TUBES_DONE, 0.0, 1.0)
	var ball := clampf((u - TUBES_DONE) / (1.0 - TUBES_DONE), 0.0, 1.0)
	var side := -1.0 if i == 0 else 1.0
	_pour(i, x, TUBE.z, TUBE.w, tube, AXIS + side * TUBE.y + dx, TUBE.x, 0.0)
	_pour(i, x, LOCK.y - GLASS_R, LOCK.y + GLASS_R, ball, LOCK.x + dx, GLASS_R, side)
	_part(i, Cell.VOLT, full, x, Color(Color.WHITE, _volt()))


## Ciecz w jednym szkle do poziomu `u`; `half` ≠ 0 – połówka kuli po tej stronie szwu.
func _pour(i: int, x: float, top: float, bottom: float, u: float, mid: float, r: float, half: float) -> void:
	if u <= 0.0:
		return
	var y := roundf(lerpf(bottom, top, u))
	var w := float((UiAssets.entry(DOORS[i])["cell_size"] as Array)[0])
	_part(i, Cell.ECTO, Rect2(0, y, w, bottom - y), x)
	if u >= 1.0:
		return
	var from := mid - r
	var to := mid + r
	if half != 0.0:
		var c := sqrt(maxf(0.0, r * r - (y - LOCK.y) * (y - LOCK.y)))
		from = mid if half > 0.0 else mid - c
		to = mid + c if half > 0.0 else mid
	draw_rect(Rect2(from, y, to - from, MENISCUS), Pal.GRACE.lerp(Pal.BONE, 0.6))


## Światło cewek: narasta z ładunkiem i drży; po rozejściu i w powrocie gaśnie.
func _volt() -> float:
	var flick := 0.8 + 0.2 * signf(sin(_t * 71.0) + sin(_t * 43.0))
	if _enter:
		return smoothstep(0.25, 1.0, _hold_part()) * flick
	return 0.6 * (1.0 - _hold_part()) * flick * float(_t >= _s("shut"))


func _part(i: int, cell: Cell, src: Rect2, x: float, tint := Color.WHITE, dy := 0.0) -> void:
	if tint.a <= 0.0 or src.size.y <= 0.0:
		return
	var w := float((UiAssets.entry(DOORS[i])["cell_size"] as Array)[0])
	var to := Rect2(src.position + Vector2(x, dy), src.size)
	draw_texture_rect_region(UiAssets.texture(DOORS[i]), to, Rect2(src.position + Vector2(w * cell, 0), src.size), tint)


## Połowa koła zamka: obrócona tekstura wycięta półkolem, więc rozjeżdża się ze skrzydłem pod każdym kątem.
func _draw_gear(i: int, dx: float) -> void:
	var u := _hold_part()
	var turn := deg_to_rad(TURN.x if _enter else TURN.y) * (smoothstep(0.0, 1.0, u) + sin(PI * u) * u * TURN_OVER)
	var tex := UiAssets.texture(GEAR)
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var side := -1.0 if i == 0 else 1.0
	for k in GEAR_ARC + 1:
		var v := Vector2.from_angle(-PI * 0.5 + side * PI * k / GEAR_ARC) * GEAR_R
		pts.append(LOCK + v + Vector2(dx, 0))
		uvs.append(Vector2.ONE * 0.5 + v.rotated(-turn) / tex.get_size())
	draw_colored_polygon(pts, Color.WHITE, uvs, tex)


## Łuki między elektrodami skrzydeł: im szersza szczelina, tym słabsze; pękają przed końcem.
func _draw_arcs(g: float) -> void:
	var out := clampf(inverse_lerp(_s("open"), _s("snap"), _t), 0.0, 1.0)
	if out >= 1.0 or _hold_part() < 0.5:
		return
	var beat := int(_t * ARC_FPS)
	for k in RODS.size():
		if _h(beat, k) < out * 0.6 or (g < 1.0 and k > 1):
			continue
		var rod := RODS[k]
		_bolt(Vector2(AXIS - rod.x - g, rod.y), Vector2(AXIS + rod.x + g, rod.y), beat * 7 + k, 1.0 - out * 0.5)


func _bolt(a: Vector2, b: Vector2, key: int, power: float) -> void:
	var n := maxi(3, int(a.distance_to(b) / ARC_STEP))
	var amp := minf(a.distance_to(b) * ARC_AMP + 3.0, ARC_AMP_MAX)
	var pts := PackedVector2Array([a])
	var drift := 0.0
	for i in range(1, n):
		drift = drift * 0.55 + (_h(key, i) - 0.5) * amp * 1.7
		pts.append(a.lerp(b, float(i) / n) + Vector2(0, drift))
	pts.append(b)
	for fat in ARC_FAT:
		draw_polyline(pts, Color(Pal.VOLT, fat.y * power), fat.x)
	draw_polyline(pts, Color(Pal.VOLT.lerp(Pal.BONE, 0.8), power), 2.5)
	for i in range(2, n - 1):  # odnogi
		if _h(key, i + 50) < 0.16:
			var way := Vector2.from_angle((_h(key, i + 90) - 0.5) * PI) * (14.0 + 26.0 * _h(key, i + 70))
			var fork := PackedVector2Array([pts[i], pts[i] + way * 0.5 + Vector2(0, 5), pts[i] + way])
			draw_polyline(fork, Color(Pal.VOLT, 0.3 * power), 6.0)
			draw_polyline(fork, Color(Pal.VOLT.lerp(Pal.BONE, 0.5), power), 1.5)


## Iskry z zębów po zatrzaśnięciu.
func _draw_sparks(since: float) -> void:
	var u := since / SPARK_S
	if u >= 1.0:
		return
	for i in SPARKS:
		var way := Vector2.from_angle(TAU * _h(i, 1)) * lerpf(60.0, 190.0, _h(i, 2))
		var from := Vector2(AXIS, size.y * (i + _h(i, 3)) / SPARKS)
		var p := from + way * u + Vector2(0, 90.0 * u * u)
		var hue := Pal.BONE if u < 0.35 else Pal.GOLD
		draw_line(p, p - (way + Vector2(0, 180.0 * u)) * 0.07, Color(hue, 1.0 - u * u), 2.0)


func _draw_badge() -> void:
	var id := BADGE_BATTLE if _battle else BADGE_CALM
	var e := UiAssets.entry(id)
	var to := _v2(e["at"])
	draw_texture(UiAssets.texture(id), to)
	PhaseBossBar.say(self, get_theme_font(&"font", &"LabelLabel"), get_theme_font_size(&"font_size", &"LabelLabel"),
		badge_text().to_upper(), to + _v2(e["text"]), Pal.BONE if _battle else Pal.BONE_SHADE)


func _strip(id: StringName, f: int) -> void:
	var e := UiAssets.entry(id)
	if f < 0 or f >= int(e["frames"]):
		return
	var cell := _v2(e["cell_size"])
	draw_texture_rect_region(UiAssets.texture(id), Rect2(_v2(e["at"]), cell), Rect2(Vector2(cell.x * f, 0), cell))


## Rozrzut tylko dla obrazu (bez strumieni Rng).
static func _h(a: int, b: int) -> float:
	var h := ((a + 11) * 73856093) ^ ((b + 5) * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return float(posmod(h, 10007)) / 10007.0


static func _v2(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))
