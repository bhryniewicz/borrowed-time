# RouteGate – następny przystanek na pasku trasy (dziecko RouteBar), gdy da się iść dalej (klik w pasek,
# go_next.gd): pełne światło, pulsująca ramka z poświatą w kolorze rodzaju przystanku (`tint`), kursor ręki,
# pod kursorem albo fokusem większy. Ramka leży na kamiennej ramce okienka, a poświata nie wychodzi poza listwę paska;
# dopiero pod kursorem wychodzą na zewnątrz (`_grow`).
# Klik i Enter tylko zgłaszają `pressed` – akcję wykonuje ekran, na którym wisi
# pasek. „Ogranicz ruch”: ramka świeci bez pulsowania. Pozostałe przystanki nie reagują.
extends Control

signal pressed

const GoNext := preload("res://scripts/ui/route/go_next.gd")
const POLL_S := 0.2
const PULSE_S := 1.3
const WINDOW := Rect2(11, 48, -22, 92)  # px pliku: okienko w klocku (szerokość = klocek + size.x)
const CUT := 15.0  # ścięte rogi okienka
const FRAME := 3.0  # px ekranu
const FRAME_IN := 4.0  # o tyle ramka bez kursora cofa się w głąb, na kamienną ramkę
const HALO := 7  # pierścienie poświaty
const HALO_STEP := Vector2(1.6, 2.5)  # bez kursora, pod kursorem
const HALO_A := Vector2(0.18, 0.5)  # najsłabiej, najmocniej
const FRAME_LOW := 0.35  # o tyle ramka przygasa w pulsie
const HOVER_K := 1.18
const HOVER_S := 0.09
## Rodzaj przystanku → kolor ramki; oferta – kolor firmy (FIRMS).
const TINTS := {"battle": Pal.ALARM, "mini_boss": Pal.BLOOD, "boss": Pal.BLOOD, "shop": Pal.GOLD, "choice": Pal.BONE,
	"mystery": Pal.GOLD, "event": Pal.BONE_SHADE, "crystal": VIOLET, "gift": Pal.GRACE, "wager": Pal.GOLD,
	"regroup": Pal.STEEL}
## Poświata w innym kolorze niż ramka: Zakład ma złotą ramkę w czerwonej łunie (samo złoto to Sklep, czerwień – walka).
const HALOS := {"wager": Pal.BLOOD}
## Znak dobrego eventu (Dar, Mentor): złota podkowa zamiast paczki (autor 30.12.2026: „zmień z prezentu na coś innego”);
## dalsze to warianty zapasowe, na końcu dawne znaki Daru.
const GOOD_LOOKS: Array[String] = ["good_horseshoe", "good_clover", "good_halo", "gift_parcel", "gift_palm",
	"gift_flame"]
## Znak złego eventu: łeb czarnego kota – pech obok szczęśliwej podkowy, ta sama prosta bryła bez czerwieni i krwi
## (autor 31.12.2026: dawne „odstają od reszty ikonek”); dalsze zapasowe.
## Złe są tylko pod „?”, więc znak widać po odkryciu.
const BAD_LOOKS: Array[String] = ["bad_cat", "bad_raven", "bad_horseshoe", "bad_candle", "bad_eye", "bad_hourglass",
	"bad_gear", "bad_claw", "bad_warning", "bad_skull", "bad_seal"]
## Znak Zakładu: automat trzybębnowy (autor 31.12.2026); zapas – przechylona moneta z rogami.
const WAGER_LOOKS: Array[String] = ["wager", "wager_coin"]
## Znaki bossów (autor 01.01.2027: „dodaj więcej ikon bossów, są średnie”). Zestawy: ten sam przyrostek na trzech
## listach – `_beast` bestie (łapa → byk → paszcza, wpięty), `_skull` czaszki, `_helm` hełmy, `_shade` cienie;
## bez przyrostka dawne znaki. `floor_boss` to mini-boss, który kończy piętro.
const MINI_BOSS_LOOKS: Array[String] = ["mini_boss_beast", "mini_boss_skull", "mini_boss_helm", "mini_boss_shade",
	"mini_boss"]
const FLOOR_BOSS_LOOKS: Array[String] = ["floor_boss_beast", "floor_boss_skull", "floor_boss_helm",
	"floor_boss_shade", "floor_boss"]
const BOSS_LOOKS: Array[String] = ["boss_beast", "boss_skull", "boss_helm", "boss_shade", "boss"]
const MINI_BOSS := "mini_boss"
const FLOOR_BOSS := "floor_boss"
const BOSS := "boss"
const GOOD := "gift"
const WAGER := "wager"
const BAD := preload("res://scripts/systems/floor_route.gd").BAD
const FIRMS := {"nimbus": Pal.VOLT, "sulphur": Pal.VOID_DEEP}
## Firma z czarną ramką w stalowym rancie (autor 30.12.2026: „świecąca, ale czarna, metaliczne końce”).
const METAL_FIRM := "sulphur"
const METAL_BAND := 5.0  # czarna część ramki, px ekranu
const METAL_RIM := 1.2  # stalowa linia po obu stronach czerni
const METAL_CAP := 2.0  # okucia na ściętych rogach
const METAL_CAP_ARM := 0.25  # o tyle długości ścięcia okucie zachodzi na proste krawędzie
const METAL_GLINT := 1.0  # biały błysk na górnych okuciach
const METAL_IN := 1.2  # o tyle ramka leży głębiej niż zwykła (jest grubsza)
const METAL_DARK := 4  # tyle pierścieni poświaty przy ramce jest czarnych, dalsze są stalowe
const METAL_DARK_A := 0.85
## Sam znak bossa z konturem (`route_<znak>_over`): wychodzi poza okienko, więc leży na ramce i rośnie z nią.
const OVER := "route_%s_over"
const LOOK_GOLD := "gold"
const LOOK_VIOLET := "violet"
const VIOLET := Color("a462d2")  # zastępczy, decyzja autora; do palety po akceptacji (fiolet ametystu z Alembiku)

## Wygląd pokoju „?” na pasku – znak (RouteBar.node_id) i ramka: fiolet (autor 30.12.2026);
## LOOK_GOLD to stary wariant.
static var mystery_look := LOOK_VIOLET
## Wpięte znaki, każdy ze swojej listy `*_LOOKS`.
static var good_look := GOOD_LOOKS[0]
static var bad_look := BAD_LOOKS[0]
static var wager_look := WAGER_LOOKS[0]
static var mini_boss_look := MINI_BOSS_LOOKS[0]
static var floor_boss_look := FLOOR_BOSS_LOOKS[0]
static var boss_look := BOSS_LOOKS[0]

## Ekran już wychodzi: przystanek nie reaguje.
var locked := false

var _node := {}
var _tex: Texture2D
var _over: Texture2D
var _k := 1.0  # px ekranu na px pliku
var _open := false
var _seen := ""
var _poll := 0.0
var _t := 0.0
var _hover := false
var _grow := 0.0  # 0 – zwykły, 1 – najechany


func _init() -> void:
	name = "Gate"
	visible = false
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func() -> void:
		_hover = true
		AudioHub.play("ui_hover"))
	mouse_exited.connect(func() -> void: _hover = false)


static func tint(n: Dictionary) -> Color:
	if n["kind"] == "mystery" and mystery_look == LOOK_VIOLET:
		return VIOLET
	return FIRMS.get(_firm(n), TINTS["event"]) if n["kind"] == "event" else TINTS.get(n["kind"], Pal.BONE)


static func halo(n: Dictionary) -> Color:
	return HALOS.get(n["kind"], tint(n))


## Rodzaj przystanku → rysunek na pasku (`route_<znak>_<stan>`): zwykle ta sama nazwa, dobry i zły event,
## Zakład oraz bossowie – wpięty znak.
static func sign_of(kind: String) -> String:
	match kind:
		GOOD:
			return good_look
		WAGER:
			return wager_look
		MINI_BOSS:
			return mini_boss_look
		FLOOR_BOSS:
			return floor_boss_look
		BOSS:
			return boss_look
	return bad_look if kind in BAD else kind


## Pokój „?”, w którym gracz już jest albo był, zdradza dobry lub zły event; wszystko inne (Dział umów, Paser, Zakład,
## walka, Sklep) zostaje „?”.
static func revealed(n: Dictionary) -> bool:
	var inside := str(n.get("inside", ""))
	return n["state"] in ["done", "current"] and (inside == GOOD or inside in BAD)


## Znak bossa na ramkę; null – przystanek mieści się w okienku.
static func over_of(n: Dictionary, last := false) -> Texture2D:
	var kind := str(n["kind"])
	var id := StringName(OVER % sign_of(FLOOR_BOSS if last and kind == MINI_BOSS else kind))
	return UiAssets.texture(id) if UiAssets.has(id) else null


static func is_metal(n: Dictionary) -> bool:
	return n.get("kind", "") == "event" and _firm(n) == METAL_FIRM


static func _firm(n: Dictionary) -> String:
	var door := str(n.get("door", ""))
	return door if door != "" else str(n.get("firm", ""))


## Co klatkę z RouteBar: węzeł „następny” ({} – nie ma), jego miejsce, obraz, skala pliku i znak na ramkę.
func sync(n: Dictionary, at: Rect2, tex: Texture2D, k: float, delta: float, over: Texture2D = null) -> void:
	_poll -= delta
	var now := "%s|%s" % [n.get("index", -1), GoNext.action()]
	if now != _seen or _poll <= 0.0:
		_seen = now
		_poll = POLL_S
		_open = not n.is_empty() and GoNext.allowed()
	visible = _open and not locked
	if not visible:
		_hover = false
		_grow = 0.0
		return
	_node = n
	_tex = tex
	_over = over
	_k = k
	position = at.position
	size = at.size
	_t += delta
	var goal := 1.0 if hot() else 0.0
	_grow = goal if Settings.reduce_motion else move_toward(_grow, goal, delta / HOVER_S)
	queue_redraw()


func hot() -> bool:
	return _hover or has_focus()


## Siła ramki 0…1.
func glow() -> float:
	if Settings.reduce_motion or hot():
		return 1.0
	return 0.5 - 0.5 * cos(_t / PULSE_S * TAU)


func _gui_input(e: InputEvent) -> void:
	var b := e as InputEventMouseButton
	var click := b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT
	if visible and (click or e.is_action_pressed(&"ui_accept")):
		accept_event()
		AudioHub.play("stone_press")
		pressed.emit()


func _draw() -> void:
	if _tex == null:
		return
	var win := Rect2(WINDOW.position, Vector2(_tex.get_width() + WINDOW.size.x, WINDOW.size.y))
	var mid := win.get_center() * _k
	draw_set_transform(mid * (1.0 - lerpf(1.0, HOVER_K, _grow)), 0.0, Vector2.ONE * lerpf(1.0, HOVER_K, _grow))
	var col := tint(_node)
	var box := Rect2(win.position * _k, win.size * _k)
	var a := lerpf(HALO_A.x, HALO_A.y, glow())
	var step := lerpf(HALO_STEP.x, HALO_STEP.y, _grow)
	var ring := box.grow(FRAME * 0.5 - FRAME_IN * (1.0 - _grow))
	if is_metal(_node):
		_metal(box, ring, a, step)
		return
	var aura := halo(_node)
	for i in range(HALO, 0, -1):
		var fade := 1.0 - float(i - 1) / HALO
		_ring(ring.grow(FRAME * 0.5 + i * step), Color(aura, a * fade * fade), step + 1.0)
	_piece(_cut(box, CUT * _k))
	_ring(ring, Pal.VOID, FRAME + 3.0)
	_ring(ring, col.darkened(FRAME_LOW * (1.0 - glow())), FRAME)
	if _over != null:
		draw_texture_rect(_over, Rect2(Vector2.ZERO, _over.get_size() * _k), false)


## Czarna ramka: chłodna stalowa poświata, w niej czarna, a na niej czerń między dwoma stalowymi rantami
## i jaśniejsze okucia na rogach (na górnych błysk – światło z góry).
func _metal(box: Rect2, frame: Rect2, a: float, step: float) -> void:
	var ring := frame.grow(-METAL_IN)
	var edge := ring.grow(METAL_BAND * 0.5)
	for i in range(HALO, 0, -1):
		var fade := 1.0 - float(i - 1) / HALO
		_ring(edge.grow(i * step), Color(Pal.STEEL_DARK, a * fade), step + 1.0)
	for i in range(METAL_DARK, 0, -1):
		var fade := 1.0 - float(i - 1) / METAL_DARK
		_ring(edge.grow(i * step * 0.8), Color(Pal.VOID_DEEP, METAL_DARK_A * fade), step + 1.0)
	_piece(_cut(box, CUT * _k))
	_ring(ring, Pal.VOID_DEEP, METAL_BAND + METAL_RIM * 2.0)
	_ring(ring.grow(-METAL_BAND * 0.5), Pal.STEEL_DARK, METAL_RIM)
	_ring(edge, Pal.STEEL_DARK.lerp(Pal.STEEL, glow()), METAL_RIM)
	var p := _cut(edge, _corner(edge))
	var dim := FRAME_LOW * (1.0 - glow())
	for c: int in [7, 1, 3, 5]:
		var from := p[c]
		var to := p[(c + 1) % 8]
		var arm := from.distance_to(to) * METAL_CAP_ARM
		var before := from + from.direction_to(p[(c + 7) % 8]) * arm
		var after := to + to.direction_to(p[(c + 2) % 8]) * arm
		draw_polyline([before, from, to, after], Pal.STEEL.darkened(dim), METAL_CAP, true)
		if c in [7, 1]:
			draw_line(from, to, Pal.BONE.darkened(dim), METAL_GLINT, true)


## Wycinek rysunku przystanku w pełnym świetle; `pts` – px paska.
func _piece(pts: PackedVector2Array) -> void:
	var uv := PackedVector2Array()
	for p in pts:
		uv.append(p / _k / _tex.get_size())
	draw_colored_polygon(pts, Color.WHITE, uv, _tex)


func _ring(r: Rect2, col: Color, w: float) -> void:
	var pts := _cut(r, _corner(r))
	var seam := (pts[0] + pts[1]) * 0.5  # łączenie w środku krawędzi, nie na rogu
	pts.append(pts[0])
	pts[0] = seam
	pts.append(seam)
	draw_polyline(pts, col, w, true)


## Ścięcie rogu pierścienia `r` (rośnie z pierścieniem).
func _corner(r: Rect2) -> float:
	return CUT * _k + (r.size.y - WINDOW.size.y * _k) * 0.3


static func _cut(r: Rect2, c: float) -> PackedVector2Array:
	var e := r.end
	var p := r.position
	return PackedVector2Array([Vector2(p.x + c, p.y), Vector2(e.x - c, p.y), Vector2(e.x, p.y + c),
		Vector2(e.x, e.y - c), Vector2(e.x - c, e.y), Vector2(p.x + c, e.y), Vector2(p.x, e.y - c),
		Vector2(p.x, p.y + c)])
