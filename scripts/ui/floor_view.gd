# Posadzka Piwnicy (makieta ScreenCellar `drawFloor`, `.cl-obj`): kafle 3/4 z rynnami (`cellar_floor` ×3; ściana
# rysuje się nad nimi – WallView jest dalej w drzewie), warstwa `Decals` (plamy `BloodStain`), `Machines` (MachineView
# na siatce 15 miejsc), `Fx` (rozbryzgi); ofiara idąca do Maszyny (tylko wizualnie – logicznie Maszyna już pracuje)
# w warstwie `walk_layer` nad ścianą (ustawia Piwnica).
# Pozycje miejsc: snapshot `floor.cells[i].x/y` (lewy górny róg komórki, balance `floor.*`), Maszyna stoi środkiem
# dolnej krawędzi w środku dolnej krawędzi swoich komórek. Krew ograniczona: kafle `_reduced`, plamy i rozbryzgi
# ukryte natychmiast. Dane wyłącznie ze snapshotu i zdarzeń.
class_name FloorView
extends Control

signal machine_pressed(machine_id: int)

const MACHINE := preload("res://scenes/ui/components/machine_view.tscn")
const STAIN := preload("res://scenes/ui/components/blood_stain.tscn")
const DAMNED := preload("res://scenes/ui/components/damned.tscn")
const FLOOR_POS := Vector2(60, 60)
const SCALE := 3
const PLINTH_H := 48.0  # wysokość podestu bryły 2/4 Gniazd (px ekranu, siatka ×3)

var _tiles: TextureRect
var _decals: Control
var _plinth_layer: Control
var _machines: Control
## Warstwa dla ofiar idących do Maszyny (nad ścianą); brak → własna warstwa.
var walk_layer: Control = null
var _fx: Control
var _views: Dictionary = {}  # machine id → MachineView
var _plinths: Dictionary = {}  # machine id → podest bryły 2/4 Gniazd (M5)
var _cell: Vector2 = Vector2.ZERO
var _walks: Array[Dictionary] = []  # {node, from, to, t, total}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tiles = UiAssets.sprite(&"cellar_floor")
	_tiles.position = FLOOR_POS
	add_child(_tiles)
	_plinth_layer = _layer(&"Plinths")
	_decals = _layer(&"Decals")
	_machines = _layer(&"Machines")
	_fx = _layer(&"Fx")
	_cell = Vector2(float(DB.balance.get_value("floor.cell_w_px", 0)), float(DB.balance.get_value("floor.cell_h_px", 0)))
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _apply_blood())
	EventBus.life_started.connect(func(_p: Dictionary) -> void: _reset())
	_apply_blood()


func _layer(n: StringName) -> Control:
	var c := Control.new()
	c.name = n
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


func _reset() -> void:
	for w in _walks:
		(w["node"] as Node).queue_free()
	for layer in [_plinth_layer, _decals, _machines, _fx]:
		UiBits.clear(layer)
	_views.clear()
	_plinths.clear()
	_walks.clear()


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
			_views[id] = v
		else:
			v.sync(m)
		v.position = _base_of(m.get("cells", []), cells) - Vector2(MachineView.SIZE.x * 0.5, MachineView.SIZE.y)
		if (m.get("cells", []) as Array).size() > 1 and not _plinths.has(id):
			_plinths[id] = _plinth(m.get("cells", []), cells)
	for id: int in _views.keys():
		if not seen.has(id):
			(_views[id] as Node).queue_free()
			_views.erase(id)
	for id: int in _plinths.keys():
		if not seen.has(id):
			(_plinths[id] as Node).queue_free()
			_plinths.erase(id)
	_tick_walks(delta)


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


## Podest bryły 2/4 Gniazd (M5, robocze do docelowych brył): płyta `void-2` z krawędzią `void` i blikiem `panel`
## u góry, na szerokości zajętych komórek przy ich dolnej krawędzi, pod Maszyną – widać, ile miejsca zajmuje Seria.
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
	var pad := float(SCALE * 4)
	var r := Rect2(Vector2(lo.x + pad, hi.y - PLINTH_H), Vector2(hi.x - lo.x - pad * 2, PLINTH_H - pad))
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := SchemBits.flat(Pal.VOID_2, SCALE, Vector4.ZERO, Pal.VOID)
	sb.border_width_top = SCALE * 2
	sb.border_color = Pal.VOID
	p.add_theme_stylebox_override(&"panel", sb)
	p.position = UiBits.snap(r.position, SCALE)
	p.size = UiBits.snap(r.size, SCALE)
	var hl := ColorRect.new()
	hl.color = Pal.PANEL
	hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hl.position = Vector2(SCALE, SCALE * 2)
	hl.size = Vector2(p.size.x - SCALE * 2, SCALE)
	p.add_child(hl)
	_plinth_layer.add_child(p)
	return p


func view(machine_id: int) -> MachineView:
	return _views.get(machine_id, null)


## Maszyna pod punktem ekranu (upuszczenie przeciąganej ofiary) albo −1.
func machine_at(global_pos: Vector2) -> int:
	for id: int in _views:
		var v: MachineView = _views[id]
		if v.get_global_rect().has_point(global_pos):
			return id
	return -1


## Podświetlenia celów: machine id → preview akcji place_victim (pusty słownik = brak).
func set_targets(targets: Dictionary) -> void:
	for id: int in _views:
		(_views[id] as MachineView).set_target(targets.get(id, {}))


## Plama pod Maszyną po zabójstwie (rozrzut czysto wizualny, deterministyczny z hash(id ofiary)).
func add_stain(machine_id: int, victim_id: int) -> void:
	var v := view(machine_id)
	if v == null:
		return
	var sp: Array = DB.balance.get_value("ui.stain_spread_px", [0, 0])  # Q-049: rozrzut plamy (px ekranu)
	var spread := Vector2(float(sp[0]), float(sp[1])) if sp.size() >= 2 else Vector2.ZERO
	var span := Vector2i(int(spread.x) * 2 + 1, int(spread.y) + 1)
	var off := Vector2(absi(hash("%d:x" % victim_id)) % span.x - spread.x,
		absi(hash("%d:y" % victim_id)) % span.y)
	var s := STAIN.instantiate() as BloodStain
	_decals.add_child(s)
	s.setup(victim_id, v.base_point() + off)


## Rozbryzg na klatce wyniku (tylko krew pełna; „Ogranicz ruch” – bez rozbryzgu).
func add_splash(machine_id: int) -> void:
	var v := view(machine_id)
	if v == null or Settings.blood_mode != &"full" or Settings.reduce_motion:
		return
	var r := UiAssets.sprite(&"gore_splash")
	r.position = UiBits.snap(v.position + MachineView.SIZE * 0.5 - r.size * 0.5, SCALE)
	_fx.add_child(r)
	var a := UiAnim.new(r)
	r.add_child(a)
	a.finished.connect(r.queue_free)
	if not a.play(&"gore_splash_splash", &"splash"):
		r.queue_free()


## Ofiara idzie od pierścienia do Maszyny (`machines.place_walk_s`), skokowo co `ui.walk_step_s` (Q-049), potem znika.
func walk(victim: Dictionary, from: Vector2, machine_id: int) -> void:
	var v := view(machine_id)
	var total := float(DB.balance.get_value("machines.place_walk_s", 0.0))
	if v == null or from == Vector2.INF or total <= 0.0 or Settings.reduce_motion:
		return
	var d := DAMNED.instantiate() as Damned
	d.show_plaques = false
	d.set_victim(victim)
	(walk_layer if walk_layer != null else _fx).add_child(d)
	d.position = from
	d.play_walk()
	_walks.append({"node": d, "from": from, "to": v.base_point() - Vector2(0, MachineView.SIZE.y * 0.25),
		"t": 0.0, "total": total})


func _tick_walks(delta: float) -> void:
	for w in _walks.duplicate():
		w["t"] = float(w["t"]) + delta
		var total := float(w["total"])
		var step_s := maxf(0.01, float(DB.balance.get_value("ui.walk_step_s", 0.25)))
		var steps := maxi(1, floori(total / step_s))
		var k := mini(steps, floori(float(w["t"]) / step_s))
		var p: Vector2 = (w["from"] as Vector2).lerp(w["to"], float(k) / steps)
		(w["node"] as Control).position = UiBits.snap(p, SCALE)
		if float(w["t"]) >= total:
			(w["node"] as Node).queue_free()
			_walks.erase(w)


func _apply_blood() -> void:
	UiAssets.set_sprite(_tiles, &"cellar_floor" if Settings.blood_mode == &"full" else &"cellar_floor_reduced")
	_fx.visible = Settings.blood_mode == &"full"
