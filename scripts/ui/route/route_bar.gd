# RouteBar – pasek trasy piętra u góry pola (PhaseHud, 25.12.2026; przełącznik `ui.route_bar`): tablica kursu windy.
# Z lewej tabliczka z numerem i nazwą piętra, dalej węzły `run.phase.route` po kolei: walka, mini-boss, Sklep, oferta
# na boku, boss. Zaliczone mają zieloną lampkę i pieczątkę, bieżący świeci, dalsze są wygaszone; rurka pod węzłami
# to przebyta droga, a wózek na niej – znacznik „tu jesteś”. Przy wejściu do następnego węzła wózek podjeżdża
# (`ui.route_slide_s`; „Ogranicz ruch”, nowe piętro i wczytany zapis: od razu na miejscu).
# Najechanie na węzeł: nazwa i stan. Gdy da się zacząć falę, pasek jest klikalny (`pressed`).
# Tylko rysuje snapshot; grafiki `route_*` z data/assets.json.
extends Control

signal pressed

const SC := 0.5  # px ekranu na px pliku
const HEIGHT := 94.0  # razem z wózkiem wystającym pod ramę
const BOARD_H := 88.0
const HERE_TOP := 63.0  # czubek wózka zachodzi na dolną ramę okienka
const HERE_K := 1.3  # wózek większy od reszty paska
const TUBE := Rect2(0, 148, 24, 20)  # rurka w pliku łącznika
const TUBE_X := 29.0  # początek rurki na lewym końcu paska
const CHECK_AT := Vector2(23, 57)  # środek pieczątki od środka węzła i góry paska
const CHECK_K := 1.15
const GLASS := Rect2(20, 24, 176, 42)  # szyba tabliczki piętra (px ekranu)
const NO_PX := 16
const NAME_PX := 28
const NAME_MIN := 18
const NO_Y := 38.0  # linie pisma na szybie
const NAME_Y := 62.0
const FAR := Color(0.62, 0.62, 0.68)  # dalsza trasa bez światła
const SEEN := Color(0.84, 0.92, 0.84)
const HOT := 1.18
const WAIT_S := 0.35  # najpierw wjeżdża pasek, potem rusza wózek
const BLINK_S := 0.6
const DIM := 0.86  # gdy czeka na start, bieżący węzeł lekko mruga
const FMT := "route_%s_%s"
const MINI := "mini_boss"
const FLOOR_BOSS := "floor_boss"  # mini-boss na końcu trasy: okienko szerokie jak u bossa
const DONE := "done"
const CURRENT := "current"
const NEXT := "next"
const LOCKED := "locked"

var ready_to_start := false:
	set(v):
		if v != ready_to_start:
			ready_to_start = v
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if v else Control.CURSOR_ARROW
			queue_redraw()
var hot := false:  # kursor nad bieżącym węzłem
	set(v):
		if v != hot:
			hot = v
			queue_redraw()

## Miejsce na pasek (px); długa trasa zmniejsza cały pasek, a gdy `may_fold`, najpierw składa tabliczkę piętra.
var max_w := INF
var may_fold := false

var _route: Array = []
var _folded := false
var _depth := 0
var _at := -1  # węzeł, przy którym stoi wózek
var _x := 0.0  # wózek teraz
var _from := 0.0
var _slide := 0.0  # od ruszenia wózka; < 0 – jeszcze czeka
var _riding := false
var _dim := false
var _sig := ""
var _floor_name := ""
var _tip_at := Vector2.ZERO  # miejsce, o które silnik pytał dymkiem


func _init() -> void:
	name = "RouteBar"
	size = Vector2(0, HEIGHT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _ready() -> void:
	EventBus.life_started.connect(func(_p: Dictionary) -> void: _at = -1)
	EventBus.run_loaded.connect(func(_p: Dictionary) -> void: _at = -1)


static func enabled() -> bool:
	return bool(DB.balance.get_value("ui.route_bar", false))


## `phase` – `run.phase`, `t` – czas HUD-u.
func sync(phase: Dictionary, t: float, delta: float) -> void:
	_route = phase.get("route", [])
	var depth := int(phase.get("depth", 1))
	var here := spot(_route)
	_floor_name = ScreenBanner.title_case(LevelPaper.circle_name(PhaseSystem.Moves.name_key(depth)))
	_folded = false
	_folded = may_fold and _width() > max_w
	size = Vector2(_width(), HEIGHT)
	scale = Vector2.ONE * minf(1.0, max_w / size.x)
	if here != _at or depth != _depth:
		var ride := _at >= 0 and here > _at and depth == _depth and not Settings.reduce_motion
		_from = _x
		_slide = -WAIT_S
		if not ride and here >= 0:
			_x = node_rect(here).get_center().x
		_riding = ride
		_at = here
		_depth = depth
	_ride(delta)
	_dim = ready_to_start and not hot and not Settings.reduce_motion and int(t / BLINK_S) % 2 == 1
	var sig := "%s|%d|%s|%s|%s|%s" % [states(), depth, _x, _dim, _floor_name, _folded]
	if sig != _sig:
		_sig = sig
		queue_redraw()


## Nowy pasek od razu przy węźle poprzednim – pierwsze `sync` podjeżdża do bieżącego.
func arrive(phase: Dictionary) -> void:
	_route = phase.get("route", [])
	_depth = int(phase.get("depth", 1))
	_at = maxi(spot(_route) - 1, -1)
	if _at >= 0:
		_x = node_rect(_at).get_center().x


func _ride(delta: float) -> void:
	if not _riding:
		return
	_slide += delta
	var to := node_rect(_at).get_center().x
	var k := clampf(_slide / maxf(0.01, float(DB.balance.get_value("ui.route_slide_s", 0.0))), 0.0, 1.0)
	_x = lerpf(_from, to, k * k * (3.0 - 2.0 * k))
	if k >= 1.0:
		_riding = false


## Węzeł „tu jesteś”: bieżący, a gdy go nie ma (nagroda, „Co dalej?”) – ostatni zaliczony.
static func spot(route: Array) -> int:
	var out := -1
	for i in route.size():
		match str(route[i]["state"]):
			CURRENT:
				return i
			DONE:
				out = i
	return out


## Rodzaj i stan kolejnych węzłów (testy).
func states() -> Array[String]:
	var out: Array[String] = []
	for n: Dictionary in _route:
		out.append("%s:%s" % [n["kind"], n["state"]])
	return out


func riding() -> bool:
	return _riding


func marker_x() -> float:
	return _x


func floor_text() -> String:
	return "%s %s" % [tr("UI_ROUTE_FLOOR_FMT") % _depth, _floor_name]


## Miejsce węzła na pasku (px paska).
func node_rect(i: int) -> Rect2:
	var x := _w(&"route_cap_l") + _plate_w()
	for k in i + 1:
		x += _w(&"route_link")
		if k < i:
			x += _node_w(k)
	return Rect2(x, 0, _node_w(i) if i < _route.size() else 0.0, BOARD_H)


## Bieżący węzeł na pasku; bez niego – cały pasek.
func current_rect() -> Rect2:
	for i in _route.size():
		if str(_route[i]["state"]) == CURRENT:
			return node_rect(i)
	return Rect2(Vector2.ZERO, size)


func node_text(i: int) -> String:
	var n: Dictionary = _route[i]
	var title := tr("UI_ROUTE_" + str(n["kind"]).to_upper())
	var door := str(n.get("door", ""))  # firma, której drzwi gracz wybrał (węzeł oferty)
	if door != "":
		title += " · " + tr("UI_ROUTE_EVENT_" + door.to_upper())
	return "%s\n%s" % [title, tr("UI_ROUTE_" + str(n["state"]).to_upper())]


## Nazwa bieżącego węzła.
func here_text() -> String:
	return tr("UI_ROUTE_" + str(_route[_at]["kind"]).to_upper()) if _at >= 0 else ""


func _get_tooltip(at: Vector2) -> String:
	_tip_at = at
	for i in _route.size():
		if node_rect(i).has_point(at):
			return node_text(i)
	if at.x < _w(&"route_cap_l") + _plate_w():
		return tr("UI_ROUTE_FLOOR_TIP_FMT").format({"n": _depth, "name": _floor_name})
	return ""


## Element pod kursorem (px paska) – UiTip kładzie dymek pod nim, czyli pod całym paskiem.
func tip_rect() -> Rect2:
	for i in _route.size():
		if node_rect(i).has_point(_tip_at):
			return Rect2(node_rect(i).position, Vector2(node_rect(i).size.x, HEIGHT))
	return Rect2(0, 0, _w(&"route_cap_l") + _plate_w(), HEIGHT)


func _gui_input(e: InputEvent) -> void:
	var b := e as InputEventMouseButton
	if b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT and ready_to_start:
		accept_event()
		pressed.emit()


static func _w(id: StringName) -> float:
	return UiAssets.texture(id).get_width() * SC


func _plate_w() -> float:
	return 0.0 if _folded else _w(&"route_plate")


func _node_w(i: int) -> float:
	return _w(_node_id(i))


func _node_id(i: int) -> StringName:
	return node_id(_route[i], i == _route.size() - 1)


## Grafika węzła; oferta po wyborze drzwi ma znak firmy, przed wyborem i po ominięciu – teczkę z dwiema rozetami.
## Mini-boss, który kończy piętro (`last`), ma szerokie okienko bossa.
static func node_id(n: Dictionary, last := false) -> StringName:
	if last and str(n["kind"]) == MINI:
		return StringName(FMT % [FLOOR_BOSS, n["state"]])
	var door := str(n.get("door", ""))
	var own := StringName(FMT % ["event_" + door, n["state"]])
	return own if door != "" and UiAssets.has(own) else StringName(FMT % [n["kind"], n["state"]])


func _width() -> float:
	return node_rect(_route.size()).position.x - _w(&"route_link") + _w(&"route_cap_r")


func _draw() -> void:
	if _route.is_empty():
		return
	var x := _put(&"route_cap_l", 0.0)
	if not _folded:
		x = _put(&"route_plate", x)
		_draw_floor(_w(&"route_cap_l"))
	_tube(&"route_link", TUBE_X, x)  # droga zaczyna się dopiero od pierwszego węzła
	x = _put(&"route_link", x)
	for i in _route.size():
		var st := str(_route[i]["state"])
		x = _put(_node_id(i), x, _light(st))
		if i < _route.size() - 1:
			var far := str(_route[i + 1]["state"]) == LOCKED and st != CURRENT
			x = _put(&"route_link_done" if st == DONE else &"route_link", x, FAR if far else Color.WHITE)
	_put(&"route_cap_r", x)
	if _riding:
		_tube(&"route_link", _x, node_rect(_at).get_center().x)
	for i in _route.size():
		if str(_route[i]["state"]) == DONE:
			var mark := UiAssets.texture(&"route_check").get_size() * SC * CHECK_K
			var at := Vector2(node_rect(i).get_center().x, 0) + CHECK_AT - mark * 0.5
			_sprite(&"route_check", at, Color.WHITE, CHECK_K)
	if _at >= 0:
		_sprite(&"route_here", Vector2(_x - _w(&"route_here") * HERE_K * 0.5, HERE_TOP), Color.WHITE, HERE_K)


func _light(state: String) -> Color:
	match state:
		LOCKED:
			return FAR
		DONE:
			return SEEN
		CURRENT:
			var k := HOT if hot and ready_to_start else (DIM if _dim else 1.0)
			return Color(k, k, k)
	return Color.WHITE


func _put(id: StringName, x: float, col := Color.WHITE) -> float:
	_sprite(id, Vector2(x, 0), col)
	return x + _w(id)


func _sprite(id: StringName, at: Vector2, col := Color.WHITE, k := 1.0) -> void:
	var tex := UiAssets.texture(id)
	draw_texture_rect(tex, Rect2(at, tex.get_size() * SC * k), false, col)


## Odcinek rurki pod węzłami: `route_link_done` – przebyty, `route_link` – pusty (przed jadącym wózkiem).
func _tube(id: StringName, from: float, to: float) -> void:
	var tex := UiAssets.texture(id)
	var x := from
	while x < to:
		var w := minf(TUBE.size.x * SC, to - x)
		draw_texture_rect_region(tex, Rect2(x, TUBE.position.y * SC, w, TUBE.size.y * SC),
			Rect2(TUBE.position, Vector2(w / SC, TUBE.size.y)))
		x += w


func _draw_floor(x: float) -> void:
	var left := HORIZONTAL_ALIGNMENT_LEFT
	var mid := x + GLASS.get_center().x
	var f := get_theme_font(&"font", &"LabelLabel")
	var no := tr("UI_ROUTE_FLOOR_FMT") % _depth
	var w := f.get_string_size(no, left, -1, NO_PX).x
	draw_string(f, Vector2(roundf(mid - w * 0.5), NO_Y), no, left, -1, NO_PX, Pal.FLESH)
	f = FloorSignBanner.line_font()
	var px := NAME_PX
	while px > NAME_MIN and f.get_string_size(_floor_name, left, -1, px).x > GLASS.size.x:
		px -= 1
	w = f.get_string_size(_floor_name, left, -1, px).x
	var at := Vector2(roundf(mid - w * 0.5), NAME_Y)
	draw_string_outline(f, at, _floor_name, left, -1, px, 5, Pal.VOID_DEEP)
	draw_string(f, at, _floor_name, left, -1, px, Pal.BONE)
