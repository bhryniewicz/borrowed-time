# Drzwi na początku drogi stworów (prośba autora 01.01.2027): brama na górze sali, brama boczna przy brzegu, klapa
# w posadzce na dole. Stoją w sali zawsze; zamknięte przed falą i na nieczynnych drogach, otwarte, póki ktoś ma nimi
# wejść. Taśmy `road_door_<strona>` (data/assets.json, art/v3/three/road_doors/): klatka 0 zamknięte, ostatnia otwarte,
# `anchor` = próg, `box` = obrys zamkniętych drzwi. Liczby: balance.json `ui.road_doors`. „Ogranicz ruch”: od razu stan
# końcowy.
# Od 02.01.2027 (decyzja autora) domyślnie stoją portale z mgłą (road_portal.gd): `ui.road_doors.style` = portals;
# `gates` przywraca te drzwi.
extends Control

const CONFIG := "ui.road_doors"
const SIDES := {"e": "right", "w": "left", "w_edge": "left", "s1": "bottom", "s2": "bottom"}
const TOP := "top"
const PORTALS := "portals"
const PORTAL_SCRIPT := "res://scripts/ui/roads/road_portal.gd"

var _art := &""
var _frame := 0
var _t := 0.0


## Wejście w wybranym wyglądzie: drzwi albo portal.
static func create() -> Control:
	return (load(PORTAL_SCRIPT) as GDScript).new() if portals() else new()


static func portals() -> bool:
	return str(DB.balance.get_value(CONFIG + ".style", "gates")) == PORTALS


## `id` – wejście, `start` – początek drogi (px świata Piwnicy).
func setup(id: String, start: Vector2) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	name = "Door_" + id
	_art = art_of(id)
	UiAssets.apply_filter(self, _art)
	position = threshold(id, start)


## Próg drzwi: początek drogi, przy brzegu sali cofnięty tak, by całe drzwi było widać.
static func threshold(id: String, start: Vector2) -> Vector2:
	var all: Dictionary = DB.balance.get_value(CONFIG + ".shift_px", {})
	var by: Array = all.get(id, [0, 0])
	return start + Vector2(float(by[0]), float(by[1]))


static func art_of(id: String) -> StringName:
	return StringName("%s_%s" % ["road_portal" if portals() else "road_door", SIDES.get(id, TOP)])


## Obrys zamkniętych drzwi tego wejścia (px świata).
static func rect_of(id: String, start: Vector2) -> Rect2:
	var b: Array = UiAssets.entry(art_of(id)).get("box", [0, 0, 0, 0])
	return Rect2(threshold(id, start) + Vector2(float(b[0]), float(b[1])), Vector2(float(b[2]), float(b[3])))


## Stwór właśnie wychodzi (rusza tylko portal).
func burst() -> void:
	pass


func is_open() -> bool:
	return _frame == _last()


## `_next` – fala dopiero przyjdzie tym wejściem, `_wave` – trwa fala (rozróżnia je tylko portal).
func sync(open: bool, delta: float, _next := false, _wave := false) -> void:
	var goal := _last() if open else 0
	if _frame == goal:
		_t = 0.0
		return
	if Settings.reduce_motion:
		_frame = goal
		queue_redraw()
		return
	_t += delta * float(DB.balance.get_value(CONFIG + ".fps", 1.0))
	var steps := int(_t)
	if steps > 0:
		_t -= steps
		_frame = int(move_toward(_frame, goal, steps))
		queue_redraw()


func _last() -> int:
	return maxi(0, int(UiAssets.entry(_art).get("frames", 1)) - 1)


func _draw() -> void:
	var e := UiAssets.entry(_art)
	var cell := Vector2(UiAssets.frame_size(_art))
	var foot := Vector2(float(e["anchor"][0]), float(e["anchor"][1]))
	var k := UiAssets.display_scale(_art)
	draw_texture_rect_region(UiAssets.texture(_art), Rect2(-foot * k, cell * k),
		Rect2(Vector2(_frame * cell.x, 0.0), cell))
