# RouteBar – pasek trasy piętra u góry pola (PhaseHud, 25.12.2026; przełącznik `ui.route_bar`): tablica kursu windy.
# Same węzły `run.phase.route` po kolei: walka, mini-boss, Sklep, oferta na boku, boss; bez numeru i nazwy piętra –
# te pokazuje tylko plansza tytułowa na starcie piętra (autor 27.12.2026). Zaliczone są zielone i mają pieczątkę,
# bieżący świeci (jasna obwódka), następny jest przyciemniony (`ui.route_next_light`), dalsze są wygaszone;
# wózek pod węzłem to znacznik „tu jesteś”. Przy wejściu do następnego węzła wózek podjeżdża
# (`ui.route_slide_s`; „Ogranicz ruch”, nowe piętro i wczytany zapis: od razu na miejscu).
# Najechanie na węzeł: nazwa i stan. Gdy da się zacząć falę, pasek jest klikalny (`pressed`).
# Tylko rysuje snapshot; grafiki `route_*` z data/assets.json.
extends Control

signal pressed

const SC := 0.45  # px ekranu na px pliku
const HEIGHT := 86.0  # razem z wózkiem wystającym pod ramę
const BOARD_H := 75.6
const HERE_TOP := 57.0  # czubek wózka zachodzi na dolną ramę okienka
const HERE_K := 1.3  # wózek większy od reszty paska
const CHECK_AT := Vector2(21, 51)  # środek pieczątki od środka węzła i góry paska
const CHECK_K := 1.15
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

## Miejsce na pasek (px); długa trasa zmniejsza cały pasek.
var max_w := INF

var _route: Array = []
var _depth := 0
var _at := -1  # węzeł, przy którym stoi wózek
var _x := 0.0  # wózek teraz
var _from := 0.0
var _slide := 0.0  # od ruszenia wózka; < 0 – jeszcze czeka
var _riding := false
var _dim := false
var _sig := ""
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
	var sig := "%s|%s|%s" % [states(), _x, _dim]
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


## Miejsce węzła na pasku (px paska).
func node_rect(i: int) -> Rect2:
	var x := _w(&"route_cap_l")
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
	return ""


## Element pod kursorem (px paska) – UiTip kładzie dymek pod nim, czyli pod całym paskiem.
func tip_rect() -> Rect2:
	for i in _route.size():
		if node_rect(i).has_point(_tip_at):
			return Rect2(node_rect(i).position, Vector2(node_rect(i).size.x, HEIGHT))
	return Rect2(Vector2.ZERO, size)


func _gui_input(e: InputEvent) -> void:
	var b := e as InputEventMouseButton
	if b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT and ready_to_start:
		accept_event()
		pressed.emit()


static func _w(id: StringName) -> float:
	return UiAssets.texture(id).get_width() * SC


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
	x = _put(&"route_link", x)
	for i in _route.size():
		var st := str(_route[i]["state"])
		x = _put(_node_id(i), x, _light(st))
		if i < _route.size() - 1:
			var ahead := str(_route[i + 1]["state"]) in [NEXT, LOCKED]  # trasa za bieżącym węzłem jest wygaszona
			x = _put(&"route_link", x, FAR if ahead else Color.WHITE)
	_put(&"route_cap_r", x)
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
		NEXT:
			return next_light()
	return Color.WHITE


## Światło węzła „następny”: między bieżącym (pełne) a dalszymi (`FAR`).
static func next_light() -> Color:
	return Color.WHITE.lerp(Color.BLACK, 1.0 - float(DB.balance.get_value("ui.route_next_light", 1.0)))


func _put(id: StringName, x: float, col := Color.WHITE) -> float:
	_sprite(id, Vector2(x, 0), col)
	return x + _w(id)


func _sprite(id: StringName, at: Vector2, col := Color.WHITE, k := 1.0) -> void:
	var tex := UiAssets.texture(id)
	draw_texture_rect(tex, Rect2(at, tex.get_size() * SC * k), false, col)
