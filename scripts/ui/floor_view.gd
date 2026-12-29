# Posadzka Piwnicy (makieta ScreenCellar `drawFloor`, `.cl-obj`): tło `cellar_floor_v4` (ściana rysuje się nad nim –
# WallView jest dalej w drzewie) i `Machines` (MachineView w gniazdach). 27.12.2026: w tej samej warstwie idą stwory
# i boss (WallView) – kolejność rysowania wg stóp (`sort_by_feet`), więc bliższy zasłania dalszego.
# Pozycje miejsc: snapshot `floor.cells[i].x/y` (lewy górny róg komórki, balance `floor.*`), Maszyna stoi środkiem
# dolnej krawędzi w środku dolnej krawędzi swoich komórek. D270: zabójstwo bez plam i rozbryzgu. Dane wyłącznie
# ze snapshotu i zdarzeń.
# M6: pomocnicy (HelperView 32×48 ×2 przy lewej krawędzi płyty swojej Maszyny, warstwa `Helpers`); odczyt przez
# SurvivorBits co 1/4 s.
class_name FloorView
extends Control

signal machine_pressed(machine_id: int)
signal machine_double_pressed(machine_id: int)  # Z12: panel szczegółów
signal helper_pressed(helper_id: int)

const MACHINE := preload("res://scenes/ui/components/machine_view.tscn")
const HELPER := preload("res://scenes/ui/components/helper_view.tscn")
const M6_EVERY_S := 0.25
const REPAIR_EVERY_S := 0.2  # przyciski naprawy (akcje `repair_machine`)
## Pomocnik przy lewej krawędzi płyty Maszyny: prawa krawędź kontrolki na x płyty + HELPER_DX
## (autor 19–20.11: Maszyny ≈157 px – pomocnik dalej od bryły).
const HELPER_DX := -13
const FLOOR_POS := Vector2(60, 60)
## Piwnica v4 (Z05, D222): tło całego pola 1548×1080 (`cellar_floor_v4`) – dawne `cellar_floor` leży w nim w (66, 4)
## px pliku, więc lewy górny róg tła v4 w świecie = FLOOR_POS − V4_OFF × display_scale (współrzędne świata bez zmian).
const V4_OFF := Vector2(66, 4)
const SCALE := 3

var _tiles: TextureRect
var _decals: Control  # 18.12: znaki na posadzce (przywołanie Maszyny) – nad tłem, pod podestami i Maszynami
var _plinth_layer: Control
var _machines: Control
var _views: Dictionary = {}  # machine id → MachineView
var _plinths: Dictionary = {}  # machine id → podest bryły 2/4 Gniazd (M5)
var _cell: Vector2 = Vector2.ZERO
## M6: pomocnicy na posadzce
var _helpers: Control
var _helper_views: Dictionary = {}  # helper id → HelperView
var _m6_t := 0.0
var _repair_t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tiles = UiAssets.sprite(&"cellar_floor_v4")
	_tiles.position = bg_origin()
	add_child(_tiles)
	_decals = _layer(&"Decals")
	_plinth_layer = _layer(&"Plinths")
	_machines = _layer(&"Machines")
	_helpers = _layer(&"Helpers")
	_cell = Vector2(float(DB.balance.get_value("floor.cell_w_px", 0)), float(DB.balance.get_value("floor.cell_h_px", 0)))
	EventBus.life_started.connect(func(_p: Dictionary) -> void: _reset())
	EventBus.phase_changed.connect(func(_p: Dictionary) -> void: _repair_t = 0.0)  # walka: cena znika od razu


func _layer(n: StringName) -> Control:
	var c := Control.new()
	c.name = n
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


func _reset() -> void:
	for layer in [_decals, _plinth_layer, _helpers]:
		UiBits.clear(layer)
	for id: int in _views:  # stwory i boss w tej warstwie należą do WallView
		_machines.remove_child(_views[id])
		(_views[id] as Node).queue_free()
	_helper_views.clear()
	_views.clear()
	_plinths.clear()


## Co klatkę z Piwnicy: snapshot `floor` i `machines`.
func sync(floor_d: Dictionary, machines: Array, delta: float) -> void:
	var cells: Array = floor_d.get("cells", [])
	var seen := {}
	for m: Dictionary in machines:
		var id := int(m.get("id", -1))
		seen[id] = true
		var v: MachineView = _views.get(id, null)
		if v == null:
			v = MACHINE.instantiate() as MachineView
			_machines.add_child(v)
			v.setup(m)
			v.pressed.connect(func(mid: int) -> void: machine_pressed.emit(mid))
			v.double_pressed.connect(func(mid: int) -> void: machine_double_pressed.emit(mid))
			_views[id] = v
		else:
			v.sync(m)
		v.position = _base_of(m.get("cells", []), cells) - Vector2(MachineView.SIZE.x * 0.5, MachineView.SIZE.y)
		# v5/v6 (pixel art, 19.11.2026): Maszyna stoi wprost na posadzce – bez podestu v3 (powrót: machines_v5.py revert)
		if (m.get("cells", []) as Array).size() > 1 and not _plinths.has(id) and not UiAssets.is_pixel(v.art):
			_plinths[id] = _plinth(m.get("cells", []), cells)
	for id: int in _views.keys():
		if not seen.has(id):
			(_views[id] as Node).queue_free()
			_views.erase(id)
	for id: int in _plinths.keys():
		if not seen.has(id):
			(_plinths[id] as Node).queue_free()
			_plinths.erase(id)
	_repair_t -= delta
	if _repair_t <= 0.0:
		_repair_t = REPAIR_EVERY_S
		sync_repairs()
	_m6_t += delta
	if _m6_t >= M6_EVERY_S:
		_m6_t = 0.0
		sync_m6()


## Pętla piętra: akcja `repair_machine` każdej Maszyny (klucz = pierwsze miejsce na posadzce); poza
## przygotowaniem (fazy naprawy) bez przycisków.
func sync_repairs() -> void:
	var by_slot := {}
	if Run.phase != null and MachineHealth.in_repair_phase():
		for a: Dictionary in SurvivorBits.actions():
			if a["id"] == MachineHealth.ACTION_REPAIR:
				by_slot[int(a["params"]["slot"])] = a
	for id: int in _views:
		var v: MachineView = _views[id]
		var cells: Array = v.machine.get("cells", [])
		v.health.set_repair(by_slot.get(int(cells[0]), {}) if not cells.is_empty() else {})


## M6: pomocnicy przy Maszynach (snapshot `run.helpers.list` – SurvivorBits).
func sync_m6() -> void:
	var seen := {}
	for h: Dictionary in SurvivorBits.helper_list():
		var hid := int(h.get("id", -1))
		var v := view(int(h.get("machine", -1)))
		if v == null:
			continue  # bez Maszyny – tylko w zakładce HELPERS
		seen[hid] = true
		var hv: HelperView = _helper_views.get(hid, null)
		if hv == null:
			hv = HELPER.instantiate() as HelperView
			_helpers.add_child(hv)
			hv.pressed.connect(func(id: int) -> void: helper_pressed.emit(id))
			_helper_views[hid] = hv
		hv.sync(h)
		# Maszyny v6 ×1,1 (autor 19.11): pomocnik 4 px dalej w lewo (było −SIZE.x + 4) – nie wchodzi na bryłę
		var at := v.position + Vector2(-HelperView.SIZE.x + HELPER_DX, MachineView.SIZE.y - HelperView.SIZE.y)
		hv.position = UiBits.snap(at, HelperView.SCALE)
	for id: int in _helper_views.keys():
		if not seen.has(id):
			(_helper_views[id] as Node).queue_free()
			_helper_views.erase(id)


func helper_view(helper_id: int) -> HelperView:
	return _helper_views.get(helper_id, null)


func _base_of(idx: Array, cells: Array) -> Vector2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for i: Variant in idx:
		var k := int(i)
		if k < 0 or k >= cells.size():
			continue
		var c: Dictionary = cells[k]
		var p := Vector2(float(c.get("x", 0)), float(c.get("y", 0)))
		lo = lo.min(p)
		hi = hi.max(p + _cell)
	if lo.x == INF:
		return Vector2.ZERO
	return Vector2(roundf((lo.x + hi.x) * 0.5), hi.y)


## Bryła 2/4 Gniazd (M7, Q-132 c – sprite'y statyczne `plinth_2` 96×48 / `plinth_4` 96×96 ×3): żelazny podest
## pod Maszyną na zajętych komórkach – środkiem pod Maszyną, dolną krawędzią przy dolnej krawędzi komórek.
func _plinth(idx: Array, cells: Array) -> Control:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for i: Variant in idx:
		var k := int(i)
		if k < 0 or k >= cells.size():
			continue
		var p := Vector2(float((cells[k] as Dictionary).get("x", 0)), float((cells[k] as Dictionary).get("y", 0)))
		lo = lo.min(p)
		hi = hi.max(p + _cell)
	var spr := UiAssets.sprite(&"plinth_4" if idx.size() >= 4 else &"plinth_2", SCALE)  # v3: 288×144 / 288×288 ×1
	spr.position = UiBits.snap(Vector2((lo.x + hi.x - spr.size.x) * 0.5, hi.y - spr.size.y), SCALE)
	_plinth_layer.add_child(spr)
	return spr


## Warstwa Maszyn, stworów i bossa.
func figure_layer() -> Control:
	return _machines


## Bliżej (niższe stopy) = później rysowany. Dzieci przestawiane tylko, gdy kolejność się zmieniła.
func sort_by_feet() -> void:
	var kids := _machines.get_children()
	var keys: Array[Vector2] = []  # x = stopy, y = dotychczasowe miejsce (remis nie przeskakuje)
	var sorted := true
	for i in kids.size():
		var c := kids[i] as Control
		keys.append(Vector2(c.position.y + (MachineView.SIZE.y if c is MachineView else 0.0), i))
		sorted = sorted and (i == 0 or keys[i].x >= keys[i - 1].x)
	if sorted:
		return
	keys.sort()
	for i in keys.size():
		_machines.move_child(kids[int(keys[i].y)], i)


func view(machine_id: int) -> MachineView:
	return _views.get(machine_id, null)


## Z12: zaznaczona Maszyna – obrys; -1 = żadna.
func set_selected_machine(machine_id: int) -> void:
	for id: int in _views:
		(_views[id] as MachineView).selected = id == machine_id


## Maszyny, które obejmie stawiana wspierająca (id; puste – nikt).
func set_aided(ids: Array) -> void:
	for id: int in _views:
		(_views[id] as MachineView).aided = ids.has(id)


## Warstwa znaków na posadzce: nad tłem, pod podestami, Maszynami i ich cieniem (MachineSummonFx).
func decal_layer() -> Control:
	return _decals


## Tło posadzki (tekstura i prostokąt w układzie FloorView) – znak przywołania próbkuje z niego kamień.
func bg_texture() -> Texture2D:
	return _tiles.texture if _tiles != null else null


## Tło piętra (przejścia między piętrami); ten sam kadr co `cellar_floor_v4`.
func set_art(id: StringName) -> void:
	UiAssets.set_sprite(_tiles, id)


func bg_rect() -> Rect2:
	return Rect2(_tiles.position, _tiles.size) if _tiles != null else Rect2()


## Lewy górny róg tła v4 w układzie świata (cellar.gd dopasowuje skalę świata do pola gry).
static func bg_origin() -> Vector2:
	return (FLOOR_POS - V4_OFF * UiAssets.display_scale(&"cellar_floor_v4")).round()
