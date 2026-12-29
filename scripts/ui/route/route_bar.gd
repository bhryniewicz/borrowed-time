# RouteBar – pasek trasy piętra u góry pola (PhaseHud, 25.12.2026; przełącznik `ui.route_bar`): tablica kursu windy.
# Same węzły `run.phase.route` po kolei: walka, mini-boss, Sklep, oferta na boku, boss; bez numeru i nazwy piętra –
# te pokazuje tylko plansza tytułowa na starcie piętra (autor 27.12.2026). Zaliczone są w zieleni gry
# (`grace` / `grace-dark` w grafice, bez przygaszania) i mają pieczątkę,
# bieżący świeci (jasna obwódka), następny jest przyciemniony (`ui.route_next_light`), dalsze są wygaszone;
# wózek pod węzłem to znacznik „tu jesteś”. Przy wejściu do następnego węzła wózek podjeżdża
# (`ui.route_slide_s`; „Ogranicz ruch”, nowe piętro i wczytany zapis: od razu na miejscu).
# Widać najwyżej `ui.route_max_visible` węzłów (28.12.2026): dłuższa trasa przesuwa się pod oknem razem z wózkiem,
# a brzeg, za którym jest dalszy ciąg, blaknie. Okno nie zmienia szerokości przez całe piętro.
# Najechanie na pasek nic nie robi: bez dymków, rozjaśnienia i zmiany kursora (autor). Gdy da się zacząć
# falę, pasek jest klikalny (`pressed`).
# Gdzie paska nie ma, mówi jedna lista: `NO_BAR_TABS`, `NO_BAR_PHASES` (`allowed`).
# Pokój „?” (30.12.2026): przy drzwiach, w które gracz wszedł w ciemno, w okienku stoi „?”, a po chwili przewija się
# jak tarcza windy na znak wylosowanego pokoju (`ui.route_reveal_wait_s`, `ui.route_reveal_s`) i ten znak już zostaje,
# także po zaliczeniu. Zwykłe drzwi zostają drzwiami. Każdy pokój odsłania się raz; „Ogranicz ruch” i wczytany zapis:
# od razu.
# Tylko rysuje snapshot; grafiki `route_*` z data/assets.json.
extends Control

signal pressed

const SC := 0.45  # px ekranu na px pliku
const TOP := 16.0  # od góry ekranu, wszędzie tyle samo (28.12.2026: o 10 px niżej, zlewał się z krawędzią)
const HEIGHT := 86.0  # razem z wózkiem wystającym pod ramę
const BOARD_H := 75.6
const BOARD_ROWS := Vector2(25, 166)  # rzędy ramy w pliku (nad nią pusto)
const HERE_TOP := 57.0  # czubek wózka zachodzi na dolną ramę okienka
const HERE_K := 1.3  # wózek większy od reszty paska
const CHECK_AT := Vector2(19, 54)  # środek pieczątki od środka węzła i góry paska
const CHECK_K := 0.9
const FAR := Color(0.62, 0.62, 0.68)  # dalsza trasa bez światła
const WAIT_S := 0.35  # najpierw wjeżdża pasek, potem rusza wózek
const BLINK_S := 0.6
const DIM := 0.86  # gdy czeka na start, bieżący węzeł lekko mruga
const FMT := "route_%s_%s"
const MINI := "mini_boss"
const MYSTERY := "mystery"
const EVENT := "event"
const REEL := Rect2(27, 63, 74, 64)  # px pliku: wnętrze okienka, w którym przewija się znak
const FLOOR_BOSS := "floor_boss"  # mini-boss na końcu trasy: okienko szerokie jak u bossa
const DONE := "done"
const CURRENT := "current"
const NEXT := "next"
const LOCKED := "locked"
## Ekrany bez paska (autor 29.12.2026): zakładki prawego panelu i ekrany decyzji („Co dalej?”, nagroda). Zostaje
## w sali walki, na Sklepie i na przystankach firm.
const NO_BAR_TABS: Array[StringName] = [&"machines", &"alembic", &"journal"]
const NO_BAR_PHASES: Array[StringName] = [PhaseSystem.REWARD, PhaseSystem.OFFER, PhaseSystem.CHOICE]
const EDGE_SHADER := preload("res://shaders/route_edge.gdshader")

var ready_to_start := false:
	set(v):
		if v != ready_to_start:
			ready_to_start = v
			queue_redraw()

static var _revealed := ""  # pokój „?”, który gracz już widział odsłonięty; wspólne dla paska sali i Sklepu

## Miejsce na pasek (px); długa trasa zmniejsza cały pasek.
var max_w := INF

var _route: Array = []
var _depth := 0
var _at := -1  # węzeł, przy którym stoi wózek
var _x := 0.0  # wózek teraz (px całej trasy)
var _from := 0.0
var _scroll := 0.0  # o tyle trasa jest przesunięta pod oknem
var _scroll_from := 0.0
var _slide := 0.0  # od ruszenia wózka; < 0 – jeszcze czeka
var _riding := false
var _dim := false
var _firm := ""  # firma piętra: znak oferty zza „?”
var _wait := 0.0  # od zatrzymania wózka przy „?”
var _open := 1.0  # 0 – stoi „?”, 1 – widać pokój
var _sig := ""


func _init() -> void:
	name = "RouteBar"
	size = Vector2(0, HEIGHT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var mat := ShaderMaterial.new()
	mat.shader = EDGE_SHADER
	material = mat


func _ready() -> void:
	EventBus.life_started.connect(func(_p: Dictionary) -> void:
		_at = -1
		_revealed = "")
	EventBus.run_loaded.connect(func(_p: Dictionary) -> void:
		_at = -1
		if Run.phase != null:
			var route := Run.phase.route_nodes()
			_revealed = _room_key(Run.phase.depth, spot(route)))


static func enabled() -> bool:
	return bool(DB.balance.get_value("ui.route_bar", false))


## Czy na tym, co teraz widać, wisi pasek trasy.
static func allowed() -> bool:
	return enabled() and not PanelTabs.open_id() in NO_BAR_TABS


## Środek ramy na ekranie – na tej linii wiszą też sztandary (ScreenBanner.TOP_Y).
static func mid_y() -> float:
	return TOP + (BOARD_ROWS.x + BOARD_ROWS.y) * 0.5 * SC


## `phase` – `run.phase`, `t` – czas HUD-u.
func sync(phase: Dictionary, t: float, delta: float) -> void:
	_route = phase.get("route", [])
	_firm = str((phase.get("floor_firm", {}) as Dictionary).get("firm", ""))
	var depth := int(phase.get("depth", 1))
	var here := spot(_route)
	size = Vector2(_width(), HEIGHT)
	scale = Vector2.ONE * minf(1.0, max_w / size.x)
	if here != _at or depth != _depth:
		var ride := _at >= 0 and here > _at and depth == _depth and not Settings.reduce_motion
		_from = _x
		_scroll_from = _scroll
		_slide = -WAIT_S
		_riding = ride
		_at = here
		_depth = depth
	_ride(delta)
	_reveal(delta)
	_dim = ready_to_start and not Settings.reduce_motion and int(t / BLINK_S) % 2 == 1
	var sig := "%s|%s|%s|%s|%s" % [states(), _x, _scroll, _dim, _open]
	if sig != _sig:
		_sig = sig
		_sync_edge()
		queue_redraw()


## Miejsce paska w sali, na Sklepie i na ekranach drzwi (autor 29.12.2026): środek obszaru `w`, wysokość TOP.
func center_in(w: float, dy := 0.0) -> void:
	position = Vector2(roundf((w - size.x * scale.x) * 0.5), TOP + dy)


## Nowy pasek od razu przy węźle poprzednim – pierwsze `sync` podjeżdża do bieżącego.
func arrive(phase: Dictionary) -> void:
	_route = phase.get("route", [])
	_depth = int(phase.get("depth", 1))
	_at = maxi(spot(_route) - 1, -1)
	_settle()


func _ride(delta: float) -> void:
	if not _riding:
		_settle()
		return
	_slide += delta
	var to := _strip_rect(_at).get_center().x
	var k := clampf(_slide / maxf(0.01, float(DB.balance.get_value("ui.route_slide_s", 0.0))), 0.0, 1.0)
	k = k * k * (3.0 - 2.0 * k)
	_x = lerpf(_from, to, k)
	_scroll = lerpf(_scroll_from, _scroll_for(_at), k)
	if k >= 1.0:
		_riding = false


## Znak „?” przy wózku → znak pokoju, raz na pokój.
func _reveal(delta: float) -> void:
	var key := _room_key(_depth, _at)
	var hidden := _at >= 0 and bool(_route[_at].get("mystery", false)) and str(_route[_at]["state"]) == CURRENT
	if not hidden or key == _revealed or Settings.reduce_motion:
		_open = 1.0
		_wait = 0.0
		if hidden:
			_revealed = key
		return
	if not _riding:
		_wait += delta
	var hold := float(DB.balance.get_value("ui.route_reveal_wait_s", 0.0))
	var k := clampf((_wait - hold) / maxf(0.01, float(DB.balance.get_value("ui.route_reveal_s", 0.0))), 0.0, 1.0)
	_open = k * k * (3.0 - 2.0 * k)
	if k >= 1.0:
		_revealed = key


static func _room_key(depth: int, index: int) -> String:
	return "%d:%d" % [depth, index]


## Wózek i okno od razu na swoim miejscu.
func _settle() -> void:
	_scroll = _scroll_for(_at)
	if _at >= 0:
		_x = _strip_rect(_at).get_center().x


static func max_visible() -> int:
	return maxi(1, int(DB.balance.get_value("ui.route_max_visible", 1)))


## Pierwszy węzeł okna, gdy wózek stoi przy `at`: bieżący stoi tuż przed środkiem okna,
## więc dalszej trasy widać o węzeł więcej niż przebytej.
func first_visible(at: int) -> int:
	var n := max_visible()
	return clampi(at - floori((n - 1) / 2.0), 0, maxi(0, _route.size() - n))


func _scroll_for(at: int) -> float:
	var first := first_visible(at)
	if first >= _route.size() - max_visible():
		return maxf(0.0, _strip_width() - _width())  # koniec trasy: domknięcie ramy przy prawym brzegu
	return _strip_rect(first).position.x - _edge()


## Od brzegu okna do pierwszego całego węzła.
static func _edge() -> float:
	return _w(&"route_cap_l") + _w(&"route_link")


func _sync_edge() -> void:
	var edge := Vector2(_edge(), _w(&"route_cap_r"))
	var hidden := Vector2(_scroll, _strip_width() - size.x - _scroll).snappedf(0.01)
	var mat := material as ShaderMaterial
	mat.set_shader_parameter(&"width", size.x)
	mat.set_shader_parameter(&"edge", edge)
	mat.set_shader_parameter(&"more", (hidden / edge).clampf(0.0, 1.0))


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
	return _x - _scroll


## Miejsce węzła na pasku (px paska); schowany węzeł leży poza jego szerokością.
func node_rect(i: int) -> Rect2:
	var r := _strip_rect(i)
	r.position.x -= _scroll
	return r


## Miejsce węzła na całej trasie.
func _strip_rect(i: int) -> Rect2:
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
	if i == _at and _open < 1.0:
		return StringName(FMT % [MYSTERY, CURRENT])
	return _room_id(i)


func _room_id(i: int) -> StringName:
	return node_id(_route[i], i == _route.size() - 1, _firm)


## Firma przystanku oferty: ta, w której drzwi gracz wszedł, a przed tym (i po ominięciu) firma piętra; "" = żadna.
static func firm_of(n: Dictionary) -> String:
	var door := str(n.get("door", ""))
	return door if door != "" else str(n.get("firm", ""))


## Grafika węzła; oferta ma znak firmy piętra (autor 29.12.2026: w każdym stanie), bez firmy – teczkę z rozetami.
## Mini-boss, który kończy piętro (`last`), ma szerokie okienko bossa. Pokój zza „?” ma znak tego, co w nim było;
## `house` – firma piętra, bo jego węzeł jej nie zna.
static func node_id(n: Dictionary, last := false, house := "") -> StringName:
	var blind := bool(n.get("mystery", false))
	var kind := str(n["room"] if blind else n["kind"])
	if last and kind == MINI:
		return StringName(FMT % [FLOOR_BOSS, n["state"]])
	var firm := house if blind and kind == EVENT else firm_of(n)
	var own := StringName(FMT % ["event_" + firm, n["state"]])
	return own if firm != "" and UiAssets.has(own) else StringName(FMT % [kind, n["state"]])


## Cała trasa z końcami ramy.
func _strip_width() -> float:
	return _strip_rect(_route.size()).position.x - _w(&"route_link") + _w(&"route_cap_r")


## Okno: najszerszy odcinek `max_visible` węzłów trasy, z miejscem na końce ramy.
func _width() -> float:
	var n := max_visible()
	if _route.size() <= n:
		return _strip_width()
	var out := 0.0
	for i in _route.size() - n + 1:
		out = maxf(out, _strip_rect(i + n - 1).end.x - _strip_rect(i).position.x)
	return out + _edge() + _w(&"route_cap_r")


func _draw() -> void:
	if _route.is_empty():
		return
	var x := _put(&"route_cap_l", 0.0)
	x = _put(&"route_link", x)
	for i in _route.size():
		var st := str(_route[i]["state"])
		if i == _at and _open > 0.0 and _open < 1.0:
			_put(_node_id(i), x, _light(st))
			_draw_reel(i, x, _light(st))
			x += _node_w(i)
		else:
			x = _put(_node_id(i), x, _light(st))
		if i < _route.size() - 1:
			var ahead := str(_route[i + 1]["state"]) in [NEXT, LOCKED]  # trasa za bieżącym węzłem jest wygaszona
			x = _put(&"route_link", x, FAR if ahead else Color.WHITE)
	_put(&"route_cap_r", x)
	for i in _route.size():
		if str(_route[i]["state"]) == DONE:
			var mark := UiAssets.texture(&"route_check").get_size() * SC * CHECK_K
			var at := Vector2(_strip_rect(i).get_center().x, 0) + CHECK_AT - mark * 0.5
			_sprite(&"route_check", at, Color.WHITE, CHECK_K)
	if _at >= 0:
		_sprite(&"route_here", Vector2(_x - _w(&"route_here") * HERE_K * 0.5, HERE_TOP), Color.WHITE, HERE_K)


## Przewijanie w okienku: „?” ucieka w górę, od dołu wchodzi znak pokoju.
func _draw_reel(i: int, x: float, col: Color) -> void:
	var up := REEL.size.y * _open
	var rest := REEL.size.y - up
	for part: Array in [[_node_id(i), up, rest, 0.0], [_room_id(i), 0.0, up, rest]]:
		var from := Rect2(REEL.position + Vector2(0, part[1]), Vector2(REEL.size.x, part[2]))
		var to := Rect2(REEL.position + Vector2(0, part[3]), from.size)
		draw_texture_rect_region(UiAssets.texture(part[0]),
			Rect2(to.position * SC + Vector2(x - _scroll, 0), to.size * SC), from, col)


func _light(state: String) -> Color:
	match state:
		LOCKED:
			return FAR
		CURRENT:
			var k := DIM if _dim else 1.0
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


## `at` – miejsce na całej trasie.
func _sprite(id: StringName, at: Vector2, col := Color.WHITE, k := 1.0) -> void:
	var tex := UiAssets.texture(id)
	draw_texture_rect(tex, Rect2(at - Vector2(_scroll, 0), tex.get_size() * SC * k), false, col)
