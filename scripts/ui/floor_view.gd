# Posadzka Piwnicy (makieta ScreenCellar `drawFloor`, `.cl-obj`): kafle 3/4 z rynnami (`cellar_floor` ×3; ściana
# rysuje się nad nimi – WallView jest dalej w drzewie), warstwa `Decals` (plamy `BloodStain`), `Machines` (MachineView
# na siatce 15 miejsc), `Fx` (rozbryzgi); ofiara idąca do Maszyny (tylko wizualnie – logicznie Maszyna już pracuje)
# w warstwie `walk_layer` nad ścianą (ustawia Piwnica).
# Pozycje miejsc: snapshot `floor.cells[i].x/y` (lewy górny róg komórki, balance `floor.*`), Maszyna stoi środkiem
# dolnej krawędzi w środku dolnej krawędzi swoich komórek. Krew ograniczona: kafle `_reduced`, plamy i rozbryzgi
# ukryte natychmiast. Dane wyłącznie ze snapshotu i zdarzeń.
# M6: pomocnicy (HelperView 32×48 ×2 przy lewej krawędzi płyty swojej Maszyny, warstwa `Helpers`) i karty Ocalonych
# (SurvivorCard nad płytą, przesunięta w prawo – w `card_layer` nad ścianą); odczyt przez SurvivorBits co 1/4 s.
class_name FloorView
extends Control

signal machine_pressed(machine_id: int)
signal machine_double_pressed(machine_id: int)  # Z12: panel szczegółów
signal helper_pressed(helper_id: int)

const HINT_GAP := 4  # min. odstęp między dymkami celów (px ekranu)
const HINT_MAX_LIFT := 240  # bezpiecznik pętli rozsuwania
const MACHINE := preload("res://scenes/ui/components/machine_view.tscn")
const STAIN := preload("res://scenes/ui/components/blood_stain.tscn")
const DAMNED := preload("res://scenes/ui/components/damned.tscn")
const HELPER := preload("res://scenes/ui/components/helper_view.tscn")
const CARD := preload("res://scenes/ui/components/survivor_card.tscn")
const CARD_GAP := 40  # karta: dolna krawędź 40 px nad płytą Maszyny (nad paskiem cyklu), środkiem nad Maszyną
const M6_EVERY_S := 0.25
## Pomocnik przy lewej krawędzi płyty Maszyny: prawa krawędź kontrolki na x płyty + HELPER_DX
## (autor 19–20.11: Maszyny ≈157 px – pomocnik dalej od bryły).
const HELPER_DX := -13
const FETCH_BELOW_RING := 48  # pomocnik staje pod ofiarą przy pierścieniu (pod plakietką Ciężaru), px ekranu
const FLOOR_POS := Vector2(60, 60)
## Piwnica v4 (Z05, D222): tło całego pola 1548×1080 (`cellar_floor_v4`) – dawne `cellar_floor` leży w nim w (66, 4)
## px pliku, więc lewy górny róg tła v4 w świecie = FLOOR_POS − V4_OFF × display_scale (współrzędne świata bez zmian).
const V4_OFF := Vector2(66, 4)
const SCALE := 3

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
var _walks: Array[Damned] = []  # ofiary w drodze do Maszyny (same znikają po tweenie)
## M6: warstwa kart Ocalonych (nad ścianą; ustawia Piwnica), pomocnicy na posadzce
var card_layer: Control = null
var _helpers: Control
var _helper_views: Dictionary = {}  # helper id → HelperView
var _cards: Dictionary = {}  # survivor id → SurvivorCard
var _m6_t := 0.0
var _expanded := -1  # karta Ocalonego rozwinięta (jedna naraz); jedyna karta – zawsze rozwinięta


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tiles = UiAssets.sprite(&"cellar_floor_v4")
	_tiles.position = bg_origin()
	add_child(_tiles)
	_plinth_layer = _layer(&"Plinths")
	_decals = _layer(&"Decals")
	_machines = _layer(&"Machines")
	_helpers = _layer(&"Helpers")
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
		if is_instance_valid(w):
			w.queue_free()
	for layer in [_plinth_layer, _decals, _machines, _helpers, _fx]:
		UiBits.clear(layer)
	for c: Node in _cards.values():
		c.queue_free()
	_cards.clear()
	_helper_views.clear()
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
	_stagger_hints()
	_m6_t += delta
	if _m6_t >= M6_EVERY_S:
		_m6_t = 0.0
		sync_m6()


## M6: pomocnicy przy Maszynach i karty Ocalonych (snapshot `run.helpers.list`, `run.survivors` – SurvivorBits).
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
	var list := SurvivorBits.survivors()
	var acts: Array = SurvivorBits.actions() if not list.is_empty() else []
	var cseen := {}
	var layer := card_layer if card_layer != null else _fx
	for s: Dictionary in list:
		var sid := int(s.get("id", -1))
		var v := view(int(s.get("machine", -1)))
		if v == null:
			continue
		cseen[sid] = true
		var c: SurvivorCard = _cards.get(sid, null)
		if c == null:
			c = CARD.instantiate() as SurvivorCard
			layer.add_child(c)
			c.expand_requested.connect(func(id: int) -> void:
				_expanded = id
				_m6_t = M6_EVERY_S)
			_cards[sid] = c
		c.expanded = list.size() == 1 or sid == _expanded
		c.sync(s, acts)
		c.reset_size()
		if c.expanded:
			c.move_to_front()
		var p := v.position + Vector2((MachineView.SIZE.x - c.size.x) * 0.5, -CARD_GAP - c.size.y)
		var right := FLOOR_POS.x + RoomBits.FIELD.x - c.size.x
		c.position = Vector2(roundf(clampf(p.x, FLOOR_POS.x, right)), roundf(maxf(p.y, FLOOR_POS.y)))
	for id: int in _cards.keys():
		if not cseen.has(id):
			(_cards[id] as Node).queue_free()
			_cards.erase(id)


func helper_view(helper_id: int) -> HelperView:
	return _helper_views.get(helper_id, null)


## Q-123: pomocnik idzie po ofiarę (`helper_fetching`) – do miejsca pod pierścieniem i z powrotem przez `fetch_s`;
## `ring_feet` – punkt stóp ofiary przy pierścieniu (WallView), INF → bez drogi.
func helper_walk(helper_id: int, ring_feet: Vector2, fetch_s: float) -> void:
	var hv := helper_view(helper_id)
	if hv == null or ring_feet == Vector2.INF:
		return
	hv.walk(UiBits.snap(ring_feet + Vector2(0, FETCH_BELOW_RING) - hv.feet(), HelperView.SCALE), fetch_s)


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


func view(machine_id: int) -> MachineView:
	return _views.get(machine_id, null)


## Maszyna pod punktem ekranu (upuszczenie przeciąganej ofiary) albo −1.
func machine_at(global_pos: Vector2) -> int:
	for id: int in _views:
		var v: MachineView = _views[id]
		if v.get_global_rect().has_point(global_pos):
			return id
	return -1


## Z12: zaznaczona Maszyna (klik Maszyny, potem ofiary) – obrys; -1 = żadna.
func set_selected_machine(machine_id: int) -> void:
	for id: int in _views:
		(_views[id] as MachineView).selected = id == machine_id


## Podświetlenia celów: machine id → preview akcji place_victim (pusty słownik = brak).
func set_targets(targets: Dictionary) -> void:
	for id: int in _views:
		(_views[id] as MachineView).set_target(targets.get(id, {}))


## Dymki celów sąsiednich Maszyn nie mogą się nakładać (recenzja M7, Tłum 5 pierścieni): od lewej, dymek, który
## nachodzi na już ustawiony, idzie pod Maszynę (naprzemiennie); gdy i tam koliduje – piętro wyżej. Czysto wizualnie.
func _stagger_hints() -> void:
	var order: Array = _views.keys()
	order.sort_custom(func(a: int, b: int) -> bool:
		var pa := (_views[a] as MachineView).position
		var pb := (_views[b] as MachineView).position
		return pa.x < pb.x or (pa.x == pb.x and pa.y < pb.y))
	var placed: Array[Rect2] = []
	for id: int in order:
		var v: MachineView = _views[id]
		if v.hint_rect_at(false).size == Vector2.ZERO:
			v.hint_below = false
			v.hint_lift = 0
			continue
		var below := false
		var lift := 0
		var r := v.hint_rect_at(false)
		if _hits(r, placed):
			r = v.hint_rect_at(true)
			below = true
			if _hits(r, placed):
				below = false
				r = v.hint_rect_at(false)
				while _hits(r, placed) and lift < HINT_MAX_LIFT:
					lift += int(r.size.y) + HINT_GAP + (int(r.size.y) + HINT_GAP) % 2
					r = v.hint_rect_at(false, lift)
		v.hint_below = below
		v.hint_lift = lift
		placed.append(r)


func _hits(r: Rect2, placed: Array[Rect2]) -> bool:
	for q: Rect2 in placed:
		if r.grow(HINT_GAP * 0.5).intersects(q.grow(HINT_GAP * 0.5)):
			return true
	return false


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
	var f0 := CellarArt.frame0(&"gore_splash_splash", &"splash")
	if f0 != null and f0.get_width() > 32:  # v3 (G5): kadr taśmy 119×99 ×1 (plama w kadrze ok. 38×32 = dawne 12×10 ×3)
		r.custom_minimum_size = Vector2(f0.get_size())
		r.size = r.custom_minimum_size
		UiAssets.linear(r)
	r.position = UiBits.snap(v.position + MachineView.SIZE * 0.5 - r.size * 0.5, SCALE)
	_fx.add_child(r)
	var a := UiAnim.new(r)
	r.add_child(a)
	a.finished.connect(r.queue_free)
	if not a.play(&"gore_splash_splash", &"splash"):
		r.queue_free()


## Ofiara idzie od pierścienia do Maszyny: ofiary v4 bez taśm – tween `ui.victim_walk_s` z kołysaniem, potem
## fade (Damned.play_walk). Ogranicz ruch – bez drogi.
func walk(victim: Dictionary, from: Vector2, machine_id: int) -> void:
	var v := view(machine_id)
	if v == null or from == Vector2.INF or Settings.reduce_motion:
		return
	var d := DAMNED.instantiate() as Damned
	d.show_plaques = false
	d.set_victim(victim)
	(walk_layer if walk_layer != null else _fx).add_child(d)
	d.position = from
	# v6: Maszyna gra `work` z ofiarą w klatkach – ofiara, która doszła, znika od razu (bez podwójnej ofiary)
	d.play_walk(v.base_point() - Vector2(0, MachineView.SIZE.y * 0.25),
		func() -> bool: return is_instance_valid(v) and v.is_working())
	for i in range(_walks.size() - 1, -1, -1):
		if not is_instance_valid(_walks[i]):
			_walks.remove_at(i)
	_walks.append(d)


## Lewy górny róg tła v4 w układzie świata (cellar.gd dopasowuje skalę świata do pola gry).
static func bg_origin() -> Vector2:
	return (FLOOR_POS - V4_OFF * UiAssets.display_scale(&"cellar_floor_v4")).round()


func _apply_blood() -> void:
	UiAssets.set_sprite(_tiles, &"cellar_floor_v4" if Settings.blood_mode == &"full" else &"cellar_floor_v4_reduced")
	_fx.visible = Settings.blood_mode == &"full"
