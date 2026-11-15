# Ekran Drzewa Blizn – v3 1:1 (pakiet E8, 09.11.2026; wzorzec ScreenScarTree v3 z systemu designu, flow 10 /
# full/scartree; wcześniej M3 §8, D56, 03_ekrany §13, ekrany/scar_tree.md).
# Świat 720×700 ×3 = 2160×2100 px do przeciągania (mysz, strzałki, C), korzeń na ekranie (961, 724) jak na wzorcu.
# Z04/Z13 (D209, 14.11.2026): perk kupuje się PRZYTRZYMANIEM (`ui.perk_hold_s`, 0,6 s) – okrągła ramka wypełnia się
# krwią dookoła, puszczenie / zjechanie z węzła / przeciągnięcie anuluje, krótki klik nic nie kupuje; za mało Blizn –
# ramka się nie wypełnia, węzeł się trzęsie (bez trzęsienia przy „Ogranicz ruch”), licznik Blizn miga. Cena tylko
# w tooltipie. Na ekranie zostają: drzewo, `< MENU`, licznik Blizn, `RESET TREE` (bez minimapy, tytułu i opisu,
# podpowiedzi klawiszy, `PERKS n / 34`, pigułek ceny pod węzłami).
# Z19 (14.11.2026, plan §3): warstwy świata – tło skóry v3 `scar_tree_bg`, ruchome tło wg ScreenScarTree (sektory
# 6 gałęzi z rzadkim ditherem w kolorze gałęzi dryfujące od korzenia, przerywane kręgi poziomów obracające się),
# korytarze krwi zamiast ran i szwów (srebrne – `ash-light` z pustym kanałem `void`; czerwone – ściany `scab`, krew
# `blood` z wędrującym połyskiem; srebrny do dostępnego perka ze słabym czerwonym tętnem od strony wyrytego), perki
# jako koła z ramką 3 px (wyryty – `blood`, Pakt – `grace`; niedostępny i dostępny – srebrna, dostępny z czerwonym
# tętnem) i ikoną 80 % średnicy (niedostępny – 40 %). Po zakupie krew płynie raz (0,8 s) korytarzem do perka i dalej
# do sąsiadów, które stały się dostępne; błysk ikony (`carve_flash`). Ramka przytrzymania Z04 = ramka perka.
# Reset: `seam_burst` (`_reduced`) na korzeniu + zalanie ikon. „Ogranicz ruch” – tło, tętno i połysk stoją, bez
# przepływu. Krew ograniczona: krew w korytarzach `flesh-dark`, bez połysku. Nad światem winieta, potem nazwy Paktów.
# HUD: tabliczki `< MENU` i `RESET TREE` (PlaqueButton), licznik Blizn. Tooltip PerkTooltip, okno KEEP / RESET ALL.
# Stan tylko ze snapshotu `scar_tree` i akcji (`buy_perk`, `reset_tree`, `close_scar_tree`) – UI nic nie liczy.
class_name ScarTreeScreen
extends Control

## Płótno rysowane przez ekran (rany, węzły, ramka przytrzymania) – `_draw` woła `paint(self)`.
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
const HUD_M := 24.0  # margines elementów HUD od krawędzi ekranu
const TIP_TOP := 112.0  # tooltip nie zasłania licznika Blizn ani przycisków (HUD 24 + 60–80 px)
const PAN_STEP := 72
## Z04: próg przeciągania (px ekranu, odległość euklidesowa). Wcześniej 6 px „taksówkowo” – drobne drgnięcie myszy
## przy kliknięciu zamieniało klik w przesunięcie mapy i perk się nie kupował.
const DRAG_PX := 12.0
## Z04 (D209): czas przytrzymania – wartość z `ui.perk_hold_s` (Q-270); tu tylko zapas, gdy klucza brak.
const HOLD_FALLBACK_S := 0.6  # ROBOCZE (Q-270)
const HOLD_GAP := 8.0  # ramka przytrzymania: odstęp od krawędzi węzła
const HOLD_W := 6.0  # grubość krwi w ramce (tor `ink` +4)
const SHAKE_PX := 6.0  # ROBOCZE: amplituda trzęsienia węzła (za mało Blizn)
const SHAKE_S := 0.36  # ROBOCZE
const SHAKE_HZ := 14.0
const BLINK_S := 0.6  # ROBOCZE: miganie licznika Blizn
const BLINK_STEP := 0.1
const EDGE_MARGIN := 90.0
const PAN_TOP := 194.0
const HOME := Vector2(961, 724)  # korzeń na ekranie (wzorzec v3)
const SHAPES_META := "res://assets/sprites/scar_tree/node_shapes.json"
const BRANCH_ORDER: Array[StringName] = [&"hourglass", &"machines", &"draftsman", &"victims", &"helpers", &"gamble"]
const BEND_LINEAR := 0.18
const BEND_JUNCTION := 0.16
const BEND_PACT := 0.2
const TIP_W := 520
const NODE_MASK := preload("res://shaders/node_mask.gdshader")
## Wzorzec v3 (px ekranu): promień zewnętrzny węzła wg rodzaju (koło – promień, ośmiokąt – apotema, romb – pół
## przekątnej); pierścień stanu R−4, pierścień gałęzi R−9, czarny R−13, ikona przycięta do R−14.
## Z19: promień zewnętrzny okrągłego węzła wg rodzaju (px ekranu), ramka RING_W, ikona ICON_FRAC średnicy.
const R_KIND := {"minor": 42.0, "root": 50.0, "notable": 48.0, "junction": 50.0, "pact": 58.0, "capstone": 54.0}
const RING_W := 3.0
const ICON_FRAC := 0.86
const ICON_K := 1.7  # bok kafla ikony / promień przycięcia (v4 15.11: rysunek ~66 % średnicy węzła, bez ucinania)
const SHADOW := Vector2(6, 6)
## Przygaszenie ikon [nasycenie, mnożnik RGB]: dostępny – lekko, niedostępny – do 40 % (plan §3).
const DIM_OPEN := [0.9, Vector3(0.8, 0.78, 0.8)]
const DIM_LOCKED := [0.4, Vector3(0.4, 0.4, 0.4)]
## Krzywe efektów na węźle (wartość na klatkę taśmy Animatora): błysk po wyryciu i zalanie przy resecie.
const FLASH_VALS := [0.0, 0.8, 0.45, 0.0]
const BURST_VALS := [0.3, 0.65, 0.9, 0.2]
## Z19: korytarze krwi – szerokość, przepływ po zakupie, tętno, połysk; tło – sektory z ditherem i kręgi.
const CORR_W := 14.0
const FLOW_S := 0.8  # ROBOCZE: krew płynie raz po zakupie (plan §3: ok. 0,8 s)
const PULSE_S := 1.6
const PULSE_MIN := 0.12
const PULSE_MAX := 0.5
const PULSE_SPAN := 0.55  # tętno sięga ułamka długości korytarza od strony wyrytego perka
const SHEEN_PX_S := 140.0
const SHEEN_LEN := 36.0
const SECT_R0 := 150.0
const SECT_R1 := 1000.0
const SECT_STEP := 18.0
const SECT_HALF_DEG := 26.0
const SECT_ALPHA := 0.34
const SECT_DRIFT := 6.0  # px/s – dryf ditheru od korzenia
const RING_SPIN := 8.0  # px/s – obrót przerywanych kręgów
const FX_FPS := 20.0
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
var _line_src: Array[String] = []
var _sector_dots: PackedVector2Array = PackedVector2Array()
var _fx_t := 0.0  # Z19: czas efektów (tło, tętno, połysk)
var _fx_acc := 0.0
var _flow: Dictionary = {}  # Z19: przepływ krwi po zakupie {id, t}
var _pan := Vector2.ZERO
var _home := Vector2.ZERO
var _hover := ""
var _drag: Dictionary = {}
var _moved := false
var _hold: Dictionary = {}  # Z04: przytrzymanie {id, t}
var _shake: Dictionary = {}  # Z04: trzęsienie węzła {id, t}
var _blink_t := 0.0  # Z04: pozostały czas migania licznika Blizn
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
var _burst: TextureRect
var _frame_cache: Dictionary = {}  # klatki taśm jako osobne tekstury
var _tip: PerkTooltip
var _scars: Label
var _reset_btn: PlaqueButton
var _modal: Control
var _speech: Control


func setup(_args: Dictionary) -> void:
	pass


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_meta = _load_meta()
	_build_sector_dots()
	var bg := ColorRect.new()
	bg.color = Pal.INK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_build_view()
	_build_top()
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


## Promień zewnętrzny węzła w px ekranu (wzorzec v3).
func _rad(n: Dictionary) -> float:
	return float(R_KIND.get(str(n["kind"]), 43.0))


# --- rany (geometria) ------------------------------------------------------------------------------------------------

func _build_lines() -> void:
	_lines.clear()
	_line_dst.clear()
	_line_src.clear()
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
			_add_line(ScarLine.bez(a["pos"], b["pos"], bend), _edge_state(rid, id), col, id, rid)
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
			_add_line(ScarLine.arc(CENTER, rad, a0, a0 + span), st, Pal.ALARM, cap, pid)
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
		_add_line(ScarLine.arc(CENTER, rad, a0, a0 + span), st, Pal.ALARM, "", x if _owned(x) else y)


func _add_line(pts: PackedVector2Array, st: StringName, col: Color, dst: String, src := "") -> void:
	_lines.append(ScarLine.new(pts, st, col))
	_line_dst.append(dst)
	_line_src.append(src)


func _redraw() -> void:
	for p: Painter in [_deco, _ink, _base, _tops]:
		if p != null:
			p.queue_redraw()


# --- rysowanie: tło (Z19) --------------------------------------------------------------------------------------------

## Z19: tło wg ScreenScarTree – sektory 6 gałęzi z rzadkim ditherem (kropki 3×3 w kolorze gałęzi, co druga kratka
## siatki SECT_STEP, część pominięta) dryfujące powoli od korzenia; przerywane kręgi poziomów obracające się na
## zmianę w obie strony; dwa obręcze i podziałka. „Ogranicz ruch” – tło stoi.
func _paint_deco(ci: CanvasItem) -> void:
	var c := CENTER * K
	var ph := 0.0 if Settings.reduce_motion else _fx_t
	var drift := fmod(ph * SECT_DRIFT, SECT_STEP * 2.0)
	for b: StringName in BRANCH_ORDER:
		var a := deg_to_rad(_branch_angle(b))
		var dir := Vector2(cos(a), sin(a))
		var nrm := Vector2(-dir.y, dir.x)
		var col := Color(Pal.BRANCH.get(b, Pal.PANEL), SECT_ALPHA)
		var tan_h := tan(deg_to_rad(SECT_HALF_DEG))
		for d: Vector2 in _sector_dots:
			var u := fposmod(d.x + drift - SECT_R0, SECT_R1 - SECT_R0) + SECT_R0
			if absf(d.y) > u * tan_h:
				continue
			ci.draw_rect(Rect2((c + dir * u + nrm * d.y).round(), Vector2(3, 3)), col)
	var k := 0
	for r: float in [198.0, 330.0, 462.0, 528.0, 594.0]:
		var sgn := 1.0 if k % 2 == 0 else -1.0
		_dash_poly(ci, _circle(c, r, 360), Pal.WALL_SEAM, 3.0, 14.0, 22.0, fposmod(ph * RING_SPIN * sgn, 36.0) - 36.0)
		k += 1
	for r: float in [894.0, 912.0]:
		ci.draw_arc(c, r, 0.0, TAU, 360, Pal.WALL_SEAM, 3.0, true)
	for t in 60:
		var aa := deg_to_rad(t * 6.0)
		var dv := Vector2(cos(aa), sin(aa))
		if t % 5 == 0:
			ci.draw_line(c + dv * 918.0, c + dv * 939.0, Pal.PANEL, 5.0, true)
		else:
			ci.draw_line(c + dv * 913.0, c + dv * 922.0, Pal.WALL_SEAM, 3.0, true)


## Kropki ditheru sektora w układzie gałęzi (u – wzdłuż, v – w poprzek), raz na ekran; deterministycznie (bez Rng).
func _build_sector_dots() -> void:
	_sector_dots.clear()
	var i := 0
	var u := SECT_R0
	while u < SECT_R1:
		var j := 0
		var v := -SECT_R1 * 0.5
		while v < SECT_R1 * 0.5:
			if (i + j) % 2 == 0 and (i * 7 + j * 13) % 5 < 2:
				_sector_dots.append(Vector2(u, v))
			v += SECT_STEP
			j += 1
		u += SECT_STEP
		i += 1


# --- rysowanie: korytarze krwi (Z19) ---------------------------------------------------------------------------------

## Korytarze: srebrne (zablokowane i do dostępnego perka), czerwone z krwią (oba końce wyryte) z lekkim połyskiem;
## srebrny do dostępnego perka ma słabe czerwone tętno od strony wyrytego; po zakupie krew płynie raz (FLOW_S).
func _paint_ink(ci: CanvasItem) -> void:
	if _hover != "" and _nodes.has(_hover):
		var n: Dictionary = _nodes[_hover]
		var p: Vector2 = n["pos"] * K
		ci.draw_circle(p, _rad(n) + 23.0, Color(Pal.BONE, 0.07), true, -1.0, true)
		ci.draw_circle(p, _rad(n) + 8.0, Color(Pal.BONE, 0.05), true, -1.0, true)
	var reduced := Settings.blood_mode != &"full"
	var still := Settings.reduce_motion
	var pulse := 0.5 if still else 0.5 - 0.5 * cos(TAU * _fx_t / PULSE_S)
	var fid := str(_flow.get("id", ""))
	var ft := float(_flow.get("t", FLOW_S))
	for lv: StringName in [ScarLine.LOCKED, ScarLine.OPEN, ScarLine.OWNED]:
		for i in _lines.size():
			var l := _lines[i]
			if l.state != lv:
				continue
			var p2 := _world_pts(l.points)
			if p2.size() < 2:
				continue
			if lv == ScarLine.OWNED:
				var fill := 1.0
				if fid != "" and _line_dst[i] == fid:
					fill = clampf(ft / (FLOW_S * 0.5), 0.0, 1.0)
				if fill < 1.0:
					_corridor(ci, p2, false, reduced)
					_blood(ci, _part(p2, 0.0, fill), reduced, 1.0)
				else:
					_corridor(ci, p2, true, reduced)
					if not still and not reduced:
						_sheen(ci, p2, fmod(_fx_t * SHEEN_PX_S + i * 173.0, _length(p2) + SHEEN_LEN * 4.0))
			else:
				_corridor(ci, p2, false, reduced)
				if lv == ScarLine.OPEN:
					if fid != "" and _line_src[i] == fid and ft < FLOW_S:
						var f := clampf((ft - FLOW_S * 0.5) / (FLOW_S * 0.5), 0.0, 1.0)
						if f > 0.0:
							_blood(ci, _part(p2, 0.0, f), reduced, 0.85)
					else:
						_pulse(ci, p2, PULSE_MIN + (PULSE_MAX - PULSE_MIN) * pulse, reduced)


## Punkty świata → px ekranu świata (bez falowania – korytarze są gładkie).
static func _world_pts(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(p.size())
	for i in p.size():
		out[i] = p[i] * K
	return out


## Ściany korytarza: obrys `ink`; srebrny – ściany `ash-light`, pusty kanał `void`; czerwony – ściany `scab`, krew
## `blood` (krew ograniczona: `flesh-dark`).
static func _corridor(ci: CanvasItem, p: PackedVector2Array, owned: bool, reduced: bool) -> void:
	_round_line(ci, p, Pal.INK, CORR_W + 6.0)
	_round_line(ci, p, Pal.SCAB if owned else Pal.ASH_LIGHT, CORR_W)
	if owned:
		_round_line(ci, p, Pal.FLESH_DARK if reduced else Pal.BLOOD, CORR_W - 6.0)
	else:
		_round_line(ci, p, Pal.VOID, CORR_W - 6.0)


static func _blood(ci: CanvasItem, p: PackedVector2Array, reduced: bool, alpha: float) -> void:
	if p.size() < 2:
		return
	_round_line(ci, p, Color(Pal.FLESH_DARK if reduced else Pal.BLOOD, alpha), CORR_W - 6.0)


## Słabe tętno: krew od strony wyrytego perka, gasnąca wzdłuż pierwszej połowy korytarza.
static func _pulse(ci: CanvasItem, p: PackedVector2Array, a: float, reduced: bool) -> void:
	var steps := 8
	for s in steps:
		var seg := _part(p, PULSE_SPAN * s / steps, PULSE_SPAN * (s + 1) / steps)
		if seg.size() >= 2:
			ci.draw_polyline(seg, Color(Pal.FLESH_DARK if reduced else Pal.BLOOD, a * (1.0 - float(s) / steps)),
				CORR_W - 6.0, true)


## Połysk: krótki jasny odcinek wędrujący środkiem krwi.
static func _sheen(ci: CanvasItem, p: PackedVector2Array, s: float) -> void:
	var total := _length(p)
	var a := s - SHEEN_LEN * 2.0
	if a + SHEEN_LEN <= 0.0 or a >= total:
		return
	var seg := _part(p, maxf(0.0, a) / total, minf(total, a + SHEEN_LEN) / total)
	if seg.size() >= 2:
		ci.draw_polyline(seg, Color(Pal.BONE, 0.32), 2.0, true)


static func _length(p: PackedVector2Array) -> float:
	var cum := _cumulative(p)
	return cum[cum.size() - 1]


## Fragment łamanej od ułamka f0 do f1 długości.
static func _part(p: PackedVector2Array, f0: float, f1: float) -> PackedVector2Array:
	var cum := _cumulative(p)
	var total: float = cum[cum.size() - 1]
	var s0 := clampf(f0, 0.0, 1.0) * total
	var s1 := clampf(f1, 0.0, 1.0) * total
	var out := PackedVector2Array()
	if s1 - s0 < 0.5:
		return out
	out.append(_at(p, cum, s0)[0])
	for i in p.size():
		if cum[i] > s0 and cum[i] < s1:
			out.append(p[i])
	out.append(_at(p, cum, s1)[0])
	return out


static func _round_line(ci: CanvasItem, p: PackedVector2Array, col: Color, w: float) -> void:
	ci.draw_polyline(p, col, w, true)
	ci.draw_circle(p[0], w * 0.5, col, true, -1.0, true)
	ci.draw_circle(p[p.size() - 1], w * 0.5, col, true, -1.0, true)


static func _dash_poly(ci: CanvasItem, p: PackedVector2Array, col: Color, w: float, on: float, off: float,
		start: float) -> void:
	if p.size() < 2:
		return
	var cum := _cumulative(p)
	var total: float = cum[cum.size() - 1]
	var s := start
	while s < total:
		var b := maxf(s, 0.0)
		var e := minf(s + on, total)
		if e > b:
			var seg := PackedVector2Array()
			seg.append(_at(p, cum, b)[0])
			for i in p.size():
				if cum[i] > b and cum[i] < e:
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


# --- rysowanie: perki (Z19) -----------------------------------------------------------------------------------------

## Kolor ramki wyrytego węzła: Pakt – `grace`, reszta – `blood`.
func _owned_ring(n: Dictionary) -> Color:
	return Pal.GRACE if StringName(n["branch"]) == &"pact" else Pal.BLOOD


## Perk: okrągła ramka RING_W px (wyryty – czerwona / Pakt zielona; reszta – srebrna `ash-light` z blikiem `bone-shade`
## z lewej-góry), czarne wnętrze pod ikoną (ikona ICON_FRAC średnicy), twardy cień.
func _paint_base(ci: CanvasItem) -> void:
	for id: String in _nodes:
		var n: Dictionary = _nodes[id]
		var st: StringName = n["state"]
		var c: Vector2 = n["pos"] * K + _shake_off(id)
		var r := _rad(n)
		ci.draw_circle(c + SHADOW, r, Pal.INK, true, -1.0, true)
		ci.draw_circle(c, r, Pal.INK, true, -1.0, true)
		var rr := r - RING_W * 0.5 - 1.0
		if st == &"owned":
			ci.draw_arc(c, rr, 0.0, TAU, 96, _owned_ring(n), RING_W, true)
		else:
			ci.draw_arc(c, rr, 0.0, TAU, 96, Pal.ASH_LIGHT, RING_W, true)
			ci.draw_arc(c, rr, PI * 1.05, PI * 1.45, 24, Color(Pal.BONE_SHADE, 0.55), RING_W - 1.0, true)


## Nad ikonami: czerwone tętno dostępnych perków, narożniki najechanego, ramka przytrzymania (Z04) na ramce perka.
func _paint_tops(ci: CanvasItem) -> void:
	var pulse := 0.5 if Settings.reduce_motion else 0.5 - 0.5 * cos(TAU * _fx_t / PULSE_S)
	for id: String in _nodes:
		var n: Dictionary = _nodes[id]
		var st: StringName = n["state"]
		if st != &"open" and st != &"poor":
			continue
		var c: Vector2 = n["pos"] * K + _shake_off(id)
		var a := (PULSE_MIN + (PULSE_MAX - PULSE_MIN) * pulse) * (1.0 if st == &"open" else 0.5)
		ci.draw_arc(c, _rad(n) + 3.0, 0.0, TAU, 96, Color(Pal.BLOOD, a), RING_W, true)
	if _hover != "" and _nodes.has(_hover):
		var hn: Dictionary = _nodes[_hover]
		var hc: Vector2 = hn["pos"] * K
		var e := _rad(hn) + 11.0
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var corner := hc + q * e
			var arm := PackedVector2Array([corner - Vector2(q.x * 15.0, 0), corner, corner - Vector2(0, q.y * 15.0)])
			ci.draw_polyline(arm, Pal.INK, 8.0)
			ci.draw_polyline(arm, Pal.BONE, 4.0)
	_paint_hold(ci)


## Z04 + Z19: przytrzymanie wypełnia krwią samą ramkę perka – od góry zgodnie ze wskazówkami (tor `ink` pod spodem;
## krew ograniczona: `bone-shade`).
func _paint_hold(ci: CanvasItem) -> void:
	if _hold.is_empty() or not _nodes.has(str(_hold["id"])):
		return
	var n: Dictionary = _nodes[str(_hold["id"])]
	var c: Vector2 = n["pos"] * K
	var rr := _rad(n) - RING_W * 0.5 - 1.0
	var p := hold_progress()
	ci.draw_arc(c, rr, 0.0, TAU, 96, Pal.INK, HOLD_W, true)
	if p <= 0.0:
		return
	var col: Color = Pal.BLOOD if Settings.blood_mode == &"full" else Pal.BONE_SHADE
	var a0 := -PI * 0.5
	ci.draw_arc(c, rr, a0, a0 + TAU * p, maxi(8, int(96 * p)), col, HOLD_W, true)


## Ikony v3 przycięte do koła (ICON_FRAC średnicy) i przygaszone wg stanu; nazwy Paktów (nad winietą).
func _sync_nodes() -> void:
	UiBits.clear(_icons_layer)
	UiBits.clear(_over)
	_icons.clear()
	for id: String in _nodes:
		var n: Dictionary = _nodes[id]
		var st: StringName = n["state"]
		var c: Vector2 = n["pos"] * K
		var r := _rad(n)
		var big := str(n["kind"]) == "pact" or str(n["kind"]) == "capstone"
		var ic := _node_icon(StringName(str((n["data"] as Dictionary).get("icon_id", "icon_perk_root"))), n)
		var dim: Array = []
		if st == &"open" or st == &"poor":
			dim = DIM_OPEN
		elif st == &"locked":
			dim = DIM_LOCKED
		if not dim.is_empty():
			var mat := ic.material as ShaderMaterial
			mat.set_shader_parameter(&"sat", dim[0])
			mat.set_shader_parameter(&"mul", dim[1])
		# samouczek modalny (D250): korzeń `perk_root`, każdy perk `perk_<id>`, pierwszy do wyrycia `scar_perk_open`
		TutorialHint.tag(ic, "perk_root" if id == "root" else "perk_%s" % id)
		if st == &"open" or st == &"poor":
			TutorialHint.tag(ic, "scar_perk_open")
		_icons_layer.add_child(ic)
		_icons[id] = ic
		_apply_seq(id)
		# Z04 (D209): bez pigułki ceny pod węzłem – cena tylko w tooltipie.
		if big:
			var goal := UiBits.panel(&"PanelGoalOn" if st == &"owned" else &"PanelGoal")
			var gl := UiBits.label(tr(str((n["data"] as Dictionary).get("name_key", ""))), &"LabelLabel",
				Pal.BONE if st == &"owned" else Pal.FLESH)
			gl.uppercase = true
			goal.mouse_filter = Control.MOUSE_FILTER_IGNORE
			goal.add_child(gl)
			_over.add_child(goal)
			goal.reset_size()
			var gy := c.y - r - 26.0 - goal.size.y if str(n["kind"]) == "capstone" else c.y + r + 26.0
			goal.position = Vector2(roundf(c.x - goal.size.x * 0.5), roundf(gy))


## Ikona-kafel v3 (slice): przycięta maską koła `node_mask` do ICON_FRAC × promienia, filtr liniowy.
func _node_icon(id: StringName, n: Dictionary) -> TextureRect:
	var clip := _rad(n) * ICON_FRAC
	var side := ICON_K * clip
	var ic := UiAssets.boxed(id, Vector2(side, side), false)
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if UiAssets.is_art(id) \
		else CanvasItem.TEXTURE_FILTER_LINEAR
	ic.position = n["pos"] * K - Vector2(side, side) * 0.5
	var mat := ShaderMaterial.new()
	mat.shader = NODE_MASK
	mat.set_shader_parameter(&"shape", 0)
	mat.set_shader_parameter(&"radius", clip / side)
	ic.material = mat
	return ic


# --- widok świata ----------------------------------------------------------------------------------------------------

func _build_view() -> void:
	_view = Control.new()
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # Z01: mapa na cały ekran (aspect=expand)
	_view.clip_contents = true
	_view.mouse_filter = Control.MOUSE_FILTER_STOP
	_view.gui_input.connect(_on_view_input)
	_view.mouse_exited.connect(func() -> void:
		_cancel_hold()
		_set_hover(""))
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


## Z01: rozmiar widoku = ekran (co najmniej 1920×1080; przy 16:10 1920×1200).
func _view_size() -> Vector2:
	return _view.size if _view != null and _view.size != Vector2.ZERO else ScreenFit.screen(self)


func _layer() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


# --- HUD: menu, licznik Blizn, reset (Z13) ------------------------------------------------------------------------

## Z13 (D209): bez paska z tytułem – w lewym górnym rogu `< MENU`, w prawym licznik Blizn i `RESET TREE`.
func _build_top() -> void:
	var back := PlaqueButton.make(tr("UI_MENU_BACK"), Vector2(250, 64))
	back.name = "Back"
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(_close)
	add_child(back)
	back.position = VIEW.position + Vector2(HUD_M, HUD_M)
	var row := UiBits.hbox(24)
	add_child(row)
	var sc := UiBits.panel(&"PanelScoreScabSm")
	sc.mouse_filter = Control.MOUSE_FILTER_STOP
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
	TutorialHint.tag(sc, "scar_tree_scars")  # samouczek modalny (D250)
	TutorialHint.tag(sc, "scars")
	# Z19: RESET TREE – tabliczka (utrata postępu potwierdzana w oknie KEEP / RESET ALL)
	_reset_btn = PlaqueButton.make(tr("UI_RESET_TREE"), Vector2(320, 64))
	_reset_btn.name = "Reset"
	TutorialHint.tag(_reset_btn, "scar_tree_reset")  # samouczek modalny (D250)
	_reset_btn.focus_mode = Control.FOCUS_NONE
	_reset_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_reset_btn.pressed.connect(_open_modal)
	row.add_child(_reset_btn)
	row.reset_size()
	# Z01: prawy górny róg ekranu (aspect=expand) – wiersz rośnie w lewo od krawędzi
	CharBits.pin(row, Vector2(1, 0), Vector2(-HUD_M, VIEW.position.y + HUD_M))


func _sync_top() -> void:
	_scars.text = str(int(_tree.get("scars", 0)))
	var reset := _action(&"reset_tree")
	_reset_btn.disabled = reset.is_empty() or not bool(reset.get("enabled", false))


# --- przesuwanie, najechanie, przytrzymanie ------------------------------------------------------------------------

func _set_pan(p: Vector2) -> void:
	var lo := _view_size() - Vector2(WORLD * K) - Vector2(EDGE_MARGIN, EDGE_MARGIN)
	_pan = Vector2(clampf(p.x, lo.x, EDGE_MARGIN), clampf(p.y, lo.y, PAN_TOP)).round()
	_world.position = _pan
	if _over != null:
		_over.position = _pan
	if _hover != "":
		_show_tip(_hover)


## Z04 (D209): naciśnięcie na węźle zaczyna przytrzymanie (kupno po `hold_seconds()`), puszczenie przed czasem
## anuluje; przesunięcie o `DRAG_PX` zamienia gest w przeciąganie mapy (przytrzymanie anulowane). Krótki klik na
## wyrytym perku z wyborem opcji (M5) – następna opcja.
func _on_view_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			_drag = {"at": mb.position, "pan": _pan}
			_moved = false
			_press_node(_node_at(mb.position))
		else:
			var was_hold := not _hold.is_empty()
			_cancel_hold()
			if not _moved and not _drag.is_empty() and not was_hold:
				var id := _node_at(mb.position)
				if id != "" and _owned(id):
					_next_option(id)
			_drag = {}
			_moved = false
	elif e is InputEventMouseMotion:
		var mm := e as InputEventMouseMotion
		if not _drag.is_empty() and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			# zwolnienie LPM poza polem (nie dotarło tutaj) – koniec gestu, mapa nie jedzie za kursorem
			_cancel_hold()
			_drag = {}
			_moved = false
		if not _drag.is_empty():
			var d: Vector2 = mm.position - _drag["at"]
			if not _moved and d.length() > DRAG_PX:
				_moved = true
				_cancel_hold()
				_set_hover("")
			if _moved:
				_set_pan(_drag["pan"] + d)
				return
		var id := _node_at(mm.position)
		if not _hold.is_empty() and id != str(_hold["id"]):
			_cancel_hold()
		_set_hover(id)


## Naciśnięcie na węźle: `buy_perk` dostępne → przytrzymanie; za mało Blizn → trzęsienie + miganie licznika
## (ramka się nie wypełnia); inne powody (zablokowany, wyryty, życie w toku) – nic, tooltip mówi dlaczego.
func _press_node(id: String) -> void:
	if id == "" or id == "root":
		return
	var a := _action(&"buy_perk", {"perk": id})
	if a.is_empty():
		return
	if bool(a.get("enabled", false)):
		_hold = {"id": id, "t": 0.0}
		_tops.queue_redraw()
	elif StringName(str(a.get("why_disabled", ""))) == ScarTreeSystem.WHY_NO_SCARS:
		_reject(id)


## Za mało Blizn: węzeł się trzęsie (nie przy „Ogranicz ruch”), licznik Blizn miga.
func _reject(id: String) -> void:
	_blink_t = BLINK_S
	if not Settings.reduce_motion:
		_shake = {"id": id, "t": 0.0}


func _cancel_hold() -> void:
	if _hold.is_empty():
		return
	_hold = {}
	_tops.queue_redraw()


## Czas przytrzymania (s) z `ui.perk_hold_s` (Q-270).
func hold_seconds() -> float:
	return maxf(0.01, float(DB.balance.get_value("ui.perk_hold_s", HOLD_FALLBACK_S)))


## Postęp przytrzymania 0..1 (0 – brak przytrzymania).
func hold_progress() -> float:
	if _hold.is_empty():
		return 0.0
	return clampf(float(_hold["t"]) / hold_seconds(), 0.0, 1.0)


## Przesunięcie węzła przy trzęsieniu (całe piksele, wygasa liniowo).
func _shake_off(id: String) -> Vector2:
	if _shake.is_empty() or str(_shake["id"]) != id:
		return Vector2.ZERO
	var t := float(_shake["t"])
	return Vector2(roundf(sin(t * TAU * SHAKE_HZ) * SHAKE_PX * (1.0 - t / SHAKE_S)), 0.0)


## Z04: przytrzymanie, trzęsienie i miganie – woła `_process` (testy wołają bezpośrednio).
func tick_ui(delta: float) -> void:
	if not _hold.is_empty():
		_hold["t"] = float(_hold["t"]) + delta
		_tops.queue_redraw()
		if float(_hold["t"]) >= hold_seconds():
			var id := str(_hold["id"])
			_hold = {}
			_buy(id)
	if not _shake.is_empty():
		var sid := str(_shake["id"])
		_shake["t"] = float(_shake["t"]) + delta
		if float(_shake["t"]) >= SHAKE_S:
			_shake = {}
		_place_icon(sid)
		_base.queue_redraw()
		_tops.queue_redraw()
	if _blink_t > 0.0:
		_blink_t = maxf(0.0, _blink_t - delta)
		var on := _blink_t > 0.0 and int(floorf((BLINK_S - _blink_t) / BLINK_STEP + 0.001)) % 2 == 0
		_scars.add_theme_color_override(&"font_color", Pal.ALARM if on else Pal.BONE)
		if _blink_t <= 0.0:
			_scars.remove_theme_color_override(&"font_color")


func _place_icon(id: String) -> void:
	if not _icons.has(id) or not _nodes.has(id):
		return
	var ic: TextureRect = _icons[id]
	ic.position = (_nodes[id]["pos"] as Vector2) * K - ic.size * 0.5 + _shake_off(id)


func _node_at(view_pos: Vector2) -> String:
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


## Tooltip przy węźle (wzorzec: po prawej, a gdy brak miejsca – po lewej; zawsze w ekranie). Z04: tooltip dostaje
## też powód z akcji `buy_perk` (`why_disabled`, np. życie w toku) – sam nic nie liczy.
func _show_tip(id: String) -> void:
	if not _nodes.has(id) or not _drag.is_empty() and _moved:
		return
	var n: Dictionary = _nodes[id]
	var branch_of := {}
	for k: String in _nodes:
		branch_of[k] = _nodes[k]["branch"]
	var data: Dictionary = (n["data"] as Dictionary).duplicate()
	var a := _action(&"buy_perk", {"perk": id})
	if not a.is_empty():
		data["why_ui"] = str(a.get("why_disabled", ""))
	_tip.show_node(data, int(_tree.get("scars", 0)), branch_of)
	_tip.visible = true
	var s: Vector2 = (n["pos"] as Vector2) * K + _pan
	var rr := _rad(n) + 23.0
	var left := s.x + rr
	if left + TIP_W > _view_size().x - 12:
		left = s.x - rr - TIP_W
	var top := clampf(s.y - 110.0, TIP_TOP, maxf(TIP_TOP, _view_size().y - 12.0 - _tip.size.y))
	_tip.position = VIEW.position + Vector2(roundf(left), roundf(top))


func _buy(id: String) -> void:
	if id == "root":
		return
	var a := _action(&"buy_perk", {"perk": id})
	if a.is_empty() or not bool(a.get("enabled", false)):
		return
	GameAPI.decide({"id": "buy_perk", "params": {"perk": id}})


## M5: wyryty perk z wyborem (Remembered Drawing – rodzina): krótki klik przełącza na następną opcję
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

## Z19: po wyryciu krew płynie raz (FLOW_S): najpierw wypełnia korytarz do kupionego perka, potem rusza
## korytarzami do sąsiadów, które właśnie stały się dostępne; do tego błysk ikony. „Ogranicz ruch” – od razu stan
## końcowy.
func _on_perk_carved(p: Dictionary) -> void:
	var id := str(p.get("perk", ""))
	_seq = {}
	_flow = {}
	refresh()
	if Settings.reduce_motion or not _nodes.has(id):
		return
	_flow = {"id": id, "t": 0.0}
	_start_flash(id)


func _process(delta: float) -> void:
	tick_ui(delta)
	_tick_seq(delta)
	if not _flow.is_empty():
		_flow["t"] = float(_flow["t"]) + delta
		if float(_flow["t"]) >= FLOW_S:
			_flow = {}
	if Settings.reduce_motion:
		return
	_fx_t += delta
	_fx_acc += delta
	if _fx_acc >= 1.0 / FX_FPS:
		_fx_acc = 0.0
		_deco.queue_redraw()
		_ink.queue_redraw()
		_tops.queue_redraw()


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
	_seq = {}
	_flow = {}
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
	var keep := PlaqueButton.make(tr("UI_KEEP"), Vector2(220, 64), true)
	keep.pressed.connect(_close_modal)
	row.add_child(keep)
	var go := PlaqueButton.make(tr("UI_RESET_ALL"), Vector2(260, 64))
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
	box.position = Vector2(roundf((size.x - box.size.x) * 0.5), _view_size().y - 24 - box.size.y)
	box.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			box.queue_free())
	_speech = box
