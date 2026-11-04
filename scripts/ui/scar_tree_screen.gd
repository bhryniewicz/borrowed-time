# Ekran Drzewa Blizn (M3 §8, makieta ScreenScarTree v2 – system designu D56; 03_ekrany §13, ekrany/scar_tree.md).
# Mapa świata 720×700 ×3 = 2160×2100 do przeciągania (mysz, strzałki, C, klik w minimapę); tło `scar_tree_bg`,
# rany `ScarLine` w jednym obrazie odświeżanym przy zmianie stanu (ryzyko M3 §14), kształty węzłów z atlasu
# `scar_tree_node_shapes` (wiersz = węzeł, kolumna = stan), ikony ×2 przygaszone (jedyny wyjątek alfy), pigułki ceny,
# nazwy Paktów. Tooltip PerkTooltip, okno resetu KEEP / RESET ALL. Wyrycie: Animator `scar_tree_carve` (10 skoków
# ScarLine.progress + ostrze na końcu rany), na hit `carve_flash_<kształt><r>`; reset: `seam_burst` (`_reduced`).
# Stan tylko ze snapshotu `scar_tree` i akcji (`buy_perk`, `reset_tree`, `close_scar_tree`) – UI nic nie liczy.
class_name ScarTreeScreen
extends Control

const K := 3
const WORLD := Vector2i(720, 700)
const CENTER := Vector2(360, 350)
const VIEW := Rect2(4, 4, 1912, 1072)
const TOP_H := 104
const PAN_STEP := 72
const DRAG_PX := 6.0
const EDGE_MARGIN := 90.0
const PAN_TOP := 194.0
const HOME_Y := 720.0
const CELL := 56
const CELL_C := 27
const SHAPES_META := "res://assets/sprites/scar_tree/node_shapes.json"
const STATE_COL := {&"owned": 0, &"open": 1, &"poor": 2, &"locked": 3}
const OPACITY := {&"owned": 1.0, &"open": 0.6, &"poor": 0.6, &"locked": 0.28}
const OPACITY_PACT_LOCKED := 0.5
const BRANCH_ORDER: Array[StringName] = [&"hourglass", &"machines", &"draftsman", &"victims", &"helpers", &"gamble"]
const BEND_LINEAR := 0.18
const BEND_JUNCTION := 0.16
const BEND_PACT := 0.2
const BURST_EVERY := 24  # co ile punktów rany pęka szew przy resecie
const TIP_W := 520
const MINI_DIV := 3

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
var _anim: Dictionary = {}  # {id, frame, t, sf}
var _bursts: Array[Dictionary] = []

var _view: Control
var _world: Control
var _lines_img: Image
var _lines_tex: ImageTexture
var _lines_rect: TextureRect
var _node_rects: Dictionary = {}
var _icons: Dictionary = {}
var _labels: Control
var _glow: TextureRect
var _brackets: Control
var _flash: TextureRect
var _flash_anim: UiAnim
var _blade: TextureRect
var _fx: Control
var _tip: PerkTooltip
var _count: Label
var _scars: Label
var _reset_btn: Button
var _mini_img: Image
var _mini_tex: ImageTexture
var _mini_rect: TextureRect
var _mini_view: Panel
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
	_home = _snap(Vector2(VIEW.size.x / 2.0 - CENTER.x * K, HOME_Y - CENTER.y * K))
	_set_pan(_home)
	EventBus.perk_carved.connect(_on_perk_carved)
	EventBus.tree_reset.connect(_on_tree_reset)
	EventBus.scars_changed.connect(func(_p: Dictionary) -> void: refresh())
	EventBus.tutorial_shown.connect(_on_tutorial)
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _render_lines())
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
	_render_lines()
	_sync_nodes()
	_sync_top()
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


# --- rany ----------------------------------------------------------------------------------------------------------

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
			var pts := ScarLine.trim(ScarLine.bez(a["pos"], b["pos"], bend), a["r"] + 2, b["r"] + 2)
			_add_line(pts, _edge_state(rid, id), col, id)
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
			var pts := ScarLine.trim(ScarLine.arc(CENTER, rad, a0, a0 + span), _nodes[pid]["r"] + 6,
				_nodes[cap]["r"] + 6)
			var sb: StringName = _nodes[cap]["state"]
			var st := ScarLine.OWNED if _owned(pid) and sb == &"owned" else (
				ScarLine.OPEN if _owned(pid) else ScarLine.LOCKED)
			_add_line(pts, st, Pal.ALARM, cap)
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
		var pts := ScarLine.trim(ScarLine.arc(CENTER, rad, a0, a0 + span), _nodes[x]["r"] + 6, _nodes[y]["r"] + 6)
		var st := ScarLine.OWNED if _owned(x) and _owned(y) else (
			ScarLine.OPEN if _owned(x) or _owned(y) else ScarLine.LOCKED)
		_add_line(pts, st, Pal.ALARM, "")


func _add_line(pts: PackedVector2Array, st: StringName, col: Color, dst: String) -> void:
	_lines.append(ScarLine.new(pts, st, col))
	_line_dst.append(dst)


func _render_lines() -> void:
	if _lines_img == null:
		return
	_lines_img.fill(Color(0, 0, 0, 0))
	var reduced := Settings.blood_mode != &"full"
	var anim_id := str(_anim.get("id", ""))
	for lv: StringName in [ScarLine.LOCKED, ScarLine.OPEN, ScarLine.OWNED]:
		for i in _lines.size():
			var l := _lines[i]
			if anim_id != "" and _line_dst[i] == anim_id and l.state == ScarLine.OWNED:
				if lv == ScarLine.OPEN:
					ScarLine.stroke(_lines_img, l.points, ScarLine.OPEN, l.color, reduced)
				elif lv == ScarLine.OWNED:
					l.paint(_lines_img, reduced)
				continue
			if l.state == lv:
				l.paint(_lines_img, reduced)
	_lines_tex.update(_lines_img)
	_render_mini()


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
	_world = Control.new()
	_world.size = Vector2(WORLD * K)
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.add_child(_world)
	var bg := UiAssets.sprite(&"scar_tree_bg", K)
	_world.add_child(bg)
	_glow = TextureRect.new()
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.visible = false
	_world.add_child(_glow)
	_lines_img = Image.create(WORLD.x, WORLD.y, false, Image.FORMAT_RGBA8)
	_lines_tex = ImageTexture.create_from_image(_lines_img)
	_lines_rect = _tex_rect(_lines_tex, Vector2.ZERO, Vector2(WORLD * K))
	_world.add_child(_lines_rect)
	var nodes_layer := _layer()
	_world.add_child(nodes_layer)
	_node_rects["_layer"] = nodes_layer
	_brackets = _layer()
	_world.add_child(_brackets)
	_flash = _tex_rect(null, Vector2.ZERO, Vector2(CELL, CELL) * K)
	_flash.visible = false
	_world.add_child(_flash)
	_flash_anim = UiAnim.new(_flash)
	_flash_anim.finished.connect(func() -> void: _flash.visible = false)
	add_child(_flash_anim)
	_blade = _tex_rect(null, Vector2.ZERO, Vector2.ZERO)
	_blade.visible = false
	_world.add_child(_blade)
	_fx = _layer()
	_world.add_child(_fx)
	_labels = _layer()
	_world.add_child(_labels)


func _layer() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _tex_rect(tex: Texture2D, pos: Vector2, sz: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.position = pos
	r.size = sz
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Kształty, ikony, pigułki ceny i nazwy Paktów wg stanu (makieta: ikona 52 px, alfa 100/60/28/50 %).
func _sync_nodes() -> void:
	var layer: Control = _node_rects["_layer"]
	UiBits.clear(layer)
	UiBits.clear(_labels)
	_icons.clear()
	var atlas := UiAssets.texture(&"scar_tree_node_shapes")
	for id: String in _nodes:
		var n: Dictionary = _nodes[id]
		var st := _shown_state(id)
		var at := AtlasTexture.new()
		at.atlas = atlas
		at.region = Rect2(int(STATE_COL[st]) * CELL, int(n["row"]) * CELL, CELL, CELL)
		var p: Vector2 = n["pos"]
		layer.add_child(_tex_rect(at, (p - Vector2(CELL_C, CELL_C)) * K, Vector2(CELL, CELL) * K))
		var ic := UiAssets.sprite(StringName(str((n["data"] as Dictionary).get("icon_id", "icon_perk_root"))), 2)
		ic.position = p * K - ic.size * 0.5
		var a: float = OPACITY[st]
		if (n["kind"] == "pact" or n["kind"] == "capstone") and st == &"locked":
			a = OPACITY_PACT_LOCKED
		ic.modulate.a = a  # jedyny wyjątek przezroczystości: przygaszone ikony niewyrytych perków
		_labels.add_child(ic)
		_icons[id] = ic
		var r: int = n["r"]
		if st == &"open" or st == &"poor":
			var pill := UiBits.panel(&"PanelPillPoor" if st == &"poor" else &"PanelPill")
			var row := UiBits.hbox(6)
			row.add_child(UiBits.icon(&"icon_scar", 2))
			row.add_child(UiBits.label(str(int((n["data"] as Dictionary).get("price", 0))), &"LabelLabel",
				Pal.ALARM if st == &"poor" else Pal.BONE))
			pill.add_child(row)
			_labels.add_child(pill)
			pill.reset_size()
			pill.position = Vector2(roundf(p.x * K - pill.size.x * 0.5), (p.y + r + 4) * K)
		if n["kind"] == "pact" or n["kind"] == "capstone":
			var goal := UiBits.panel(&"PanelGoalOn" if st == &"owned" else &"PanelGoal")
			var gl := UiBits.label(tr(str((n["data"] as Dictionary).get("name_key", ""))), &"LabelLabel",
				Pal.BONE if st == &"owned" else Pal.FLESH)
			gl.uppercase = true
			goal.add_child(gl)
			_labels.add_child(goal)
			goal.reset_size()
			var gy := (p.y - r - 10) * K - 28 if n["kind"] == "capstone" else (
				p.y + r + (14 if st == &"open" or st == &"poor" else 8)) * K
			goal.position = Vector2(roundf(p.x * K - goal.size.x * 0.5), gy)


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
	back.pressed.connect(_close)
	row.add_child(back)
	var ttl := UiBits.vbox(2)
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h1 := UiBits.label(tr("UI_SCAR_TREE"), &"LabelPlaque")
	h1.uppercase = true
	ttl.add_child(h1)
	ttl.add_child(UiBits.label(tr("UI_SCAR_TREE_SUB"), &"LabelBody", Pal.FLESH))
	row.add_child(ttl)
	var cnt := UiBits.vbox(0)
	var ck := UiBits.label(tr("UI_PERKS"), &"LabelMuted")
	ck.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ck.uppercase = true
	cnt.add_child(ck)
	_count = UiBits.label("", &"LabelPlaque")
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cnt.add_child(_count)
	row.add_child(cnt)
	var sc := UiBits.panel(&"PanelScoreScabSm")
	var sr := UiBits.hbox(14)
	sr.add_child(UiBits.icon(&"icon_scar", 4))
	var sv := UiBits.vbox(0)
	var sk := UiBits.label(tr("HUD_SCARS"), &"LabelAlarm")
	sk.uppercase = true
	sv.add_child(sk)
	_scars = UiBits.label("", &"LabelPlaque")
	sv.add_child(_scars)
	sr.add_child(sv)
	sc.add_child(sr)
	row.add_child(sc)
	_reset_btn = _button(tr("UI_RESET_TREE"), &"ButtonWarn")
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


func _build_hints() -> void:
	var row := UiBits.hbox(10)
	add_child(row)
	for pair: Array in [["UI_HINT_DRAG", "UI_HINT_MOVE"], ["UI_HINT_CLICK", "UI_HINT_CARVE"],
			["UI_HINT_C", "UI_HINT_CENTER"]]:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override(&"panel", _flat(Pal.VOID, Pal.INK, 3, Vector4(10, 6, 10, 6)))
		var h := UiBits.hbox(6)
		var kp := PanelContainer.new()
		kp.add_theme_stylebox_override(&"panel", _flat(Pal.PANEL, Pal.PANEL, 0, Vector4(6, 0, 6, 0)))
		var kl := UiBits.label(tr(pair[0]), &"LabelLabel", Pal.BONE)
		kl.uppercase = true
		kp.add_child(kl)
		h.add_child(kp)
		var tl := UiBits.label(tr(pair[1]), &"LabelLabel", Pal.BONE_SHADE)
		tl.uppercase = true
		h.add_child(tl)
		p.add_child(h)
		row.add_child(p)
	row.reset_size()
	row.position = Vector2(VIEW.position.x + 24, VIEW.end.y - 24 - row.size.y)


static func _flat(bg: Color, border: Color, bw: int, pad: Vector4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.anti_aliasing = false
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.content_margin_left = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_right = pad.z
	sb.content_margin_bottom = pad.w
	return sb


func _build_minimap() -> void:
	var box := UiBits.panel(&"PanelContainer")
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(box)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override(&"panel", _flat(Pal.INK, Pal.INK, 0, Vector4(3, 3, 3, 3)))
	box.add_child(frame)
	var holder := Control.new()
	var ms := Vector2i(WORLD.x / MINI_DIV, WORLD.y / MINI_DIV)
	holder.custom_minimum_size = Vector2(ms)
	holder.clip_contents = true
	holder.mouse_filter = Control.MOUSE_FILTER_STOP
	holder.gui_input.connect(_on_mini_input)
	frame.add_child(holder)
	_mini_img = Image.create(ms.x, ms.y, false, Image.FORMAT_RGBA8)
	_mini_tex = ImageTexture.create_from_image(_mini_img)
	_mini_rect = _tex_rect(_mini_tex, Vector2.ZERO, Vector2(ms))
	holder.add_child(_mini_rect)
	_mini_view = Panel.new()
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = Pal.BONE
	sb.set_border_width_all(2)
	sb.anti_aliasing = false
	_mini_view.add_theme_stylebox_override(&"panel", sb)
	_mini_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_mini_view)
	box.reset_size()
	box.position = VIEW.end - Vector2(24, 24) - box.size


func _render_mini() -> void:
	if _mini_img == null:
		return
	_mini_img.fill(Pal.VOID)
	var w := _mini_img.get_width()
	var h := _mini_img.get_height()
	for l in _lines:
		var c: Color = Pal.BLOOD if l.state == ScarLine.OWNED else (
			Pal.FLESH_DARK if l.state == ScarLine.OPEN else Pal.PANEL)
		var k := 0
		while k < l.points.size():
			var q := Vector2i(floori(l.points[k].x / MINI_DIV + 0.5), floori(l.points[k].y / MINI_DIV + 0.5))
			if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h:
				_mini_img.set_pixelv(q, c)
			k += 3
	for id: String in _nodes:
		var n: Dictionary = _nodes[id]
		var st: StringName = n["state"]
		var c: Color = Pal.BRANCH.get(n["branch"], Pal.ALARM) if st == &"owned" else (
			Pal.BONE if st == &"open" else (Pal.FLESH_DARK if st == &"poor" else Pal.PANEL))
		if st == &"owned" and n["branch"] == &"root":
			c = Pal.BLOOD
		var rr := 3 if n["kind"] in ["pact", "capstone", "root"] else 2
		var cp := Vector2i(floori(n["pos"].x / MINI_DIV + 0.5), floori(n["pos"].y / MINI_DIV + 0.5))
		_mini_img.fill_rect(Rect2i(cp - Vector2i(rr, rr), Vector2i(rr * 2 + 1, rr * 2 + 1)), Pal.INK)
		_mini_img.fill_rect(Rect2i(cp - Vector2i(rr - 1, rr - 1), Vector2i(rr * 2 - 1, rr * 2 - 1)), c)
	_mini_tex.update(_mini_img)


func _sync_mini_view() -> void:
	if _mini_view == null:
		return
	var div := float(K * MINI_DIV)
	_mini_view.position = Vector2(maxf(0.0, -_pan.x / div), maxf(0.0, (TOP_H - _pan.y) / div))
	_mini_view.size = Vector2(minf(WORLD.x / float(MINI_DIV), VIEW.size.x / div), (VIEW.size.y - TOP_H) / div)


func _on_mini_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and \
			(e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var m := (e as InputEventMouseButton).position * MINI_DIV
		_set_pan(Vector2(VIEW.size.x / 2.0 - m.x * K, VIEW.size.y / 2.0 - m.y * K))


# --- przesuwanie, najechanie, klik -----------------------------------------------------------------------------------

static func _snap(v: Vector2) -> Vector2:
	return Vector2(roundf(v.x / K) * K, roundf(v.y / K) * K)


func _set_pan(p: Vector2) -> void:
	var lo := VIEW.size - Vector2(WORLD * K) - Vector2(EDGE_MARGIN, EDGE_MARGIN)
	_pan = _snap(Vector2(clampf(p.x, lo.x, EDGE_MARGIN), clampf(p.y, lo.y, PAN_TOP)))
	_world.position = _pan
	_sync_mini_view()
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
	var w := (view_pos - _pan) / K
	if view_pos.y < TOP_H:
		return ""
	for id: String in _nodes:
		var n: Dictionary = _nodes[id]
		var half := float(n["r"]) + 3.0
		var d: Vector2 = (w - n["pos"]).abs()
		if d.x <= half and d.y <= half:
			return id
	return ""


func _set_hover(id: String) -> void:
	if id == _hover:
		return
	_hover = id
	UiBits.clear(_brackets)
	if id == "":
		_glow.visible = false
		_tip.visible = false
		return
	var n: Dictionary = _nodes[id]
	var p: Vector2 = n["pos"]
	var r: int = n["r"] + (10 if n["kind"] == "pact" else 5)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		for i in 5:
			_bracket_px(p + Vector2(q.x * r - q.x * i, q.y * r))
			_bracket_px(p + Vector2(q.x * r, q.y * r - q.y * i))
	var gr: int = n["r"] + 5 + 5
	var img := Image.create(gr * 2 + 1, gr * 2 + 1, false, Image.FORMAT_RGBA8)
	for y in range(-gr, gr + 1):
		for x in range(-gr, gr + 1):
			if x * x + y * y <= gr * gr:
				img.set_pixel(x + gr, y + gr, Pal.BULB_GLOW)
	_glow.texture = ImageTexture.create_from_image(img)
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_glow.position = (p - Vector2(gr, gr)) * K
	_glow.size = Vector2(gr * 2 + 1, gr * 2 + 1) * K
	_glow.visible = true
	_show_tip(id)


func _bracket_px(w: Vector2) -> void:
	var c := ColorRect.new()
	c.color = Pal.BONE
	c.position = Vector2(roundf(w.x), roundf(w.y)) * K
	c.size = Vector2(K, K)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brackets.add_child(c)


## Tooltip przy węźle (makieta Tip: po prawej, a gdy brak miejsca – po lewej; zawsze w ekranie).
func _show_tip(id: String) -> void:
	if not _nodes.has(id) or not _drag.is_empty() and _moved:
		return
	var n: Dictionary = _nodes[id]
	var branch_of := {}
	for k: String in _nodes:
		branch_of[k] = _nodes[k]["branch"]
	_tip.show_node(n["data"], int(_tree.get("scars", 0)), branch_of)
	_tip.visible = true
	var s: Vector2 = n["pos"] * K + _pan
	var rr := float(n["r"]) * K + 30.0
	var left := s.x + rr
	if left + TIP_W > VIEW.size.x - 12:
		left = s.x - rr - TIP_W
	var top := clampf(s.y - 110.0, TOP_H + 12.0, maxf(TOP_H + 12.0, VIEW.size.y - 12.0 - _tip.size.y))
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


# --- wyrycie, reset ------------------------------------------------------------------------------------------------

func _on_perk_carved(p: Dictionary) -> void:
	var id := str(p.get("perk", ""))
	_anim = {}
	refresh()
	if Settings.reduce_motion or not _nodes.has(id):
		return
	var sf := UiAssets.sprite_frames(&"scar_tree_carve")
	if sf == null or not sf.has_animation(&"carve"):
		_start_flash(id)
		return
	_anim = {"id": id, "frame": 0, "t": 0.0, "sf": sf}
	_sync_nodes()
	_carve_step()


## Klatka i animacji `carve` = ScarLine.progress (i+1)/10 (Q-057); ostrze na końcu rany.
func _carve_step() -> void:
	var sf: SpriteFrames = _anim["sf"]
	var i: int = _anim["frame"]
	var n := sf.get_frame_count(&"carve")
	var tip := Vector2.ZERO
	var has_tip := false
	for k in _lines.size():
		if _line_dst[k] == str(_anim["id"]) and _lines[k].state == ScarLine.OWNED:
			_lines[k].progress = float(i + 1) / n
			var vp := _lines[k].visible_points()
			if not has_tip and not vp.is_empty():
				tip = vp[vp.size() - 1]
				has_tip = true
	_render_lines()
	var tex := sf.get_frame_texture(&"carve", i)
	_blade.texture = tex
	_blade.size = tex.get_size() * K
	_blade.position = (tip - (tex.get_size() / 2.0).floor()) * K
	_blade.visible = has_tip


func _process(delta: float) -> void:
	_tick_bursts()
	if _anim.is_empty():
		return
	var sf: SpriteFrames = _anim["sf"]
	_anim["t"] = float(_anim["t"]) + delta
	var step := sf.get_frame_duration(&"carve", _anim["frame"]) / sf.get_animation_speed(&"carve")
	if float(_anim["t"]) < step:
		return
	_anim["t"] = float(_anim["t"]) - step
	if int(_anim["frame"]) + 1 >= sf.get_frame_count(&"carve"):
		var id := str(_anim["id"])
		_anim = {}
		_blade.visible = false
		for l in _lines:
			l.progress = 1.0
		_render_lines()
		_sync_nodes()
		_start_flash(id)
		return
	_anim["frame"] = int(_anim["frame"]) + 1
	_carve_step()


## Błysk węzła po wyryciu: `scar_tree_carve_flash_<kształt><r>` na komórce atlasu (Q-057).
func _start_flash(id: String) -> void:
	if Settings.reduce_motion or not _nodes.has(id):
		return
	var n: Dictionary = _nodes[id]
	var fid := StringName("scar_tree_carve_flash_%s%d" % [n["mshape"], n["r"]])
	_flash.position = (n["pos"] - Vector2(CELL_C, CELL_C)) * K
	_flash.size = Vector2(CELL, CELL) * K
	_flash.visible = _flash_anim.play(fid)


func _on_tree_reset(_p: Dictionary) -> void:
	var points: Array[Vector2] = []
	for l in _lines:
		if l.state != ScarLine.OWNED:
			continue
		var k := BURST_EVERY / 2
		while k < l.points.size():
			points.append(l.points[k])
			k += BURST_EVERY
	_anim = {}
	_blade.visible = false
	refresh()
	if Settings.reduce_motion:
		return
	var id := &"scar_tree_seam_burst" if Settings.blood_mode == &"full" else &"scar_tree_seam_burst_reduced"
	for w in points:
		var r := _tex_rect(null, Vector2.ZERO, Vector2.ZERO)
		var a := UiAnim.new(r)
		if not a.play(id):
			a.free()
			r.free()
			return
		var tex := r.texture
		r.size = tex.get_size() * K
		r.position = (w - (tex.get_size() / 2.0).floor()).round() * K
		_fx.add_child(r)
		add_child(a)
		_bursts.append({"rect": r, "anim": a, "done": false})
		a.finished.connect(func() -> void:
			for b in _bursts:
				if b["anim"] == a:
					b["done"] = true)


func _tick_bursts() -> void:
	for b in _bursts.duplicate():
		if bool(b["done"]):
			(b["rect"] as Node).queue_free()
			(b["anim"] as Node).queue_free()
			_bursts.erase(b)


func _open_modal() -> void:
	var a := _action(&"reset_tree")
	if a.is_empty() or not bool(a.get("enabled", false)):
		return
	var pv: Dictionary = a.get("preview", {})
	_set_hover("")
	_modal = Control.new()
	_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var ck := TextureRect.new()
	ck.texture = UiAssets.texture(&"theme_9p_checker")
	ck.stretch_mode = TextureRect.STRETCH_TILE
	ck.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ck.size = (size / K).ceil()
	ck.scale = Vector2(K, K)
	ck.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal.add_child(ck)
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
