# RouteGate – następny przystanek na pasku trasy (dziecko RouteBar), gdy da się iść dalej i przejściem jest klik
# w pasek (go_next.gd): pełne światło, pulsująca ramka z poświatą w kolorze rodzaju przystanku (`tint`), kursor ręki,
# pod kursorem albo fokusem większy. Klik i Enter tylko zgłaszają `pressed` – akcję wykonuje ekran, na którym wisi
# pasek. „Ogranicz ruch”: ramka świeci bez pulsowania. Pozostałe przystanki nie reagują.
extends Control

signal pressed

const GoNext := preload("res://scripts/ui/route/go_next.gd")
const POLL_S := 0.2
const PULSE_S := 1.3
const WINDOW := Rect2(11, 48, -22, 92)  # px pliku: okienko w klocku (szerokość = klocek + size.x)
const CUT := 15.0  # ścięte rogi okienka
const FRAME := 3.0  # px ekranu
const HALO := 7  # pierścienie poświaty
const HALO_STEP := 2.5
const HALO_A := Vector2(0.18, 0.5)  # najsłabiej, najmocniej
const FRAME_LOW := 0.35  # o tyle ramka przygasa w pulsie
const HOVER_K := 1.18
const HOVER_S := 0.09
## Rodzaj przystanku → kolor ramki; oferta – kolor firmy (FIRMS).
const TINTS := {"battle": Pal.ALARM, "mini_boss": Pal.BLOOD, "boss": Pal.BLOOD, "shop": Pal.GOLD, "choice": Pal.BONE,
	"mystery": Pal.GOLD, "event": Pal.BONE_SHADE}
const FIRMS := {"nimbus": Pal.VOLT, "sulphur": Pal.GRACE}
const LOOK_GOLD := "gold"
const LOOK_VIOLET := "violet"
const VIOLET := Color("a462d2")  # zastępczy, decyzja autora; do palety po akceptacji (fiolet ametystu z Alembiku)

## Wygląd pokoju „?” na pasku – znak (RouteBar.node_id) i ramka: LOOK_GOLD albo LOOK_VIOLET.
static var mystery_look := LOOK_GOLD

## Ekran już wychodzi: przystanek nie reaguje.
var locked := false

var _node := {}
var _tex: Texture2D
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
	var firm := str(n.get("door", ""))
	firm = firm if firm != "" else str(n.get("firm", ""))
	return FIRMS.get(firm, TINTS["event"]) if n["kind"] == "event" else TINTS.get(n["kind"], Pal.BONE)


## Co klatkę z RouteBar: węzeł „następny” ({} – nie ma), jego miejsce, obraz i skala pliku.
func sync(n: Dictionary, at: Rect2, tex: Texture2D, k: float, delta: float) -> void:
	_poll -= delta
	var now := "%s|%s|%s" % [n.get("index", -1), GoNext.action(), GoNext.by_route()]
	if now != _seen or _poll <= 0.0:
		_seen = now
		_poll = POLL_S
		_open = not n.is_empty() and GoNext.by_route() and GoNext.allowed()
	visible = _open and not locked
	if not visible:
		_hover = false
		_grow = 0.0
		return
	_node = n
	_tex = tex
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
	for i in range(HALO, 0, -1):
		var fade := 1.0 - float(i - 1) / HALO
		_ring(box.grow(FRAME + i * HALO_STEP), Color(col, a * fade * fade), HALO_STEP + 1.0)
	var pts := _cut(box, CUT * _k)
	var uv := PackedVector2Array()
	for p in pts:
		uv.append(p / _k / _tex.get_size())
	draw_colored_polygon(pts, Color.WHITE, uv, _tex)
	_ring(box.grow(FRAME * 0.5), Pal.VOID, FRAME + 3.0)
	_ring(box.grow(FRAME * 0.5), col.darkened(FRAME_LOW * (1.0 - glow())), FRAME)


func _ring(r: Rect2, col: Color, w: float) -> void:
	var pts := _cut(r, CUT * _k + (r.size.y - WINDOW.size.y * _k) * 0.3)
	var seam := (pts[0] + pts[1]) * 0.5  # łączenie w środku krawędzi, nie na rogu
	pts.append(pts[0])
	pts[0] = seam
	pts.append(seam)
	draw_polyline(pts, col, w, true)


static func _cut(r: Rect2, c: float) -> PackedVector2Array:
	var e := r.end
	var p := r.position
	return PackedVector2Array([Vector2(p.x + c, p.y), Vector2(e.x - c, p.y), Vector2(e.x, p.y + c),
		Vector2(e.x, e.y - c), Vector2(e.x - c, e.y), Vector2(p.x + c, e.y), Vector2(p.x, e.y - c),
		Vector2(p.x, p.y + c)])
