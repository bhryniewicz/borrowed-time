# THE MACHINE – drzewko Maszyny (M10; makieta machine-hd-screen.png / sekcja „Ekrany · Perki w grze” systemu
# designu – D56; spec docs/grafika/ekrany/upgrade_tree.md; D3, D132). Pełny ekran 1920×1080 nad Piwnicą (TopLayer):
# górny pasek 96 px, pole rysunku (28,120) 1372×936 z przesuwanym światem 960×700 ×2/×3 (siatka `wall-seam` co 16
# px rysunku), napęd w środku, 4 gałęzie DRIVE/SPRING/HOOK/FLOOR, 70 zębatek (`GearNode`), rury z piaskiem
# (`sand_flow.gdshader` w kierunku `run.upgrades.flow`), plakietki wartości i cen, przyciski ×2/×3/CENTER, minimapa,
# podpowiedzi; prawy panel 492 px: piasek, `NodeCard`, `THIS LIFE · TOTALS`, `BACK TO THE CELLAR`.
# Dane: `snapshot.run.upgrades` (stany, ceny, flow, totals), definicje węzłów (geometria `pos`, `kind`, `rank`, ikony)
# z `UpgradeTreeSystem.all_defs()`, akcje `buy_upgrade` (preview: `total`, `why_disabled`). INSTALL / Enter →
# `GameAPI.decide(buy_upgrade {node})`; BACK / Esc → `close_screen` (pauzę `upgrade_tree` robi akcja).
# Sterowanie: przeciąganie, kółko = ×2/×3, C = CENTER, strzałki = sąsiad w tym kierunku, Enter = INSTALL.
# Instalacja: rura od rodzica wypełnia się piaskiem w 5 krokach (`progress` shadera), zębatka zaczyna się kręcić
# (taśma Animatora), błysk płytki `cog_install_flash` (Animator). „Ogranicz ruch”: rury od razu pełne, wzór stoi,
# zębatki na klatce 0.
# E5 (D190, wzorzec v3 `full/upgradetree`, `machine-detail/tree`): pod rurami nowe tło pola
# `upgrade_tree_field_bg` (ilustracja v3 1364×928, kafelkowana i przesuwana razem z rysunkiem), bez prostokąta
# `void`; siatka `wall-seam` przygaszona (GRID_A); w górnym pasku awatar demona fazy `run.demon_phase` w ramce `scab`.
# D241 (feedback 14.11, Q-292): węzły z `requires_all` (tor środkowy na pierścieniach 2/4/6) – zablokowane dostają pod
# plakietką rząd kwadracików wymagań (wypełniony `blood` = zamontowany, pusty = brak), podpowiedź i karta węzła listę
# `REQUIRES · n / m` z kwadracikami (wzór Drzewa Blizn); rury jednokierunkowe (`one_way_to`, bok → środek, koniec toru
# → KEYSTONE) mają strzałkę kierunku `bone` z obrysem `void` na środku najdłuższego odcinka. Wymagania: `requirements`
# z `preview` akcji `buy_upgrade`, bez akcji – `requires_all` definicji + stany węzłów ze snapshotu (tylko odczyt).
# D255 (Q-317): ceny w walutach gałęzi – `cost` {blood, souls, sand_s} i `currency` ze snapshotu / `preview` (pole
# `price` to już tylko dopłata piasku). Plakietka ceny pod węzłem (×3) i karta: chipy `CogBits.cost_row` – kropla
# Krwi (ramka `blood`) / płomyk Duszy (ramka `bone`) + osobny chip klepsydry przy dopłacie NOTABLE/KEYSTONE; brak
# środków (`why_disabled` need_blood / need_souls / need_sand) – ta liczba `alarm`. W górnym pasku legenda walut
# gałęzi (`RED = BLOOD · WHITE = SOULS`): chip waluty z ilością teraz i nazwami gałęzi, które nią płacą (mapa
# gałąź → waluta z `currency` węzłów snapshotu). Ilość odświeża `currency_changed` bez przebudowy planszy.
class_name UpgradeTreeScreen
extends Control

signal close_requested

const SAND_FLOW := preload("res://shaders/sand_flow.gdshader")
const TOP_H := 96
const FIELD := Rect2(28, 120, 1372, 936)  # z ramką 4 px `ink`
const FIELD_B := 4
const SIDE := Rect2(1428, 96, 492, 984)
const WORLD := Vector2(960, 700)  # rysunek (balance.json → upgrade_tree.geometry)
const GRID := 16
const PIPE := 5  # V, ściana, wnętrze ×2, V (px rysunku)
const FILL_STEPS := 5
const FILL_S := 0.625  # Animator, Q-195: 5 kroków × 1/8 s – piasek wpada w rytmie wzoru `sand_flow` (8 kroków/s)
const LABEL_W := 144
const MAP_SIZE := Vector2(248, 204)
const MAP_PAD := Vector2(8, 32)
const TOTALS_CELL_W := 190  # dwie kolumny w ramce 398 px
const TOTALS_VALUE_W := 52  # wartość wyrównana do prawej (`-15%`, `+15 S`)
const FIELD_BG := &"upgrade_tree_field_bg"
const GRID_A := 0.35  # siatka rysunku przygaszona na tle v3
const BADGE := Vector2(72, 72)

var zoom := 3
var selected := "hub"

var _defs: Dictionary = {}  # id → to_json() definicji
var _order: Array[String] = []
var _states: Dictionary = {}  # id → state
var _prices: Dictionary = {}
var _costs: Dictionary = {}  # id → cost {blood, souls, sand_s} (D255)
var _curs: Dictionary = {}  # id → currency węzła
var _whys: Dictionary = {}  # id → why_disabled akcji buy_upgrade (need_blood / need_souls / need_sand)
var _cur_ls: Dictionary = {}  # waluta → Label ilości w legendzie
var _flow: Dictionary = {}
var _up: Dictionary = {}
var _pan := Vector2.ZERO
var _clip: Control
var _bg: TextureRect
var _world: Control
var _pipes: PipeLayer
var _sand: Control
var _nodes: Control
var _labels: Control
var _fx: Control
var _top: HBoxContainer
var _side: VBoxContainer
var _card: NodeCard
var _map: MiniMap
var _zoom_row: HBoxContainer
var _dirty := true
var _drag_from := Vector2.INF
var _drag_pan := Vector2.ZERO
var _dragged := false
var _sig := ""  # D237: stan węzłów z ostatniej przebudowy (płynący piasek przebudowuje tylko przy zmianie)
var _time_ls: Array[Label] = []  # liczniki piasku (górny pasek, panel)
var _fill: Dictionary = {}  # id węzła → czas od instalacji (s)
var _sand_rects: Array = []  # [ColorRect, id dziecka, indeks segmentu, liczba segmentów]
var _gears: Dictionary = {}  # id → GearNode


class PipeLayer:
	extends Control
	## {a, b (px rysunku), st: full/open/locked}
	var segs: Array = []
	var flanges: Array = []  # [punkt, poziomo?, st]
	var joints: Array = []  # [punkt, st]
	var arrows: Array = []  # D241: [punkt, kierunek (oś), st] – rura jednokierunkowa
	var z := 3

	func _draw() -> void:
		var s := float(z)
		var seam := Color(Pal.WALL_SEAM, GRID_A)  # E5: siatka przygaszona na tle v3 (bez prostokąta `void`)
		var gx := 0
		while gx * GRID <= WORLD.x:
			draw_rect(Rect2(Vector2(gx * GRID, 0) * s, Vector2(1, WORLD.y) * s), seam)
			gx += 1
		var gy := 0
		while gy * GRID <= WORLD.y:
			draw_rect(Rect2(Vector2(0, gy * GRID) * s, Vector2(WORLD.x, 1) * s), seam)
			gy += 1
		var order := {"locked": 0, "open": 1, "full": 2}
		var sorted := segs.duplicate()
		sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return order[a["st"]] < order[b["st"]])
		for sg: Dictionary in sorted:  # obrys i ściany najpierw – zagięcia się zlewają
			_casing(sg, s)
		for sg: Dictionary in sorted:
			_inner(sg, s)
		# E5b (v3): bez kołnierzy przy węzłach – rury wchodzą prosto pod bolce kafla
		for j: Array in joints:
			var p2: Vector2 = j[0]
			draw_rect(Rect2((p2 - Vector2(3, 3)) * s, Vector2(7, 7) * s), Pal.VOID)
			draw_rect(Rect2((p2 - Vector2(2, 2)) * s, Vector2(5, 5) * s), _wall(str(j[1])))
			draw_rect(Rect2(p2 * s, Vector2(1, 1) * s), Pal.FLESH_DARK)  # nit – blik żelaza
		for ar: Array in arrows:  # D241: grot schodkami – obrys `void`, wnętrze `bone`
			_chevron(ar[0], ar[1], s, 4, Pal.VOID)
			_chevron(ar[0], ar[1], s, 3, Pal.BONE)

	## Grot w kierunku `d` (oś): kolumny 1 px wzdłuż `d`, połowa wysokości maleje o 1 – czubek w `c + d × (half − 1)`.
	func _chevron(c: Vector2, d: Vector2, s: float, half: int, col: Color) -> void:
		var pr := Vector2(-d.y, d.x)
		for k in half + 1:
			var at := c + d * (k - 1)
			var h := half - k
			var a := at - pr * h
			var b := at + pr * h
			var r := Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs() + Vector2.ONE)
			draw_rect(Rect2(r.position * s, r.size * s), col)

	## E5b (v3): połączenie zamontowanych węzłów – „lina” w kolorze kości (ściany `bone-shade`, wnętrze – piasek
	## w kolorach kości); pozostałe – ciemna rura żelazna `panel` bez kreskowania.
	static func _wall(st: String) -> Color:
		return Pal.BONE_SHADE if st == "full" else Pal.PANEL

	## Prostokąt rury wzdłuż odcinka: wiersze −2…+2 wokół osi, końce przedłużone o 2 px (zagięcia).
	static func box(a: Vector2, b: Vector2, lo: int, hi: int, ext: int) -> Rect2:
		if is_equal_approx(a.y, b.y):
			var x0 := minf(a.x, b.x) - ext
			return Rect2(Vector2(x0, a.y + lo), Vector2(absf(b.x - a.x) + 2 * ext + 1, hi - lo + 1))
		var y0 := minf(a.y, b.y) - ext
		return Rect2(Vector2(a.x + lo, y0), Vector2(hi - lo + 1, absf(b.y - a.y) + 2 * ext + 1))

	func _casing(sg: Dictionary, s: float) -> void:
		var r := box(sg["a"], sg["b"], -2, 2, 2)
		draw_rect(Rect2(r.position * s, r.size * s), Pal.VOID)
		var w := box(sg["a"], sg["b"], -1, 1, 1)
		draw_rect(Rect2(w.position * s, w.size * s), _wall(str(sg["st"])))

	func _inner(sg: Dictionary, s: float) -> void:
		var r := box(sg["a"], sg["b"], 0, 1, 1)
		var st := str(sg["st"])
		draw_rect(Rect2(r.position * s, r.size * s), Pal.PANEL if st == "locked" else Pal.VOID_2)


class MiniMap:
	extends Control
	signal jump(world_px: Vector2)
	var dots: Array = []  # [pos rysunku, kolor, rozmiar]
	var view := Rect2()  # widoczny wycinek w px rysunku

	func area() -> Rect2:
		return Rect2(MAP_PAD, size - MAP_PAD - Vector2(8, 8))

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Pal.INK)
		draw_rect(Rect2(Vector2(3, 3), size - Vector2(6, 6)), Pal.VOID_2)
		var a := area()
		var k := minf(a.size.x / WORLD.x, a.size.y / WORLD.y)
		var o := a.position + (a.size - WORLD * k) * 0.5
		for d: Array in dots:
			var p: Vector2 = o + (d[0] as Vector2) * k
			var sz := float(d[2])
			draw_rect(Rect2((p - Vector2(sz, sz) * 0.5).floor(), Vector2(sz, sz)), d[1])
		var v := Rect2(o + view.position * k, view.size * k).intersection(Rect2(a.position - Vector2(2, 2),
			a.size + Vector2(4, 4)))
		for e: Rect2 in GearNode._ring(Rect2(v.position.floor(), v.size.floor()), 2.0):
			draw_rect(e, Pal.BONE)

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed \
				and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var a := area()
			var k := minf(a.size.x / WORLD.x, a.size.y / WORLD.y)
			var o := a.position + (a.size - WORLD * k) * 0.5
			jump.emit(((e as InputEventMouseButton).position - o) / k)
			accept_event()


func setup(args: Dictionary) -> void:
	var m := str(args.get("node", ""))
	if m != "":
		selected = m


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for d: MachineNodeDef in UpgradeTreeSystem.all_defs():
		_defs[String(d.id)] = d.to_json()
		_order.append(String(d.id))
	var bg := ColorRect.new()
	bg.color = Pal.VOID
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_build_field()
	add_child(_top_bar())
	_build_side()
	for s: Signal in [EventBus.upgrade_installed, EventBus.upgrade_tree_reset,
			EventBus.settings_changed, EventBus.life_started]:
		s.connect(func(_p: Dictionary) -> void: _dirty = true)
	EventBus.sand_changed.connect(_on_sand)
	EventBus.currency_changed.connect(_on_currency)
	EventBus.upgrade_installed.connect(_on_installed)
	_center_on(_pos(selected))
	refresh()
	ScreenFit.attach(self)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_dirty = true
	elif what == NOTIFICATION_VISIBILITY_CHANGED:
		_end_drag()


## D237: piasek płynie (`flow` 4×/s) – licznik `m:ss` bez przebudowy; plansza tylko gdy zmienił się stan węzłów.
func _on_sand(p: Dictionary) -> void:
	if str(p.get("reason", "")) != "flow" or _nodes_sig() != _sig:
		_dirty = true
	var t := Hourglass.format_mmss(Run.sand_ticks)
	for l: Label in _time_ls:
		if is_instance_valid(l):
			l.text = t


## D255: ilość Krwi/Dusz w legendzie od razu; plansza tylko, gdy zmienił się stan węzłów (`poor` ↔ `available`).
func _on_currency(_p: Dictionary) -> void:
	_update_legend()
	if _nodes_sig() != _sig:
		_dirty = true


func _update_legend() -> void:
	for cur: String in _cur_ls:
		var l: Label = _cur_ls[cur]
		if is_instance_valid(l):
			l.text = str(Run.blood if cur == "blood" else Run.souls)


## Stan węzłów + dostępność `buy_upgrade` (np. `poor`, gdy piasek spadł poniżej ceny) – tylko odczyt.
func _nodes_sig() -> String:
	var up: Dictionary = (Run.snapshot() if Run.is_alive else {}).get("upgrades", {})
	var acts := PackedStringArray()
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"buy_upgrade":
			acts.append("%s:%s:%s" % [a["params"].get("node", ""), a.get("enabled", false), a.get("why_disabled", "")])
	return JSON.stringify(up.get("nodes", [])) + "|".join(acts)


func _process(delta: float) -> void:
	if _dirty:
		refresh()
	if not _fill.is_empty():
		for id: String in _fill.keys():
			_fill[id] = float(_fill[id]) + delta
			if float(_fill[id]) >= FILL_S:
				_fill.erase(id)
				_on_sand_arrived(id)
		_update_fill()


# --- dane ------------------------------------------------------------------------------------------------------

func refresh() -> void:
	_dirty = false
	var snap := Run.snapshot() if Run.is_alive else {}
	_up = snap.get("upgrades", {})
	_states.clear()
	_prices.clear()
	_costs.clear()
	_curs.clear()
	_whys.clear()
	for n: Dictionary in _up.get("nodes", []):
		_states[str(n["id"])] = str(n.get("state", "locked"))
		_prices[str(n["id"])] = float(n.get("price", 0))
		_costs[str(n["id"])] = n.get("cost", {})
		_curs[str(n["id"])] = str(n.get("currency", ""))
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"buy_upgrade" and not bool(a.get("enabled", false)):
			_whys[str(a["params"].get("node", ""))] = str(a.get("why_disabled", ""))
	_flow = _up.get("flow", {})
	_sig = _nodes_sig()
	_time_ls.clear()
	if not _defs.has(selected):
		selected = "hub"
	_build_world()
	_build_top()
	_build_panel()


func _node(id: String) -> Dictionary:
	var n: Dictionary = (_defs.get(id, {}) as Dictionary).duplicate()
	n["state"] = _states.get(id, "installed" if id == "hub" else "locked")
	n["price"] = _prices.get(id, float(n.get("cost_sand_s", 0)))
	if _costs.has(id):
		n["cost"] = _costs[id]
		n["currency"] = _curs.get(id, "")
	n["installed_count"] = int(_up.get("count", 0))
	return n


func _action(id: String) -> Dictionary:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"buy_upgrade" and str(a["params"].get("node", "")) == id:
			return a
	return {}


## Węzeł do karty: preview akcji (available/poor – z `total`), inaczej definicja + `total_preview` systemu.
func _card_node(id: String) -> Dictionary:
	var act := _action(id)
	if not act.is_empty():
		var n: Dictionary = (act.get("preview", {}) as Dictionary).duplicate()
		n["installed_count"] = int(_up.get("count", 0))
		return n
	var n2 := _node(id)
	if Run.upgrades != null and id != "hub":
		n2["total"] = Run.upgrades.total_preview(StringName(id))
	return n2


func _pos(id: String) -> Vector2:
	var p: Array = (_defs.get(id, {}) as Dictionary).get("pos", [WORLD.x / 2, WORLD.y / 2])
	return Vector2(float(p[0]), float(p[1]))


# --- pole rysunku ----------------------------------------------------------------------------------------------

func _build_field() -> void:
	var frame := Panel.new()
	frame.position = FIELD.position
	frame.size = FIELD.size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override(&"panel", SchemBits.flat(Pal.VOID, FIELD_B, Vector4.ZERO))
	add_child(frame)
	_clip = Control.new()
	_clip.position = FIELD.position + Vector2(FIELD_B, FIELD_B)
	_clip.size = FIELD.size - Vector2(FIELD_B, FIELD_B) * 2
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_STOP
	_clip.gui_input.connect(_on_field_input)
	add_child(_clip)
	# tło pola v3 (tileowalne): kafelki przesuwane razem z rysunkiem (`_apply_pan`), zawsze pokrywają całe pole
	_bg = TextureRect.new()
	_bg.texture = UiAssets.texture(FIELD_BG)
	_bg.stretch_mode = TextureRect.STRETCH_TILE
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiAssets.apply_filter(_bg, FIELD_BG)
	_bg.size = _clip.size + _tile() * 2.0
	_clip.add_child(_bg)
	_world = Control.new()
	_world.mouse_filter = Control.MOUSE_FILTER_PASS
	_clip.add_child(_world)
	_pipes = PipeLayer.new()
	_pipes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.add_child(_pipes)
	_sand = Control.new()
	_sand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.add_child(_sand)
	_nodes = Control.new()
	_nodes.mouse_filter = Control.MOUSE_FILTER_PASS
	_world.add_child(_nodes)
	_labels = Control.new()
	_labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.add_child(_labels)
	_fx = Control.new()
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.add_child(_fx)
	# ×2 / ×3 / CENTER – prawy górny róg pola
	_zoom_row = UiBits.hbox(8)
	_zoom_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.add_child(_zoom_row)
	# podpowiedzi – lewy dolny róg
	var hints := UiBits.hbox(8)
	for k in ["UI_UT_HINT_DRAG", "UI_UT_HINT_CLICK", "UI_UT_HINT_ENTER", "UI_UT_HINT_C"]:
		var p := SchemBits.box(Pal.VOID_2, 3, Vector4(10, 4, 10, 4))
		var l := UiBits.label(tr(k), &"LabelLabel", Pal.BONE_SHADE)
		l.uppercase = true
		p.add_child(l)
		hints.add_child(p)
	hints.position = Vector2(16, _clip.size.y - 16 - 34)
	_clip.add_child(hints)
	_map = MiniMap.new()
	_map.size = MAP_SIZE
	_map.position = _clip.size - MAP_SIZE - Vector2(16, 16)
	_map.mouse_filter = Control.MOUSE_FILTER_STOP
	_map.jump.connect(func(p: Vector2) -> void: _center_on(p))
	var ml := UiBits.label(tr("UI_UT_MAP"), &"LabelLabel", Pal.BONE_SHADE)
	ml.position = Vector2(12, 6)
	_map.add_child(ml)
	_clip.add_child(_map)


func _build_zoom_row() -> void:
	UiBits.clear(_zoom_row)
	for z: int in [2, 3]:
		_zoom_row.add_child(_chip("×%d" % z, zoom == z, _set_zoom.bind(z)))
	_zoom_row.add_child(_chip(tr("UI_UT_CENTER"), false, func() -> void: _center_on(_pos("hub"))))
	_zoom_row.reset_size()
	_zoom_row.position = Vector2(_clip.size.x - 16 - _zoom_row.size.x, 16)


## 15.11: przełącznik zoomu / CENTER – tabliczka bez lampki (PlaqueButton 64 px); wybrany zoom – na stałe `_hover`.
func _chip(text: String, on: bool, cb: Callable) -> PlaqueButton:
	var b := PlaqueButton.make_plain(text, Vector2(0, 64))
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = true
	b.set_pressed_no_signal(on)
	b.pressed.connect(cb)
	return b


func _build_world() -> void:
	var z := zoom
	_world.size = WORLD * z
	_pipes.size = _world.size
	_pipes.z = z
	_build_pipes()
	UiBits.clear(_nodes)
	UiBits.clear(_labels)
	_gears.clear()
	for id: String in _order:
		var n := _node(id)
		var g := GearNode.new()
		g.hold = _fill.has(id)  # Q-195: zębatka rusza dopiero, gdy piasek dojdzie rurą
		g.setup(n, str(n["state"]), z, id == selected)
		var c := float(g.canvas_px())
		g.position = (_pos(id) - Vector2(c, c) * 0.5).floor() * z
		g.picked.connect(_on_picked)
		g.tooltip_text = "%s · %s" % [CogBits.name_of(n), CogBits.node_value(n, false)] if id != "hub" \
			else CogBits.name_of(n)
		var reqs := _requirements(id) if id != "hub" and str(n["state"]) != "installed" else []
		if not reqs.is_empty():  # D241: wymagania w podpowiedzi (kwadraciki – GearNode._make_custom_tooltip)
			g.requirements = reqs
		# samouczek modalny (D250): napęd `upgrade_hub`, każda zębatka `cog_<id>`, pierwsza do kupienia `cog_open`
		TutorialHint.tag(g, "upgrade_hub" if id == "hub" else "cog_%s" % id)
		if str(n["state"]) == "available":
			TutorialHint.tag(g, "cog_open")
		_nodes.add_child(g)
		_gears[id] = g
		if id != "hub":
			_labels.add_child(_node_labels(n, c))
	_build_zoom_row()
	_apply_pan()
	_update_map()


## Plakietki pod węzłem: wartość (z nazwą przy NOTABLE/KEYSTONE) i cena przy dostępnych (tylko ×3 – przy ×2 cena jest
## w karcie). Cena bez piasku `alarm`. Zablokowane – wartość `flesh`.
func _node_labels(n: Dictionary, canvas: float) -> Control:
	var st := str(n["state"])
	var col := UiBits.vbox(4)
	col.size = Vector2(LABEL_W, 0)
	col.position = Vector2(_pos(str(n["id"])).x * zoom - LABEL_W / 2.0,
		(_pos(str(n["id"])).y + canvas / 2.0) * zoom + 4)
	var val := CogBits.node_value(n)
	if CogBits.kind_of(n) == "keystone" and zoom == 3:  # NOTABLE w środku toru – nazwa tylko w karcie (sąsiedzi)
		val = "%s %s" % [CogBits.name_of(n), val]
	var vp := CogBits.plaque(val, Pal.FLESH if st == "locked" else Pal.BONE)
	var head := UiBits.hbox(6)
	head.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	head.add_child(vp)
	col.add_child(head)
	if st == "locked":  # D241: węzeł środkowy – kwadraciki wymagań obok wartości (wyraźnie zablokowany)
		var reqs := _requirements(str(n["id"]))
		if not reqs.is_empty() and not req_met(reqs):
			var marks := req_marks(reqs, 12 if zoom == 3 else 8)
			marks.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			head.add_child(marks)
	if zoom == 3 and st in ["available", "poor"]:  # D255: chipy ceny w walucie gałęzi (+ dopłata piasku)
		var pp := CogBits.cost_row(n, str(_whys.get(str(n["id"]), "")) if st == "poor" else "")
		pp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pp.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_child(pp)
	return col


# --- rury ------------------------------------------------------------------------------------------------------

func _build_pipes() -> void:
	var segs: Array = []
	var flanges: Array = []
	var joints: Array = []
	var arrows: Array = []
	for c: Node in _sand.get_children():
		c.queue_free()
	_sand_rects.clear()
	var hub := _pos("hub")
	var done := {}
	for a_id: String in _order:
		for b_v: Variant in (_defs[a_id] as Dictionary).get("neighbors", []):
			var b_id := str(b_v)
			if not _defs.has(b_id):
				continue
			var key := a_id + "|" + b_id if a_id < b_id else b_id + "|" + a_id
			if done.has(key):
				continue
			done[key] = true
			var ia: bool = _states.get(a_id, "") == "installed" or a_id == "hub"
			var ib: bool = _states.get(b_id, "") == "installed" or b_id == "hub"
			var st := "full" if ia and ib else ("open" if ia or ib else "locked")
			# kierunek piasku: od rodzica w drzewie BFS (`flow`)
			var from := a_id
			var to := b_id
			if str(_flow.get(a_id, "")) == b_id:
				from = b_id
				to = a_id
			elif str(_flow.get(b_id, "")) != a_id and _pos(b_id).distance_to(hub) < _pos(a_id).distance_to(hub):
				from = b_id
				to = a_id
			var pts := _route(from, to)
			for i in pts.size() - 1:
				segs.append({"a": pts[i], "b": pts[i + 1], "st": st})
				if st == "full":
					_add_sand(pts[i], pts[i + 1], to, i, pts.size() - 1)
			if pts.size() == 3:
				joints.append([pts[1], st])
			var one_way := _one_way(a_id, b_id)
			if one_way != "":  # D241: strzałka od węzła źródłowego (`one_way_to`) do sąsiada
				var best := 0
				for i in pts.size() - 1:
					if (pts[i + 1] - pts[i]).length() > (pts[best + 1] - pts[best]).length():
						best = i
				var dv: Vector2 = ((pts[best + 1] as Vector2) - (pts[best] as Vector2)).normalized()
				if one_way != from:
					dv = -dv
				arrows.append([(((pts[best] as Vector2) + (pts[best + 1] as Vector2)) * 0.5).round(), dv.round(), st])
			for end: Array in [[from, pts[0], pts[1]], [to, pts[pts.size() - 1], pts[pts.size() - 2]]]:
				var nid: String = end[0]
				var c := float(CogBits.canvas_of(_defs[nid]))
				var p: Vector2 = end[1]
				var q: Vector2 = end[2]
				var d := (q - p).normalized()
				flanges.append([(p + d * (c / 2.0 - 1.0)).round(), absf(d.x) > 0.5, st])
	_pipes.segs = segs
	_pipes.flanges = flanges
	_pipes.joints = joints
	_pipes.arrows = arrows
	_pipes.queue_redraw()
	_update_fill()


## D241: węzeł źródłowy rury jednokierunkowej między a i b (ten, którego `one_way_to` zawiera sąsiada) albo "".
func _one_way(a_id: String, b_id: String) -> String:
	if ((_defs[a_id] as Dictionary).get("one_way_to", []) as Array).has(b_id):
		return a_id
	if ((_defs[b_id] as Dictionary).get("one_way_to", []) as Array).has(a_id):
		return b_id
	return ""


## D241: wymagania węzła [{id, installed, name}] – z `preview.requirements` akcji, inaczej `requires_all` definicji
## i stany węzłów ze snapshotu (odczyt – reguła dostępności jest w UpgradeTreeSystem).
func _requirements(id: String, from_action := false) -> Array:
	var act := _action(id) if from_action else {}
	var src: Array = ((act.get("preview", {}) as Dictionary).get("requirements", []) as Array).duplicate() \
		if not act.is_empty() else []
	if src.is_empty():
		for r: Variant in (_defs.get(id, {}) as Dictionary).get("requires_all", []):
			src.append({"id": str(r), "installed": _states.get(str(r), "") == "installed"})
	var out: Array = []
	for r: Dictionary in src:
		var rid := str(r.get("id", ""))
		var rn := _node(rid) if _defs.has(rid) else {}
		out.append({"id": rid, "installed": bool(r.get("installed", false)),
			"name": "%s %s" % [CogBits.name_of(rn), CogBits.node_value(rn, false)] if not rn.is_empty() else rid})
	return out


static func req_met(reqs: Array) -> bool:
	return reqs.all(func(r: Dictionary) -> bool: return bool(r.get("installed", false)))


## Rząd kwadracików wymagań (D241; wzór Drzewa Blizn): `ink`, zamontowany – `blood` z blikiem `bone-shade`,
## brakujący – `void-2` z obwódką `flesh-dark`. `px` – bok kwadratu (px ekranu).
static func req_marks(reqs: Array, px := 12) -> HBoxContainer:
	var row := UiBits.hbox(4)
	for r: Dictionary in reqs:
		row.add_child(req_mark(bool(r.get("installed", false)), px))
	return row


## Lista wymagań: `REQUIRES · n / m` (`flesh`) + wiersz na wymaganie (kwadracik 20 px, nazwa `bone` / `flesh`).
static func req_list(reqs: Array) -> VBoxContainer:
	var have := 0
	for r: Dictionary in reqs:
		if bool(r.get("installed", false)):
			have += 1
	var v := UiBits.vbox(6)
	var h := UiBits.label(TranslationServer.translate("UI_TIP_REQ_FMT").format({"have": have, "n": reqs.size()}),
		&"LabelLabel", Pal.FLESH)
	h.uppercase = true
	v.add_child(h)
	for r: Dictionary in reqs:
		var on := bool(r.get("installed", false))
		var row := UiBits.hbox(10)
		row.alignment = BoxContainer.ALIGNMENT_BEGIN
		row.add_child(req_mark(on, 20))
		var l := UiBits.label(str(r.get("name", r.get("id", ""))), &"LabelLabel", Pal.BONE if on else Pal.FLESH)
		l.uppercase = true
		row.add_child(l)
		v.add_child(row)
	return v


static func req_mark(on: bool, px := 12) -> Control:
	var box := ColorRect.new()
	box.color = Pal.INK
	box.custom_minimum_size = Vector2(px, px)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b := 2
	var ring := ColorRect.new()
	ring.color = Pal.BLOOD if on else Pal.FLESH_DARK
	ring.position = Vector2(b, b)
	ring.size = Vector2(px - 2 * b, px - 2 * b)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(ring)
	var inner := ColorRect.new()
	inner.color = Pal.BONE_SHADE if on else Pal.VOID_2
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if on:  # blik w lewym górnym rogu
		inner.position = Vector2(b, b)
		inner.size = Vector2(b, b)
	else:
		inner.position = Vector2(2 * b, 2 * b)
		inner.size = Vector2(maxf(1, px - 4 * b), maxf(1, px - 4 * b))
	box.add_child(inner)
	return box


## Trasa rury tylko poziomo/pionowo: prosto albo z jednym zagięciem – najpierw wzdłuż osi gałęzi od węzła bliżej
## napędu (hub → k=0 innego toru, koniec toru → keystone).
func _route(a_id: String, b_id: String) -> Array:
	var a := _pos(a_id)
	var b := _pos(b_id)
	if is_equal_approx(a.x, b.x) or is_equal_approx(a.y, b.y):
		return [a, b]
	var hub := _pos("hub")
	var near := a
	var far := b
	var far_id := b_id
	if b.distance_to(hub) < a.distance_to(hub):
		near = b
		far = a
		far_id = a_id
	var br := str((_defs[far_id] as Dictionary).get("branch", ""))
	var elbow := Vector2(far.x, near.y) if br in ["drive", "spring"] else Vector2(near.x, far.y)
	return [a, elbow, b]


## Piasek we wnętrzu odcinka (2 px) – ColorRect z `sand_flow`; kolory z Pal, kierunek a→b.
func _add_sand(a: Vector2, b: Vector2, child: String, idx: int, count: int) -> void:
	var r := PipeLayer.box(a, b, 0, 1, 0)
	var horiz := is_equal_approx(a.y, b.y)
	var cr := ColorRect.new()
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cr.position = r.position * zoom
	cr.size = r.size * zoom
	var m := ShaderMaterial.new()
	m.shader = SAND_FLOW
	m.set_shader_parameter(&"col_empty", Pal.VOID_2)  # E5b: „lina” v3 – kość z ciemniejszymi ogniwami
	m.set_shader_parameter(&"col_sand", Pal.BONE)
	m.set_shader_parameter(&"col_grain", Pal.BONE_SHADE)
	m.set_shader_parameter(&"col_dark", Pal.FLESH)
	m.set_shader_parameter(&"size_px", r.size)
	var d := (b - a).normalized()
	m.set_shader_parameter(&"dir", Vector2(signf(d.x), 0) if horiz else Vector2(0, signf(d.y)))
	m.set_shader_parameter(&"frozen", Settings.reduce_motion)
	m.set_shader_parameter(&"progress", 1.0)
	cr.material = m
	_sand.add_child(cr)
	_sand_rects.append([cr, child, idx, count])


## Wypełnianie rury do świeżo zamontowanego węzła: 5 kroków na FILL_S, odcinki po kolei.
func _update_fill() -> void:
	for e: Array in _sand_rects:
		var cr := e[0] as ColorRect
		if not is_instance_valid(cr):
			continue
		var p := 1.0
		if _fill.has(str(e[1])):
			p = floorf(float(_fill[str(e[1])]) / FILL_S * FILL_STEPS) / FILL_STEPS
		var seg_p := clampf(p * int(e[3]) - int(e[2]), 0.0, 1.0)
		(cr.material as ShaderMaterial).set_shader_parameter(&"progress", seg_p)


# --- przesuwanie, skala, wybór ---------------------------------------------------------------------------------

func _on_field_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_drag_from = mb.position
				_drag_pan = _pan
				_dragged = false
			else:
				_drag_from = Vector2.INF
		elif mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_set_zoom(3 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 2, mb.position)
	elif e is InputEventMouseMotion and _drag_from != Vector2.INF:
		# Puszczenie LPM nad zębatką (GearNode zjada zwolnienie) nie dociera do pola – bez wciśniętego LPM
		# przeciąganie się kończy, plansza nie jedzie za kursorem.
		if ((e as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			_end_drag()
			return
		var mp := (e as InputEventMouseMotion).position
		if not _dragged and mp.distance_to(_drag_from) >= 8.0:
			_dragged = true
		if _dragged:
			_pan = _drag_pan + (mp - _drag_from)
			_apply_pan()


func _end_drag() -> void:
	_drag_from = Vector2.INF
	_dragged = false


func _on_picked(id: String) -> void:
	var was_drag := _dragged
	_end_drag()  # `picked` = puszczenie LPM na zębatce – koniec gestu
	if was_drag:
		return
	_select(id)


func _select(id: String, follow := false) -> void:
	if id == selected or not _defs.has(id):
		return
	selected = id
	if follow:
		_ensure_visible(id)
	refresh()


func _set_zoom(z: int, anchor := Vector2.INF) -> void:
	if z == zoom:
		return
	var a := _clip.size * 0.5 if anchor == Vector2.INF else anchor
	var world_pt := (a - _pan) / zoom
	zoom = z
	_pan = a - world_pt * zoom
	refresh()


func _center_on(world_px: Vector2) -> void:
	_pan = _clip.size * 0.5 - world_px * zoom
	_apply_pan()


func _ensure_visible(id: String) -> void:
	var p := _pos(id) * zoom + _pan
	var m := 160.0
	if p.x < m or p.y < m or p.x > _clip.size.x - m or p.y > _clip.size.y - m:
		_center_on(_pos(id))


func _apply_pan() -> void:
	var ws := WORLD * zoom
	var margin := 96.0
	_pan.x = clampf(_pan.x, _clip.size.x - ws.x - margin, margin) if ws.x + 2 * margin > _clip.size.x \
		else (_clip.size.x - ws.x) * 0.5
	_pan.y = clampf(_pan.y, _clip.size.y - ws.y - margin, margin) if ws.y + 2 * margin > _clip.size.y \
		else (_clip.size.y - ws.y) * 0.5
	_pan = _pan.floor()
	_world.position = _pan
	var t := _tile()
	_bg.position = Vector2(fposmod(_pan.x, t.x), fposmod(_pan.y, t.y)) - t
	_update_map()


func _update_map() -> void:
	if _map == null:
		return
	var dots: Array = []
	for id: String in _order:
		var st := str(_states.get(id, "installed" if id == "hub" else "locked"))
		var col := Pal.PANEL
		match st:
			"installed":
				col = Pal.BONE
			"available":
				col = Pal.FLESH
			"poor":
				col = Pal.FLESH_DARK
		if id == selected:
			col = Pal.BONE_SHADE
		dots.append([_pos(id), col, 8.0 if id == "hub" else 4.0])
	_map.dots = dots
	_map.view = Rect2(-_pan / zoom, _clip.size / zoom)
	_map.queue_redraw()


## Strzałki: sąsiad w danym kierunku (rury), Enter: INSTALL, C: CENTER.
func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not (e as InputEventKey).pressed:
		return
	var k := (e as InputEventKey).keycode
	var dir := Vector2.ZERO
	match k:
		KEY_LEFT:
			dir = Vector2.LEFT
		KEY_RIGHT:
			dir = Vector2.RIGHT
		KEY_UP:
			dir = Vector2.UP
		KEY_DOWN:
			dir = Vector2.DOWN
		KEY_ENTER, KEY_KP_ENTER:
			_install(selected)
			get_viewport().set_input_as_handled()
			return
		KEY_C:
			_center_on(_pos(selected))
			get_viewport().set_input_as_handled()
			return
		_:
			return
	var best := ""
	var best_score := 0.5
	for nv: Variant in (_defs[selected] as Dictionary).get("neighbors", []):
		var v := _pos(str(nv)) - _pos(selected)
		var sc := v.normalized().dot(dir)
		if sc > best_score + 0.001 or (best != "" and is_equal_approx(sc, best_score)
				and v.length() < (_pos(best) - _pos(selected)).length()):
			best_score = sc
			best = str(nv)
	if best != "":
		_select(best, true)
	get_viewport().set_input_as_handled()


func _install(id: String) -> void:
	var act := _action(id)
	if act.is_empty() or not bool(act.get("enabled", false)):
		return
	GameAPI.decide({"id": "buy_upgrade", "params": {"node": id}})


## Montaż (Q-195, przyczyna → skutek): piasek płynie rurą od rodzica przez FILL_S, zębatka czeka na klatce 0 taśmy
## `_spin`; gdy piasek dojdzie – błysk płytki wg rodzaju węzła i start obrotu. „Ogranicz ruch”: od razu stan końcowy
## (rura pełna, obrót stoi na klatce 0, bez błysku).
func _on_installed(p: Dictionary) -> void:
	var id := str(p.get("id", ""))
	if Settings.reduce_motion:
		return
	_fill[id] = 0.0
	var g0: GearNode = _gears.get(id, null)
	if g0 != null:
		g0.hold = true


func _on_sand_arrived(id: String) -> void:
	var g: GearNode = _gears.get(id, null)
	if g != null:
		g.release()
	var kind := CogBits.kind_of(g.node) if g != null else "normal"
	var flash := StringName("cog_install_flash" + ("" if kind == "normal" else "_" + kind))
	if not UiAssets.has(flash):
		flash = &"cog_install_flash"
	if g == null or UiAssets.sprite_frames(flash) == null:
		return
	var r := TextureRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# kadr błysku na ekranie = kadr zębatki × (klatka błysku / grafika zębatki) – v3: 158/128, pixel art: 32/32
	var gk := kind if CogBits.PLATE.has(kind) else "normal"
	var gear := UiAssets.texture(StringName("cog_gear_%s_installed" % gk)).get_size()
	var box := Vector2(CogBits.CANVAS[kind], CogBits.CANVAS[kind]) * zoom * (_frame_px(flash) / gear.x)
	r.position = (_pos(id) * zoom - box * 0.5).floor()
	var anim := UiAnim.new(r)
	_fx.add_child(r)
	r.add_child(anim)
	if not UiAssets.show_in(r, anim, flash, box.round()):
		r.queue_free()
		return
	anim.finished.connect(r.queue_free)


## Szerokość klatki taśmy (px) z SpriteFrames – manifest A1 może jeszcze nie być scalony (stary `size`).
func _frame_px(id: StringName) -> float:
	var sf := UiAssets.sprite_frames(id)
	var a := UiAssets.anim_name(id)
	if sf != null and sf.has_animation(a) and sf.get_frame_count(a) > 0:
		return sf.get_frame_texture(a, 0).get_size().x
	return float(UiAssets.frame_size(id).x)


## Rozmiar kafla tła na ekranie (plik × display_scale).
func _tile() -> Vector2:
	return (UiAssets.texture(FIELD_BG).get_size() * UiAssets.display_scale(FIELD_BG)).max(Vector2.ONE)


# --- górny pasek -----------------------------------------------------------------------------------------------

func _top_bar() -> Control:
	var bar := PanelContainer.new()
	bar.size = Vector2(1920, TOP_H)
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := SchemBits.flat(Pal.VOID_2, 0, Vector4(32, 8, 32, 8))
	sb.border_width_bottom = 4
	sb.border_color = Pal.INK
	bar.add_theme_stylebox_override(&"panel", sb)
	_top = UiBits.hbox(32)
	_top.alignment = BoxContainer.ALIGNMENT_BEGIN
	bar.add_child(_top)
	return bar


func _build_top() -> void:
	UiBits.clear(_top)
	var badge := SchemBits.box(Pal.SCAB, 4, Vector4(0, 0, 0, 0), Pal.INK)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ph := J4Bits.demon_phase(Run.snapshot() if Run.is_alive else {})
	badge.add_child(UiAssets.boxed(J4Bits.demon_mini(ph), BADGE))
	_top.add_child(badge)
	var t := UiBits.vbox(2)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var title := UiBits.label(tr("ACTION_OPEN_UPGRADE_TREE"), &"LabelPlaque")
	title.uppercase = true
	title.add_theme_color_override(&"font_shadow_color", Pal.SCAB)
	title.add_theme_constant_override(&"shadow_offset_x", 3)
	title.add_theme_constant_override(&"shadow_offset_y", 3)
	t.add_child(title)
	t.add_child(UiBits.label(tr("UI_UT_SUB"), &"LabelBody", Pal.FLESH))
	_top.add_child(t)
	var pill := SchemBits.box(Pal.BONE, 3, Vector4(16, 8, 16, 8))
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pr := UiBits.hbox(10)
	pr.add_child(UiAssets.boxed(&"ui_hourglass_small", Vector2(14, 16)))
	var tl := UiBits.label(Hourglass.format_mmss(Run.sand_ticks), &"LabelDark")  # D237: bez `TIME PAUSED`
	_time_ls.append(tl)
	pr.add_child(tl)
	pill.add_child(pr)
	_top.add_child(pill)
	_top.add_child(_legend())
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.add_child(sp)
	var cogs := SchemBits.box(Pal.VOID, 3, Vector4(14, 8, 14, 8), Pal.PANEL)
	cogs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var cr := UiBits.hbox(12)
	cr.add_child(UiAssets.boxed(&"icon_cog_hub", Vector2(32, 32)))
	cr.add_child(UiBits.label(tr("UI_UT_COGS_FMT").format({"n": int(_up.get("count", 0)),
		"total": int(_up.get("total", _order.size() - 1))}), &"LabelTitle"))
	cogs.add_child(cr)
	_top.add_child(cogs)


## D255: legenda walut gałęzi – chip na walutę (ramka w kolorze waluty: RED = BLOOD, WHITE = SOULS), ikona,
## ilość teraz, nazwy gałęzi płacących tą walutą (z `currency` węzłów snapshotu). Tryb `formula` – bez legendy.
func _legend() -> Control:
	var row := UiBits.hbox(12)
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_cur_ls.clear()
	var by_cur := {}
	for id: String in _order:
		var cur := str(_curs.get(id, ""))
		var b := str((_defs.get(id, {}) as Dictionary).get("branch", ""))
		if cur not in ["blood", "souls"] or b == "":
			continue
		var names: PackedStringArray = by_cur.get(cur, PackedStringArray())
		var bn := CogBits.branch_name(b)
		if not names.has(bn):
			names.append(bn)
		by_cur[cur] = names
	for cur: String in ["blood", "souls"]:
		if not by_cur.has(cur):
			continue
		var chip := SchemBits.box(Pal.VOID, 3, Vector4(10, 4, 12, 4), CogBits.currency_ring(cur))
		chip.mouse_filter = Control.MOUSE_FILTER_PASS
		chip.tooltip_text = tr("UI_UT_LEGEND_TIP_%s" % cur.to_upper())
		var r := UiBits.hbox(8)
		r.add_child(UiAssets.boxed(CogBits.CUR_ICON[cur], (CogBits.CUR_ICON_PX[cur] as Vector2) * 1.5))
		var amt := UiBits.label(str(Run.blood if cur == "blood" else Run.souls), &"LabelTitle")
		_cur_ls[cur] = amt
		r.add_child(amt)
		var bl := UiBits.label(" · ".join(by_cur[cur]), &"LabelLabel", Pal.BONE_SHADE)
		bl.uppercase = true
		r.add_child(bl)
		chip.add_child(r)
		row.add_child(chip)
	return row


# --- prawy panel -----------------------------------------------------------------------------------------------

func _build_side() -> void:
	var side := PanelContainer.new()
	side.position = SIDE.position
	side.size = SIDE.size
	side.clip_contents = true
	side.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := SchemBits.flat(Pal.VOID_2, 0, Vector4(28, 20, 28, 24))
	sb.border_width_left = 4
	sb.border_color = Pal.INK
	side.add_theme_stylebox_override(&"panel", sb)
	_side = UiBits.vbox(16)
	side.add_child(_side)
	add_child(side)


func _build_panel() -> void:
	UiBits.clear(_side)
	var sbox := _sand_box()
	TutorialHint.tag(sbox, "upgrade_sand")  # samouczek modalny (D250)
	_side.add_child(sbox)
	_card = NodeCard.new()
	_card.install_requested.connect(_install)
	TutorialHint.tag(_card, "upgrade_card")  # samouczek modalny (D250): karta zębatki – koszt, INSTALL
	_side.add_child(_card)
	var cn := _card_node(selected)
	if selected != "hub":
		cn["requirements"] = _requirements(selected, true)  # D241: z nazwami do listy w karcie
	_card.show_node(cn, _action(selected), Hourglass.sand_s())
	_side.add_child(_totals_box())
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_side.add_child(sp)
	var back := PlaqueButton.make("‹ " + tr("UI_BACK"), Vector2(0, 64))
	back.tooltip_text = tr("UI_BACK_TO_CELLAR") + " · " + tr("UI_ESC")
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(func() -> void: close_requested.emit())
	_side.add_child(back)


## `SAND LEFT` + timer 64 + `LIFE n` (D237: piasek płynie – timer odświeża `_on_sand`).
func _sand_box() -> Control:
	var box := SchemBits.box(Pal.PANEL, 3, Vector4(20, 8, 20, 10))
	var col := UiBits.vbox(2)
	var l := UiBits.label(tr("HUD_SAND_LEFT"), &"LabelLabel", Pal.BONE_SHADE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(l)
	var r := UiBits.hbox(16)
	r.add_child(UiAssets.boxed(&"ui_hourglass_small", Vector2(28, 32)))
	var tl := UiBits.label(Hourglass.format_mmss(Run.sand_ticks), &"LabelTimer")
	_time_ls.append(tl)
	r.add_child(tl)
	col.add_child(r)
	var m := UiBits.label(tr("UI_LIFE_FMT").format({"n": Run.life_index}), &"LabelLabel", Pal.BONE_SHADE)
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(m)
	box.add_child(col)
	return box


## `THIS LIFE · TOTALS` – suma premii z drzewka na stat (`run.upgrades.totals`), w jednostkach tabeli (przelicznik
## z definicji węzła tego statu). Kolejność: gałęzie i tory jak w danych; `–` = brak.
func _totals_box() -> Control:
	var box := SchemBits.box(Pal.VOID, 3, Vector4(16, 10, 16, 12), Pal.PANEL)
	var col := UiBits.vbox(8)
	var head := UiBits.hbox(8)
	var hl := UiBits.label(tr("UI_UT_TOTALS"), &"LabelLabel", Pal.BONE_SHADE)
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hl)
	head.add_child(UiBits.label(tr("UI_UT_COGS_N_FMT").format({"n": int(_up.get("count", 0))}), &"LabelLabel",
		Pal.BONE_SHADE))
	col.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 12)
	grid.add_theme_constant_override(&"v_separation", 4)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var totals: Dictionary = _up.get("totals", {})
	var seen := {}
	for id: String in _order:
		var n: Dictionary = _defs[id]
		var stat := str(n.get("stat", ""))
		if stat == "" or seen.has(stat):
			continue
		seen[stat] = true
		var cell := UiBits.hbox(6)
		cell.custom_minimum_size = Vector2(TOTALS_CELL_W, 0)
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		cell.tooltip_text = CogBits.stat_name(n)  # pełna nazwa; w kolumnie krótka (`UI_UT_SHORT_<KOD>`)
		cell.add_child(UiAssets.boxed(CogBits.icon_id(n), Vector2(16, 16)))
		var nl := UiBits.label(CogBits.short_name(n), &"LabelLabel", Pal.BONE_SHADE)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_child(nl)
		var txt := "–"
		if totals.has(stat) and not is_zero_approx(float(totals[stat])):
			txt = CogBits.value_text(float(totals[stat]) * CogBits.shown_scale(n), str(n.get("unit", "")))
		var vl := UiBits.label(txt, &"LabelLabel", Pal.BONE if txt != "–" else Pal.FLESH_DARK)
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		vl.custom_minimum_size = Vector2(TOTALS_VALUE_W, 0)
		cell.add_child(vl)
		grid.add_child(cell)
	col.add_child(grid)
	box.add_child(col)
	return box
