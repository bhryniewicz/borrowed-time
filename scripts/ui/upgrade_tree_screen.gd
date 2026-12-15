# THE MACHINE – drzewko Maszyny w runie v2 (D269 etap 1, Q-330; spec docs/grafika/ekrany/upgrade_tree.md, propozycja
# docs/perki/propozycja_2026-11-21_drzewko_w_runie.md §2, §6.2). Pełny ekran 1920×1080 nad Piwnicą (TopLayer), piasek
# płynie (D237). Układ: górny pasek 96 px; pod nim 4 ZAKŁADKI gałęzi (DRIVE · MACHINES & HANDS, HOOK · THE CHUTE,
# SPRING · THE HARVEST, FLOOR · THE BACKROOM) z licznikiem zamontowanych; pole (28,192) 1372×864 z JEDNĄ gałęzią bez
# przewijania i bez minimapy: 3 tory jako kolumny z etykietą toru u góry, pierścienie 0–4 od dołu (napęd na dole w
# środku), KEYSTONE na górze; płytka węzła ×2 (`GearNode`: kształt = `style`, kolor ramki = `currency`, planned
# przygaszony), pod płytką nazwa własna + chip ceny (zamontowany: wartość; planowany: NOT YET FORGED); rury z piaskiem
# (`sand_flow.gdshader` wg `run.upgrades.flow`), strzałki rur jednokierunkowych i kwadraciki wymagań (D241); legenda
# kształtów i walut w dolnych rogach pola. Prawy panel 492 px: piasek, `NodeCard` (z wierszem `NEXT · …`), panel
# OBSZARÓW A–H (8 wierszy: nazwa, kwadraciki węzłów, n / m; podpowiedź – zamontowane z wartościami) + wydane Krew /
# Dusze, `BACK TO THE CELLAR` (mieści się w 1080 px).
# Dane: `snapshot.run.upgrades` (stany, ceny, `style`, `planned`, `currency`, `active`, `counter`, flow), definicje
# (`lane`, `ring`, `branch`, ikony) z `UpgradeTreeSystem.all_defs()`; układ na ekranie liczy ten skrypt z `lane`/`ring`
# (geometria `pos` z generatora służy widokowi całości – mapa po TAB, etap późniejszy). INSTALL / Enter →
# `GameAPI.decide(buy_upgrade {node})`; BACK / Esc → `close_screen`. UI nic nie liczy z reguł.
# Sterowanie: klik = wybór, strzałki = sąsiad po rurach w tej gałęzi, Enter = INSTALL, TAB / 1–4 = gałąź.
# Instalacja (Q-195): rura od rodzica wypełnia się piaskiem w 5 krokach, potem błysk `cog_install_flash` (Animator).
# „Ogranicz ruch”: rury od razu pełne, wzór stoi, bez błysku.
class_name UpgradeTreeScreen
extends Control

signal close_requested

const SAND_FLOW := preload("res://shaders/sand_flow.gdshader")
const TOP_H := 96
const TABS := Rect2(28, 104, 1372, 80)
const FIELD := Rect2(28, 192, 1372, 864)  # z ramką 4 px `ink`
const FIELD_B := 4
const SIDE := Rect2(1428, 96, 492, 984)
const Z := 2  # skala rysunku gałęzi – rury, siatka, pozycje (px rysunku → ekran)
const NODE_S := 3  # skala płytek węzłów (płytka 24 px rysunku → 72 px ekranu)
const GRID := 16
const FILL_STEPS := 5
const FILL_S := 0.625  # Animator, Q-195: 5 kroków × 1/8 s
const FIELD_BG := &"upgrade_tree_field_bg"
const BADGE := Vector2(72, 72)
const BRANCH_ORDER: Array[String] = ["drive", "hook", "spring", "floor"]
## Układ gałęzi (px rysunku ×2 w polu 1364×856): kolumny torów 0/1/2, wiersze pierścieni 0…4 od dołu, KEYSTONE
## u góry, napęd na dole w środku.
const LANE_X: Array[int] = [114, 341, 568]
## Odstępy wierszy (px ekranu): płytka ×3 (72; NOTABLE 90, KEYSTONE 102) + wiersz nazwy 34 – pierścień 3 dalej od
## sąsiadów (NOTABLE PRASA w SPRING), KEYSTONE dalej od pierścienia 4.
const RING_Y: Array[int] = [350, 293, 236, 175, 114]
const KEY_Y := 50
const HUB_Y := 406
const BUS_Y := 386  # rura napęd → tory boczne biegnie pod wierszem nazw pierścienia 0, nad legendami
const MID_X := 341
const LANE_LABEL_Y := 12  # px ekranu od góry pola
## Obszary A–H (propozycja D269 §3) – grupowanie węzłów do panelu sum (tylko widok; węzeł spoza listy pomijany).
const AREAS := {
	"A": ["drive_tm_2", "drive_hp_0", "drive_hp_1", "drive_hp_2", "drive_hp_3", "drive_hp_4", "drive_keystone"],
	"B": ["hook_wv_0", "hook_wv_1", "hook_wv_3", "hook_wv_4", "hook_keystone"],
	"C": ["hook_wv_2", "hook_sz_0", "hook_sz_1", "hook_sz_2", "hook_sz_3", "hook_sz_4"],
	"D": ["drive_bs_2", "drive_bs_3", "drive_bs_4", "drive_tm_0", "drive_tm_1", "drive_tm_3", "drive_tm_4"],
	"E": ["hook_dr_0", "hook_dr_1", "hook_dr_2", "hook_dr_4", "spring_so_1", "spring_so_2", "spring_so_4"],
	"F": ["floor_ch_0", "floor_ch_1", "floor_ch_3", "floor_ch_4", "floor_hk_0", "floor_hk_1", "floor_hk_2",
		"floor_hk_3", "floor_hk_4", "floor_sc_0", "floor_sc_1", "floor_sc_2", "floor_sc_3", "floor_sc_4",
		"floor_keystone"],
	"G": ["drive_bs_0", "drive_bs_1", "hook_dr_3", "spring_bl_3", "spring_pr_4", "floor_ch_2"],
	"H": ["spring_bl_0", "spring_bl_1", "spring_bl_2", "spring_bl_4", "spring_so_0", "spring_so_3", "spring_pr_0",
		"spring_pr_1", "spring_pr_2", "spring_pr_3", "spring_keystone"],
}

var selected := "hub"
var branch := "drive"

var _defs: Dictionary = {}  # id → to_json() definicji
var _order: Array[String] = []
var _states: Dictionary = {}  # id → state
var _snode: Dictionary = {}  # id → węzeł snapshotu (price, cost, currency, style, planned, active, counter)
var _whys: Dictionary = {}  # id → why_disabled akcji buy_upgrade (need_blood / need_souls / need_sand / planned)
var _cur_ls: Dictionary = {}  # waluta → Label ilości w legendzie
var _flow: Dictionary = {}
var _up: Dictionary = {}
var _clip: Control
var _bg: TextureRect
var _world: Control
var _pipes: PipeLayer
var _sand: Control
var _nodes: Control
var _labels: Control
var _fx: Control
var _tabs: HBoxContainer
var _top: HBoxContainer
var _side: VBoxContainer
var _card: NodeCard
var _dirty := true
var _sig := ""  # D237: stan węzłów z ostatniej przebudowy (płynący piasek przebudowuje tylko przy zmianie)
var _time_ls: Array[Label] = []  # liczniki piasku (górny pasek, panel)
var _fill: Dictionary = {}  # id węzła → czas od instalacji (s)
var _sand_rects: Array = []  # [ColorRect, id dziecka, indeks segmentu, liczba segmentów]
var _gears: Dictionary = {}  # id → GearNode


## Legenda kształtu płytki (pole, lewy dolny róg): mała płytka `GearNode.shape_rects` ×2 w kolorze `bone-shade`.
class ShapeMark:
	extends Control
	var shape := 0
	var crack := false
	var ring := Pal.BONE_SHADE
	const P := 12

	func _init(sh: int, cr := false, col := Pal.BONE_SHADE) -> void:
		shape = sh
		crack = cr
		ring = col
		custom_minimum_size = Vector2(P, P) * 2
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		for l: Array in [[0.0, Pal.INK], [1.0, ring], [2.0, Pal.VOID_2]]:
			for r: Rect2 in GearNode.shape_rects(shape, P, float(l[0])):
				draw_rect(Rect2(r.position * 2.0, r.size * 2.0), l[1])
		if crack:
			for q: Vector2 in [Vector2(1, 1), Vector2(2, 2), Vector2(2, 3), Vector2(3, 4)]:
				draw_rect(Rect2(Vector2(P - 1 - q.x, q.y) * 2.0, Vector2(2, 2)), Pal.INK)


class PipeLayer:
	extends Control
	## {a, b (px rysunku), st: full/open/locked}
	var segs: Array = []
	var joints: Array = []  # [punkt, st]
	var arrows: Array = []  # D241: [punkt, kierunek (oś), st] – rura jednokierunkowa
	var z := 2

	func _draw() -> void:
		var s := float(z)
		var seam := Pal.VOID_2  # E5: siatka przygaszona na tle v3 – czysty token (≈ dawny wall-seam 35% na tle ~#191619)
		var w := size / s
		var gx := 0
		while gx * GRID <= w.x:
			draw_rect(Rect2(Vector2(gx * GRID, 0) * s, Vector2(1, w.y) * s), seam)
			gx += 1
		var gy := 0
		while gy * GRID <= w.y:
			draw_rect(Rect2(Vector2(0, gy * GRID) * s, Vector2(w.x, 1) * s), seam)
			gy += 1
		var order := {"locked": 0, "open": 1, "full": 2}
		var sorted := segs.duplicate()
		sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return order[a["st"]] < order[b["st"]])
		for sg: Dictionary in sorted:  # obrys i ściany najpierw – zagięcia się zlewają
			_casing(sg, s)
		for sg: Dictionary in sorted:
			_inner(sg, s)
		for j: Array in joints:
			var p2: Vector2 = j[0]
			draw_rect(Rect2((p2 - Vector2(3, 3)) * s, Vector2(7, 7) * s), Pal.VOID)
			draw_rect(Rect2((p2 - Vector2(2, 2)) * s, Vector2(5, 5) * s), _wall(str(j[1])))
			draw_rect(Rect2(p2 * s, Vector2(1, 1) * s), Pal.FLESH_DARK)  # nit – blik żelaza
		for ar: Array in arrows:  # D241: grot schodkami – obrys `void`, wnętrze `bone`
			_chevron(ar[0], ar[1], s, 4, Pal.VOID)
			_chevron(ar[0], ar[1], s, 3, Pal.BONE)

	## Grot w kierunku `d` (oś): kolumny 1 px wzdłuż `d`, połowa wysokości maleje o 1.
	func _chevron(c: Vector2, d: Vector2, s: float, half: int, col: Color) -> void:
		var pr := Vector2(-d.y, d.x)
		for k in half + 1:
			var at := c + d * (k - 1)
			var h := half - k
			var a := at - pr * h
			var b := at + pr * h
			var r := Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs() + Vector2.ONE)
			draw_rect(Rect2(r.position * s, r.size * s), col)

	## E5b (v3): połączenie zamontowanych węzłów – „lina” w kolorze kości; pozostałe – ciemna rura żelazna `panel`.
	static func _wall(st: String) -> Color:
		return Pal.BONE_SHADE if st == "full" else Pal.PANEL

	## Prostokąt rury wzdłuż odcinka: wiersze lo…hi wokół osi, końce przedłużone o `ext` (zagięcia).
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


func setup(args: Dictionary) -> void:
	var m := str(args.get("node", ""))
	if m != "":
		selected = m
		var b := str((_defs.get(m, {}) as Dictionary).get("branch", m.get_slice("_", 0)))
		if b in BRANCH_ORDER:
			branch = b
	var bb := str(args.get("branch", ""))
	if bb in BRANCH_ORDER:
		branch = bb
	_dirty = true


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
	_tabs = UiBits.hbox(8)
	_tabs.position = TABS.position
	_tabs.size = TABS.size
	add_child(_tabs)
	_build_field()
	add_child(_top_bar())
	_build_side()
	for s: Signal in [EventBus.upgrade_installed, EventBus.upgrade_tree_reset,
			EventBus.settings_changed, EventBus.life_started]:
		s.connect(func(_p: Dictionary) -> void: _dirty = true)
	EventBus.sand_changed.connect(_on_sand)
	EventBus.currency_changed.connect(_on_currency)
	EventBus.upgrade_installed.connect(_on_installed)
	refresh()
	ScreenFit.attach(self)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_dirty = true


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


## Stan węzłów + dostępność `buy_upgrade` – tylko odczyt.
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
	_snode.clear()
	_whys.clear()
	for n: Dictionary in _up.get("nodes", []):
		_states[str(n["id"])] = str(n.get("state", "locked"))
		_snode[str(n["id"])] = n
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"buy_upgrade" and not bool(a.get("enabled", false)):
			_whys[str(a["params"].get("node", ""))] = str(a.get("why_disabled", ""))
	_flow = _up.get("flow", {})
	_sig = _nodes_sig()
	_time_ls.clear()
	if not _defs.has(selected):
		selected = "hub"
	if selected != "hub" and _branch_of(selected) != branch:
		branch = _branch_of(selected)
	_build_tabs()
	_build_world()
	_build_top()
	_build_panel()


func _branch_of(id: String) -> String:
	return str((_defs.get(id, {}) as Dictionary).get("branch", ""))


## Definicja + pola snapshotu (stan, cena, waluta, styl, planned, active, counter).
func _node(id: String) -> Dictionary:
	var n: Dictionary = (_defs.get(id, {}) as Dictionary).duplicate()
	n["state"] = _states.get(id, "installed" if id == "hub" else "locked")
	n["price"] = float(n.get("cost_sand_s", 0))
	var sn: Dictionary = _snode.get(id, {})
	for k: String in ["price", "cost", "currency", "style", "planned", "active", "counter"]:
		if sn.has(k):
			n[k] = sn[k]
	n["installed_count"] = int(_up.get("count", 0))
	return n


func _action(id: String) -> Dictionary:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"buy_upgrade" and str(a["params"].get("node", "")) == id:
			return a
	return {}


## Węzeł do karty: preview akcji (available/poor/planned – z `total`), inaczej definicja + `total_preview` systemu;
## + `next_name` (następny pierścień toru – zapowiedź `NEXT · …`).
func _card_node(id: String) -> Dictionary:
	var act := _action(id)
	var n: Dictionary
	if not act.is_empty():
		n = (act.get("preview", {}) as Dictionary).duplicate()
		n["installed_count"] = int(_up.get("count", 0))
		var sn: Dictionary = _snode.get(id, {})
		for k: String in ["active", "counter", "style", "planned"]:
			if sn.has(k) and not n.has(k):
				n[k] = sn[k]
	else:
		n = _node(id)
		if Run.upgrades != null and id != "hub":
			n["total"] = Run.upgrades.total_preview(StringName(id))
	var nx := _next_in_lane(id)
	if nx != "":
		n["next_name"] = CogBits.name_of(_node(nx))
		n["next_planned"] = bool(_node(nx).get("planned", false))
	return n


## Następny węzeł toru (ring + 1; po pierścieniu 4 – KEYSTONE gałęzi). Tylko geometria definicji.
func _next_in_lane(id: String) -> String:
	var d: Dictionary = _defs.get(id, {})
	if d.is_empty() or str(d.get("kind", "")) in ["hub", "keystone"]:
		return ""
	var b := str(d.get("branch", ""))
	var ln := int(d.get("lane", -1))
	var k := int(d.get("ring", 0)) + 1
	for oid: String in _order:
		var o: Dictionary = _defs[oid]
		if str(o.get("branch", "")) != b:
			continue
		if int(o.get("lane", -1)) == ln and int(o.get("ring", -1)) == k:
			return oid
		if str(o.get("kind", "")) == "keystone" and k > 4:
			return oid
	return ""


## Węzły widoczne w bieżącej zakładce (gałąź + napęd).
func _visible_ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in _order:
		if id == "hub" or _branch_of(id) == branch:
			out.append(id)
	return out


## Pozycja węzła w polu gałęzi (px rysunku): kolumna toru, wiersz pierścienia; KEYSTONE u góry, napęd na dole.
func _pos(id: String) -> Vector2:
	var d: Dictionary = _defs.get(id, {})
	match str(d.get("kind", "")):
		"hub":
			return Vector2(MID_X, HUB_Y)
		"keystone":
			return Vector2(MID_X, KEY_Y)
	var ln := clampi(int(d.get("lane", 1)), 0, 2)
	var k := clampi(int(d.get("ring", 0)), 0, RING_Y.size() - 1)
	return Vector2(LANE_X[ln], RING_Y[k])


# --- zakładki gałęzi -------------------------------------------------------------------------------------------

func _build_tabs() -> void:
	UiBits.clear(_tabs)
	for b: String in BRANCH_ORDER:
		_tabs.add_child(_tab(b))


## Zakładka: nazwa gałęzi (Silkscreen 24) + `n / 16` zamontowanych, podtytuł tematu (16). Wybrana: tło `void-2`,
## ramka `bone-shade`, pasek `blood` u góry; pozostałe: tło `void`, ramka `panel`, tekst `flesh`.
func _tab(b: String) -> Control:
	var on := b == branch
	var box := SchemBits.box(Pal.VOID_2 if on else Pal.VOID, 3, Vector4(16, 8, 16, 6),
		Pal.BONE_SHADE if on else Pal.PANEL)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	box.tooltip_text = "%s · %s" % [CogBits.branch_name(b), tr("UI_UT_SUB_%s" % b.to_upper())]
	box.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed \
				and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_set_branch(b))
	var col := UiBits.vbox(2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := UiBits.hbox(8)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := UiBits.label(CogBits.branch_name(b), &"LabelTitle", Pal.BONE if on else Pal.FLESH)
	t.uppercase = true
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(t)
	var have := 0
	var total := 0
	for id: String in _order:
		if _branch_of(id) == b:
			total += 1
			if _states.get(id, "") == "installed":
				have += 1
	r.add_child(UiBits.label(tr("UI_UT_TAB_COUNT_FMT").format({"n": have, "total": total}), &"LabelLabel",
		Pal.BONE_SHADE if on else Pal.FLESH_DARK))
	col.add_child(r)
	var sub := UiBits.label(tr("UI_UT_SUB_%s" % b.to_upper()), &"LabelLabel", Pal.BONE_SHADE if on else Pal.FLESH_DARK)
	sub.uppercase = true
	col.add_child(sub)
	box.add_child(col)
	if on:
		var bar := ColorRect.new()
		bar.color = Pal.BLOOD
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.custom_minimum_size = Vector2(0, 4)
		bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		bar.position = Vector2(0, -3)
		col.add_child(bar)
		col.move_child(bar, 0)
	TutorialHint.tag(box, "upgrade_tab_%s" % b)
	return box


func _set_branch(b: String) -> void:
	if b == branch or b not in BRANCH_ORDER:
		return
	branch = b
	if selected == "hub" or _branch_of(selected) != b:
		selected = _first_of(b)
	refresh()


## Wybór po zmianie gałęzi: pierwszy dostępny węzeł gałęzi, inaczej środkowy tor pierścienia 0.
func _first_of(b: String) -> String:
	var fallback := ""
	for id: String in _order:
		if _branch_of(id) != b:
			continue
		var d: Dictionary = _defs[id]
		if fallback == "" and int(d.get("lane", -1)) == 1 and int(d.get("ring", -1)) == 0:
			fallback = id
		if _states.get(id, "") in ["available", "poor"]:
			return id
	return fallback if fallback != "" else "hub"


# --- pole gałęzi -----------------------------------------------------------------------------------------------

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
	_clip.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_clip)
	_bg = TextureRect.new()  # tło pola v3 (kafelkowane)
	_bg.texture = UiAssets.texture(FIELD_BG)
	_bg.stretch_mode = TextureRect.STRETCH_TILE
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiAssets.apply_filter(_bg, FIELD_BG)
	_bg.size = _clip.size
	_clip.add_child(_bg)
	_world = Control.new()
	_world.mouse_filter = Control.MOUSE_FILTER_PASS
	_world.size = _clip.size
	_clip.add_child(_world)
	_pipes = PipeLayer.new()
	_pipes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pipes.size = _clip.size
	_pipes.z = Z
	_world.add_child(_pipes)
	_sand = Control.new()
	_sand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.add_child(_sand)
	_labels = Control.new()
	_labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_labels.size = _clip.size
	_world.add_child(_labels)
	_nodes = Control.new()
	_nodes.mouse_filter = Control.MOUSE_FILTER_PASS
	_world.add_child(_nodes)
	_fx = Control.new()
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.add_child(_fx)


func _build_world() -> void:
	_build_pipes()
	UiBits.clear(_nodes)
	UiBits.clear(_labels)
	_gears.clear()
	for id: String in _visible_ids():
		var n := _node(id)
		var g := GearNode.new()
		g.hold = _fill.has(id)  # Q-195: zębatka rusza dopiero, gdy piasek dojdzie rurą
		var sc := 1 if id == "hub" else NODE_S
		g.setup(n, str(n["state"]), sc, id == selected)
		var c := float(g.canvas_px())
		g.position = (_pos(id) * Z - Vector2(c, c) * sc * 0.5).floor()
		g.picked.connect(_on_picked)
		g.tooltip_text = _tip(n)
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
			_node_labels(n, float(CogBits.PLATE[CogBits.kind_of(n)]) * sc)
	_lane_heads()
	_labels.add_child(_legend_shapes())
	_labels.add_child(_legend_colors())


## Podpowiedź węzła: nazwa · wartość (planowany: + NOT YET FORGED; warunkowy zamontowany: stan żaru i licznik).
func _tip(n: Dictionary) -> String:
	if CogBits.is_hub(n):
		return CogBits.name_of(n)
	var t := "%s · %s" % [CogBits.name_of(n), CogBits.node_value(n, false)]
	if str(n["state"]) == "planned" or bool(n.get("planned", false)) and str(n["state"]) != "installed":
		t += "\n" + tr("WHY_PLANNED")
	elif str(n.get("style", "")) == "cond" and str(n["state"]) == "installed":
		t += "\n" + _cond_text(n)
	return t


static func _cond_text(n: Dictionary) -> String:
	var s := TranslationServer.translate("UI_UT_COND_ACTIVE" if bool(n.get("active", true)) else "UI_UT_COND_COLD")
	if int(n.get("counter", -1)) >= 0:
		s += " · %d" % int(n["counter"])
	return s


## Wiersz pod płytką: nazwa własna + (zamontowany: wartość, warunkowy – licznik; planowany: NOT YET FORGED;
## reszta: chip ceny w walucie węzła, brak środków – liczba `alarm`; zablokowany środek – kwadraciki wymagań).
func _node_labels(n: Dictionary, plate_px: float) -> void:
	var st := str(n["state"])
	var planned := st == "planned" or bool(n.get("planned", false)) and st != "installed"
	var row := UiBits.hbox(6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nb := SchemBits.box(Pal.VOID_2, 2, Vector4(8, 3, 8, 3), Pal.INK)
	nb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nl := UiBits.label(CogBits.name_of(n), &"LabelLabel",
		Pal.BONE if st in ["installed", "available", "poor"] else (Pal.FLESH_DARK if planned else Pal.FLESH))
	nl.uppercase = true
	nb.add_child(nl)
	row.add_child(nb)
	if st == "installed":
		var v := CogBits.node_value(n)
		if str(n.get("style", "")) == "cond" and int(n.get("counter", -1)) >= 0:
			v += " · %d" % int(n["counter"])
		if v != "":
			row.add_child(CogBits.plaque(v, Pal.BONE_SHADE))
	elif planned:
		var pb := SchemBits.box(Pal.VOID, 2, Vector4(8, 3, 8, 3), Pal.PANEL)
		pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pl := UiBits.label(tr("UI_UT_LEG_PLANNED"), &"LabelLabel", Pal.FLESH_DARK)
		pl.uppercase = true
		pb.add_child(pl)
		row.add_child(pb)
	else:
		row.add_child(CogBits.cost_row(n, str(_whys.get(str(n["id"]), "")) if st == "poor" else ""))
		if st == "locked":  # D241: węzeł środkowy – kwadraciki wymagań
			var reqs := _requirements(str(n["id"]))
			if not reqs.is_empty() and not req_met(reqs):
				var marks := req_marks(reqs, 12)
				marks.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				row.add_child(marks)
	_labels.add_child(row)  # w drzewie przed pomiarem – rozmiar z Theme (inaczej wiersz rośnie do fontu domyślnego)
	row.reset_size()
	var p := _pos(str(n["id"])) * Z
	var x := clampf(floorf(p.x - row.size.x / 2.0), 8.0, _clip.size.x - 8.0 - row.size.x)  # długie PL – w polu
	row.position = Vector2(x, floorf(p.y + plate_px / 2.0 + 4))


## Etykiety torów nad kolumnami (`UI_UT_LANE_<KOD>`; brak tekstu – kod toru).
func _lane_heads() -> void:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_labels.add_child(c)
	for id: String in _visible_ids():
		var d: Dictionary = _defs[id]
		if int(d.get("ring", -1)) != 0 or int(d.get("lane", -1)) < 0:
			continue
		var code := str(d.get("code", "")).to_upper()
		var k := "UI_UT_LANE_%s" % code
		var t := tr(k)
		var box := SchemBits.box(Pal.VOID, 3, Vector4(12, 4, 12, 4), Pal.FLESH_DARK)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l := UiBits.label(code if t == k else t, &"LabelLabel", Pal.BONE_SHADE)
		l.uppercase = true
		box.add_child(l)
		c.add_child(box)
		box.reset_size()
		box.position = Vector2(floorf(LANE_X[int(d["lane"])] * Z - box.size.x / 2.0), LANE_LABEL_Y)


## Legenda kształtów (lewy dolny róg pola): koło – płaski, sześciokąt – warunkowy, kwadrat z pęknięciem – z wadą.
func _legend_shapes() -> Control:
	var row := UiBits.hbox(16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for e: Array in [[GearNode.SHAPE_CIRCLE, false, "UI_UT_STYLE_FLAT"], [GearNode.SHAPE_HEX, false, "UI_UT_STYLE_COND"],
			[GearNode.SHAPE_SQUARE, true, "UI_UT_STYLE_FLAW"]]:
		var it := UiBits.hbox(8)
		it.add_child(ShapeMark.new(int(e[0]), bool(e[1])))
		var l := UiBits.label(tr(str(e[2])), &"LabelLabel", Pal.BONE_SHADE)
		l.uppercase = true
		it.add_child(l)
		row.add_child(it)
	var box := SchemBits.box(Pal.VOID, 3, Vector4(12, 6, 12, 6), Pal.PANEL)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_KEEP_SIZE, 16)
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	return box


## Legenda walut (prawy dolny róg pola): ramka `blood` = Krew, ramka `bone` = Dusze, `panel` = jeszcze nie wykute.
func _legend_colors() -> Control:
	var row := UiBits.hbox(16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for e: Array in [[Pal.BLOOD, "UI_UT_LEG_BLOOD"], [Pal.BONE, "UI_UT_LEG_SOULS"], [Pal.PANEL, "UI_UT_LEG_PLANNED"]]:
		var it := UiBits.hbox(8)
		it.add_child(ShapeMark.new(GearNode.SHAPE_SQUARE, false, e[0]))
		var l := UiBits.label(tr(str(e[1])), &"LabelLabel", Pal.BONE_SHADE)
		l.uppercase = true
		it.add_child(l)
		row.add_child(it)
	var box := SchemBits.box(Pal.VOID, 3, Vector4(12, 6, 12, 6), Pal.PANEL)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_KEEP_SIZE, 16)
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	return box


# --- rury ------------------------------------------------------------------------------------------------------

func _build_pipes() -> void:
	var segs: Array = []
	var joints: Array = []
	var arrows: Array = []
	for c: Node in _sand.get_children():
		c.queue_free()
	_sand_rects.clear()
	var vis := _visible_ids()
	var done := {}
	for a_id: String in vis:
		for b_v: Variant in (_defs[a_id] as Dictionary).get("neighbors", []):
			var b_id := str(b_v)
			if not vis.has(b_id):
				continue
			var key := a_id + "|" + b_id if a_id < b_id else b_id + "|" + a_id
			if done.has(key):
				continue
			done[key] = true
			var ia: bool = _states.get(a_id, "") == "installed" or a_id == "hub"
			var ib: bool = _states.get(b_id, "") == "installed" or b_id == "hub"
			var st := "full" if ia and ib else ("open" if ia or ib else "locked")
			# kierunek piasku: od rodzica (`flow`), inaczej od niższego pierścienia
			var from := a_id
			var to := b_id
			if str(_flow.get(a_id, "")) == b_id:
				from = b_id
				to = a_id
			elif str(_flow.get(b_id, "")) != a_id and _ring(b_id) < _ring(a_id):
				from = b_id
				to = a_id
			var pts := _route(from, to)
			for i in pts.size() - 1:
				segs.append({"a": pts[i], "b": pts[i + 1], "st": st})
				if st == "full":
					_add_sand(pts[i], pts[i + 1], to, i, pts.size() - 1)
			for ji in range(1, pts.size() - 1):
				joints.append([pts[ji], st])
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
	_pipes.segs = segs
	_pipes.joints = joints
	_pipes.arrows = arrows
	_pipes.queue_redraw()
	_update_fill()


func _ring(id: String) -> int:
	return int((_defs.get(id, {}) as Dictionary).get("ring", -1))


## D241: węzeł źródłowy rury jednokierunkowej między a i b (ten, którego `one_way_to` zawiera sąsiada) albo "".
func _one_way(a_id: String, b_id: String) -> String:
	if ((_defs[a_id] as Dictionary).get("one_way_to", []) as Array).has(b_id):
		return a_id
	if ((_defs[b_id] as Dictionary).get("one_way_to", []) as Array).has(a_id):
		return b_id
	return ""


## Trasa rury tylko poziomo/pionowo: prosto albo z zagięciem przy węźle środkowym – KEYSTONE: wzdłuż kolumny toru
## bocznego, potem poziomo; napęd: krótko w górę do szyny `BUS_Y`, poziomo, w górę do pierścienia 0.
func _route(a_id: String, b_id: String) -> Array:
	var a := _pos(a_id)
	var b := _pos(b_id)
	if is_equal_approx(a.x, b.x) or is_equal_approx(a.y, b.y):
		return [a, b]
	var side := b if is_equal_approx(a.x, MID_X) else a
	var mid := a if side == b else b
	if is_equal_approx(mid.y, HUB_Y):  # napęd: w górę do szyny, poziomo pod tor, w górę do pierścienia 0
		var pts: Array = [mid, Vector2(mid.x, BUS_Y), Vector2(side.x, BUS_Y), side]
		if side == a:
			pts.reverse()
		return pts
	return [a, Vector2(side.x, mid.y), b]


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
		# D269: wymaganie planowane (węzeł [N]) jest spełnione, gdy sam węzeł jest osiągalny (stan `planned` systemu)
		var pl := bool(r.get("planned", false)) or bool(rn.get("planned", false))
		var ok: bool = bool(r.get("installed", false)) or (pl and str(_states.get(rid, "")) == "planned")
		out.append({"id": rid, "installed": ok, "planned": pl and ok and not bool(r.get("installed", false)),
			"name": "%s %s" % [CogBits.name_of(rn), CogBits.node_value(rn, false)] if not rn.is_empty() else rid})
	return out


static func req_met(reqs: Array) -> bool:
	return reqs.all(func(r: Dictionary) -> bool: return bool(r.get("installed", false)))


## Rząd kwadracików wymagań (D241; wzór Drzewa Blizn): `ink`, zamontowany – `blood` z blikiem `bone-shade`,
## brakujący – `void-2` z obwódką `flesh-dark`. `px` – bok kwadratu (px ekranu).
static func req_marks(reqs: Array, px := 12) -> HBoxContainer:
	var row := UiBits.hbox(4)
	for r: Dictionary in reqs:
		row.add_child(req_mark(bool(r.get("installed", false)), px, bool(r.get("planned", false))))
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
		row.add_child(req_mark(on, 20, bool(r.get("planned", false))))
		var l := UiBits.label(str(r.get("name", r.get("id", ""))), &"LabelLabel", Pal.BONE if on else Pal.FLESH)
		l.uppercase = true
		row.add_child(l)
		v.add_child(row)
	return v


## `planned` – wymaganie planowane, spełnione przelotowo (D269): ramka `panel`, wnętrze `void-2` z kropką `panel`.
static func req_mark(on: bool, px := 12, planned := false) -> Control:
	var box := ColorRect.new()
	box.color = Pal.INK
	box.custom_minimum_size = Vector2(px, px)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b := 2
	var ring := ColorRect.new()
	ring.color = Pal.PANEL if planned else (Pal.BLOOD if on else Pal.FLESH_DARK)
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


## Piasek we wnętrzu odcinka (2 px) – ColorRect z `sand_flow`; kolory z Pal, kierunek a→b.
func _add_sand(a: Vector2, b: Vector2, child: String, idx: int, count: int) -> void:
	var r := PipeLayer.box(a, b, 0, 1, 0)
	var horiz := is_equal_approx(a.y, b.y)
	var cr := ColorRect.new()
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cr.position = r.position * Z
	cr.size = r.size * Z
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


# --- wybór i klawisze ------------------------------------------------------------------------------------------

func _on_picked(id: String) -> void:
	_select(id)


func _select(id: String, _follow := false) -> void:
	if id == selected or not _defs.has(id):
		return
	selected = id
	if id != "hub":
		branch = _branch_of(id)
	refresh()


## Strzałki: sąsiad po rurach w tej gałęzi, Enter: INSTALL, TAB / 1–4: gałąź.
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
		KEY_TAB:
			var i := BRANCH_ORDER.find(branch)
			var step := -1 if (e as InputEventKey).shift_pressed else 1
			_set_branch(BRANCH_ORDER[posmod(i + step, BRANCH_ORDER.size())])
			get_viewport().set_input_as_handled()
			return
		KEY_1, KEY_2, KEY_3, KEY_4:
			_set_branch(BRANCH_ORDER[k - KEY_1])
			get_viewport().set_input_as_handled()
			return
		_:
			return
	var vis := _visible_ids()
	var best := ""
	var best_score := 0.5
	for nv: Variant in (_defs[selected] as Dictionary).get("neighbors", []):
		if not vis.has(str(nv)):
			continue
		var v := _pos(str(nv)) - _pos(selected)
		var sc := v.normalized().dot(dir)
		if sc > best_score + 0.001 or (best != "" and is_equal_approx(sc, best_score)
				and v.length() < (_pos(best) - _pos(selected)).length()):
			best_score = sc
			best = str(nv)
	if best != "":
		_select(best)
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
	var box := Vector2(CogBits.CANVAS[kind], CogBits.CANVAS[kind]) * Z * (_frame_px(flash) / gear.x)
	r.position = (_pos(id) * Z - box * 0.5).floor()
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


## Waluty teraz (górny pasek): chip na walutę – ramka w kolorze waluty (RED = BLOOD, WHITE = SOULS), ikona, ilość.
## D269: waluta jest per węzeł (ramka płytki), więc bez listy gałęzi.
func _legend() -> Control:
	var row := UiBits.hbox(12)
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_cur_ls.clear()
	for cur: String in ["blood", "souls"]:
		var chip := SchemBits.box(Pal.VOID, 3, Vector4(10, 4, 12, 4), CogBits.currency_ring(cur))
		chip.mouse_filter = Control.MOUSE_FILTER_PASS
		chip.tooltip_text = tr("UI_UT_LEGEND_TIP_%s" % cur.to_upper())
		var r := UiBits.hbox(8)
		r.add_child(UiAssets.boxed(CogBits.CUR_ICON[cur], (CogBits.CUR_ICON_PX[cur] as Vector2) * 1.5))
		var amt := UiBits.label(str(Run.blood if cur == "blood" else Run.souls), &"LabelTitle")
		_cur_ls[cur] = amt
		r.add_child(amt)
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
	var sb := SchemBits.flat(Pal.VOID_2, 0, Vector4(28, 16, 28, 20))
	sb.border_width_left = 4
	sb.border_color = Pal.INK
	side.add_theme_stylebox_override(&"panel", sb)
	_side = UiBits.vbox(8)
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
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_side.add_child(sp)
	_side.add_child(_areas_box())
	var back := PlaqueButton.make("‹ " + tr("UI_BACK"), Vector2(0, 64))
	back.tooltip_text = tr("UI_BACK_TO_CELLAR") + " · " + tr("UI_ESC")
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(func() -> void: close_requested.emit())
	_side.add_child(back)


## `SAND LEFT` + timer 64 (D237: piasek płynie – timer odświeża `_on_sand`); `LIFE n` w jednym wierszu z timerem.
func _sand_box() -> Control:
	var box := SchemBits.box(Pal.PANEL, 3, Vector4(20, 6, 20, 8))
	var col := UiBits.vbox(0)
	var head := UiBits.hbox(8)
	var l := UiBits.label(tr("HUD_SAND_LEFT"), &"LabelLabel", Pal.BONE_SHADE)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(l)
	head.add_child(UiBits.label(tr("UI_LIFE_FMT").format({"n": Run.life_index}), &"LabelLabel", Pal.BONE_SHADE))
	col.add_child(head)
	var r := UiBits.hbox(16)
	r.add_child(UiAssets.boxed(&"ui_hourglass_small", Vector2(28, 32)))
	var tl := UiBits.label(Hourglass.format_mmss(Run.sand_ticks), &"LabelTimer")
	_time_ls.append(tl)
	r.add_child(tl)
	col.add_child(r)
	box.add_child(col)
	return box


## D269 §6.2 pkt 5: panel sum = 8 obszarów A–H (wiersz: nazwa, kwadracik na węzeł – zamontowany `bone`, do kupienia
## `flesh-dark`, zablokowany `panel`, planowany pusty – i `n / m`); podpowiedź wiersza: zamontowane węzły z wartością.
## Pod spodem wydana Krew i Dusze osobno (`spent_blood`, `spent_souls`). Zastępuje listę 30+ sum (przycisk BACK
## mieści się w 1080 px).
func _areas_box() -> Control:
	var box := SchemBits.box(Pal.VOID, 3, Vector4(14, 6, 14, 8), Pal.PANEL)
	var col := UiBits.vbox(2)
	var head := UiBits.hbox(8)
	var hl := UiBits.label(tr("UI_UT_AREAS"), &"LabelLabel", Pal.BONE_SHADE)
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hl)
	head.add_child(UiBits.label(tr("UI_UT_COGS_N_FMT").format({"n": int(_up.get("count", 0))}), &"LabelLabel",
		Pal.BONE_SHADE))
	col.add_child(head)
	for letter: String in ["A", "B", "C", "D", "E", "F", "G", "H"]:
		col.add_child(_area_row(letter))
	var spent := UiBits.hbox(8)
	var sl := UiBits.label(tr("UI_UT_SPENT"), &"LabelLabel", Pal.BONE_SHADE)
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spent.add_child(sl)
	for cur: String in ["blood", "souls"]:
		spent.add_child(CogBits.cost_chip(cur, int(_up.get("spent_" + cur, 0)), false))
	col.add_child(spent)
	box.add_child(col)
	return box


func _area_row(letter: String) -> Control:
	var row := UiBits.hbox(8)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var ids: Array = AREAS[letter]
	var have := 0
	var tips := PackedStringArray([tr("UI_UT_AREA_%s" % letter)])
	var pips := UiBits.hbox(2)
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for idv: Variant in ids:
		var id := str(idv)
		if not _defs.has(id):
			continue
		var n := _node(id)
		var st := str(n["state"])
		if st == "installed":
			have += 1
			tips.append("%s · %s" % [CogBits.name_of(n), CogBits.node_value(n, false)])
		pips.add_child(_pip(st, bool(n.get("planned", false))))
	row.tooltip_text = "\n".join(tips) if tips.size() > 1 else "%s\n–" % tips[0]
	var nl := UiBits.label(tr("UI_UT_AREA_%s" % letter), &"LabelLabel", Pal.BONE if have > 0 else Pal.FLESH)
	nl.uppercase = true
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(nl)
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pips)
	var cl := UiBits.label("%d/%d" % [have, ids.size()], &"LabelLabel", Pal.BONE if have > 0 else Pal.FLESH_DARK)
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cl.custom_minimum_size = Vector2(48, 0)
	cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(cl)
	return row


## Kwadracik węzła w wierszu obszaru (8 px, obrys `ink`).
static func _pip(st: String, planned: bool) -> Control:
	var b := ColorRect.new()
	b.color = Pal.INK
	b.custom_minimum_size = Vector2(8, 8)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inner := ColorRect.new()
	inner.position = Vector2(2, 2)
	inner.size = Vector2(4, 4)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if st == "installed":
		inner.color = Pal.BONE
	elif planned or st == "planned":
		inner.color = Pal.VOID
	elif st in ["available", "poor"]:
		inner.color = Pal.FLESH_DARK
	else:
		inner.color = Pal.PANEL
	b.add_child(inner)
	return b
