# StaffFileRow – wiersz kartki w AKTACH PRACOWNIKA: ikona, nazwa + skutek + uwaga, cena, pole pieczątki. Wysokość
# stała (linijki są nadrukowane na papierze). Pieczątka (`undevil_stamp`) ma własną kolumnę, więc nigdy nie zasłania
# nazwy ani ceny. Stan zawsze kształtem i słowem:
#   kupiony   – odcisk pieczątki, zapłacona cena,
#   dostępny  – drukowana ramka ze słowem działu (`HIRE`, `PROCURE`, `APPROVE`…),
#   za drogi  – cena `alarm`, przerywane pole `n SHORT`,
#   utajniony – nazwa, opis i ikona zasłonięte (StaffFileVeil); widać cenę i warunek `FIRST: …`.
# Klik (wciśnięcie LPM) = sygnał `picked`; kupuje ekran. Zmiana stanu na kupiony → uderzenie pieczątki, na
# niekupiony (reset) → odcisk znika; odsłonięcie wpisu z kartki, której nie widać, czeka na jej otwarcie
# (`play_fresh`). „Ogranicz ruch” – od razu stan końcowy.
class_name StaffFileRow
extends Control

signal hovered(id: String)
signal picked(id: String)
signal stamped

const ICON := 64.0
const TEXT_X := 96.0
const H := 113.0  # linijka kartki (116 px) bez kreski
const NOTE_Y := 78.0  # uwaga pod zasłoniętym opisem
const PRICE_W := 130.0
const CELL := Vector2(204, 88)
const STAMP_W := 186.0
const TILT_DEG := 4.0
const SLAM_S := 0.14  # ROBOCZE
const SLAM_SCALE := 2.4
const LIFT_S := 0.22
const REVEAL_WAIT_S := 0.45  # po uderzeniu pieczątki poprzednika
const REVEAL_S := 0.6
const FADE_S := 0.25
const PRICE_INK := {&"poor": Pal.ALARM, &"carved": Pal.FLESH_DARK}

var id := ""
var state: StringName = &""
var lit := false
var _action := ""
var _text_w := 0.0
var _home := Vector2.ZERO  # położenie odcisku w wierszu
var _icon: TextureRect
var _name: Label
var _desc: Label
var _note: Label
var _price: Label
var _coin: TextureRect
var _veil: StaffFileVeil
var _fresh := false  # odsłonięty, gdy kartki nie było widać
var _cell: Label
var _stamp: TextureRect
var _tw: Tween


func _init(perk: String, width: float, icon_id: StringName, action: String) -> void:
	id = perk
	name = "Row_" + perk
	size = Vector2(width, H)
	_action = action
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func() -> void: hovered.emit(id))
	mouse_exited.connect(func() -> void: hovered.emit(""))
	gui_input.connect(_on_input)
	_icon = UiAssets.boxed(icon_id, Vector2(ICON, ICON))
	add_child(_icon)
	_text_w = width - TEXT_X - PRICE_W - CELL.x - 32.0
	_name = StaffFileBits.silk("", 24, Pal.VOID)
	_desc = StaffFileBits.body("", Pal.VOID, _text_w)
	_desc.add_theme_constant_override(&"line_spacing", -3)  # trzy wiersze opisu + uwaga mieszczą się w linijce
	_note = StaffFileBits.silk("", 16, Pal.SCAB)
	StaffFileBits.wrap_to(_note, _text_w)
	for l: Label in [_name, _desc, _note]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if l != _note:
			add_child(l)
	_veil = StaffFileVeil.new(perk, TEXT_X, _text_w)
	_veil.size = size
	_veil.draw.connect(_show_under)
	_veil.visibility_changed.connect(_show_under)
	add_child(_veil)
	add_child(_note)
	_price = StaffFileBits.silk("", 32, Pal.VOID)
	_price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_price)
	_coin = UiAssets.boxed(&"icon_shares", Vector2(33, 33))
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


## Wysokość tekstów wiersza (test: mieszczą się w linijce).
func text_height() -> float:
	var h := 0.0
	for l: Label in [_name, _desc, _note]:
		if l.visible:
			l.size = Vector2(_text_w, 0)
			h += l.get_combined_minimum_size().y
	return h


## Rozstawia pola; wołać w drzewie, po `apply()`. Zasłonięty wpis leży tak samo jak odsłonięty – tusz przykrywa
## dokładnie jego napisy; gdy pod spodem stoi lista wymagań, opis zasłania jedna linia.
func fit() -> void:
	var listed := veiled() and _note.visible
	var h := 0.0
	for l: Label in [_name, _desc]:
		l.size = Vector2(_text_w, 0)
		h += l.get_combined_minimum_size().y
	var y := roundf((H - (h if veiled() else text_height())) * 0.5)
	if listed:
		y = 10.0
	for l: Label in [_name, _desc, _note]:
		l.position = Vector2(TEXT_X, NOTE_Y if listed and l == _note else y)
		y += l.get_combined_minimum_size().y if l.visible or l != _note else 0.0
	_veil.lines = _text_lines(listed)
	_veil.queue_redraw()
	_icon.position = Vector2(8, roundf((H - ICON) * 0.5))
	var cx := size.x - CELL.x - 16.0 - PRICE_W
	_price.position = Vector2(cx, 0)
	_price.size = Vector2(PRICE_W - 44, H)
	_coin.position = Vector2(cx + PRICE_W - 36, roundf((H - 33) * 0.5))
	_cell.position = cell_rect().position + Vector2(8, 0)
	_cell.size = CELL - Vector2(16, 0)
	_home = (cell_rect().get_center() - _stamp.size * 0.5).round()
	_stamp.position = _home


## Prostokąty napisów wpisu (nazwa i linie opisu) dla zasłony.
func _text_lines(short: bool) -> Array[Rect2]:
	var out: Array[Rect2] = [Rect2(_name.position + Vector2(0, 2), Vector2(_text_width(_name.text, 24), 26))]
	var p := TextParagraph.new()
	p.width = _text_w
	p.add_string(_desc.text, _desc.get_theme_font(&"font"), _desc.get_theme_font_size(&"font_size"))
	var n := 1 if short else p.get_line_count()
	var step := _desc.get_combined_minimum_size().y / maxf(1.0, p.get_line_count())
	for i in n:
		out.append(Rect2(_desc.position + Vector2(0, step * i + 2.0), Vector2(p.get_line_width(i), step - 2.0)))
	return out


func veiled() -> bool:
	return state == &"locked"


## Pole pieczątki w układzie wiersza.
func cell_rect() -> Rect2:
	return Rect2(Vector2(size.x - CELL.x, roundf((H - CELL.y) * 0.5)), CELL)


## Dane wiersza: węzeł snapshotu, brakujące wymagania, brakująca kwota, powód blokady spoza drzewa (np. życie
## w toku), opcja kupionego perka, `seen` – czy kartka z wierszem jest otwarta.
func apply(n: Dictionary, need: Dictionary, missing: int, why: String, option: String, animate: bool,
		seen := true) -> void:
	var was := state
	state = StringName(str(n.get("state", "locked")))
	var own := state == &"carved"
	var off := state == &"locked"
	var many := off and int(need.get("count", 0)) > 1
	_name.text = StaffFileBits.title(n)
	_desc.text = StaffFileBits.effect(n)
	var notes: PackedStringArray = []
	if own and option != "":
		notes.append(option)
	if many:
		notes.append(str(need["text"]))
	if bool(n.get("waiting", false)) and not off:
		notes.append(tr("UI_NOT_YET_IN_GAME"))
	_note.text = "\n".join(notes)
	_note.visible = not notes.is_empty()
	_sync_veil(was, off, animate, seen)
	_price.text = str(int(n.get("paid", 0)) if own else int(n.get("price", 0)))
	_price.add_theme_color_override(&"font_color", PRICE_INK.get(state, Pal.VOID))
	_coin.modulate.a = 0.5 if own else 1.0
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


## Zasłona: utajniony wpis zakryty; po odblokowaniu odsłania się od razu albo przy pierwszym otwarciu kartki.
func _sync_veil(was: StringName, off: bool, animate: bool, seen: bool) -> void:
	for c: CanvasItem in [_icon, _name, _desc]:
		c.visible = not off
	if off:
		_fresh = false
		_veil.cover()
	elif was == &"locked" and animate and not Settings.reduce_motion:
		_fresh = not seen
		if seen:
			_veil.open(REVEAL_WAIT_S, REVEAL_S)
	elif not _fresh and not _veil.moving():
		_veil.clear()
	_show_under()


## Napisy pod zasłoną pojawiają się dopiero, gdy zaczyna schodzić.
func _show_under() -> void:
	for l: Label in [_name, _desc]:
		l.self_modulate.a = 0.0 if _veil.visible and _veil.gone <= 0.0 else 1.0
	_icon.self_modulate.a = _name.self_modulate.a


## Kartka się otworzyła – ściera zasłonę z wpisu odblokowanego w międzyczasie.
func play_fresh(delay: float) -> void:
	if _fresh:
		_fresh = false
		if Settings.reduce_motion:
			_veil.clear()
		else:
			_veil.open(delay, REVEAL_S)


## Nowy utajniony wpis dopisuje się na kartce.
func fade_in() -> void:
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_interval(REVEAL_WAIT_S + REVEAL_S)
	tw.tween_property(self, "modulate:a", 1.0, FADE_S)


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
	_tw.tween_callback(func() -> void:
		z_index = 5  # spadająca pieczątka nad sąsiednimi wierszami
		_stamp.scale = Vector2.ONE * SLAM_SCALE)
	_tw.tween_property(_stamp, "scale", Vector2.ONE, SLAM_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.parallel().tween_property(_stamp, "modulate:a", 1.0, SLAM_S * 0.6)
	_tw.tween_callback(func() -> void:
		_land()
		if report:
			stamped.emit())


func _land() -> void:
	z_index = 0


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
	if lit:
		draw_rect(Rect2(0, 0, size.x, H), Pal.BONE_SHADE)
		draw_rect(Rect2(-8, 0, 6, H), Pal.SCAB)
	if StaffFileVeil.style == StaffFileVeil.LADDER:  # wspólna szyna szczebli
		for x: float in [18.0, 58.0]:
			draw_rect(Rect2(x, -3, 4, H + 6), Pal.FLESH)
		draw_rect(Rect2(8, H - 6, 64, 6), Pal.SCAB if state == &"carved" else Pal.FLESH)
	var cell := cell_rect()
	match state:
		&"carved":
			pass
		&"locked":
			_dashes(cell.grow(-1), Pal.FLESH)
		&"poor":
			_dashes(cell.grow(-1), Pal.FLESH_DARK)
		_:
			_form_field(cell)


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
