# Stół kreślarski (M5; spec docs/grafika/ekrany/drafting.md). E1 (etap 3, 09.11.2026): układ 1:1 ze wzorcem v3
# `Screens/flow/05-schematics` – górny pasek (‹ BACK TO THE CELLAR, tytuł + podtytuł, tabliczka TIME PAUSED, pod nią
# MACHINES n / 12, kafle Krew / Dusze / Złom / 4 kryształy), pergamin `schem_parchment` w ciemnej ramie z nitami
# (x 20…1476, y 116…1060), trzy kolumny rodzin (Wyrok 272, Próba 748, Pokuta 1225; tier II ±100), węzły 130 px
# w rzędach 277/436/673/896, podpisy na podkładkach, linie tuszu szyną nad niższym węzłem; prawy panel (x 1492…1884):
# SCHEMATIC + BUILDS ›, nazwa, linia rodziny, tagi, opis, SCHEMATIC COST z wyborem kryształu, GOAL, notka, BUY.
# Nieznane Maszyny – `???` (D188). Dane: `snapshot.run.schematics.nodes[]` + akcje `buy_schematic` (cena,
# `why_disabled`, `crystals_auto`). BUY → `decide(buy_schematic {schematic, crystals?})`; BACK / Esc → `close_screen`.
# Zakup: plama tuszu + pieczęć (taśmy Animatora `schematics_*`); „Ogranicz ruch” → od razu stan końcowy.
class_name DraftingScreen
extends Control

signal close_requested

const FRAME := Rect2(20, 116, 1456, 944)  # ciemna rama pergaminu
const PARCH := Rect2(42, 132, 1412, 912)  # pergamin (ilustracja v3 rozciągnięta w ramie)
const RIVETS: Array[Vector2] = [Vector2(56, 147), Vector2(1437, 147), Vector2(56, 1021), Vector2(1437, 1021)]
const COL_X := {"verdict": 272, "trial": 748, "penance": 1225}
const ROW_Y := {1: 896, 2: 673, 3: 436, 4: 277}  # środki węzłów (px ekranu)
const FAM_ORDER: Array[String] = ["verdict", "trial", "penance"]
const FAM_Y := 189
const TIER_DX := 100
const NODE := 130.0
const LABEL_GAP := 26  # od dolnej krawędzi węzła do podpisu (miejsce na pieczęć)
const RAIL_UP := 25  # szyna linii nad górną krawędzią niższego węzła
const SIDE := Rect2(1492, 116, 392, 944)
const SIDE_W := 392 - 2 * 3 - 2 * 12  # szerokość treści panelu
const SIDE_NODE := 116.0
const CRYSTALS: Array[String] = ["quartz", "garnet", "onyx", "opal"]
const CUR_KEYS := {"verdict": "UI_DRAFT_CUR_VERDICT", "trial": "UI_DRAFT_CUR_TRIAL",
	"penance": "UI_DRAFT_CUR_PENANCE"}

var selected := ""

var _world: Control
var _edges: SchemEdges
var _labels: Control
var _top: Control
var _side: VBoxContainer
var _fx: Control
var _nodes: Dictionary = {}  # id → node (snapshot)
var _centers: Dictionary = {}  # id → Vector2 (px ekranu)
var _cry_sel: Array[String] = []
var _time_l: Label  # D237: licznik piasku w górnym pasku (bez `TIME PAUSED`)
var _sig := ""


class SchemEdges:
	extends Control
	## [[punkty px ekranu], styl] – styl: bought / next / leg / locked; tylko odcinki poziome i pionowe.
	var paths: Array = []

	func _draw() -> void:
		var order := {"locked": 0, "leg": 1, "next": 2, "bought": 3}
		var sorted := paths.duplicate()
		sorted.sort_custom(func(a: Array, b: Array) -> bool: return order[a[1]] < order[b[1]])
		for p: Array in sorted:
			var pts: Array = p[0]
			var st: String = p[1]
			var w := 4.0 if st == "bought" else 3.0
			var c := Pal.VOID
			var dash := Vector2(0, 0)  # [kreska, przerwa]; 0 = ciągła
			match st:
				"next":
					dash = Vector2(12, 6)
				"leg":
					dash = Vector2(9, 6)
					c = Pal.BLOOD
				"locked":
					dash = Vector2(6, 6)
					c = Pal.FLESH_DARK
			for i in pts.size() - 1:
				_seg(pts[i], pts[i + 1], w, c, dash)

	func _seg(a: Vector2, b: Vector2, w: float, c: Color, dash: Vector2) -> void:
		var d := b - a
		var length := d.length()
		if length <= 0.0:
			return
		var dir := d / length
		var t := 0.0
		while t < length:
			var e := length if dash.x <= 0.0 else minf(length, t + dash.x)
			var p0 := a + dir * t
			var p1 := a + dir * e
			var r := Rect2(p0.min(p1) - Vector2(w, w) / 2.0, (p1 - p0).abs() + Vector2(w, w))
			draw_rect(Rect2(r.position.round(), r.size.round()), c)
			if dash.x <= 0.0:
				break
			t = e + dash.y


class Rivets:
	extends Control
	## Nity ramki pergaminu (ilustracja – gładkie koła): łeb `bone-shade`, obwódka `void`, nacięcie.
	var at: Array[Vector2] = []

	func _draw() -> void:
		for p: Vector2 in at:
			draw_rect(Rect2(p - Vector2(15, 15), Vector2(30, 30)), Pal.VOID)
			draw_circle(p, 11.0, Pal.VOID, true, -1.0, false)
			draw_circle(p, 9.0, Pal.BONE_SHADE, true, -1.0, false)
			draw_circle(p + Vector2(-2, -2), 4.0, Pal.BONE, true, -1.0, false)
			draw_line(p - Vector2(6, 0), p + Vector2(6, 0), Pal.VOID, 3.0, false)


func setup(args: Dictionary) -> void:
	selected = str(args.get("schematic", ""))  # z screen_opened {id drafting, schematic} (akcja open_drafting)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Pal.INK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_world = Control.new()
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.size = Vector2(1920, 1080)
	add_child(_world)
	var frame := J4Box.make([[Pal.INK, 3], [Pal.PANEL, 2], [Pal.VOID, 3]], Pal.VOID_2, 6, Vector4.ZERO)
	frame.position = FRAME.position
	frame.size = FRAME.size
	frame.custom_minimum_size = FRAME.size
	_world.add_child(frame)
	var parch := TextureRect.new()
	parch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parch.texture = UiAssets.texture(&"schem_parchment")
	parch.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	parch.stretch_mode = TextureRect.STRETCH_SCALE
	UiAssets.linear(parch)
	parch.position = PARCH.position
	parch.size = PARCH.size
	_world.add_child(parch)
	var riv := Rivets.new()
	riv.at = RIVETS
	riv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	riv.size = Vector2(1920, 1080)
	_world.add_child(riv)
	_edges = SchemEdges.new()
	_edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edges.size = Vector2(1920, 1080)
	_world.add_child(_edges)
	_labels = Control.new()
	_labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_labels.size = Vector2(1920, 1080)
	_world.add_child(_labels)
	_fx = Control.new()
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.size = Vector2(1920, 1080)
	add_child(_fx)
	_top = Control.new()
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.size = Vector2(1920, 112)
	add_child(_top)
	var side := J4Box.make([[Pal.INK, 3]], Pal.VOID_2, 0, Vector4(12, 18, 12, 16))
	side.position = SIDE.position
	side.size = SIDE.size
	side.custom_minimum_size = SIDE.size
	side.clip_contents = true
	side.mouse_filter = Control.MOUSE_FILTER_STOP
	_side = UiBits.vbox(6)
	side.add_child(_side)
	add_child(side)
	for s: Signal in [EventBus.schematic_bought, EventBus.currency_changed, EventBus.crystal_spent,
			EventBus.schematic_goal_met, EventBus.settings_changed]:
		s.connect(func(_p: Dictionary) -> void: _sig = "")
	# D237: płynący piasek (`flow`, 4×/s) nie przebudowuje ekranu – stan Schematów i tak porównuje `_sig`
	EventBus.sand_changed.connect(func(p: Dictionary) -> void:
		if str(p.get("reason", "")) != "flow":
			_sig = "")
	EventBus.schematic_bought.connect(_on_bought)
	refresh()
	ScreenFit.attach(self)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


func _process(_delta: float) -> void:
	refresh()
	if is_instance_valid(_time_l):  # D237: piasek płynie – sam licznik, bez przebudowy ekranu
		var t := Hourglass.format_mmss(Run.sand_ticks)
		if _time_l.text != t:
			_time_l.text = t


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_sig = ""


func _snap() -> Dictionary:
	return Run.snapshot() if Run.is_alive else {}


func refresh() -> void:
	var snap := _snap()
	var sc: Dictionary = snap.get("schematics", {})
	_nodes.clear()
	for n: Dictionary in sc.get("nodes", []):
		_nodes[str(n["id"])] = n
	if not _nodes.has(selected):  # wybór przed sygnaturą – inaczej pierwsze odświeżenie po otwarciu przebudowuje 2×
		selected = _first_pick()
		_cry_sel.clear()
	# Odliczania (`next_offer_s`, `offer.left_s`) płyną co tik (D237: czas leci zawsze) i nie są na tym ekranie –
	# w sygnaturze przebudowywały świat co klatkę, kasując BUY / węzły między wciśnięciem a puszczeniem myszy.
	var sc_sig := sc.duplicate()
	sc_sig.erase("next_offer_s")
	sc_sig["offer"] = (sc.get("offer", {}) as Dictionary).get("ids", [])
	var sig := JSON.stringify(sc_sig) + selected + str(_cry_sel) + str(snap.get("blood", 0)) + str(snap.get("souls", 0)) \
		+ str(snap.get("scrap", 0)) + JSON.stringify(snap.get("crystals", {})) \
		+ TranslationServer.get_locale()
	if sig == _sig:
		return
	_sig = sig
	_layout()
	_build_world()
	_build_top(snap)
	_build_side(snap)


## Środki węzłów (px ekranu): kolumna rodziny, tier II ±100 wg `pos.x` względem tier I tej rodziny.
func _layout() -> void:
	_centers.clear()
	var center_x := {}
	for n: Dictionary in _nodes.values():
		if int(n.get("tier", 0)) == 1:
			center_x[str(n["family"])] = float((n.get("pos", [0, 0]) as Array)[0])
	for id: String in _nodes:
		var n: Dictionary = _nodes[id]
		var fam := str(n.get("family", ""))
		var t := clampi(int(n.get("tier", 1)), 1, 4)
		var dx := 0
		if t == 2:
			dx = signi(int(float((n.get("pos", [0, 0]) as Array)[0]) - float(center_x.get(fam, 0.0)))) * TIER_DX
		_centers[id] = Vector2(int(COL_X.get(fam, 0)) + dx, int(ROW_Y[t]))


func _first_pick() -> String:
	for st in ["available", "goal"]:
		for n: Dictionary in _nodes.values():
			if str(n.get("state", "")) == st:
				return str(n["id"])
	return str(_nodes.keys()[0]) if not _nodes.is_empty() else ""


# --- pergamin: linie, węzły, podpisy ----------------------------------------------------------------------------

func _build_world() -> void:
	var paths: Array = []
	for id: String in _nodes:
		var b: Dictionary = _nodes[id]
		for r: Variant in b.get("requires", []):
			if not _nodes.has(str(r)):
				continue
			var a: Dictionary = _nodes[str(r)]
			paths.append([_route(_centers[str(r)], _centers[id]), _edge_state(a, b)])
	_edges.paths = paths
	_edges.queue_redraw()
	UiBits.clear(_labels)
	for id: String in _nodes:
		var n: Dictionary = _nodes[id]
		var c: Vector2 = _centers[id]
		var art := SchemBits.node_art_px(n, id == selected, NODE)
		art.position = c - Vector2(NODE, NODE) / 2.0
		_labels.add_child(art)
		# samouczek modalny (D250): każdy schemat `schem_<id>`, pierwszy do kupienia / z celem `schematic_row`
		TutorialHint.tag(art, "schem_%s" % id)
		if str(n.get("state", "")) in ["available", "goal"]:
			TutorialHint.tag(art, "schematic_row")
		RoomBits.clickable(art, _select.bind(id))
		art.tooltip_text = SchemBits.tooltip(n)
		if SchemBits.unknown(n) and str(n.get("state", "")) == "goal":
			var q := UiBits.label("? ? ?", &"LabelTitle", Pal.SCAB)
			q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			q.size = Vector2(NODE, 40)
			q.position = c - Vector2(NODE / 2.0, 20)
			_labels.add_child(q)
		if not bool(n.get("legendary", false)):
			_labels.add_child(_node_label(n, c))
	for fam in FAM_ORDER:
		_fam_head(fam)


func _edge_state(a: Dictionary, b: Dictionary) -> String:
	if bool(b.get("legendary", false)):
		return "leg"
	var ab := str(a.get("state", "")) == "bought"
	if ab and str(b.get("state", "")) == "bought":
		return "bought"
	return "next" if ab else "locked"


## Szyna nad górną krawędzią niższego węzła (linia schodzi spod podpisu wyższego).
func _route(a: Vector2, b: Vector2) -> Array:
	var lo := a if a.y > b.y else b
	var hi := b if lo == a else a
	var my := lo.y - NODE / 2.0 - RAIL_UP
	if is_equal_approx(a.x, b.x):
		return [hi + Vector2(0, NODE / 2.0), lo - Vector2(0, NODE / 2.0)]
	return [hi, Vector2(hi.x, my), Vector2(lo.x, my), lo - Vector2(0, NODE / 2.0)]


## `■ VERDICT · 2 / 4 · BLOOD` – wyśrodkowany nad kolumną (szerokość z treści – bez ucinania).
func _fam_head(fam: String) -> void:
	var row := UiBits.hbox(10)
	row.add_child(SchemBits.fam_dot(fam, 16, 3))
	var n := 0
	var total := 0
	for x: Dictionary in _nodes.values():
		if str(x.get("family", "")) == fam and not bool(x.get("legendary", false)):
			total += 1
			if str(x.get("state", "")) == "bought":
				n += 1
	row.add_child(UiBits.label("%s · %d / %d" % [SchemBits.family_name(fam), n, total], &"LabelTitle", Pal.VOID))
	var cur := UiBits.label("· " + tr(CUR_KEYS[fam]), &"LabelLabel", Pal.FLESH_DARK)
	cur.uppercase = true
	row.add_child(cur)
	_labels.add_child(row)
	row.reset_size()
	var sz := row.get_combined_minimum_size()
	row.size = sz
	row.position = Vector2(roundf(int(COL_X[fam]) - sz.x / 2.0), roundf(FAM_Y - sz.y / 2.0))


## Podpis: nazwa 16 `void` na podkładce `bone-shade` + stan w kolorze stanu.
func _node_label(n: Dictionary, c: Vector2) -> Control:
	var col := UiBits.vbox(4)
	var w := 240.0
	col.size = Vector2(w, 0)
	var st := str(n.get("state", ""))
	col.position = Vector2(c.x - w / 2.0, c.y + NODE / 2.0 + LABEL_GAP - 12)
	for pair: Array in [[SchemBits.name_of(n), Pal.VOID], [SchemBits.status_text(n), _state_col(st)]]:
		var p := SchemBits.box(Pal.BONE_SHADE, 0, Vector4(6, 2, 6, 2))
		p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var l := UiBits.label(str(pair[0]), &"LabelLabel", pair[1])
		l.uppercase = true
		p.add_child(l)
		col.add_child(p)
	return col


## Kolor podpisu stanu (wzorzec v3: BOUGHT/BUY/cel `blood`-czerwone, LOCKED `flesh-dark`).
func _state_col(st: String) -> Color:
	match st:
		"bought", "goal", "available":
			return Pal.BLOOD
	return Pal.FLESH_DARK


func _select(id: String) -> void:
	if id != selected:
		selected = id
		_cry_sel.clear()
		_sig = ""
		refresh()


# --- górny pasek ------------------------------------------------------------------------------------------------

func _build_top(snap: Dictionary) -> void:
	UiBits.clear(_top)
	var back := PlaqueButton.make("‹ " + tr("UI_BACK"), Vector2(358, 64))
	back.tooltip_text = tr("UI_BACK_TO_CELLAR") + " · " + tr("UI_ESC")
	back.focus_mode = Control.FOCUS_NONE
	back.position = Vector2(36, 24)
	back.pressed.connect(func() -> void: close_requested.emit())
	_top.add_child(back)
	back.reset_size()
	var title := UiBits.label(tr("UI_DRAFT_TITLE"), &"LabelPlaque")
	title.uppercase = true
	title.position = Vector2(433, 24)
	_top.add_child(title)
	var sub := UiBits.label(tr("UI_DRAFT_SUB"), &"LabelBody", Pal.BONE_SHADE)
	sub.position = Vector2(433, 62)
	_top.add_child(sub)
	var pill := J4Box.make([[Pal.INK, 3]], Pal.VOID_2, 0, Vector4(10, 3, 12, 3))
	pill.position = Vector2(843, 25)
	var pr := UiBits.hbox(10)
	pr.add_child(UiAssets.boxed(&"ui_hourglass_small", Vector2(20, 24)))
	_time_l = UiBits.label(Hourglass.format_mmss(Run.sand_ticks), &"LabelLabel", Pal.BONE)
	pr.add_child(_time_l)
	pill.add_child(pr)
	_top.add_child(pill)
	var owned := 0
	var total := 0
	for n: Dictionary in _nodes.values():
		if not bool(n.get("legendary", false)):
			total += 1
			if str(n.get("state", "")) == "bought":
				owned += 1
	var mr := UiBits.hbox(12)
	mr.position = Vector2(856, 77)
	var ib := J4Box.make([[Pal.VOID, 2]], Pal.PANEL, 0, Vector4(3, 1, 3, 1))
	ib.add_child(UiBits.label("I", &"LabelLabel", Pal.BONE_SHADE))
	mr.add_child(ib)
	var ml := UiBits.label(tr("UI_DRAFT_MACHINES_FMT").format({"n": owned, "total": total}), &"LabelLabel", Pal.BONE)
	ml.uppercase = true
	mr.add_child(ml)
	_top.add_child(mr)
	var res := UiBits.hbox(22)
	res.add_child(_res_tile(&"icon_blood", Vector2(30, 36), str(int(snap.get("blood", 0)))))
	res.add_child(_res_tile(&"icon_soul", Vector2(34, 34), str(int(snap.get("souls", 0)))))
	res.add_child(_res_tile(&"icon_scrap", Vector2(38, 30), str(int(snap.get("scrap", 0)))))
	var cry := J4Box.make([[Pal.INK, 3], [Pal.PANEL, 2]], Pal.VOID_2, 0, Vector4(14, 6, 14, 6))
	cry.custom_minimum_size = Vector2(0, 58)
	var cr := UiBits.hbox(16)
	var stock: Dictionary = snap.get("crystals", {})
	for k in CRYSTALS:
		var have := int(stock.get(k, 0))
		var g := UiBits.hbox(6)
		g.add_child(UiAssets.boxed(StringName("icon_crystal_" + k), Vector2(26, 32)))
		g.add_child(UiBits.label(str(have), &"LabelTitle", Pal.BONE if have > 0 else Pal.FLESH_DARK))
		cr.add_child(g)
	cry.add_child(cr)
	res.add_child(cry)
	_top.add_child(res)
	res.reset_size()
	var rs := res.get_combined_minimum_size()
	res.position = Vector2(1884 - rs.x, 28)


func _res_tile(icon_id: StringName, box: Vector2, text: String) -> Control:
	var p := J4Box.make([[Pal.INK, 3], [Pal.PANEL, 2]], Pal.VOID_2, 0, Vector4(12, 6, 16, 6))
	p.custom_minimum_size = Vector2(0, 58)
	var row := UiBits.hbox(12)
	row.add_child(UiAssets.boxed(icon_id, box))
	row.add_child(UiBits.label(text, &"LabelPlaque"))
	p.add_child(row)
	return p


# --- panel boczny -----------------------------------------------------------------------------------------------

func _action(id: String) -> Dictionary:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"buy_schematic" and str(a["params"].get("schematic", "")) == id:
			return a
	return {}


func _build_side(snap: Dictionary) -> void:
	UiBits.clear(_side)
	if not _nodes.has(selected):
		return
	var n: Dictionary = _nodes[selected]
	var st := str(n.get("state", ""))
	var unk := SchemBits.unknown(n)
	var head := UiBits.hbox(48)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	var sc := UiBits.vbox(8)
	sc.add_child(SchemBits.node_art_px(n, false, SIDE_NODE))
	sc.add_child(_caption(tr("UI_SCHEM_SCHEMATIC")))
	head.add_child(sc)
	if not unk and st != "locked" and not bool(n.get("legendary", false)):
		var mdef := DB.machine(StringName(str(n.get("machine", "")))) as MachineDef
		if mdef != null:
			var b := UiBits.vbox(8)
			b.add_child(UiAssets.boxed(mdef.art_id, Vector2(140, SIDE_NODE)))
			b.add_child(_caption(tr("UI_SCHEM_BUILDS_ARROW")))
			head.add_child(b)
	_side.add_child(head)
	var name_l := UiBits.label(SchemBits.name_of(n), &"LabelPlaque")
	name_l.uppercase = true
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	name_l.custom_minimum_size = Vector2(SIDE_W, 0)
	_side.add_child(name_l)
	if bool(n.get("legendary", false)):
		_side.add_child(UiBits.label("%s · %s" % [SchemBits.family_name(str(n["family"])), tr("UI_SCHEM_LEGENDARY")],
			&"LabelLabel", Pal.BONE_SHADE))
		_side.add_child(_wrap(UiBits.label(tr("UI_SCHEM_LEGENDARY_DESC"), &"LabelBody")))
		_side.add_child(_spacer())
		_side.add_child(_btn(tr("UI_SCHEM_NOT_THIS_LIFE"), false))
		return
	var line := UiBits.hbox(10)
	line.alignment = BoxContainer.ALIGNMENT_BEGIN
	line.add_child(SchemBits.fam_dot(str(n.get("family", ""))))
	var lt := UiBits.label(SchemBits.line_text(n), &"LabelLabel", Pal.BONE_SHADE)
	lt.uppercase = true
	line.add_child(lt)
	_side.add_child(line)
	if not unk:
		var tags := HFlowContainer.new()
		tags.add_theme_constant_override(&"h_separation", 8)
		tags.add_theme_constant_override(&"v_separation", 8)
		tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if int(n.get("series_size", 1)) > 1:
			tags.add_child(_tag(tr("UI_SCHEM_SERIES_FMT").format({"n": int(n["series_size"])})))
		var bonus := roundi(float(n.get("loot_bonus_pct", 0.0)) * 100.0)  # Z09 (D218): premia Maszyny zamiast grzechu
		if bonus > 0:
			tags.add_child(_tag(tr("UI_LOOT_BONUS_FMT").format({"n": bonus})))
		if int(n.get("tier", 1)) > 1:
			tags.add_child(_tag(tr("UI_SCHEM_CRYSTAL_SLOT"), &"icon_crystal_quartz"))
		if tags.get_child_count() > 0:
			_side.add_child(tags)
		else:
			tags.free()  # pusty – poza drzewem nikt by go nie zwolnił (wyciek węzła i RID CanvasItem)
	_side.add_child(_wrap(UiBits.label(tr("UI_SCHEM_UNKNOWN_DESC") if unk else SchemBits.desc_text(n), &"LabelBody")))
	var act := _action(selected)
	var cost := _cost_box(n, act, snap)
	TutorialHint.tag(cost, "schematic_cost")
	_side.add_child(cost)
	var g: Dictionary = n.get("goal", {})
	if st != "bought" and int(g.get("victims_need", 0)) > 0:
		var goal := _goal_box(n, g)
		TutorialHint.tag(goal, "schematic_goal")
		_side.add_child(goal)
	var note := _wrap(UiBits.label(tr("UI_SCHEM_NOTE"), &"LabelBody", Pal.FLESH_DARK))
	_side.add_child(note)
	_side.add_child(_spacer())
	var buy := _button_for(n, act)
	TutorialHint.tag(buy, "schematic_buy")
	_side.add_child(buy)
	if _side.get_combined_minimum_size().y > SIDE.size.y - 40:  # tier III z dwoma celami – notka ustępuje BUY
		note.visible = false


func _caption(text: String) -> Label:
	var l := UiBits.label(text, &"LabelMuted")
	l.uppercase = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Tag `SERIES 2` / `◆ CRYSTAL SLOT`: tło `void`, krawędź `ink` + wewnętrzna `panel`.
func _tag(text: String, icon_id: StringName = &"") -> Control:
	var p := J4Box.make([[Pal.INK, 3], [Pal.PANEL, 1]], Pal.VOID, 0, Vector4(8, 4, 10, 4))
	var r := UiBits.hbox(8)
	if icon_id != &"":
		r.add_child(UiAssets.boxed(icon_id, Vector2(18, 22)))
	var l := UiBits.label(text, &"LabelLabel", Pal.BONE)
	l.uppercase = true
	r.add_child(l)
	p.add_child(r)
	return p


func _wrap(l: Label) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(SIDE_W, 0)
	return l


func _spacer() -> Control:
	var c := Control.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _row(icon_id: StringName, text: String, value: String, miss: bool) -> Control:
	var r := UiBits.hbox(3)
	r.alignment = BoxContainer.ALIGNMENT_BEGIN
	var ic := CenterContainer.new()
	ic.custom_minimum_size = Vector2(26, 26)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.add_child(UiAssets.boxed(icon_id, Vector2(22, 24)))
	r.add_child(ic)
	var l := UiBits.label(text, &"LabelBody", Pal.BONE_SHADE)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.custom_minimum_size = Vector2(40, 0)
	l.tooltip_text = text
	r.add_child(l)
	r.add_child(UiBits.label(value, &"LabelTitle", Pal.ALARM if miss else Pal.BONE))
	return r


## Koszt schematu (liczby z `price` węzła – F9); brak środków `alarm`; kryształy do wyboru z zapasu ogólnego.
func _cost_box(n: Dictionary, act: Dictionary, snap: Dictionary) -> Control:
	var paid := str(n.get("state", "")) == "bought"
	var box := J4Box.make([[Pal.INK, 3]], Pal.VOID, 0, Vector4(6, 8, 4, 10))
	var col := UiBits.vbox(2)
	var hd := UiBits.label(tr("UI_SCHEM_PAID" if paid else "UI_SCHEM_COST"), &"LabelMuted")
	hd.uppercase = true
	col.add_child(hd)
	var pr: Dictionary = n.get("price", {})
	if paid and bool(n.get("offered", false)) and int(n.get("tier", 1)) == 2:
		col.add_child(UiBits.label(tr("UI_OFFER_FREE"), &"LabelTitle"))
	elif SchemBits.is_free(pr):
		col.add_child(UiBits.label(tr("UI_PRICE_FREE"), &"LabelTitle"))
	if int(pr.get("blood", 0)) > 0:
		col.add_child(_row(&"icon_blood", tr("UI_SCHEM_ROW_BLOOD"), str(int(pr["blood"])),
			not paid and int(snap.get("blood", 0)) < int(pr["blood"])))
	if int(pr.get("souls", 0)) > 0:
		col.add_child(_row(&"icon_soul", tr("UI_SCHEM_ROW_SOULS"), str(int(pr["souls"])),
			not paid and int(snap.get("souls", 0)) < int(pr["souls"])))
	if SchemBits.has_sand(pr):
		col.add_child(_row(&"ui_hourglass_small", tr("UI_SCHEM_ROW_SAND"), SchemBits.sand_text(pr),
			not paid and str(act.get("why_disabled", "")) == "no_sand"))
	if int(pr.get("scrap", 0)) > 0:
		var have := int(snap.get("scrap", 0))
		col.add_child(_row(&"icon_scrap", tr("UI_SCHEM_ROW_SCRAP"),
			"%d/%d" % [have, int(pr["scrap"])] if not paid else str(int(pr["scrap"])),
			not paid and have < int(pr["scrap"])))
	var need := int(pr.get("crystals", 0))
	if need > 0:
		var stock: Dictionary = snap.get("crystals", {})
		var have_c := 0
		for k in CRYSTALS:
			have_c += int(stock.get(k, 0))
		col.add_child(_row(&"icon_crystal_quartz", tr("UI_SCHEM_ROW_CRYSTAL"),
			"%d/%d" % [have_c, need] if not paid else str(need), not paid and have_c < need))
		if not paid:
			col.add_child(_crystal_pick(stock, need, act))
	box.add_child(col)
	return box


## Rząd 4 kafli kryształów (zapas ogólny); wybrany – czerwona ramka. Klik dodaje/zdejmuje sztukę; bez wyboru
## podświetlony automat (`preview.crystals_auto`).
func _crystal_pick(stock: Dictionary, need: int, act: Dictionary) -> Control:
	var row := UiBits.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var shown: Array = _cry_sel if not _cry_sel.is_empty() else \
		((act.get("preview", {}) as Dictionary).get("crystals_auto", []) as Array)
	var top := Control.new()
	top.custom_minimum_size = Vector2(0, 6)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wrap := UiBits.vbox(0)
	wrap.add_child(top)
	for k in CRYSTALS:
		var have := int(stock.get(k, 0))
		var n_sel := shown.count(k)
		var p := J4Box.make([[Pal.BLOOD if n_sel > 0 else Pal.INK, 3]], Pal.VOID_2, 0, Vector4(6, 4, 6, 4))
		p.custom_minimum_size = Vector2(70, 40)
		var r := UiBits.hbox(10)
		r.add_child(UiAssets.boxed(StringName("icon_crystal_" + k), Vector2(20, 26)))
		r.add_child(UiBits.label(str(have) if n_sel <= 1 else "%d/%d" % [n_sel, have], &"LabelLabel",
			Pal.BONE if have > 0 else Pal.FLESH_DARK))
		p.add_child(r)
		if have > 0:
			RoomBits.clickable(p, _toggle_crystal.bind(k, have, need))
		p.tooltip_text = tr("UI_SCHEM_CRYSTAL_PICK")
		row.add_child(p)
	wrap.add_child(row)
	return wrap


func _toggle_crystal(k: String, have: int, need: int) -> void:
	if _cry_sel.count(k) < have and _cry_sel.size() < need:
		_cry_sel.append(k)
	else:
		_cry_sel.erase(k)
	_sig = ""


## GOAL: pełne zdanie celu + pasek; spełniony – rama i pasek `grace` (wzorzec v3), niespełniony – `panel` / `flesh`.
func _goal_box(n: Dictionary, g: Dictionary) -> Control:
	var met := bool(g.get("met", false))
	var box := J4Box.make([[Pal.INK, 3], [Pal.GRACE if met else Pal.PANEL, 3]], Pal.VOID, 0, Vector4(14, 10, 14, 12))
	var col := UiBits.vbox(8)
	var hd := UiBits.hbox(8)
	var hl := UiBits.label(tr("UI_SCHEM_GOAL"), &"LabelMuted")
	hl.uppercase = true
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hd.add_child(hl)
	hd.add_child(UiAssets.boxed(&"schem_seal_goal", Vector2(22, 22)))
	col.add_child(hd)
	var ov := str(g.get("override", ""))
	var w := SIDE_W - 2 * (6 + 14)
	if ov != "":
		var l := UiBits.label(tr("UI_SCHEM_GOAL_WAIVED"), &"LabelBody", Pal.BONE)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.custom_minimum_size = Vector2(w, 0)
		col.add_child(l)
	else:
		for line: Array in SchemBits.goal_full_lines(n):
			var l := UiBits.label(str(line[0]), &"LabelBody", Pal.BONE)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD
			l.custom_minimum_size = Vector2(w, 0)
			col.add_child(l)
			col.add_child(_goal_bar(int(line[1]), int(line[2]), met))
	box.add_child(col)
	return box


func _goal_bar(have: int, need: int, met: bool) -> HBoxContainer:
	var row := UiBits.hbox(16)
	var bar := J4Box.make([[Pal.INK, 3]], Pal.VOID_2, 0, Vector4(2, 2, 2, 2))
	bar.custom_minimum_size = Vector2(0, 18)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := ColorRect.new()
	fill.color = Pal.GRACE if met else Pal.FLESH
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.anchor_bottom = 1.0
	fill.anchor_right = clampf(float(have) / maxf(1.0, float(need)), 0.0, 1.0)
	holder.add_child(fill)
	bar.add_child(holder)
	row.add_child(bar)
	row.add_child(UiBits.label("%d / %d" % [have, need], &"LabelTitle"))
	return row


func _btn(text: String, primary: bool) -> PlaqueButton:
	var b := PlaqueButton.make(text, Vector2(0, 64), primary)
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not primary
	return b


func _button_for(n: Dictionary, act: Dictionary) -> PlaqueButton:
	var st := str(n.get("state", ""))
	match st:
		"bought":
			return _btn(tr("UI_SCHEM_BTN_STARTING" if SchemBits.is_start(n) else "UI_SCHEM_BTN_BOUGHT"), false)
		"locked":
			return _btn(tr("UI_SCHEM_BTN_LOCKED_FMT").format({"t": tr(SchemBits.TIER_KEYS[clampi(
				int(n.get("tier", 2)) - 1, 1, 3)]), "fam": SchemBits.family_name(str(n.get("family", "")))}), false)
		"goal":
			return _btn(tr("UI_SCHEM_BTN_GOAL"), false)
	var ok := bool(act.get("enabled", false))
	var b := _btn(tr("UI_SCHEM_BUY_FMT").format({"sand": SchemBits.price_short(n.get("price", {}))}) if ok
		else _why(act, n), ok)
	if ok and SchemBits.has_sand(n.get("price", {})):  # ikona klepsydry tuż przy napisie (wzorzec v3)
		var row := UiBits.hbox(14)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(UiAssets.boxed(&"ui_hourglass_small", Vector2(30, 36)))
		row.add_child(UiBits.label(b.text, &"LabelTitle", Pal.BONE))
		b.free()
		b = PlaqueButton.with_content(row, 64, true)
		b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(_on_buy)
	return b


## Powód blokady: `MISSING n SCRAP` (różnica do ceny), `NO BLOOD`… (`WHY_*`).
func _why(act: Dictionary, n: Dictionary) -> String:
	var why := str(act.get("why_disabled", ""))
	if why == "no_scrap":
		var miss := int((n.get("price", {}) as Dictionary).get("scrap", 0)) - int(_snap().get("scrap", 0))
		return tr("UI_MISSING_FMT").format({"n": maxi(1, miss), "part": tr("HUD_SCRAP")})
	if why == "no_crystal":
		return tr("WHY_NO_CRYSTAL")
	return tr("WHY_%s" % why.to_upper()) if why != "" else ""


func _on_buy() -> void:
	var params := {"schematic": selected}
	var need := int(((_nodes.get(selected, {}) as Dictionary).get("price", {}) as Dictionary).get("crystals", 0))
	if need > 0 and _cry_sel.size() == need:
		params["crystals"] = _cry_sel.duplicate()
	GameAPI.decide({"id": "buy_schematic", "params": params})
	_cry_sel.clear()
	_sig = ""


## Zakup: plama tuszu na węźle + pieczęć w rogu (taśmy Animatora); „Ogranicz ruch” – od razu stan końcowy.
func _on_bought(p: Dictionary) -> void:
	var id := str(p.get("schematic", ""))
	if Settings.reduce_motion or not _centers.has(id) or str(p.get("source", "")) == "start":
		return
	var c: Vector2 = _centers[id]
	var o := c - Vector2(NODE, NODE) / 2.0
	var k := NODE / float(SchemBits.NODE_PX * SchemBits.S)
	_play_once(&"schematics_ink_blot", o + Vector2(108, 18) * k, (Vector2(48, 33) * k).round())
	_play_once(&"schematics_seal_stamp", o + (SchemBits.SEAL_AT * SchemBits.S - Vector2(3, 3)) * k,
		(Vector2(40, 40) * k).round())


func _play_once(id: StringName, at: Vector2, box: Vector2) -> void:
	var r := TextureRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = at.round()
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var anim := UiAnim.new(r)
	_fx.add_child(r)
	r.add_child(anim)
	if not UiAssets.show_in(r, anim, id, box):
		r.queue_free()
		return
	anim.finished.connect(r.queue_free)
