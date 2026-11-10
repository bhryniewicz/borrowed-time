# Ekran Drzewa Blizn – v3 1:1 (pakiet E8, 09.11.2026; wzorzec ScreenScarTree v3 z systemu designu, flow 10 /
# full/scartree; wcześniej M3 §8, D56, 03_ekrany §13, ekrany/scar_tree.md).
# Świat 720×700 ×3 = 2160×2100 px do przeciągania (mysz, strzałki, C, klik w minimapę), korzeń na ekranie (961, 724)
# jak na wzorcu. Warstwy świata: tło skóry v3 `scar_tree_bg` (emblematy gałęzi, ciemny pierścień), pierścienie
# przerywane i podziałka, rany (wyryta: obrys `ink` 20, szwy ink 32×7 + kolor gałęzi 27×3 co 28 px, `scab` 12,
# `blood` 6, blik `alarm` 2 – krew ograniczona: rdzeń `scab`, bez bliku; otwarta: ink 7 + `flesh-dark` 3 + szwy 14;
# zablokowana: kreska `panel` 6/12), lekko falujące jak filtr `#ink` wzorca. Węzły rysowane gładko (kształt
# koło / ośmiokąt / romb, cień 8 px, pierścień stanu, wewnętrzny pierścień koloru gałęzi, blik `alarm` z lewej-góry),
# ikona v3 przycięta shaderem `node_mask` i przygaszona jak filtry dimO/dimL/dimP wzorca. Nad światem winieta
# ekranu, potem pigułki ceny i nazwy Paktów. Tooltip PerkTooltip, okno resetu KEEP / RESET ALL.
# Wyrycie (G3: taśmy v3 to animacje kafla, nie ostrza – grane na węźle): rana rośnie w krokach klatek
# `scar_tree_carve`, a jasna ikona węzła odsłania się alfą tych klatek; potem błysk `carve_flash_<kształt><r>`
# (rozbielenie ikony w rytmie taśmy). Reset: `seam_burst` (`_reduced`) na kaflu korzenia + zalanie krwią ikon
# perków, które były wyryte (krew ograniczona: `flesh-dark`). „Ogranicz ruch” – od razu stan końcowy.
# Stan tylko ze snapshotu `scar_tree` i akcji (`buy_perk`, `reset_tree`, `close_scar_tree`) – UI nic nie liczy.
class_name ScarTreeScreen
extends Control

## Płótno rysowane przez ekran (rany, węzły, minimapa) – `_draw` woła `paint(self)`.
class Painter:
	extends Control
	var paint: Callable

	func _init(fn: Callable) -> void:
		paint = fn
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		paint.call(self)


const K := 3
const WORLD := Vector2i(720, 700)
const CENTER := Vector2(360, 350)
const VIEW := Rect2(0, 0, 1920, 1080)
const TOP_H := 104
const PAN_STEP := 72
const DRAG_PX := 6.0
const EDGE_MARGIN := 90.0
const PAN_TOP := 194.0
const HOME := Vector2(961, 724)  # korzeń na ekranie (wzorzec v3)
const SHAPES_META := "res://assets/sprites/scar_tree/node_shapes.json"
const BRANCH_ORDER: Array[StringName] = [&"hourglass", &"machines", &"draftsman", &"victims", &"helpers", &"gamble"]
const BEND_LINEAR := 0.18
const BEND_JUNCTION := 0.16
const BEND_PACT := 0.2
const TIP_W := 520
const MINI_DIV := 3
const NODE_MASK := preload("res://shaders/node_mask.gdshader")
const MASK_SHAPE := {"disc": 0, "oct": 1, "diamond": 2}
## Wzorzec v3 (px ekranu): promień zewnętrzny węzła wg rodzaju (koło – promień, ośmiokąt – apotema, romb – pół
## przekątnej); pierścień stanu R−4, pierścień gałęzi R−9, czarny R−13, ikona przycięta do R−14.
const R_KIND := {"minor": 43.0, "root": 49.0, "notable": 49.0, "junction": 58.0, "pact": 64.0, "capstone": 55.0}
const ICON_K := {"disc": 2.32, "oct": 2.32, "diamond": 2.6}  # bok kafla ikony / promień przycięcia (slice)
const SHADOW := Vector2(8, 8)
## Przygaszenie ikon (filtry SVG wzorca): [nasycenie, mnożnik RGB].
const DIM_OPEN := [1.0, Vector3(0.62, 0.58, 0.6)]
const DIM_LOCKED := [0.1, Vector3(0.4, 0.4, 0.45)]
const DIM_PACT := [0.5, Vector3(0.5, 0.4, 0.42)]
## Krzywe efektów na węźle (wartość na klatkę taśmy Animatora): błysk po wyryciu i zalanie przy resecie.
const FLASH_VALS := [0.0, 0.8, 0.45, 0.0]
const BURST_VALS := [0.3, 0.65, 0.9, 0.2]
const WOBBLE := 1.5  # falowanie ran (filtr `#ink` wzorca, skala 6 → ±3 px)
## Winieta ekranu (`.vig` wzorca): elipsa 70 % × 72 % w (50 %, 58 %), od 45 % do krycia .72.
const VIG_R := Vector2(1344, 778)
const VIG_C := Vector2(960, 626)
const VIG_ALPHA := 0.72
const VIG_FROM := 0.45

var _meta: Dictionary = {}
var _tree: Dictionary = {}
var _nodes: Dictionary = {}  # id → {id, pos, r, row, mshape, kind, branch, state, data}
var _lines: Array[ScarLine] = []
var _line_dst: Array[String] = []
var _pan := Vector2.ZERO
var _home := Vector2.ZERO
var _hover := ""
var _drag: Dictionary = {}
var _moved := false
var _anim: Dictionary = {}  # wyrycie: {id, frame, t, sf, anim}
var _seq: Dictionary = {}  # efekt na ikonach: {param, ids, t, durs, vals}

var _view: Control
var _world: Control
var _deco: Painter
var _ink: Painter
var _base: Painter
var _icons_layer: Control
var _tops: Painter
var _over: Control
var _icons: Dictionary = {}  # id → TextureRect
var _carve_icon: TextureRect
var _burst: TextureRect
var _frame_cache: Dictionary = {}  # klatki taśm jako osobne tekstury
var _tip: PerkTooltip
var _count: Label
var _scars: Label
var _reset_btn: Button
var _mini: Painter
var _modal: Control
var _speech: Control


func setup(_args: Dictionary) -> void:
	pass


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_meta = _load_meta()
	var bg := ColorRect.new()
	bg.color = Pal.INK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_build_view()
	_build_top()
	_build_hints()
	_build_minimap()
	_tip = PerkTooltip.new()
	_tip.visible = false
	add_child(_tip)
	_home = HOME - CENTER * K
	_set_pan(_home)
	EventBus.perk_carved.connect(_on_perk_carved)
	EventBus.tree_reset.connect(_on_tree_reset)
	EventBus.scars_changed.connect(func(_p: Dictionary) -> void: refresh())
	EventBus.tutorial_shown.connect(_on_tutorial)
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _redraw())
	refresh()


# --- dane ----------------------------------------------------------------------------------------------------------

static func _load_meta() -> Dictionary:
	var f := FileAccess.open(SHAPES_META, FileAccess.READ)
	if f == null:
		return {}
	var d: Variant = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}


## Wczytuje snapshot drzewa i przebudowuje węzły, linie, etykiety.
func refresh() -> void:
	_tree = GameAPI.snapshot().get("scar_tree", {})
	_nodes.clear()
	var root_meta: Dictionary = (_meta.get("nodes", {}) as Dictionary).get("root", {})
	_nodes["root"] = {"id": "root", "pos": CENTER, "r": int(root_meta.get("r", 14)),
		"row": int(root_meta.get("row", 0)), "mshape": str(root_meta.get("shape", "disc")), "kind": "root",
		"branch": &"root", "state": &"owned", "data": {"perk": "root", "branch": "root", "state": "carved",
			"icon_id": "icon_perk_root"}}
	for n: Dictionary in _tree.get("nodes", []):
		var id := str(n.get("perk", ""))
		var pos_a: Array = n.get("pos", [0, 0])
		var pos := Vector2(float(pos_a[0]), float(pos_a[1]))
		var m := _meta_row(id, pos, str(n.get("shape", "circle")))
		var st := str(n.get("state", "locked"))
		_nodes[id] = {"id": id, "pos": pos, "r": int(m.get("r", 12)), "row": int(m.get("row", 0)),
			"mshape": str(m.get("shape", "disc")), "kind": str(m.get("kind", "minor")),
			"branch": StringName(str(n.get("branch", ""))), "state": &"owned" if st == "carved" else StringName(st),
			"data": n}
	_build_lines()
	_sync_nodes()
	_sync_top()
	_redraw()
	if _hover != "":
		_show_tip(_hover)


## Wiersz atlasu kształtów: po id, potem po pozycji z makiety (≤ 8 px), potem po kształcie.
func _meta_row(id: String, pos: Vector2, shape: String) -> Dictionary:
	var nodes: Dictionary = _meta.get("nodes", {})
	if nodes.has(id):
		return nodes[id]
	var best: Dictionary = {}
	var best_d := 8.0
	for k: String in nodes:
		var mp: Array = (nodes[k] as Dictionary).get("mockup_pos", [0, 0])
		var d := pos.distance_to(Vector2(float(mp[0]), float(mp[1])))
		if d <= best_d:
			best_d = d
			best = nodes[k]
	if not best.is_empty():
		return best
	var kind := {"circle": "minor", "octagon": "notable", "diamond": "junction", "pact": "pact",
		"capstone": "capstone"}.get(shape, "minor") as String
	for k: String in nodes:
		if str((nodes[k] as Dictionary).get("kind", "")) == kind:
			return nodes[k]
	return {}


func _angle(p: Vector2) -> float:
	return rad_to_deg((p - CENTER).angle())


func _branch_angle(b: StringName) -> float:
	var br: Dictionary = (_meta.get("branches", {}) as Dictionary).get(String(b), {})
	return float(br.get("angle", 0.0))


static func _wrap_deg(a: float) -> float:
	return wrapf(a, -180.0, 180.0)


func _owned(id: String) -> bool:
	return _nodes.has(id) and _nodes[id]["state"] == &"owned"


func _shown_state(id: String) -> StringName:
	if not _anim.is_empty() and str(_anim["id"]) == id:
		return &"open"
	return _nodes[id]["state"]


## Promień zewnętrzny węzła w px ekranu (wzorzec v3).
func _rad(n: Dictionary) -> float:
	return float(R_KIND.get(str(n["kind"]), 43.0))


# --- rany (geometria) ------------------------------------------------------------------------------------------------

func _build_lines() -> void:
	_lines.clear()
	_line_dst.clear()
	var pacts: Array[String] = []
	var cap := ""
	for id: String in _nodes:
		var b: Dictionary = _nodes[id]
		var br: StringName = b["branch"]
		if br == &"pact":
			pacts.append(id)
		if br == &"capstone":
			cap = id
			continue
		if id == "root":
			continue
		var reqs: Array[String] = []
		for r: Dictionary in (b["data"] as Dictionary).get("requires", []):
			reqs.append(str(r.get("perk", "")))
		if reqs.is_empty() and BRANCH_ORDER.has(br):
			reqs.append("root")
		for rid in reqs:
			if not _nodes.has(rid):
				continue
			var a: Dictionary = _nodes[rid]
			var bend := 0.0
			var col: Color = Pal.BRANCH.get(br, Pal.ALARM)
			if BRANCH_ORDER.has(br):
				var sg := 1 if BRANCH_ORDER.find(br) % 2 == 1 else -1
				bend = (1 if (int(b["data"].get("tier", 1)) - 1) % 2 == 1 else -1) * sg * BEND_LINEAR
			else:
				col = Pal.BRANCH.get(a["branch"], Pal.ALARM)
				var d := _wrap_deg(_angle(b["pos"]) - _branch_angle(a["branch"]))
				if br == &"junction":
					bend = BEND_JUNCTION if d > 0.0 else -BEND_JUNCTION
				elif br == &"pact":
					bend = -BEND_PACT if d > 30.0 else (BEND_PACT if d < -30.0 else 0.0)
			# v3: rana od środka do środka (węzły ją przykrywają), jak na wzorcu
			_add_line(ScarLine.bez(a["pos"], b["pos"], bend), _edge_state(rid, id), col, id)
	_build_arcs(pacts, cap)


## Stan rany a → b (makieta render()): wyryta, gdy oba wyryte; otwarta, gdy a wyryty, a b otwarty/za drogi.
func _edge_state(a: String, b: String) -> StringName:
	var sb: StringName = _nodes[b]["state"]
	if _owned(a) and sb == &"owned":
		return ScarLine.OWNED
	if _owned(a) and (sb == &"open" or sb == &"poor"):
		return ScarLine.OPEN
	return ScarLine.LOCKED


## Łuki na okręgu Paktów: Pakt → szczyt (wymaganie, gdy ≤ 90°) i ozdobne Pakt–Pakt (bez przejścia przez szczyt).
func _build_arcs(pacts: Array[String], cap: String) -> void:
	if pacts.is_empty():
		return
	var cap_a := _angle(_nodes[cap]["pos"]) if cap != "" else 999.0
	if cap != "":
		for r: Dictionary in (_nodes[cap]["data"] as Dictionary).get("requires", []):
			var pid := str(r.get("perk", ""))
			if not _nodes.has(pid):
				continue
			var a0 := _angle(_nodes[pid]["pos"])
			var span := _wrap_deg(cap_a - a0)
			if absf(span) > 90.0:
				continue
			var rad: float = (_nodes[pid]["pos"] - CENTER).length()
			var sb: StringName = _nodes[cap]["state"]
			var st := ScarLine.OWNED if _owned(pid) and sb == &"owned" else (
				ScarLine.OPEN if _owned(pid) else ScarLine.LOCKED)
			_add_line(ScarLine.arc(CENTER, rad, a0, a0 + span), st, Pal.ALARM, cap)
	var sorted := pacts.duplicate()
	sorted.sort_custom(func(x: String, y: String) -> bool:
		return wrapf(_angle(_nodes[x]["pos"]), 0.0, 360.0) < wrapf(_angle(_nodes[y]["pos"]), 0.0, 360.0))
	for i in sorted.size():
		var x: String = sorted[i]
		var y: String = sorted[(i + 1) % sorted.size()]
		if x == y:
			continue
		var a0 := _angle(_nodes[x]["pos"])
		var span := wrapf(_angle(_nodes[y]["pos"]) - a0, 0.0, 360.0)
		if cap != "" and wrapf(cap_a - a0, 0.0, 360.0) < span:
			continue
		var rad: float = ((_nodes[x]["pos"] - CENTER).length() + (_nodes[y]["pos"] - CENTER).length()) * 0.5
		var st := ScarLine.OWNED if _owned(x) and _owned(y) else (
			ScarLine.OPEN if _owned(x) or _owned(y) else ScarLine.LOCKED)
		_add_line(ScarLine.arc(CENTER, rad, a0, a0 + span), st, Pal.ALARM, "")


func _add_line(pts: PackedVector2Array, st: StringName, col: Color, dst: String) -> void:
	_lines.append(ScarLine.new(pts, st, col))
	_line_dst.append(dst)


func _redraw() -> void:
	for p: Painter in [_deco, _ink, _base, _tops, _mini]:
		if p != null:
			p.queue_redraw()


# --- rysowanie: tło, rany ------------------------------------------------------------------------------------------

## Pierścienie przerywane wokół korzenia (`seam` 3, 14/22), dwa pełne obręcze i podziałka co 6° (co 30° grubsza).
func _paint_deco(ci: CanvasItem) -> void:
	var c := CENTER * K
	for r: float in [198.0, 330.0, 462.0, 528.0, 594.0]:
		_dash_poly(ci, _circle(c, r, 360), Pal.WALL_SEAM, 3.0, 14.0, 22.0, 0.0)
	for r: float in [894.0, 912.0]:
		ci.draw_arc(c, r, 0.0, TAU, 360, Pal.WALL_SEAM, 3.0, true)
	for k in 60:
		var a := deg_to_rad(k * 6.0)
		var dir := Vector2(cos(a), sin(a))
		if k % 5 == 0:
			ci.draw_line(c + dir * 918.0, c + dir * 939.0, Pal.PANEL, 5.0, true)
		else:
			ci.draw_line(c + dir * 913.0, c + dir * 922.0, Pal.WALL_SEAM, 3.0, true)


## Rany: poświata najechanego węzła, zablokowane, otwarte, wyryte (kolejność warstw wzorca).
func _paint_ink(ci: CanvasItem) -> void:
	if _hover != "" and _nodes.has(_hover):
		var n: Dictionary = _nodes[_hover]
		var p: Vector2 = n["pos"] * K
		ci.draw_circle(p, _rad(n) + 23.0, Color(Pal.BONE, 0.07), true, -1.0, true)
		ci.draw_circle(p, _rad(n) + 8.0, Color(Pal.BONE, 0.05), true, -1.0, true)
	var reduced := Settings.blood_mode != &"full"
	var anim_id := str(_anim.get("id", ""))
	for lv: StringName in [ScarLine.LOCKED, ScarLine.OPEN, ScarLine.OWNED]:
		for i in _lines.size():
			var l := _lines[i]
			var carving := anim_id != "" and _line_dst[i] == anim_id and l.state == ScarLine.OWNED
			if carving and lv == ScarLine.OPEN:
				_stroke(ci, _screen_pts(l.points), ScarLine.OPEN, l.color, reduced)
			elif carving and lv == ScarLine.OWNED:
				_stroke(ci, _screen_pts(l.visible_points()), ScarLine.OWNED, l.color, reduced)
			elif not carving and l.state == lv:
				_stroke(ci, _screen_pts(l.visible_points()), lv, l.color, reduced)


## Punkty świata → px ekranu świata z lekkim falowaniem (deterministycznie z położenia).
static func _screen_pts(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(p.size())
	for i in p.size():
		var q := p[i] * K
		out[i] = q + Vector2(sin(q.y * 0.031 + 1.7) + sin(q.x * 0.017 + q.y * 0.011),
			sin(q.x * 0.029 + 0.6) + sin((q.x - q.y) * 0.013)) * WOBBLE
	return out


static func _stroke(ci: CanvasItem, p: PackedVector2Array, st: StringName, col: Color, reduced: bool) -> void:
	if p.size() < 2:
		return
	if st == ScarLine.OWNED:
		_round_line(ci, p, Pal.INK, 20.0)
		_bars(ci, p, Pal.INK, 32.0, 7.0, 28.0, 14.0)
		_bars(ci, p, col, 27.0, 3.0, 28.0, 14.0)
		_round_line(ci, p, Pal.SCAB, 12.0)
		if not reduced:
			_round_line(ci, p, Pal.BLOOD, 6.0)
			var hi := PackedVector2Array()
			for q in p:
				hi.append(q - Vector2(0, 2))
			_dash_poly(ci, hi, Pal.ALARM, 2.0, 7.0, 19.0, 0.0)
	elif st == ScarLine.OPEN:
		_round_line(ci, p, Pal.INK, 7.0)
		ci.draw_polyline(p, Pal.FLESH_DARK, 3.0, true)
		_bars(ci, p, Pal.FLESH_DARK, 14.0, 3.0, 27.0, 1.5)
	else:
		_dash_poly(ci, p, Pal.PANEL, 3.0, 6.0, 12.0, 0.0)


static func _round_line(ci: CanvasItem, p: PackedVector2Array, col: Color, w: float) -> void:
	ci.draw_polyline(p, col, w, true)
	ci.draw_circle(p[0], w * 0.5, col, true, -1.0, true)
	ci.draw_circle(p[p.size() - 1], w * 0.5, col, true, -1.0, true)


## Szwy: poprzeczne kreski długości `across`, grubości `thick`, co `period` px od `first` (dasharray wzorca).
static func _bars(ci: CanvasItem, p: PackedVector2Array, col: Color, across: float, thick: float, period: float,
		first: float) -> void:
	var cum := _cumulative(p)
	var total: float = cum[cum.size() - 1]
	var s := first
	while s < total:
		var at := _at(p, cum, s)
		var d: Vector2 = at[1]
		var nrm := Vector2(-d.y, d.x) * across * 0.5
		ci.draw_line(at[0] - nrm, at[0] + nrm, col, thick, true)
		s += period


static func _dash_poly(ci: CanvasItem, p: PackedVector2Array, col: Color, w: float, on: float, off: float,
		start: float) -> void:
	if p.size() < 2:
		return
	var cum := _cumulative(p)
	var total: float = cum[cum.size() - 1]
	var s := start
	while s < total:
		var e := minf(s + on, total)
		var seg := PackedVector2Array()
		seg.append(_at(p, cum, s)[0])
		for i in p.size():
			if cum[i] > s and cum[i] < e:
				seg.append(p[i])
		seg.append(_at(p, cum, e)[0])
		ci.draw_polyline(seg, col, w, true)
		s += on + off


static func _cumulative(p: PackedVector2Array) -> PackedFloat32Array:
	var cum := PackedFloat32Array()
	cum.resize(p.size())
	var acc := 0.0
	for i in p.size():
		if i > 0:
			acc += p[i].distance_to(p[i - 1])
		cum[i] = acc
	return cum


## Punkt i kierunek (jednostkowy) na łamanej w odległości `s` od początku.
static func _at(p: PackedVector2Array, cum: PackedFloat32Array, s: float) -> Array:
	var i := 1
	while i < p.size() - 1 and cum[i] < s:
		i += 1
	var seg := cum[i] - cum[i - 1]
	var t := 0.0 if seg <= 0.0001 else clampf((s - cum[i - 1]) / seg, 0.0, 1.0)
	var d := (p[i] - p[i - 1])
	return [p[i - 1].lerp(p[i], t), d / maxf(d.length(), 0.0001)]


static func _circle(c: Vector2, r: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var a := TAU * i / n
		out.append(c + Vector2(cos(a), sin(a)) * r)
	return out


# --- rysowanie: węzły ------------------------------------------------------------------------------------------------

## Obrys kształtu (zamknięty, gęsty – od kąta 45° zgodnie ze wskazówkami): koło – promień `r`; ośmiokąt z płaskim
## bokiem u góry – apotema `r`; romb – pół przekątnej `r`.
static func _ring(shape: String, c: Vector2, r: float, n := 192) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var a := PI * 0.25 + TAU * i / n
		var rr := r
		if shape == "oct":
			var step := PI * 0.25
			rr = r / cos(a - roundf(a / step) * step)
		elif shape == "diamond":
			var step2 := PI * 0.5
			var off := PI * 0.25
			rr = (r * 0.70710678) / cos(a - off - roundf((a - off) / step2) * step2)
		out.append(c + Vector2(cos(a), sin(a)) * rr)
	return out


static func _fill(ci: CanvasItem, shape: String, c: Vector2, r: float, col: Color) -> void:
	var p := _ring(shape, c, r)
	var poly := p.slice(0, p.size() - 1)
	ci.draw_colored_polygon(poly, col)
	ci.draw_polyline(p, col, 1.0, true)  # wygładzona krawędź


## Podstawy węzłów: kolce i obwódka Paktów, cień, obrys `ink`, pierścień stanu, pierścień gałęzi, czarne wnętrze.
func _paint_base(ci: CanvasItem) -> void:
	for id: String in _nodes:
		var n: Dictionary = _nodes[id]
		var st := _shown_state(id)
		var c: Vector2 = n["pos"] * K
		var r := _rad(n)
		var sh := str(n["mshape"])
		var kind := str(n["kind"])
		var big := kind == "pact" or kind == "capstone"
		if big:
			var spike := r * (1.32 if kind == "pact" else 1.27)
			for k in 8:
				var a := deg_to_rad(22.5 + 45.0 * k)
				var d := Vector2(cos(a), sin(a))
				ci.draw_line(c + d * r * 0.98, c + d * spike, Pal.INK, 7.0, true)
				ci.draw_line(c + d * r * 0.98, c + d * spike, Pal.BLOOD if st == &"owned" else Pal.SCAB, 3.0, true)
			var ring := _ring(sh, c, r + 8.0, 96)
			if st == &"owned":
				ci.draw_polyline(ring, Pal.BLOOD, 3.0, true)
			else:
				_dash_poly(ci, ring, Pal.WALL_SEAM, 3.0, 3.0, 4.0, 0.0)
		_fill(ci, sh, c + SHADOW, r, Pal.INK)
		_fill(ci, sh, c, r, Pal.INK)
		var ring_col: Color = Pal.PANEL
		match st:
			&"owned":
				ring_col = Pal.BLOOD
			&"open":
				ring_col = Pal.BONE
			&"poor":
				ring_col = Pal.FLESH_DARK
		if big and st == &"locked":
			ring_col = Pal.SCAB
		_fill(ci, sh, c, r - 4.0, ring_col)
		if st == &"owned":
			if kind == "junction":
				_junction_halves(ci, n, c, r - 9.0)
			elif kind == "root":
				_fill(ci, sh, c, r - 9.0, Pal.BLOOD)
			elif big:
				_fill(ci, sh, c, r - 9.0, Pal.SCAB)
			else:
				_fill(ci, sh, c, r - 9.0, Pal.BRANCH.get(n["branch"], Pal.BLOOD))
		_fill(ci, sh, c, r - 13.0, Pal.INK)


## Wewnętrzny pierścień zbiegu: lewa połowa – kolor pierwszej ścieżki, prawa – drugiej (wzorzec: CLOCKWORK HEART).
func _junction_halves(ci: CanvasItem, n: Dictionary, c: Vector2, r: float) -> void:
	var cols: Array[Color] = []
	for q: Dictionary in (n["data"] as Dictionary).get("requires", []):
		var pid := str(q.get("perk", ""))
		if _nodes.has(pid):
			cols.append(Pal.BRANCH.get(_nodes[pid]["branch"], Pal.BLOOD))
	if cols.is_empty():
		cols.append(Pal.BLOOD)
	var top := c + Vector2(0, -r)
	var bot := c + Vector2(0, r)
	ci.draw_colored_polygon(PackedVector2Array([top, c + Vector2(-r, 0), bot]), cols[0])
	ci.draw_colored_polygon(PackedVector2Array([top, c + Vector2(r, 0), bot]), cols[cols.size() - 1])


## Nad ikonami: czarny obrys ikony, przerywany pierścień gałęzi (otwarty / za drogi), blik `alarm` z lewej-góry
## (wyryty), narożniki najechanego węzła.
func _paint_tops(ci: CanvasItem) -> void:
	for id: String in _nodes:
		var n: Dictionary = _nodes[id]
		var st := _shown_state(id)
		var c: Vector2 = n["pos"] * K
		var r := _rad(n)
		var sh := str(n["mshape"])
		ci.draw_polyline(_ring(sh, c, r - 14.0), Pal.INK, 3.0, true)
		if st == &"open" or st == &"poor":
			var dc: Color = Pal.BRANCH.get(n["branch"], Pal.ALARM)
			if st == &"poor":
				dc = Pal.SCAB
			_dash_poly(ci, _ring(sh, c, r - 9.0), dc, 3.0, 3.0, 6.0, 0.0)
		elif st == &"owned":
			_highlight(ci, sh, c, r, 1.57 if sh == "diamond" else 1.46)
	if _hover != "" and _nodes.has(_hover):
		var hn: Dictionary = _nodes[_hover]
		var hc: Vector2 = hn["pos"] * K
		var e := _rad(hn) + 11.0
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var corner := hc + q * e
			var arm := PackedVector2Array([corner - Vector2(q.x * 15.0, 0), corner, corner - Vector2(0, q.y * 15.0)])
			ci.draw_polyline(arm, Pal.INK, 8.0)
			ci.draw_polyline(arm, Pal.BONE, 4.0)


## Blik `alarm` 3 px na pierścieniu R−5,5 – tylko w trójkącie lewego-górnego rogu (przyprostokątne `leg`·R).
static func _highlight(ci: CanvasItem, shape: String, c: Vector2, r: float, leg: float) -> void:
	var o := c - Vector2(r, r)
	var run := PackedVector2Array()
	for q in _ring(shape, c, r - 5.5):
		if (q.x - o.x) + (q.y - o.y) <= leg * r:
			run.append(q)
		elif run.size() > 1:
			ci.draw_polyline(run, Pal.ALARM, 3.0, true)
			run = PackedVector2Array()
		else:
			run.clear()
	if run.size() > 1:
		ci.draw_polyline(run, Pal.ALARM, 3.0, true)


## Ikony v3 przycięte do kształtu i przygaszone wg stanu; pigułki ceny; nazwy Paktów (nad winietą).
func _sync_nodes() -> void:
	UiBits.clear(_icons_layer)
	UiBits.clear(_over)
	_icons.clear()
	for id: String in _nodes:
		var n: Dictionary = _nodes[id]
		var st := _shown_state(id)
		var c: Vector2 = n["pos"] * K
		var r := _rad(n)
		var big := str(n["kind"]) == "pact" or str(n["kind"]) == "capstone"
		var ic := _node_icon(StringName(str((n["data"] as Dictionary).get("icon_id", "icon_perk_root"))), n)
		var dim: Array = []
		if st == &"open" or st == &"poor":
			dim = DIM_OPEN
		elif st == &"locked":
			dim = DIM_PACT if big else DIM_LOCKED
		if not dim.is_empty():
			var mat := ic.material as ShaderMaterial
			mat.set_shader_parameter(&"sat", dim[0])
			mat.set_shader_parameter(&"mul", dim[1])
		_icons_layer.add_child(ic)
		_icons[id] = ic
		_apply_seq(id)
		var below := c.y + r + 11.0
		if st == &"open" or st == &"poor":
			var pill := UiBits.panel(&"PanelPillPoor" if st == &"poor" else &"PanelPill")
			var row := UiBits.hbox(6)
			row.add_child(UiAssets.boxed(&"icon_scar", Vector2(22, 22)))
			row.add_child(UiBits.label(str(int((n["data"] as Dictionary).get("price", 0))), &"LabelLabel",
				Pal.ALARM if st == &"poor" else Pal.BONE))
			pill.add_child(row)
			_over.add_child(pill)
			pill.reset_size()
			pill.position = Vector2(roundf(c.x - pill.size.x * 0.5), roundf(below))
			below += pill.size.y + 8.0
		if big:
			var goal := UiBits.panel(&"PanelGoalOn" if st == &"owned" else &"PanelGoal")
			var gl := UiBits.label(tr(str((n["data"] as Dictionary).get("name_key", ""))), &"LabelLabel",
				Pal.BONE if st == &"owned" else Pal.FLESH)
			gl.uppercase = true
			goal.add_child(gl)
			_over.add_child(goal)
			goal.reset_size()
			var gy := c.y - r - 26.0 - goal.size.y if str(n["kind"]) == "capstone" else maxf(below, c.y + r + 26.0)
			goal.position = Vector2(roundf(c.x - goal.size.x * 0.5), roundf(gy))


## Ikona-kafel v3 (slice): bok `ICON_K` × promień przycięcia R−14, maska kształtu `node_mask`, filtr liniowy.
func _node_icon(id: StringName, n: Dictionary) -> TextureRect:
	var clip := _rad(n) - 14.0
	var sh := str(n["mshape"])
	var side := float(ICON_K.get(sh, 2.32)) * clip
	var ic := UiAssets.boxed(id, Vector2(side, side), false)
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if UiAssets.is_art(id) \
		else CanvasItem.TEXTURE_FILTER_LINEAR
	ic.position = n["pos"] * K - Vector2(side, side) * 0.5
	var mat := ShaderMaterial.new()
	mat.shader = NODE_MASK
	mat.set_shader_parameter(&"shape", MASK_SHAPE.get(sh, 0))
	mat.set_shader_parameter(&"radius", clip / side)
	ic.material = mat
	return ic


# --- widok świata ----------------------------------------------------------------------------------------------------

func _build_view() -> void:
	_view = Control.new()
	_view.position = VIEW.position
	_view.size = VIEW.size
	_view.clip_contents = true
	_view.mouse_filter = Control.MOUSE_FILTER_STOP
	_view.gui_input.connect(_on_view_input)
	_view.mouse_exited.connect(func() -> void: _set_hover(""))
	add_child(_view)
	_world = _layer()
	_world.size = Vector2(WORLD * K)
	_view.add_child(_world)
	_world.add_child(UiAssets.boxed(&"scar_tree_bg", Vector2(WORLD * K), false))
	_deco = Painter.new(_paint_deco)
	_ink = Painter.new(_paint_ink)
	_base = Painter.new(_paint_base)
	_tops = Painter.new(_paint_tops)
	_icons_layer = _layer()
	for c: Control in [_deco, _ink, _base, _icons_layer, _tops]:
		c.size = Vector2(WORLD * K)
		_world.add_child(c)
	_carve_icon = TextureRect.new()
	_carve_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_carve_icon.visible = false
	_world.add_child(_carve_icon)
	_burst = TextureRect.new()
	_burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_burst.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_burst.stretch_mode = TextureRect.STRETCH_SCALE
	_burst.visible = false
	_world.add_child(_burst)
	_view.add_child(_vignette())
	_over = _layer()
	_view.add_child(_over)


## Winieta ekranu (stała względem okna, nad węzłami – jak `.vig` wzorca).
func _vignette() -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([VIG_FROM, 1.0])
	g.colors = PackedColorArray([Color(Pal.INK, 0.0), Color(Pal.INK, VIG_ALPHA)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 512
	gt.height = 512
	var r := TextureRect.new()
	r.texture = gt
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	r.position = VIG_C - VIG_R - VIEW.position
	r.size = VIG_R * 2.0
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _layer() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


# --- górny pasek, podpowiedzi, minimapa ----------------------------------------------------------------------------

func _build_top() -> void:
	var bar := UiBits.panel(&"PanelTopBarScab")
	bar.position = VIEW.position
	bar.size = Vector2(VIEW.size.x, TOP_H)
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bar)
	var row := UiBits.hbox(24)
	bar.add_child(row)
	var back := _button(tr("UI_MENU_BACK"), &"ButtonSecondary")
	back.custom_minimum_size = Vector2(0, 60)
	back.pressed.connect(_close)
	row.add_child(back)
	var ttl := UiBits.vbox(8)
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var h1 := UiBits.label(tr("UI_SCAR_TREE"), &"LabelPlaque")
	h1.uppercase = true
	CharBits.text_shadow(h1, Pal.INK, 4)
	ttl.add_child(h1)
	ttl.add_child(UiBits.label(tr("UI_SCAR_TREE_SUB"), &"LabelBody", Pal.FLESH))
	row.add_child(ttl)
	var cnt := UiBits.vbox(8)
	var ck := UiBits.label(tr("UI_PERKS"), &"LabelLabel", Pal.FLESH)
	ck.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ck.uppercase = true
	cnt.add_child(ck)
	_count = UiBits.label("", &"LabelPlaque")
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cnt.add_child(_count)
	row.add_child(cnt)
	var sc := UiBits.panel(&"PanelScoreScabSm")
	var sr := UiBits.hbox(14)
	sr.add_child(UiAssets.boxed(&"icon_scar", Vector2(44, 44)))
	var sv := UiBits.vbox(6)
	var sk := UiBits.label(tr("HUD_SCARS"), &"LabelAlarm")
	sk.uppercase = true
	sv.add_child(sk)
	_scars = UiBits.label("", &"LabelPlaque")
	sv.add_child(_scars)
	sr.add_child(sv)
	sc.add_child(sr)
	row.add_child(sc)
	_reset_btn = _button(tr("UI_RESET_TREE"), &"ButtonWarn")
	_reset_btn.custom_minimum_size = Vector2(0, 60)
	_reset_btn.pressed.connect(_open_modal)
	row.add_child(_reset_btn)
	for c: Control in [back, cnt, sc, _reset_btn]:
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _button(text: String, variation: StringName) -> Button:
	var b := Button.new()
	b.theme_type_variation = variation
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	return b


func _sync_top() -> void:
	_count.text = tr("UI_PERKS_FMT").format({"n": int(_tree.get("perks_count", 0)),
		"max": int(_tree.get("perks_max", 0))})
	_scars.text = str(int(_tree.get("scars", 0)))
	var reset := _action(&"reset_tree")
	_reset_btn.disabled = reset.is_empty() or not bool(reset.get("enabled", false))


## Podpowiedzi (`.hint` wzorca): `void-2`, krawędź 3 `ink`, wewn. 2 `panel`, cień 4; klawisz `bone-shade`/`void`.
func _build_hints() -> void:
	var row := UiBits.hbox(10)
	add_child(row)
	for pair: Array in [["UI_HINT_DRAG", "UI_HINT_MOVE"], ["UI_HINT_CLICK", "UI_HINT_CARVE"],
			["UI_HINT_C", "UI_HINT_CENTER"]]:
		var outer := PanelContainer.new()
		outer.add_theme_stylebox_override(&"panel", _flat(Pal.PANEL, Pal.INK, 3, Vector4(2, 2, 2, 2), 4))
		var p := PanelContainer.new()
		p.add_theme_stylebox_override(&"panel", _flat(Pal.VOID_2, Pal.VOID_2, 0, Vector4(10, 8, 12, 8)))
		outer.add_child(p)
		var h := UiBits.hbox(8)
		var kp := PanelContainer.new()
		kp.add_theme_stylebox_override(&"panel", _flat(Pal.BONE_SHADE, Pal.INK, 2, Vector4(6, 2, 6, 2)))
		var kl := UiBits.label(tr(pair[0]), &"LabelLabel", Pal.VOID)
		kl.uppercase = true
		kl.add_theme_color_override(&"font_shadow_color", Color(Pal.INK, 0.0))
		kp.add_child(kl)
		h.add_child(kp)
		var tl := UiBits.label(tr(pair[1]), &"LabelLabel", Pal.BONE_SHADE)
		tl.uppercase = true
		h.add_child(tl)
		p.add_child(h)
		row.add_child(outer)
	row.reset_size()
	row.position = Vector2(VIEW.position.x + 24, VIEW.end.y - 24 - row.size.y)


## StyleBoxFlat z twardą ramką; `shadow` > 0 – twardy cień `ink` przesunięty o `shadow` px.
static func _flat(bg: Color, border: Color, bw: int, pad: Vector4, shadow := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.anti_aliasing = false
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.content_margin_left = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_right = pad.z
	sb.content_margin_bottom = pad.w
	if shadow > 0:
		sb.shadow_color = Pal.INK
		sb.shadow_size = 1
		sb.shadow_offset = Vector2(shadow, shadow)
	return sb


func _build_minimap() -> void:
	var box := UiBits.panel(&"PanelContainer")
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(box)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override(&"panel", _flat(Pal.INK, Pal.INK, 0, Vector4(3, 3, 3, 3)))
	box.add_child(frame)
	var ms := Vector2(WORLD.x / float(MINI_DIV), WORLD.y / float(MINI_DIV)).floor()
	_mini = Painter.new(_paint_mini)
	_mini.custom_minimum_size = ms
	_mini.clip_contents = true
	_mini.mouse_filter = Control.MOUSE_FILTER_STOP
	_mini.gui_input.connect(_on_mini_input)
	frame.add_child(_mini)
	box.reset_size()
	box.position = VIEW.end - Vector2(24, 24) - box.size


## Minimapa (wzorzec): okrąg `seam`, rany (wyryta `blood` 2, otwarta `flesh-dark`, zablokowana `panel`), węzły 5×5
## (7×7 korzeń, Pakty, szczyt) w kolorze gałęzi / `bone` / `panel`, ramka widoku `bone` 2.
func _paint_mini(ci: CanvasItem) -> void:
	var sz: Vector2 = (ci as Control).size
	ci.draw_rect(Rect2(Vector2.ZERO, sz), Pal.VOID)
	ci.draw_arc(CENTER / MINI_DIV, 301.0 / MINI_DIV, 0.0, TAU, 96, Pal.WALL_SEAM, 1.0, true)
	for lv: StringName in [ScarLine.LOCKED, ScarLine.OPEN, ScarLine.OWNED]:
		for l in _lines:
			if l.state != lv or l.points.size() < 2:
				continue
			var pts := PackedVector2Array()
			for k in range(0, l.points.size(), 3):
				pts.append(l.points[k] / MINI_DIV)
			pts.append(l.points[l.points.size() - 1] / MINI_DIV)
			var c: Color = Pal.BLOOD if lv == ScarLine.OWNED else (Pal.FLESH_DARK if lv == ScarLine.OPEN else Pal.PANEL)
			ci.draw_polyline(pts, c, 2.0 if lv == ScarLine.OWNED else 1.1, true)
	for id: String in _nodes:
		var n: Dictionary = _nodes[id]
		var st: StringName = n["state"]
		var c: Color = Pal.BRANCH.get(n["branch"], Pal.ALARM) if st == &"owned" else (
			Pal.BONE if st == &"open" else (Pal.FLESH_DARK if st == &"poor" else Pal.PANEL))
		if st == &"owned" and n["branch"] == &"root":
			c = Pal.BLOOD
		var s := 7.0 if n["kind"] in ["pact", "capstone", "root"] else 5.0
		var rc := Rect2((n["pos"] as Vector2) / MINI_DIV - Vector2(s, s) * 0.5, Vector2(s, s))
		ci.draw_rect(rc, c)
		ci.draw_rect(rc, Pal.INK, false, 1.0)
	var div := float(K * MINI_DIV)
	var vp := Vector2(maxf(0.0, -_pan.x / div), maxf(0.0, (TOP_H - _pan.y) / div))
	var vs := Vector2(minf(sz.x, VIEW.size.x / div), (VIEW.size.y - TOP_H) / div)
	ci.draw_rect(Rect2(vp, vs), Pal.BONE, false, 2.0)


func _on_mini_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and \
			(e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var m := (e as InputEventMouseButton).position * MINI_DIV
		_set_pan(Vector2(VIEW.size.x / 2.0 - m.x * K, VIEW.size.y / 2.0 - m.y * K))


# --- przesuwanie, najechanie, klik -----------------------------------------------------------------------------------

func _set_pan(p: Vector2) -> void:
	var lo := VIEW.size - Vector2(WORLD * K) - Vector2(EDGE_MARGIN, EDGE_MARGIN)
	_pan = Vector2(clampf(p.x, lo.x, EDGE_MARGIN), clampf(p.y, lo.y, PAN_TOP)).round()
	_world.position = _pan
	if _over != null:
		_over.position = _pan
	if _mini != null:
		_mini.queue_redraw()
	if _hover != "":
		_show_tip(_hover)


func _on_view_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			_drag = {"at": mb.position, "pan": _pan}
			_moved = false
		else:
			if not _moved and not _drag.is_empty():
				var id := _node_at(mb.position)
				if id != "":
					_buy(id)
			_drag = {}
			_moved = false
	elif e is InputEventMouseMotion:
		var mm := e as InputEventMouseMotion
		if not _drag.is_empty():
			var d: Vector2 = mm.position - _drag["at"]
			if not _moved and absf(d.x) + absf(d.y) > DRAG_PX:
				_moved = true
				_set_hover("")
			if _moved:
				_set_pan(_drag["pan"] + d)
				return
		_set_hover(_node_at(mm.position))


func _node_at(view_pos: Vector2) -> String:
	if view_pos.y < TOP_H:
		return ""
	var w := view_pos - _pan
	for id: String in _nodes:
		var n: Dictionary = _nodes[id]
		var half := _rad(n) + 3.0
		var d: Vector2 = (w - (n["pos"] as Vector2) * K).abs()
		if d.x <= half and d.y <= half:
			return id
	return ""


func _set_hover(id: String) -> void:
	if id == _hover:
		return
	_hover = id
	_ink.queue_redraw()
	_tops.queue_redraw()
	if id == "":
		_tip.visible = false
		return
	_show_tip(id)


## Tooltip przy węźle (wzorzec: po prawej, a gdy brak miejsca – po lewej; zawsze w ekranie).
func _show_tip(id: String) -> void:
	if not _nodes.has(id) or not _drag.is_empty() and _moved:
		return
	var n: Dictionary = _nodes[id]
	var branch_of := {}
	for k: String in _nodes:
		branch_of[k] = _nodes[k]["branch"]
	_tip.show_node(n["data"], int(_tree.get("scars", 0)), branch_of)
	_tip.visible = true
	var s: Vector2 = (n["pos"] as Vector2) * K + _pan
	var rr := _rad(n) + 23.0
	var left := s.x + rr
	if left + TIP_W > VIEW.size.x - 12:
		left = s.x - rr - TIP_W
	var top := clampf(s.y - 110.0, TOP_H + 54.0, maxf(TOP_H + 54.0, VIEW.size.y - 12.0 - _tip.size.y))
	_tip.position = VIEW.position + Vector2(roundf(left), roundf(top))


func _buy(id: String) -> void:
	if id == "root" or not _anim.is_empty():
		return
	var a := _action(&"buy_perk", {"perk": id})
	if a.is_empty() or not bool(a.get("enabled", false)):
		_next_option(id)
		return
	GameAPI.decide({"id": "buy_perk", "params": {"perk": id}})


## M5: wyryty perk z wyborem (Remembered Drawing – rodzina): klik przełącza na następną opcję
## (`choose_perk_option`; kolejność opcji z akcji, bieżąca z `preview.current`).
func _next_option(id: String) -> void:
	var opts: Array = []
	var cur := ""
	for o: Dictionary in GameAPI.available_actions():
		if o["id"] == &"choose_perk_option" and str(o["params"].get("perk", "")) == id:
			opts.append(o)
			cur = str((o.get("preview", {}) as Dictionary).get("current", cur))
	if opts.is_empty():
		return
	var i := 0
	for k in opts.size():
		if str(opts[k]["params"]["option"]) == cur:
			i = k
	var nxt: Dictionary = opts[(i + 1) % opts.size()]
	if bool(nxt.get("enabled", false)):
		GameAPI.decide({"id": "choose_perk_option", "params": nxt["params"]})
		_show_tip(id)


func _action(id: StringName, params: Dictionary = {}) -> Dictionary:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] != id:
			continue
		var p: Dictionary = a.get("params", {})
		var ok := true
		for k: String in params:
			if str(p.get(k, "")) != str(params[k]):
				ok = false
		if ok:
			return a
	return {}


func _unhandled_input(e: InputEvent) -> void:
	if _modal != null:
		if e.is_action_pressed(&"ui_cancel"):
			_close_modal()
			get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed(&"ui_cancel"):
		_close()
	elif e.is_action_pressed(&"ui_left"):
		_set_pan(_pan + Vector2(PAN_STEP, 0))
	elif e.is_action_pressed(&"ui_right"):
		_set_pan(_pan - Vector2(PAN_STEP, 0))
	elif e.is_action_pressed(&"ui_up"):
		_set_pan(_pan + Vector2(0, PAN_STEP))
	elif e.is_action_pressed(&"ui_down"):
		_set_pan(_pan - Vector2(0, PAN_STEP))
	elif e is InputEventKey and (e as InputEventKey).pressed and (e as InputEventKey).keycode == KEY_C:
		_set_pan(_home)
	else:
		return
	get_viewport().set_input_as_handled()


func _close() -> void:
	GameAPI.decide({"id": "close_scar_tree"})


# --- wyrycie, reset (taśmy v3 na węźle) ----------------------------------------------------------------------------

func _on_perk_carved(p: Dictionary) -> void:
	var id := str(p.get("perk", ""))
	_anim = {}
	_seq = {}
	_carve_icon.visible = false
	refresh()
	if Settings.reduce_motion or not _nodes.has(id):
		return
	var sf := UiAssets.sprite_frames(&"scar_tree_carve")
	var an := UiAssets.anim_name(&"scar_tree_carve")
	if an == &"":
		an = &"carve"
	if sf == null or not sf.has_animation(an):
		_start_flash(id)
		return
	_anim = {"id": id, "frame": 0, "t": 0.0, "sf": sf, "anim": an}
	_sync_nodes()
	# jasna ikona wyrytego węzła nad przygaszoną – odsłaniana alfą klatek `carve`
	var src: TextureRect = _icons[id]
	_carve_icon.texture = src.texture
	_carve_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_carve_icon.stretch_mode = TextureRect.STRETCH_SCALE
	_carve_icon.texture_filter = src.texture_filter
	_carve_icon.position = src.position
	_carve_icon.size = src.size
	var mat := (src.material as ShaderMaterial).duplicate() as ShaderMaterial
	mat.set_shader_parameter(&"sat", 1.0)
	mat.set_shader_parameter(&"mul", Vector3.ONE)
	mat.set_shader_parameter(&"use_wipe", true)
	_carve_icon.material = mat
	_carve_icon.visible = true
	_carve_step()


## Klatka i taśmy `carve`: długość rany (i+1)/n (Q-057) i maska odsłaniania ikony = alfa klatki.
func _carve_step() -> void:
	var sf: SpriteFrames = _anim["sf"]
	var an: StringName = _anim["anim"]
	var i: int = _anim["frame"]
	var n := sf.get_frame_count(an)
	for k in _lines.size():
		if _line_dst[k] == str(_anim["id"]) and _lines[k].state == ScarLine.OWNED:
			_lines[k].progress = float(i + 1) / n
	var tex := sf.get_frame_texture(an, i)
	var mat := _carve_icon.material as ShaderMaterial
	if tex is AtlasTexture:
		var at := tex as AtlasTexture
		var full := Vector2(at.atlas.get_size())
		mat.set_shader_parameter(&"wipe_tex", at.atlas)
		mat.set_shader_parameter(&"wipe_rect", Vector4(at.region.position.x / full.x, at.region.position.y / full.y,
			at.region.size.x / full.x, at.region.size.y / full.y))
	else:
		mat.set_shader_parameter(&"wipe_tex", tex)
		mat.set_shader_parameter(&"wipe_rect", Vector4(0, 0, 1, 1))
	_ink.queue_redraw()
	_mini.queue_redraw()


func _process(delta: float) -> void:
	_tick_seq(delta)
	if _anim.is_empty():
		return
	var sf: SpriteFrames = _anim["sf"]
	var an: StringName = _anim["anim"]
	_anim["t"] = float(_anim["t"]) + delta
	var step := sf.get_frame_duration(an, _anim["frame"]) / sf.get_animation_speed(an)
	if float(_anim["t"]) < step:
		return
	_anim["t"] = float(_anim["t"]) - step
	if int(_anim["frame"]) + 1 >= sf.get_frame_count(an):
		var id := str(_anim["id"])
		_anim = {}
		_carve_icon.visible = false
		for l in _lines:
			l.progress = 1.0
		_sync_nodes()
		_redraw()
		_start_flash(id)
		return
	_anim["frame"] = int(_anim["frame"]) + 1
	_carve_step()


## Błysk węzła po wyryciu: rytm taśmy `scar_tree_carve_flash_<kształt><r>` (Q-057), rozbielenie ikony do `bone`.
func _start_flash(id: String) -> void:
	if Settings.reduce_motion or not _nodes.has(id):
		return
	var n: Dictionary = _nodes[id]
	var fid := StringName("scar_tree_carve_flash_%s%d" % [n["mshape"], n["r"]])
	_start_seq(fid, &"flash", [id], FLASH_VALS, Pal.BONE)


## Efekt na ikonach `ids` w rytmie klatek taśmy `anim_id` (wartości `vals` na klatkę; brak taśmy – 0,1 s/klatkę).
func _start_seq(anim_id: StringName, param: StringName, ids: Array, vals: Array, col: Color) -> void:
	var durs: Array[float] = []
	var sf := UiAssets.sprite_frames(anim_id)
	var an := UiAssets.anim_name(anim_id)
	if sf != null and sf.has_animation(an):
		for i in sf.get_frame_count(an):
			durs.append(sf.get_frame_duration(an, i) / maxf(sf.get_animation_speed(an), 0.001))
	if durs.is_empty():
		for i in vals.size():
			durs.append(0.1)
	_seq = {"param": param, "ids": ids, "t": 0.0, "durs": durs, "vals": vals, "col": col, "v": 0.0,
		"sf": sf, "an": an}
	for id: String in ids:
		if _icons.has(id):
			_apply_seq(id)
	_tick_seq(0.0)


## Bieżąca wartość efektu na ikonie `id` (także po przebudowie ikon – `scars_changed` po wyryciu/resecie).
func _apply_seq(id: String) -> void:
	if _seq.is_empty() or not (_seq["ids"] as Array).has(id) or not _icons.has(id):
		return
	var mat := (_icons[id] as TextureRect).material as ShaderMaterial
	var col: Color = _seq["col"]
	mat.set_shader_parameter(StringName(String(_seq["param"]) + "_color"), Vector3(col.r, col.g, col.b))
	mat.set_shader_parameter(_seq["param"], _seq["v"])


func _tick_seq(delta: float) -> void:
	if _seq.is_empty():
		return
	_seq["t"] = float(_seq["t"]) + delta
	var durs: Array = _seq["durs"]
	var vals: Array = _seq["vals"]
	var t: float = _seq["t"]
	var i := 0
	while i < durs.size() and t >= float(durs[i]):
		t -= float(durs[i])
		i += 1
	var v := 0.0 if i >= durs.size() else float(vals[mini(i * vals.size() / maxi(durs.size(), 1), vals.size() - 1)])
	_seq["v"] = v
	for id: String in _seq["ids"]:
		_apply_seq(id)
	if _burst.visible:
		_burst_frame(_seq["sf"], _seq["an"], mini(i, durs.size() - 1))
	if i >= durs.size():
		_seq = {}
		_burst.visible = false


## Klatka `i` taśmy na kaflu korzenia jako osobna tekstura (wycinek taśmy – UV 0..1 dla maski kształtu).
func _burst_frame(sf: SpriteFrames, an: StringName, i: int) -> void:
	if sf == null or not sf.has_animation(an):
		_burst.visible = false
		return
	var key := "%s:%d" % [an, i]
	if not _frame_cache.has(key):
		var tex := sf.get_frame_texture(an, i)
		if tex is AtlasTexture:
			var at := tex as AtlasTexture
			var img := at.atlas.get_image()
			if img != null:
				_frame_cache[key] = ImageTexture.create_from_image(img.get_region(Rect2i(at.region)))
		if not _frame_cache.has(key):
			_frame_cache[key] = tex
	_burst.texture = _frame_cache[key]


## Reset: `seam_burst` (`_reduced`) na kaflu korzenia, zalanie ikon perków, które były wyryte.
func _on_tree_reset(_p: Dictionary) -> void:
	var was: Array = []
	for id: String in _nodes:
		if id != "root" and _nodes[id]["state"] == &"owned":
			was.append(id)
	_anim = {}
	_seq = {}
	_carve_icon.visible = false
	refresh()
	if Settings.reduce_motion:
		return
	var full := Settings.blood_mode == &"full"
	var bid := &"scar_tree_seam_burst" if full else &"scar_tree_seam_burst_reduced"
	if _icons.has("root"):
		var src: TextureRect = _icons["root"]
		_burst.position = src.position
		_burst.size = src.size
		_burst.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_burst.material = (src.material as ShaderMaterial).duplicate()
		_burst.visible = true
	_start_seq(bid, &"tint", was, BURST_VALS, Pal.BLOOD if full else Pal.FLESH_DARK)
	if _seq.is_empty() or _seq["sf"] == null:
		_burst.visible = false


func _open_modal() -> void:
	var a := _action(&"reset_tree")
	if a.is_empty() or not bool(a.get("enabled", false)):
		return
	var pv: Dictionary = a.get("preview", {})
	_set_hover("")
	_modal = Control.new()
	_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal.add_child(CharBits.dither(Rect2(Vector2.ZERO, size)))  # v3: ciemny welon zamiast szachownicy
	var box := UiBits.panel(&"PanelModalScab")
	box.custom_minimum_size = Vector2(720, 0)
	var col := UiBits.vbox(18)
	box.add_child(col)
	var h2 := UiBits.label(tr("UI_RESET_TITLE"), &"LabelPlaque", Pal.ALARM)
	h2.uppercase = true
	h2.add_theme_color_override(&"font_shadow_color", Pal.SCAB)
	h2.add_theme_constant_override(&"shadow_offset_x", 4)
	h2.add_theme_constant_override(&"shadow_offset_y", 4)
	col.add_child(h2)
	var body := UiBits.label(tr("UI_RESET_BODY"), &"LabelBody", Pal.BONE)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(648, 0)
	col.add_child(body)
	var sum := UiBits.panel(&"PanelInset")
	var sr := UiBits.hbox(14)
	var sl := UiBits.label(tr("UI_REFUND_FMT").format({"n": int(pv.get("count", 0))}), &"LabelMuted")
	sl.uppercase = true
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sr.add_child(sl)
	sr.add_child(UiBits.icon(&"icon_scar", 4))
	sr.add_child(UiBits.label("+%d" % int(pv.get("refund", 0)), &"LabelPlaque"))
	sum.add_child(sr)
	col.add_child(sum)
	var row := UiBits.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_END
	var keep := _button(tr("UI_KEEP"), &"ButtonSecondary")
	keep.pressed.connect(_close_modal)
	row.add_child(keep)
	var go := _button(tr("UI_RESET_ALL"), &"ButtonPrimary")
	go.pressed.connect(func() -> void:
		_close_modal()
		GameAPI.decide({"id": "reset_tree"}))
	row.add_child(go)
	col.add_child(row)
	_modal.add_child(box)
	add_child(_modal)
	box.reset_size()
	box.position = ((size - box.size) * 0.5).round()


func _close_modal() -> void:
	if _modal != null:
		_modal.queue_free()
		_modal = null


## Kwestia demona na Drzewie (samouczek FIRST_SCAR_TREE / FIRST_PERK) – sam dymek, bez postaci (W2); klik zamyka.
func _on_tutorial(p: Dictionary) -> void:
	if str(p.get("target", "")) != "scar_tree":
		return
	if is_instance_valid(_speech):
		_speech.queue_free()
	var box := UiBits.panel(&"PanelSpeech")
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	var col := UiBits.vbox(4)
	var who := UiBits.label(tr("HUD_SPEECH_WHO"), &"LabelSpeechWho", Pal.SCAB)
	who.uppercase = true
	col.add_child(who)
	var t := UiBits.label(tr(str(p.get("key", ""))), &"LabelSpeech")
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(620, 0)
	col.add_child(t)
	box.add_child(col)
	add_child(box)
	box.reset_size()
	box.position = Vector2(roundf((size.x - box.size.x) * 0.5), VIEW.end.y - 24 - box.size.y)
	box.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			box.queue_free())
	_speech = box
