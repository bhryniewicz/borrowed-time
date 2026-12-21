# StaffFileRow – wiersz tabeli w AKTACH PRACOWNIKA: kratka, ikona, nazwa + skutek + warunek, cena, pole pieczątki.
# Pieczątka (`undevil_stamp`) ma własną kolumnę, więc nigdy nie zasłania nazwy ani ceny. Stan zawsze kształtem i słowem:
#   kupiony     – pełna kratka, odcisk pieczątki, zapłacona cena,
#   dostępny    – gruba pusta kratka, pole `CLICK HERE`,
#   za drogi    – cienka kratka, cena `scab`, pole `n SHORT`,
#   zablokowany – kratka i pole w kreski, blady tekst, `FIRST: …`.
# Klik (wciśnięcie LPM) = sygnał `picked`; kupuje ekran. Zmiana stanu na kupiony → uderzenie pieczątki, na
# niekupiony (reset) → odcisk znika; „Ogranicz ruch” – od razu stan końcowy.
class_name StaffFileRow
extends Control

signal hovered(id: String)
signal picked(id: String)
signal stamped

const ICON := 72.0
const TEXT_X := 132.0
const PRICE_W := 130.0
const CELL := Vector2(204, 88)
const STAMP_W := 186.0
const TILT_DEG := 4.0
const SLAM_S := 0.14  # ROBOCZE
const SLAM_SCALE := 2.4
const LIFT_S := 0.22

var id := ""
var state: StringName = &""
var lit := false
var _icon: TextureRect
var _name: Label
var _desc: Label
var _note: Label
var _price: Label
var _coin: TextureRect
var _cell: Label
var _stamp: TextureRect
var _tw: Tween


func _init(perk: String, row_size: Vector2, icon_id: StringName) -> void:
	id = perk
	name = "Row_" + perk
	size = row_size
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func() -> void: hovered.emit(id))
	mouse_exited.connect(func() -> void: hovered.emit(""))
	gui_input.connect(_on_input)
	_icon = UiAssets.boxed(icon_id, Vector2(ICON, ICON))
	_icon.position = Vector2(46, roundf((row_size.y - ICON) * 0.5))
	add_child(_icon)
	var tw := row_size.x - TEXT_X - PRICE_W - CELL.x - 32.0
	var col := UiBits.vbox(5)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.position = Vector2(TEXT_X, 0)
	col.size = Vector2(tw, row_size.y - 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	_name = StaffFileBits.silk("", 24, Pal.VOID)
	_desc = StaffFileBits.body("", Pal.VOID, tw)
	_note = StaffFileBits.silk("", 16, Pal.SCAB)
	StaffFileBits.wrap_to(_note, tw)
	for l: Label in [_name, _desc, _note]:
		col.add_child(l)
	var cx := row_size.x - CELL.x - 16.0 - PRICE_W
	_price = StaffFileBits.silk("", 32, Pal.VOID)
	_price.position = Vector2(cx, 0)
	_price.size = Vector2(PRICE_W - 48, row_size.y)
	_price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_price)
	_coin = UiAssets.boxed(&"icon_scar", Vector2(40, 36))
	_coin.position = Vector2(cx + PRICE_W - 42, roundf(row_size.y * 0.5) - 18)
	add_child(_coin)
	_cell = StaffFileBits.silk("", 16, Pal.VOID)
	_cell.position = cell_rect().position
	_cell.size = CELL
	_cell.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_cell)
	var tex := UiAssets.frame_size(&"undevil_stamp", Vector2i(2, 1))
	var box := Vector2(STAMP_W, STAMP_W * float(tex.y) / maxf(1.0, float(tex.x))).round()
	_stamp = UiAssets.boxed(&"undevil_stamp", box)
	_stamp.position = (cell_rect().get_center() - box * 0.5).round()
	_stamp.pivot_offset = box * 0.5
	_stamp.rotation = deg_to_rad(float(posmod(hash(perk), 9)) / 8.0 * 2.0 * TILT_DEG - TILT_DEG)
	_stamp.visible = false
	add_child(_stamp)


## Pole pieczątki w układzie wiersza.
func cell_rect() -> Rect2:
	return Rect2(Vector2(size.x - CELL.x, roundf((size.y - 4 - CELL.y) * 0.5)), CELL)


## Dane wiersza: węzeł snapshotu, warunek, brakująca kwota, powód blokady spoza drzewa (np. życie w toku), opcja.
func apply(n: Dictionary, need: String, missing: int, why: String, option: String, animate: bool) -> void:
	var was := state
	state = StringName(str(n.get("state", "locked")))
	var own := state == &"carved"
	var off := state == &"locked"
	var ink: Color = Pal.FLESH_DARK if off else Pal.VOID
	_name.text = StaffFileBits.title(n)
	_desc.text = StaffFileBits.effect(n)
	_note.text = option if own else need
	_note.visible = _note.text != ""
	for l: Label in [_name, _desc]:
		l.add_theme_color_override(&"font_color", ink)
	_price.text = str(int(n.get("paid", 0)) if own else int(n.get("price", 0)))
	_price.add_theme_color_override(&"font_color", Pal.SCAB if state == &"poor" else (Pal.FLESH_DARK if own else ink))
	_coin.modulate.a = 0.5 if off or own else 1.0
	_icon.modulate.a = 0.5 if off else 1.0
	_cell.visible = not own
	_cell.add_theme_color_override(&"font_color", Pal.SCAB if state == &"poor" else ink)
	match state:
		&"open":
			_cell.text = tr("UI_FILE_CELL_OPEN") if why == "" else tr("WHY_" + why.to_upper())
		&"poor":
			_cell.text = tr("UI_FILE_CELL_SHORT_FMT").format({"n": missing})
		_:
			_cell.text = tr("WHY_LOCKED")
	if own and was != &"carved":
		_slam(animate)
	elif not own and _stamp.visible:
		_lift(animate)
	queue_redraw()


func set_lit(on: bool) -> void:
	if lit != on:
		lit = on
		queue_redraw()


func _on_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		picked.emit(id)


func _slam(animate: bool) -> void:
	_kill()
	_stamp.visible = true
	_stamp.scale = Vector2.ONE
	_stamp.modulate.a = 1.0
	if not animate or Settings.reduce_motion:
		return
	z_index = 1  # spadająca pieczątka nad sąsiednimi wierszami
	_stamp.scale = Vector2.ONE * SLAM_SCALE
	_stamp.modulate.a = 0.0
	_tw = create_tween()
	_tw.set_parallel(true)
	_tw.tween_property(_stamp, "scale", Vector2.ONE, SLAM_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.tween_property(_stamp, "modulate:a", 1.0, SLAM_S * 0.6)
	_tw.chain().tween_callback(func() -> void:
		z_index = 0
		stamped.emit())


func _lift(animate: bool) -> void:
	_kill()
	if not animate or Settings.reduce_motion:
		_stamp.visible = false
		return
	_tw = create_tween()
	_tw.set_parallel(true)
	_tw.tween_property(_stamp, "scale", Vector2.ONE * 1.3, LIFT_S)
	_tw.tween_property(_stamp, "modulate:a", 0.0, LIFT_S)
	_tw.chain().tween_callback(_stamp.hide)


func _kill() -> void:
	z_index = 0
	if _tw != null and _tw.is_valid():
		_tw.kill()


func _draw() -> void:
	var h := size.y - 4.0
	if lit:
		draw_rect(Rect2(0, 0, size.x, h), Pal.BONE_SHADE)
		draw_rect(Rect2(-12, 0, 6, h), Pal.SCAB)
	var box := Rect2(8, roundf(h * 0.5) - 12, 24, 24)
	var cell := cell_rect()
	match state:
		&"carved":
			draw_rect(box, Pal.VOID)
		&"locked":
			_hatch(box, 8)
			_hatch(cell, 16)
			var t := Vector2(_cell.get_theme_font(&"font").get_string_size(_cell.text.to_upper(),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 20.0, 30.0)
			draw_rect(Rect2(cell.get_center() - t * 0.5, t), Pal.BONE_SHADE)
		_:
			var w := 4.0 if state == &"open" else 2.0
			draw_rect(box.grow(-w * 0.5), Pal.VOID, false, w)
			if state == &"open":
				draw_rect(cell.grow(-2), Pal.VOID, false, 4.0)
			else:
				_dashes(cell.grow(-1), Pal.SCAB)
	draw_rect(Rect2(0, h, size.x, 2), Pal.FLESH)


func _dashes(r: Rect2, col: Color) -> void:
	var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for k in 4:
		draw_dashed_line(c[k], c[(k + 1) % 4], col, 2.0, 8.0)


## Pole przekreślone ukośnymi kreskami co `step` px (zablokowane).
func _hatch(r: Rect2, step: int) -> void:
	draw_rect(r.grow(-1), Pal.FLESH, false, 2.0)
	var d := float(step)
	while d < r.size.x + r.size.y:
		var a := Vector2(minf(d, r.size.x), maxf(0.0, d - r.size.x))
		var b := Vector2(maxf(0.0, d - r.size.y), minf(d, r.size.y))
		draw_line(r.position + a, r.position + b, Pal.FLESH, 2.0)
		d += step
