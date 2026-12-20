# Zakładka-zaślepka prawego panelu (trzeci przycisk pod licznikami, 17.12.2026 – treść do decyzji autora).
# Pole gry (prawy panel zostaje – x 0 … 1920 − SidePanelJ4.frame_width()). v2 (17.12, wzór dla zakładek): tło
# TabBackdrop `soon` – ciemny łuk Piwnicy w zbliżeniu, zimne światło z góry, mgła; na pierwszym planie (styl Prop:
# obrys void, światło krawędzi, cień) zamknięta żelazna krata, dwa łańcuchy na krzyż i kłódka (`icon_lock_closed`)
# na skrzyżowaniu; nad kratą tabliczka (J4Box ink/panel) na dwóch łańcuszkach z SOON i opisem. Górny pasek `void-2`
# z `‹ BACK` i tytułem. Kontrakt zakładki (PanelTabs): `close_requested`, `setup(args)`. Czas płynie; nic nie liczy.
class_name SoonScreen
extends Control

signal close_requested

const TOP_H := 84
const SIGN_W := 600
const SIGN_Y := 150  # górna krawędź tabliczki (łańcuszki od paska)
const GATE := Vector2(620, 640)
const GATE_BOTTOM_GAP := 96  # stopy kraty nad dolną krawędzią pola
const LOCK_H := 150.0

var tab := ""
var _bd: TabBackdrop
var _sign: Control


func setup(args: Dictionary) -> void:
	tab = str(args.get("tab", ""))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_right = -SidePanelJ4.frame_width()  # do lewej krawędzi ramy panelu (okno szersze – panel przy prawej)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bd = TabBackdrop.make(&"soon")
	add_child(_bd)
	_sign = _make_sign()
	add_child(_sign)
	_build_bar()
	resized.connect(_layout)
	_layout.call_deferred()


func _build_bar() -> void:
	var bar := PanelContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.custom_minimum_size = Vector2(0, TOP_H)
	var sb := SchemBits.flat(Pal.VOID_2, 0, Vector4(24, 10, 24, 10))
	sb.border_width_bottom = 4
	sb.border_color = Pal.INK
	bar.add_theme_stylebox_override(&"panel", sb)
	add_child(bar)
	var row := UiBits.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	bar.add_child(row)
	var back := PlaqueButton.make("‹ " + tr("UI_BACK"), Vector2(0, 64))
	back.name = "Back"
	back.tooltip_text = tr("UI_BACK_TO_CELLAR") + " · " + tr("UI_ESC")
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(func() -> void: close_requested.emit())
	row.add_child(back)
	var title := UiBits.label(tr("UI_PANEL_TAB_SOON"), &"LabelTitle", Pal.BONE)
	title.uppercase = true
	row.add_child(title)


## Tabliczka: dwa łańcuszki od paska + J4Box (ink 3, panel 2, cień 6) z SOON (plaque 32) i opisem (body 22).
func _make_sign() -> Control:
	var holder := Control.new()
	holder.name = "Card"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chains := TabBits.SignChains.new(true, 0.18)
	holder.add_child(chains)
	var box := J4Box.make([[Pal.INK, 3], [Pal.PANEL, 2]], Pal.VOID_2, 6, Vector4(28, 14, 28, 16))
	box.name = "Plate"
	box.custom_minimum_size = Vector2(SIGN_W, 0)
	var col := UiBits.vbox(8)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(col)
	var head := UiBits.label(tr("UI_PANEL_TAB_SOON"), &"LabelPlaque", Pal.BONE)
	head.uppercase = true
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var body := UiBits.label(tr("UI_PANEL_TAB_SOON_DESC"), &"LabelBody", Pal.FLESH)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD
	body.custom_minimum_size = Vector2(SIGN_W - 64, 0)
	col.add_child(body)
	holder.add_child(box)
	return holder


func _layout() -> void:
	if _bd == null or size.x <= 0.0:
		return
	var props := _bd.props()
	UiBits.clear(props)
	var cx := roundf(size.x * 0.5)
	var feet := Vector2(cx, size.y - GATE_BOTTOM_GAP)
	var top := feet.y - GATE.y
	_bd.add_prop(_Gate.new(GATE), feet, {"shadow_w": 1.05})
	var a := Vector2(46, 150)
	var b := Vector2(GATE.x - 46, GATE.y - 150)
	var c := Vector2(GATE.x - 46, 150)
	var d := Vector2(46, GATE.y - 150)
	_bd.add_prop(_Chain.new(GATE, a, b), feet, {"shadow": false})
	_bd.add_prop(_Chain.new(GATE, c, d), feet, {"shadow": false})
	var cross := Vector2(cx, top + GATE.y * 0.5)
	_bd.add_prop(&"icon_lock_closed", cross + Vector2(0, -22), {"anchor": &"top", "height": LOCK_H, "shadow": false,
		"drop": Vector2(10, 12)})
	# tabliczka nad kratą, łańcuszki od dolnej krawędzi paska
	var plate := _sign.get_node("Plate") as Control
	var ps := plate.get_combined_minimum_size()
	_sign.position = Vector2(cx - roundf(ps.x * 0.5), TOP_H)
	_sign.size = Vector2(ps.x, SIGN_Y - TOP_H + ps.y)
	plate.position = Vector2(0, SIGN_Y - TOP_H)
	plate.size = ps
	var chains := _sign.get_child(0) as TabBits.SignChains
	chains.position = Vector2.ZERO
	chains.size = Vector2(ps.x, SIGN_Y - TOP_H + 8)
	chains.queue_redraw()


## Krata (rysowana kodem w tokenach): dwa słupy, belki górna / środkowa / dolna z nitami, pręty z grotami,
## rdza `scab-dark` spod nitów, zacieki `scab` na dolnej belce. Światło z lewej-góry.
class _Gate:
	extends Control

	const POST := 40.0
	const BAR := 20.0
	const BARS := 7

	func _init(sz: Vector2) -> void:
		custom_minimum_size = sz
		size = sz
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var inner := w - 2.0 * POST
		for i in BARS:
			var x := POST + inner * (float(i) + 0.5) / float(BARS) - BAR * 0.5
			_iron_v(Rect2(x, 46, BAR, h - 60))
			var tip := PackedVector2Array([Vector2(x - 6, 52), Vector2(x + BAR * 0.5, 0), Vector2(x + BAR + 6, 52)])
			draw_colored_polygon(tip, Pal.IRON_SHADOW)
			draw_polyline(PackedVector2Array([tip[0], tip[1]]), Pal.ASH_LIGHT, 3.0, false)
			draw_polyline(PackedVector2Array([tip[1], tip[2]]), Pal.VOID_DEEP, 3.0, false)
		_iron_v(Rect2(0, 20, POST, h - 20))
		_iron_v(Rect2(w - POST, 20, POST, h - 20))
		for y: float in [70.0, h * 0.5 - 14.0, h - 44.0]:
			_iron_h(Rect2(0, y, w, 32))
		# zacieki na dolnej belce
		for k in 5:
			var x := w * (0.16 + 0.17 * float(k))
			var len := 18.0 + 14.0 * float((k * 7) % 3)
			draw_rect(Rect2(x, h - 14, 4, len * 0.5), Pal.SCAB)
		draw_rect(Rect2(w * 0.33, h - 44, w * 0.2, 5), Pal.SCAB_DARK)

	func _iron_v(r: Rect2) -> void:
		draw_rect(r, Pal.IRON_SHADOW)
		draw_rect(Rect2(r.position, Vector2(5, r.size.y)), Pal.PANEL)
		draw_rect(Rect2(r.position, Vector2(2, r.size.y)), Pal.ASH_LIGHT)
		draw_rect(Rect2(r.end.x - 5, r.position.y, 5, r.size.y), Pal.VOID_DEEP)

	func _iron_h(r: Rect2) -> void:
		draw_rect(r, Pal.VOID_2)
		draw_rect(Rect2(r.position, Vector2(r.size.x, 5)), Pal.PANEL)
		draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), Pal.ASH_LIGHT)
		draw_rect(Rect2(r.position.x, r.end.y - 6, r.size.x, 6), Pal.VOID_DEEP)
		var n := int(r.size.x / 88.0)
		for i in n + 1:
			var p := Vector2(r.position.x + 20 + (r.size.x - 40) * float(i) / float(maxi(1, n)), r.position.y + 16)
			draw_rect(Rect2(p + Vector2(-2, 6), Vector2(4, 22)), Pal.SCAB_DARK)
			draw_circle(p, 6.0, Pal.VOID_DEEP, true, -1.0, false)
			draw_circle(p + Vector2(-1, -1), 4.0, Pal.FLESH_DARK, true, -1.0, false)
			draw_circle(p + Vector2(-2, -2), 1.6, Pal.BONE_SHADE, true, -1.0, false)


## Łańcuch z ogniw (rysowany kodem) od `a` do `b` w kadrze `sz`: na przemian ogniwo płaskie (owal z otworem)
## i ogniwo bokiem (belka). Żelazo `panel` / blik `ash-light` / cień `void-2`.
class _Chain:
	extends Control

	const LINK := 30.0

	var _a: Vector2
	var _b: Vector2

	func _init(sz: Vector2, a: Vector2, b: Vector2) -> void:
		custom_minimum_size = sz
		size = sz
		_a = a
		_b = b
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var d := _b - _a
		var n := int(d.length() / LINK)
		var ang := d.angle()
		for i in n + 1:
			var p := _a + d * (float(i) / float(maxi(1, n)))
			draw_set_transform(p, ang)
			if i % 2 == 0:
				_ring()
			else:
				draw_rect(Rect2(-LINK * 0.62, -5, LINK * 1.24, 10), Pal.VOID_2)
				draw_rect(Rect2(-LINK * 0.62, -5, LINK * 1.24, 4), Pal.FLESH_DARK)
				draw_rect(Rect2(-LINK * 0.62, -5, LINK * 1.24, 2), Pal.BONE_SHADE)
		draw_set_transform(Vector2.ZERO)

	## Ogniwo płaskie w bieżącej transformacji (oś x wzdłuż łańcucha): owal z otworem, blik u góry.
	func _ring() -> void:
		var hw := LINK * 0.72
		var hh := 15.0
		var outer := _oval(hw, hh)
		draw_colored_polygon(outer, Pal.VOID_2)
		draw_colored_polygon(_oval(hw - 2.0, hh - 2.0), Pal.PANEL)
		draw_colored_polygon(_oval(hw - 6.0, hh - 6.0, Vector2(0, -1)), Pal.ASH_LIGHT)
		draw_colored_polygon(_oval(hw - 8.0, hh - 6.0, Vector2(0, 1)), Pal.PANEL)
		draw_colored_polygon(_oval(hw - 12.0, hh - 10.0), Pal.VOID_DEEP)

	static func _oval(rx: float, ry: float, off := Vector2.ZERO) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in 20:
			var t := TAU * float(i) / 20.0
			pts.append(off + Vector2(cos(t) * rx, sin(t) * ry))
		return pts
