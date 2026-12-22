# StaffFileRow – wiersz kartki w AKTACH PRACOWNIKA: ikona, nazwa + skutek + uwaga, cena, pole pieczątki. Wysokość
# stała (linijki są nadrukowane na papierze), kolumny stałe: ikona, cena i pole pieczątki na osi wiersza, nazwa
# zawsze na TITLE_Y, cena do prawej przy ikonie Udziałów. Pieczątka (`undevil_stamp`) ma własną kolumnę, nie zasłania
# nazwy ani ceny. Stan zawsze kształtem i słowem:
#   kupiony   – odcisk pieczątki, zapłacona cena,
#   dostępny  – drukowana ramka ze słowem działu (`HIRE`, `PROCURE`, `APPROVE`…),
#   za drogi  – cena `alarm`, przerywane pole `n SHORT`,
#   utajniony – zamiast wpisu rama BRAK UPRAWNIEŃ (StaffFileVeil); widać cenę i warunek `FIRST: …`.
# Klik (wciśnięcie LPM) = sygnał `picked`; kupuje ekran. Zmiana stanu na kupiony → uderzenie pieczątki, na
# niekupiony (reset) → odcisk znika; odsłonięcie wpisu z kartki, której nie widać, czeka na jej otwarcie
# (`play_fresh`): rama znika, a nazwa i opis wpisują się znak po znaku jak na maszynie (SummaryTypewriter).
# „Ogranicz ruch” – od razu stan końcowy.
class_name StaffFileRow
extends Control

signal hovered(id: String)
signal picked(id: String)
signal stamped

const ICON := 64.0
const ICON_X := 8.0
const TEXT_X := 96.0
const H := 115.0  # linijka kartki (118 px) bez kreski
const TITLE_Y := 17.0
# pismo maszynowe (px)
const NAME_PX := 31
const NOTE_PX := 21
const NEED_PX := 27  # lista wymagań pod ramą BRAK UPRAWNIEŃ – jeden wiersz, dłuższa mniejszym stopniem
const NEED_MIN_PX := 21
const PRICE_PX := 43
const ACT_PX := 28
const CELL_PX := 26
const CELL_MIN_PX := 16
const DESC_MIN_PX := 21
const TIGHT := 8.0  # luz pod najdłuższym wpisem
const SIT := 3.0  # litery kroju siedzą wysoko – napisy na osi wiersza o tyle niżej
const NOTE_Y := 79.0  # uwaga pod utajnionym opisem
const GAP := 24.0  # odstęp kolumn
const PAD_R := 8.0
const COIN := 33.0
const PRICE_W := 130.0
const CELL := Vector2(204, 88)
const STAMP_W := 186.0
const TILT_DEG := 3.0
const SLAM_S := 0.14  # ROBOCZE
const SLAM_SCALE := 2.4
const LIFT_S := 0.22
const REVEAL_WAIT_S := 0.45  # po uderzeniu pieczątki poprzednika
const REVEAL_S := 0.4  # rama znika
const TYPE_S := 0.9  # nazwa i opis wpisują się na maszynie
const FADE_S := 0.25
const PRICE_INK := {&"poor": Pal.ALARM, &"carved": Color(Pal.VOID, 0.62)}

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
var _type_tw: Tween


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
	_text_w = price_rect(width).position.x - GAP - TEXT_X
	_name = StaffFileBits.typed("", NAME_PX, Pal.INK, true)
	_desc = StaffFileBits.body("", Pal.INK, _text_w)
	_desc.add_theme_constant_override(&"line_spacing", -1)  # trzy wiersze opisu + uwaga mieszczą się w linijce
	_note = StaffFileBits.typed("", NOTE_PX, Pal.SCAB)
	StaffFileBits.wrap_to(_note, _text_w)
	for l: Label in [_name, _desc, _note]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if l != _note:
			add_child(l)
	_veil = StaffFileVeil.new(TEXT_X, _text_w)
	_veil.size = size
	add_child(_veil)
	add_child(_note)
	_price = StaffFileBits.typed("", PRICE_PX, Pal.INK, true)
	_price.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_price)
	_coin = UiAssets.boxed(&"icon_shares", Vector2(COIN, COIN))
	add_child(_coin)
	_cell = StaffFileBits.typed("", CELL_PX, Pal.VOID)
	_cell.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cell.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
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


## Rozstawia pola; wołać w drzewie, po `apply()`. Nazwa zawsze na TITLE_Y – wyżej
## tylko wpis, który inaczej nie zmieściłby się w linijce.
func fit() -> void:
	var px := StaffFileBits.BODY_PX
	_desc.add_theme_font_size_override(&"font_size", px)
	_note.add_theme_font_size_override(&"font_size", need_px(_note.text, _text_w) if veiled() else NOTE_PX)
	var h := text_height()
	while h > H - TIGHT and px > DESC_MIN_PX:  # najdłuższy opis z uwagą – ciaśniejsze pismo
		px -= 1
		_desc.add_theme_font_size_override(&"font_size", px)
		h = text_height()
	var y := TITLE_Y if veiled() else clampf(H - 2.0 - h, 0.0, TITLE_Y)
	for l: Label in [_name, _desc, _note]:
		l.size = Vector2(_text_w, 0)
		l.position = Vector2(TEXT_X, NOTE_Y if veiled() and l == _note else y)
		y += l.get_combined_minimum_size().y if l.visible or l != _note else 0.0
	_veil.noted = veiled() and _note.visible
	_veil.queue_redraw()
	_icon.position = Vector2(ICON_X, roundf((H - ICON) * 0.5))
	var pr := price_rect(size.x)
	_price.position = pr.position + Vector2(0, SIT + 1.0)
	_price.size = pr.size - Vector2(COIN + 8.0, 0)
	_coin.position = Vector2(pr.end.x - COIN, roundf((H - COIN) * 0.5))
	var cell := cell_rect(size.x)
	_cell.position = cell.position + Vector2(8, SIT)
	_cell.size = CELL - Vector2(16, 0)
	_home = (cell.get_center() - _stamp.size * 0.5).round()
	_stamp.position = _home


## Największy stopień, przy którym lista wymagań mieści się w jednym wierszu.
static func need_px(text: String, w: float) -> int:
	var px := NEED_PX
	while px > NEED_MIN_PX and StaffFileBits.body_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > w:
		px -= 1
	return px


func veiled() -> bool:
	return state == &"locked"


## Pole pieczątki i kolumna ceny (liczba + ikona) w wierszu o szerokości `w`.
static func cell_rect(w: float) -> Rect2:
	return Rect2(Vector2(w - PAD_R - CELL.x, roundf((H - CELL.y) * 0.5)), CELL)


static func price_rect(w: float) -> Rect2:
	return Rect2(cell_rect(w).position.x - GAP - PRICE_W, 0, PRICE_W, H)


## Dane wiersza: węzeł snapshotu, brakujące wymagania, brakująca kwota, powód blokady spoza drzewa (np. życie
## w toku), opcja kupionego perka, `seen` – czy kartka z wierszem jest otwarta.
func apply(n: Dictionary, need: Dictionary, missing: int, why: String, option: String, animate: bool,
		seen := true) -> void:
	var was := state
	state = StringName(str(n.get("state", "locked")))
	var own := state == &"carved"
	var off := state == &"locked"
	var many := off and int(need.get("count", 0)) > 1
	_name.text = StaffFileBits.title(n).to_upper()
	_desc.text = StaffFileBits.effect(n)
	var notes: PackedStringArray = []
	if own and option != "":
		notes.append(option)
	if many:
		notes.append(str(need["list"]))
	if bool(n.get("waiting", false)) and not off:
		notes.append(tr("UI_NOT_YET_IN_GAME"))
	_note.text = "\n".join(notes)
	_note.visible = not notes.is_empty()
	_sync_veil(was, off, animate, seen)
	_price.text = str(int(n.get("paid", 0)) if own else int(n.get("price", 0)))
	_price.add_theme_color_override(&"font_color", PRICE_INK.get(state, Pal.INK))
	_coin.modulate.a = 0.65 if own else 1.0
	_cell.visible = not own
	var act := state == &"open" and why == ""
	match state:
		&"open":
			_cell.text = _action if why == "" else tr("WHY_" + why.to_upper())
		&"poor":
			_cell.text = tr("UI_FILE_CELL_SHORT_FMT").format({"n": missing})
		&"locked":
			_cell.text = (tr("UI_FILE_CELL_MANY") if many else str(need.get("text", tr("WHY_LOCKED")))) \
				.replace(": ", ":\n")
	_fit_cell(act)
	_paint_cell()
	if own and was != &"carved":
		_slam(animate)
	elif not own and _stamp.visible:
		_lift(animate)
	queue_redraw()


## Napis pola: słowo działu duże i grube, reszta zwykła; maleje, aż wszystko się zmieści.
func _fit_cell(act: bool) -> void:
	var px := ACT_PX if act else CELL_PX
	var box := CELL - Vector2(16, 12)
	while px > CELL_MIN_PX and not cell_fits(_cell.text, px, act, box):
		px -= 1
	StaffFileBits.typeset(_cell, px, act)


static func cell_fits(text: String, px: int, bold: bool, box: Vector2) -> bool:
	var f: Font = DocFont.BOLD if bold else StaffFileBits.body_font()
	for word in text.replace("\n", " ").split(" ", false):
		if f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > box.x:
			return false
	return f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, box.x, px).y <= box.y


func _paint_cell() -> void:
	_cell.add_theme_color_override(&"font_color",
		Pal.SCAB if state == &"open" else Pal.SCAB_DARK)


## Zasłona: utajniony wpis zakryty; po odblokowaniu odsłania się od razu albo przy pierwszym otwarciu kartki.
func _sync_veil(was: StringName, off: bool, animate: bool, seen: bool) -> void:
	for c: CanvasItem in [_icon, _name, _desc]:
		c.visible = not off
	if off:
		_fresh = false
		_show_entry()
		_veil.cover()
	elif was == &"locked" and animate and not Settings.reduce_motion:
		_fresh = not seen
		_hide_entry()
		if seen:
			_reveal(REVEAL_WAIT_S)
	elif not _fresh and not typing():
		_veil.clear()
		_show_entry()


## Kartka się otworzyła – odsłania wpis odblokowany w międzyczasie.
func play_fresh(delay: float) -> void:
	if not _fresh:
		return
	_fresh = false
	if Settings.reduce_motion:
		_veil.clear()
		_show_entry()
	else:
		_reveal(delay)


## Trwa odsłanianie: rama znika albo wpis się pisze.
func typing() -> bool:
	return _type_tw != null and _type_tw.is_running()


func _hide_entry() -> void:
	for l: Label in [_name, _desc]:
		l.visible_characters = 0
	_icon.self_modulate.a = 0.0


func _show_entry() -> void:
	if _type_tw != null and _type_tw.is_valid():
		_type_tw.kill()
	for l: Label in [_name, _desc]:
		l.visible_characters = -1
	_icon.self_modulate.a = 1.0


## Rama znika po `delay` s, potem ikona i wpis znak po znaku.
func _reveal(delay: float) -> void:
	_veil.open(delay, REVEAL_S)
	var typer := SummaryTypewriter.new()
	var entry: Array[Label] = [_name, _desc]
	typer.add(entry, 0.0, TYPE_S)
	if _type_tw != null and _type_tw.is_valid():
		_type_tw.kill()
	_type_tw = create_tween()
	_type_tw.tween_interval(maxf(delay, 0.001) + REVEAL_S)
	_type_tw.tween_property(_icon, "self_modulate:a", 1.0, FADE_S * 0.5)
	_type_tw.tween_method(func(t: float) -> void:
		typer.apply(t)
		typer.click(t), 0.0, TYPE_S, TYPE_S)
	_type_tw.tween_callback(_show_entry)


## Nowy utajniony wpis dopisuje się na kartce.
func fade_in() -> void:
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_interval(REVEAL_WAIT_S + REVEAL_S + TYPE_S)
	tw.tween_property(self, "modulate:a", 1.0, FADE_S)


## Wejście na ekran: gotowy odcisk przybity po `delay` s, bez drgnięcia ekranu.
func stamp_in(delay: float) -> void:
	if state == &"carved":
		_slam(true, delay, false)


func set_lit(on: bool) -> void:
	if lit != on:
		lit = on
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
	if lit:  # papier pod palcem lekko ciemnieje, bez czerwieni
		draw_rect(Rect2(0, 0, size.x, H), Color(Pal.FLESH, 0.2))
		draw_rect(Rect2(0, 0, 4, H), Pal.FLESH_DARK)
	var cell := cell_rect(size.x)
	match state:
		&"carved":
			pass
		&"locked":
			_dashes(cell.grow(-1), Pal.FLESH_DARK)
		&"poor":
			_dashes(cell.grow(-1), Pal.FLESH_DARK)
		_:
			_form_field(cell)


## Pole do podstemplowania jak na druku: bordowa ramka z cienką linią w środku; najechane – ledwie podbarwione.
func _form_field(cell: Rect2) -> void:
	draw_rect(cell, Color(Pal.SCAB, 0.16) if lit else Color(Pal.BONE, 0.45))
	draw_rect(cell.grow(-1), Pal.SCAB, false, 2.0)
	draw_rect(cell.grow(-6), Pal.FLESH, false, 2.0)


func _dashes(r: Rect2, col: Color) -> void:
	var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for k in 4:
		draw_dashed_line(c[k], c[(k + 1) % 4], col, 2.0, 8.0)
