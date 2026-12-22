# StaffFileRow – wiersz arkusza w AKTACH PRACOWNIKA: kratka, ikona, nazwa + skutek + uwaga, cena, pole pieczątki.
# Pieczątka (`undevil_stamp`) ma własną kolumnę, więc nigdy nie zasłania nazwy ani ceny. Stan zawsze kształtem i słowem:
#   kupiony     – pełna kratka, odcisk pieczątki, zapłacona cena,
#   dostępny    – gruba pusta kratka, drukowana ramka ze słowem działu (`HIRE`, `PROCURE`, `APPROVE`…),
#   za drogi    – cienka kratka, cena `alarm`, przerywane pole `n SHORT`,
#   zablokowany – kratka w kreski, blady tekst, wyszarzone pole `FIRST: …` (kilka wymagań – lista pod opisem).
# Klik (wciśnięcie LPM) = sygnał `picked`; kupuje ekran. Zmiana stanu na kupiony → uderzenie pieczątki, na
# niekupiony (reset) → odcisk znika; „Ogranicz ruch” – od razu stan końcowy. Na czas uderzenia pieczątka jest
# `top_level`, żeby okno przewijania jej nie przycinało. Wysokość wiersza wynika z opisu (`fit()`).
class_name StaffFileRow
extends Control

signal hovered(id: String)
signal picked(id: String)
signal stamped

const ICON := 64.0
const TEXT_X := 120.0
const MIN_H := 108.0
const PAD_Y := 10.0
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
var _action := ""
var _col: VBoxContainer
var _text_w := 0.0
var _home := Vector2.ZERO  # położenie odcisku w wierszu
var _icon: TextureRect
var _name: Label
var _desc: Label
var _note: Label
var _price: Label
var _coin: TextureRect
var _cell: Label
var _stamp: TextureRect
var _tw: Tween


func _init(perk: String, width: float, icon_id: StringName, action: String) -> void:
	id = perk
	name = "Row_" + perk
	size = Vector2(width, MIN_H)
	_action = action
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func() -> void: hovered.emit(id))
	mouse_exited.connect(func() -> void: hovered.emit(""))
	gui_input.connect(_on_input)
	_icon = UiAssets.boxed(icon_id, Vector2(ICON, ICON))
	add_child(_icon)
	_text_w = width - TEXT_X - PRICE_W - CELL.x - 32.0
	_col = UiBits.vbox(4)
	_col.alignment = BoxContainer.ALIGNMENT_CENTER
	_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_col)
	_name = StaffFileBits.silk("", 24, Pal.VOID)
	_desc = StaffFileBits.body("", Pal.VOID, _text_w)
	_note = StaffFileBits.silk("", 16, Pal.SCAB)
	StaffFileBits.wrap_to(_note, _text_w)
	for l: Label in [_name, _desc, _note]:
		_col.add_child(l)
	_price = StaffFileBits.silk("", 32, Pal.VOID)
	_price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_price)
	_coin = UiAssets.boxed(&"icon_scar", Vector2(40, 36))
	add_child(_coin)
	_cell = StaffFileBits.silk("", 16, Pal.VOID)
	_cell.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cell.clip_text = true  # wysokość pola stała – bez rozpychania przez zawijanie
	_cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_cell)
	var tex := UiAssets.frame_size(&"undevil_stamp", Vector2i(2, 1))
	var box := Vector2(STAMP_W, STAMP_W * float(tex.y) / maxf(1.0, float(tex.x))).round()
	_stamp = UiAssets.boxed(&"undevil_stamp", box)
	_stamp.pivot_offset = box * 0.5
	_stamp.rotation = deg_to_rad(float(posmod(hash(perk), 9)) / 8.0 * 2.0 * TILT_DEG - TILT_DEG)
	_stamp.visible = false
	add_child(_stamp)


## Dopasowuje wysokość do tekstów i rozstawia pola; zwraca wysokość. Wołać w drzewie, po `apply()`.
func fit() -> float:
	var h := 0.0
	for l: Label in [_name, _desc, _note]:
		if l.visible:
			l.size = Vector2(_text_w, 0)
			h += l.get_combined_minimum_size().y + (4.0 if h > 0.0 else 0.0)
	size = Vector2(size.x, maxf(MIN_H, ceilf(h + PAD_Y * 2.0)))
	_col.position = Vector2(TEXT_X, 0)
	_col.size = Vector2(_text_w, size.y - 2)
	_icon.position = Vector2(44, roundf((size.y - ICON) * 0.5))
	var cx := size.x - CELL.x - 16.0 - PRICE_W
	_price.position = Vector2(cx, 0)
	_price.size = Vector2(PRICE_W - 48, size.y - 2)
	_coin.position = Vector2(cx + PRICE_W - 42, roundf(size.y * 0.5) - 19)
	_cell.position = cell_rect().position + Vector2(8, 0)
	_cell.size = CELL - Vector2(16, 0)
	_home = (cell_rect().get_center() - _stamp.size * 0.5).round()
	if not _stamp.top_level:
		_stamp.position = _home
	return size.y


## Pole pieczątki w układzie wiersza.
func cell_rect() -> Rect2:
	return Rect2(Vector2(size.x - CELL.x, roundf((size.y - 2 - CELL.y) * 0.5)), CELL)


## Dane wiersza: węzeł snapshotu, brakujące wymagania (nazwy; `any` > 0 – wystarczy tyle z nich), brakująca kwota,
## powód blokady spoza drzewa (np. życie w toku), opcja kupionego perka.
func apply(n: Dictionary, need: Dictionary, missing: int, why: String, option: String, animate: bool) -> void:
	var was := state
	state = StringName(str(n.get("state", "locked")))
	var own := state == &"carved"
	var off := state == &"locked"
	var ink: Color = Pal.FLESH_DARK if off else Pal.VOID
	var many := off and int(need.get("count", 0)) > 1
	_name.text = StaffFileBits.title(n)
	_desc.text = StaffFileBits.effect(n)
	var notes: PackedStringArray = []
	if own and option != "":
		notes.append(option)
	if many:
		notes.append(str(need["text"]))
	if bool(n.get("waiting", false)):
		notes.append(tr("UI_NOT_YET_IN_GAME"))
	_note.text = "\n".join(notes)
	_note.visible = not notes.is_empty()
	_note.add_theme_color_override(&"font_color", ink if off else Pal.SCAB)
	for l: Label in [_name, _desc]:
		l.add_theme_color_override(&"font_color", ink)
	_price.text = str(int(n.get("paid", 0)) if own else int(n.get("price", 0)))
	_price.add_theme_color_override(&"font_color", Pal.ALARM if state == &"poor" else (Pal.FLESH_DARK if own else ink))
	_coin.modulate.a = 0.5 if off or own else 1.0
	_icon.modulate.a = 0.5 if off else 1.0
	_cell.visible = not own
	var px := 16
	match state:
		&"open":
			_cell.text = _action if why == "" else tr("WHY_" + why.to_upper())
			px = 24 if why == "" and _text_width(_action, 24) <= CELL.x - 24.0 else 16
		&"poor":
			_cell.text = tr("UI_FILE_CELL_SHORT_FMT").format({"n": missing})
		&"locked":
			_cell.text = (tr("UI_FILE_CELL_MANY") if many else str(need.get("text", tr("WHY_LOCKED")))) \
				.replace(": ", ":\n")
	_cell.add_theme_font_size_override(&"font_size", px)
	_paint_cell()
	if own and was != &"carved":
		_slam(animate)
	elif not own and _stamp.visible:
		_lift(animate)
	queue_redraw()


func _text_width(text: String, px: int) -> float:
	return _cell.get_theme_font(&"font").get_string_size(text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


func _paint_cell() -> void:
	_cell.add_theme_color_override(&"font_color",
		(Pal.SCAB if lit else Pal.VOID) if state == &"open" else Pal.FLESH_DARK)


## Wejście na ekran: gotowy odcisk przybity po `delay` s, bez drgnięcia ekranu.
func stamp_in(delay: float) -> void:
	if state == &"carved":
		_slam(true, delay, false)


func set_lit(on: bool) -> void:
	if lit != on:
		lit = on
		_paint_cell()
		queue_redraw()


func _on_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		picked.emit(id)


func _slam(animate: bool, delay := 0.0, report := true) -> void:
	_kill()
	_stamp.visible = true
	_stamp.scale = Vector2.ONE
	_stamp.modulate.a = 1.0
	if not animate or Settings.reduce_motion:
		return
	_stamp.modulate.a = 0.0
	_tw = create_tween()
	if delay > 0.0:
		_tw.tween_interval(delay)
	_tw.tween_callback(_float_stamp)
	_tw.tween_property(_stamp, "scale", Vector2.ONE, SLAM_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.parallel().tween_property(_stamp, "modulate:a", 1.0, SLAM_S * 0.6)
	_tw.tween_callback(func() -> void:
		_land()
		if report:
			stamped.emit())


## Spadająca pieczątka nad całym arkuszem (poza oknem przewijania).
func _float_stamp() -> void:
	_stamp.top_level = true
	_stamp.z_index = 5
	_stamp.position = global_position + _home
	_stamp.scale = Vector2.ONE * SLAM_SCALE


func _land() -> void:
	_stamp.top_level = false
	_stamp.z_index = 0
	_stamp.position = _home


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
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_land()


func _draw() -> void:
	var h := size.y - 2.0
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
			_dashes(cell.grow(-1), Pal.FLESH)
		&"poor":
			draw_rect(box.grow(-1), Pal.VOID, false, 2.0)
			_dashes(cell.grow(-1), Pal.FLESH_DARK)
		_:
			draw_rect(box.grow(-2), Pal.VOID, false, 4.0)
			_form_field(cell)
	draw_dashed_line(Vector2(TEXT_X, h), Vector2(size.x, h), Pal.FLESH, 2.0, 4.0)


## Pole do podstemplowania jak na druku: tuszowa linia, w środku przerywana, w rogach znaczniki.
func _form_field(cell: Rect2) -> void:
	var ink: Color = Pal.SCAB if lit else Pal.FLESH_DARK
	draw_rect(cell.grow(-2), ink, false, 3.0 if lit else 2.0)
	_dashes(cell.grow(-8), ink)
	for c: Vector2 in [cell.position, Vector2(cell.end.x - 10, cell.position.y), Vector2(cell.position.x, cell.end.y - 10),
			cell.end - Vector2(10, 10)]:
		draw_rect(Rect2(c, Vector2(10, 10)), ink)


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
