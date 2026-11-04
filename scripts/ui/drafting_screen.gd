# Stół kreślarski (M5; makieta ScreenSchematics v141 – system designu D56; spec docs/grafika/ekrany/drafting.md).
# Pełny ekran 1920×1080 nad Piwnicą: tło w paski pauzy, pergamin `schem_parchment` ×3 od (30,102), trzy kolumny
# rodzin (Wyrok 84, Próba 231, Pokuta 378 – siatka 640×360; tier II ±32), rzędy 292/216/140/76, linie tuszu
# szyną pod podpisem wyższego węzła (Bresenham ×3), węzły `SchemBits.node_art`, górny pasek 96 px, panel 548 px.
# Dane: `snapshot.run.schematics.nodes[]` + akcje `buy_schematic` (cena, `why_disabled`, `crystals_auto`).
# BUY → `decide(buy_schematic {schematic, crystals?})`; BACK / Esc → `close_screen` (pauzę zdejmuje akcja).
# Zakup: plama tuszu + pieczęć (taśmy Animatora `schematics_*`); „Ogranicz ruch” → od razu stan końcowy.
class_name DraftingScreen
extends Control

signal close_requested

const S := 3
const PARCH_AT := Vector2(10, 34)  # siatka 640×360
const COL_X := {"verdict": 84, "trial": 231, "penance": 378}
const ROW_Y := {1: 292, 2: 216, 3: 140, 4: 76}
const FAM_ORDER: Array[String] = ["verdict", "trial", "penance"]
const FAM_Y := 38
const TIER_DX := 32
const LABEL_W := 216
const RAIL_DY := 47  # szyna linii pod podpisem wyższego węzła
const TOP_H := 96
const SIDE := Rect2(1368, 96, 548, 984)
const MINI := 66  # karta podglądu (px grafiki) ×3
const CRYSTALS: Array[String] = ["quartz", "garnet", "onyx", "opal"]
const CUR_KEYS := {"verdict": "UI_DRAFT_CUR_VERDICT", "trial": "UI_DRAFT_CUR_TRIAL",
	"penance": "UI_DRAFT_CUR_PENANCE"}

var selected := ""

var _world: Control
var _edges: SchemEdges
var _labels: Control
var _top: HBoxContainer
var _side: VBoxContainer
var _fx: Control
var _nodes: Dictionary = {}  # id → node (snapshot)
var _centers: Dictionary = {}  # id → Vector2i (siatka)
var _cry_sel: Array[String] = []
var _sig := ""


class SchemEdges:
	extends Control
	## [[punkty siatki], styl] – styl: bought / next / leg / locked
	var paths: Array = []

	func _draw() -> void:
		var order := {"locked": 0, "leg": 1, "next": 2, "bought": 3}
		var sorted := paths.duplicate()
		sorted.sort_custom(func(a: Array, b: Array) -> bool: return order[a[1]] < order[b[1]])
		for p: Array in sorted:
			var pts: Array = p[0]
			var st: String = p[1]
			var k := 0
			for i in pts.size() - 1:
				for q: Vector2i in _line(pts[i], pts[i + 1]):
					var on := true
					var c := Pal.VOID
					match st:
						"next":
							on = k % 5 < 3
						"leg":
							on = k % 4 < 2
							c = Pal.SCAB
						"locked":
							on = k % 3 == 0
							c = Pal.FLESH_DARK
					k += 1
					if on:
						draw_rect(Rect2(Vector2(q) * S, Vector2(S, S)), c)
						if st == "bought":
							draw_rect(Rect2(Vector2(q + Vector2i(1, 0)) * S, Vector2(S, S)), c)

	static func _line(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
		var out: Array[Vector2i] = []
		var dx := absi(b.x - a.x)
		var sx := 1 if a.x < b.x else -1
		var dy := -absi(b.y - a.y)
		var sy := 1 if a.y < b.y else -1
		var e := dx + dy
		var p := a
		while true:
			out.append(p)
			if p == b:
				break
			var e2 := 2 * e
			if e2 >= dy:
				e += dy
				p.x += sx
			if e2 <= dx:
				e += dx
				p.y += sy
		return out


func setup(args: Dictionary) -> void:
	selected = str(args.get("schematic", ""))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var stripes := TextureRect.new()
	stripes.texture = UiAssets.texture(&"theme_9p_stripes_pause")
	stripes.stretch_mode = TextureRect.STRETCH_TILE
	stripes.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stripes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stripes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stripes)
	_world = Control.new()
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.size = Vector2(1920, 1080)
	add_child(_world)
	var parch := UiAssets.sprite(UiAssets.blood_variant(&"schem_parchment"), S)
	parch.position = PARCH_AT * S
	_world.add_child(parch)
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
	add_child(_top_bar())
	var side := PanelContainer.new()
	side.position = SIDE.position
	side.size = SIDE.size
	side.clip_contents = true
	side.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := SchemBits.flat(Pal.VOID_2, 0, Vector4(28, 20, 28, 24))
	sb.border_width_left = 4
	side.add_theme_stylebox_override(&"panel", sb)
	_side = UiBits.vbox(12)
	side.add_child(_side)
	add_child(side)
	for s: Signal in [EventBus.schematic_bought, EventBus.currency_changed, EventBus.crystal_spent,
			EventBus.schematic_goal_met, EventBus.sand_changed, EventBus.settings_changed]:
		s.connect(func(_p: Dictionary) -> void: _sig = "")
	EventBus.schematic_bought.connect(_on_bought)
	refresh()


func _process(_delta: float) -> void:
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_sig = ""


func _snap() -> Dictionary:
	return Run.snapshot() if Run.is_alive else {}


func refresh() -> void:
	var snap := _snap()
	var sc: Dictionary = snap.get("schematics", {})
	var sig := JSON.stringify(sc) + selected + str(_cry_sel) + str(snap.get("blood", 0)) + str(snap.get("souls", 0)) \
		+ str(snap.get("scrap", 0)) + JSON.stringify(snap.get("crystals", {})) + str(Run.sand_ticks) \
		+ String(Settings.blood_mode) + TranslationServer.get_locale()
	if sig == _sig:
		return
	_sig = sig
	_nodes.clear()
	for n: Dictionary in sc.get("nodes", []):
		_nodes[str(n["id"])] = n
	_layout()
	if not _nodes.has(selected):
		selected = _first_pick()
	_build_world()
	_build_top(snap)
	_build_side(snap)


## Środki węzłów w siatce 640×360: kolumna rodziny, tier II ±32 wg `pos.x` względem tier I tej rodziny.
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
		_centers[id] = Vector2i(int(COL_X.get(fam, 0)) + dx, int(ROW_Y[t]))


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
	for fam in FAM_ORDER:
		_labels.add_child(_fam_head(fam))
	for id: String in _nodes:
		var n: Dictionary = _nodes[id]
		var c: Vector2i = _centers[id]
		var art := SchemBits.node_art(n, id == selected)
		art.position = Vector2(c.x - SchemBits.NODE_PX / 2, c.y - SchemBits.NODE_PX / 2) * S
		_labels.add_child(art)
		RoomBits.clickable(art, _select.bind(id))
		art.tooltip_text = SchemBits.tooltip(n)
		if SchemBits.unknown(n) and str(n.get("state", "")) == "goal":
			var q := UiBits.label("???", &"LabelPlaque", Pal.FLESH_DARK)
			q.add_theme_font_size_override(&"font_size", 40)
			q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			q.size = Vector2(162, 40)
			q.position = Vector2(c.x * S - 81, (c.y - 7) * S)
			_labels.add_child(q)
		if not bool(n.get("legendary", false)):
			_labels.add_child(_node_label(n, c))


func _edge_state(a: Dictionary, b: Dictionary) -> String:
	if bool(b.get("legendary", false)):
		return "leg"
	var ab := str(a.get("state", "")) == "bought"
	if ab and str(b.get("state", "")) == "bought":
		return "bought"
	return "next" if ab else "locked"


func _route(a: Vector2i, b: Vector2i) -> Array:
	if a.x == b.x:
		return [a, b]
	var my := mini(a.y, b.y) + RAIL_DY
	return [a, Vector2i(a.x, my), Vector2i(b.x, my), b]


func _fam_head(fam: String) -> Control:
	var row := UiBits.hbox(10)
	row.add_child(SchemBits.fam_dot(fam, 16, 3))
	var n := 0
	var total := 0
	for x: Dictionary in _nodes.values():
		if str(x.get("family", "")) == fam and not bool(x.get("legendary", false)):
			total += 1
			if str(x.get("state", "")) == "bought":
				n += 1
	row.add_child(UiBits.label("%s · %d / %d · " % [SchemBits.family_name(fam), n, total], &"LabelTitle", Pal.VOID))
	row.add_child(UiBits.label(tr(CUR_KEYS[fam]), &"LabelTitle", Pal.FLESH_DARK))
	row.size = Vector2(420, 24)
	row.position = Vector2(int(COL_X[fam]) * S - 210, FAM_Y * S)
	return row


## Podpis: nazwa 16 `void` na podkładce `bone-shade` + stan w kolorze stanu.
func _node_label(n: Dictionary, c: Vector2i) -> Control:
	var col := UiBits.vbox(4)
	col.size = Vector2(LABEL_W, 0)
	var st := str(n.get("state", ""))
	col.position = Vector2(c.x * S - LABEL_W / 2, (c.y + 27 + (5 if st == "goal" else 3)) * S)
	for pair: Array in [[SchemBits.name_of(n), Pal.VOID], [SchemBits.status_text(n), SchemBits.state_color(st)]]:
		var p := SchemBits.box(Pal.BONE_SHADE, 0, Vector4(4, 2, 4, 2))
		p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var l := UiBits.label(str(pair[0]), &"LabelLabel", pair[1])
		l.uppercase = true
		p.add_child(l)
		col.add_child(p)
	return col


func _select(id: String) -> void:
	if id != selected:
		selected = id
		_cry_sel.clear()
		_sig = ""
		refresh()


# --- górny pasek ------------------------------------------------------------------------------------------------

func _top_bar() -> Control:
	var bar := PanelContainer.new()
	bar.size = Vector2(1920, TOP_H)
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := SchemBits.flat(Pal.VOID, 0, Vector4(32, 8, 32, 8))
	sb.border_width_bottom = 4
	bar.add_theme_stylebox_override(&"panel", sb)
	_top = UiBits.hbox(24)
	_top.alignment = BoxContainer.ALIGNMENT_BEGIN
	bar.add_child(_top)
	return bar


func _build_top(snap: Dictionary) -> void:
	UiBits.clear(_top)
	var t := UiBits.vbox(4)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var title := UiBits.label(tr("UI_DRAFT_TITLE"), &"LabelPlaque")
	title.add_theme_font_size_override(&"font_size", 40)
	title.uppercase = true
	t.add_child(title)
	t.add_child(UiBits.label(tr("UI_DRAFT_SUB"), &"LabelBody", Pal.FLESH))
	_top.add_child(t)
	var pill := SchemBits.box(Pal.BONE, 3, Vector4(14, 6, 14, 6))
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pr := UiBits.hbox(10)
	pr.add_child(UiBits.icon(&"ui_hourglass_small", 1))
	pr.add_child(UiBits.label(tr("HUD_TIME_PAUSED_AT").format({"time": Hourglass.format_mmss(Run.sand_ticks)}),
		&"LabelDark"))
	pill.add_child(pr)
	_top.add_child(pill)
	var owned := 0
	var total := 0
	for n: Dictionary in _nodes.values():
		if not bool(n.get("legendary", false)):
			total += 1
			if str(n.get("state", "")) == "bought":
				owned += 1
	_top.add_child(UiBits.label(tr("UI_DRAFT_MACHINES_FMT").format({"n": owned, "total": total}), &"LabelTitle",
		Pal.BONE_SHADE))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.add_child(sp)
	var res := UiBits.hbox(12)
	res.add_child(SchemBits.res_box(&"icon_blood", str(int(snap.get("blood", 0)))))
	res.add_child(SchemBits.res_box(&"icon_soul", str(int(snap.get("souls", 0)))))
	res.add_child(SchemBits.res_box(&"icon_scrap", str(int(snap.get("scrap", 0)))))
	var cry := SchemBits.box(Pal.VOID_2, 3, Vector4(14, 6, 14, 6))
	var cr := UiBits.hbox(10)
	var stock: Dictionary = snap.get("crystals", {})
	for k in CRYSTALS:
		var have := int(stock.get(k, 0))
		cr.add_child(UiBits.icon(StringName("icon_crystal_" + k), 2))
		cr.add_child(UiBits.label(str(have), &"LabelTitle", Pal.BONE if have > 0 else Pal.FLESH_DARK))
	cry.add_child(cr)
	res.add_child(cry)
	var back := Button.new()
	back.theme_type_variation = &"ButtonSecondary"
	back.text = tr("UI_BACK")
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(func() -> void: close_requested.emit())
	res.add_child(back)
	_top.add_child(res)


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
	var head := UiBits.hbox(20)
	head.alignment = BoxContainer.ALIGNMENT_BEGIN
	var mini := SchemBits.box(Pal.BONE_SHADE, 3, Vector4(9, 6, 9, 9), Pal.VOID)
	mini.add_child(SchemBits.node_art(n))
	head.add_child(mini)
	var name_l := UiBits.label(SchemBits.name_of(n), &"LabelTitle")
	name_l.uppercase = true
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_l)
	if not unk and st != "locked" and not bool(n.get("legendary", false)):
		var mdef := DB.machine(StringName(str(n.get("machine", "")))) as MachineDef
		if mdef != null:
			var b := UiBits.vbox(6)
			b.add_child(UiBits.icon(mdef.art_id, 2))
			var bl := UiBits.label(tr("UI_SCHEM_BUILDS"), &"LabelMuted")
			bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.add_child(bl)
			head.add_child(b)
	_side.add_child(head)
	if bool(n.get("legendary", false)):
		_side.add_child(UiBits.label("%s · %s" % [SchemBits.family_name(str(n["family"])), tr("UI_SCHEM_LEGENDARY")],
			&"LabelLabel", Pal.BONE_SHADE))
		_side.add_child(_wrap(UiBits.label(tr("UI_SCHEM_LEGENDARY_DESC"), &"LabelBody")))
		_side.add_child(_spacer())
		_side.add_child(_btn(tr("UI_SCHEM_NOT_THIS_LIFE"), false))
		return
	var line := UiBits.hbox(8)
	line.alignment = BoxContainer.ALIGNMENT_BEGIN
	line.add_child(SchemBits.fam_dot(str(n.get("family", ""))))
	line.add_child(UiBits.label(SchemBits.line_text(n), &"LabelLabel", Pal.BONE_SHADE))
	_side.add_child(line)
	if not unk:
		var tags := HFlowContainer.new()
		tags.add_theme_constant_override(&"h_separation", 8)
		tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if int(n.get("series_size", 1)) > 1:
			tags.add_child(_tag(tr("UI_SCHEM_SERIES_FMT").format({"n": int(n["series_size"])}), Pal.PANEL))
		if str(n.get("sin", "")) != "":
			tags.add_child(_tag(tr("UI_SCHEM_SIN_FMT").format({"sin": tr("SIN_" + str(n["sin"]).to_upper())}),
				Pal.SCAB))
		if int(n.get("tier", 1)) > 1:
			tags.add_child(_tag(tr("UI_SCHEM_CRYSTAL_SLOT"), Pal.PANEL))
		if tags.get_child_count() > 0:
			_side.add_child(tags)
	_side.add_child(_wrap(UiBits.label(tr("UI_SCHEM_UNKNOWN_DESC") if unk else SchemBits.desc_text(n), &"LabelBody")))
	var act := _action(selected)
	_side.add_child(_cost_box(n, act, snap))
	var g: Dictionary = n.get("goal", {})
	if st != "bought" and int(g.get("victims_need", 0)) > 0:
		_side.add_child(_goal_box(n, g))
	_side.add_child(_wrap(UiBits.label(tr("UI_SCHEM_NOTE"), &"LabelBody", Pal.FLESH)))
	_side.add_child(_spacer())
	_side.add_child(_button_for(n, act))


func _tag(text: String, bg: Color) -> PanelContainer:
	var p := SchemBits.box(bg, 3, Vector4(8, 2, 8, 2))
	p.add_child(UiBits.label(text))
	return p


## Zawijany tekst panelu; `inset` – w ramce `.sx-box` (węższy o krawędzie i marginesy ramki).
func _wrap(l: Label, inset := false) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(SIDE.size.x - 56 - (38 if inset else 0), 0)
	return l


func _spacer() -> Control:
	var c := Control.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _row(icon_id: StringName, text: String, value: String, miss: bool) -> Control:
	var r := UiBits.hbox(12)
	r.alignment = BoxContainer.ALIGNMENT_BEGIN
	var ic := CenterContainer.new()
	ic.custom_minimum_size = Vector2(36, 0)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.add_child(UiBits.icon(icon_id, 2))
	r.add_child(ic)
	var l := UiBits.label(text, &"LabelBody")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(l)
	r.add_child(UiBits.label(value, &"LabelTitle", Pal.ALARM if miss else Pal.BONE))
	return r


## Koszt schematu (liczby z `price` węzła – F9); brak środków `alarm`; kryształy do wyboru z zapasu ogólnego.
func _cost_box(n: Dictionary, act: Dictionary, snap: Dictionary) -> Control:
	var paid := str(n.get("state", "")) == "bought"
	var box := SchemBits.box(Pal.VOID, 3)
	var col := UiBits.vbox(6)
	col.add_child(UiBits.label(tr("UI_SCHEM_PAID" if paid else "UI_SCHEM_COST"), &"LabelMuted"))
	var pr: Dictionary = n.get("price", {})
	if paid and str(n.get("offered", false)) == "true" and int(n.get("tier", 1)) == 2:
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
			"%d / %d" % [have, int(pr["scrap"])] if not paid else str(int(pr["scrap"])),
			not paid and have < int(pr["scrap"])))
	var need := int(pr.get("crystals", 0))
	if need > 0:
		var stock: Dictionary = snap.get("crystals", {})
		var have_c := 0
		for k in CRYSTALS:
			have_c += int(stock.get(k, 0))
		col.add_child(_row(&"icon_crystal_quartz", tr("UI_SCHEM_ROW_CRYSTAL"),
			"%d / %d" % [have_c, need] if not paid else str(need), not paid and have_c < need))
		if not paid:
			col.add_child(_crystal_pick(stock, need, act))
	box.add_child(col)
	return box


## `SPEND WHICH CRYSTAL?` – kafle zapasu; klik dodaje/zdejmuje sztukę. Bez wyboru podświetlony automat
## (`preview.crystals_auto`).
func _crystal_pick(stock: Dictionary, need: int, act: Dictionary) -> Control:
	var row := UiBits.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var shown: Array = _cry_sel if not _cry_sel.is_empty() else \
		((act.get("preview", {}) as Dictionary).get("crystals_auto", []) as Array)
	for k in CRYSTALS:
		var have := int(stock.get(k, 0))
		var n_sel := shown.count(k)
		var p := SchemBits.box(Pal.VOID_2, 3, Vector4(6, 2, 6, 2), Pal.BONE if n_sel > 0 else Pal.INK)
		var r := UiBits.hbox(4)
		r.add_child(UiBits.icon(StringName("icon_crystal_" + k), 2))
		r.add_child(UiBits.label(str(have) if n_sel == 0 else "%d/%d" % [n_sel, have], &"LabelLabel",
			Pal.BONE if have > 0 else Pal.FLESH_DARK))
		p.add_child(r)
		if have > 0:
			RoomBits.clickable(p, _toggle_crystal.bind(k, have, need))
		p.tooltip_text = tr("UI_SCHEM_CRYSTAL_PICK")
		row.add_child(p)
	return row


func _toggle_crystal(k: String, have: int, need: int) -> void:
	if _cry_sel.count(k) < have and _cry_sel.size() < need:
		_cry_sel.append(k)
	else:
		_cry_sel.erase(k)
	_sig = ""


func _goal_box(n: Dictionary, g: Dictionary) -> Control:
	var box := SchemBits.box(Pal.VOID, 3)
	var col := UiBits.vbox(8)
	var met := bool(g.get("met", false))
	col.add_child(UiBits.label(tr("UI_SCHEM_GOAL_MET" if met else "UI_SCHEM_GOAL"), &"LabelMuted",
		Pal.BONE if met else null))
	var ov := str(g.get("override", ""))
	if ov != "":
		col.add_child(_wrap(UiBits.label(tr("UI_SCHEM_GOAL_WAIVED"), &"LabelBody", Pal.BONE), true))
	else:
		for line: Array in SchemBits.goal_lines(n):
			col.add_child(_wrap(UiBits.label(str(line[0]), &"LabelBody", Pal.BONE), true))
			col.add_child(SchemBits.goal_bar(int(line[1]), int(line[2])))
	box.add_child(col)
	return box


func _btn(text: String, primary: bool) -> Button:
	var b := Button.new()
	b.theme_type_variation = &"ButtonLg"
	b.focus_mode = Control.FOCUS_NONE
	b.text = text
	b.disabled = not primary
	return b


func _button_for(n: Dictionary, act: Dictionary) -> Button:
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
	var c: Vector2i = _centers[id]
	var o := Vector2(c.x - SchemBits.NODE_PX / 2, c.y - SchemBits.NODE_PX / 2)
	_play_once(&"schematics_ink_blot", (o + Vector2(36, 6)) * S, Vector2i(13, 9))
	_play_once(&"schematics_seal_stamp", (o + SchemBits.SEAL_AT + Vector2(-1, -5)) * S, Vector2i(13, 16))


func _play_once(id: StringName, at: Vector2, frame_px: Vector2i) -> void:
	var r := TextureRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = at
	var anim := UiAnim.new(r)
	_fx.add_child(r)
	r.add_child(anim)
	if not UiAssets.show_art(r, anim, id, S, frame_px):
		r.queue_free()
		return
	anim.finished.connect(r.queue_free)
