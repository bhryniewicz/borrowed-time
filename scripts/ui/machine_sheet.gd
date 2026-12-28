# MachineSheet – KARTA MASZYNY M-nn: druk stojącej Maszyny w panelu (autor 27.12.2026: „tylko widok wejścia, jeżeli ją
# otwieramy faktycznie zbudowaną”; budowanie jest w spisie). Arkusz `machine_sheet_<rodzina>`
# (art/v3/gen_machine_sheet.py – te same współrzędne), pismo DocFont. Od góry: pasek z numerem; małe zdjęcie (Maszyna
# z manifestu w taśmie `work`), obok nazwa, rodzaj i poziom; opis; do sześciu parametrów
# w dwóch kolumnach (TrapInfo – tylko te, które ma);
# w dolnej części gniazda kryształów (`sockets` – MachinePanelSockets), pod nimi STAN (`repair`: życie i pole NAPRAW,
# 29.12.2026), MIEJSCE (`move`: przeniesienie
# do innego gniazda), na samym dole ROZBIÓRKA (`dismantle`).
# Liczby tylko z definicji Maszyny, `DB.balance` (TextFmt) i wpisu snapshotu – nic nie liczy. `update()` podmienia same
# parametry, gniazda, miejsce i rozbiórkę, bez przebudowy druku. „Ogranicz ruch” – arkusz przenika
# zamiast jechać, bez taśmy.
class_name MachineSheet
extends Control

# układ arkusza – te same liczby co w gen_machine_sheet.py
const SIZE := Vector2(540, 1030)
const PHOTO := Rect2(28, 70, 196, 192)
const FLOOR_Y := 236.0  # stopy Maszyny na zdjęciu
const X := 36.0
const W := 474.0
const HEAD_Y := 31.0
const SIDE_X := 236.0  # kolumna obok zdjęcia
const SIDE_W := 274.0
const TITLE := Rect2(SIDE_X, 74, SIDE_W, 92)
const TITLE_PX := 40
const TITLE_MIN_PX := 24
const KIND_Y := 176.0  # rodzaj, niżej poziom
const KIND_H := 36.0
const KIND_PX := 25
const DESC := Rect2(36, 274, 474, 98)
const DESC_PX := 22
const DESC_MIN_PX := 16
const TABLE_Y := 386.0  # parametry między kreskami działów
const CELL_W := 225.0
const CELL_STEP := Vector2(249, 53)
const CAP_H := 22.0
const CAP_PX := 17
const VAL_PX := 24
const VAL_MIN_PX := 16
const SOCKETS_Y := 560.0
const REPAIR_ROW := preload("res://scripts/ui/machine_sheet_repair.gd")
const REPAIR_Y := 818.0
const DISMANTLE_Y := 922.0
const MOVE_ROW := preload("res://scripts/ui/nests/move_row.gd")
const MOVE_Y := 870.0
const ICON_CELL := Vector2(24, 28)
const ART_LIT := 1.4  # ciemne żelazo na ciemnym zdjęciu – odbitka jaśniejsza niż bryła w Piwnicy
const ART_K := 4.0 / 3.0  # siatka Maszyny ×3 → ×4
const ART_FOOT := Vector2(64, 126)  # podstawa bryły w płótnie (MachineView.V6_FOOT)
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const OUT_S := 0.16  # zmiana Maszyny: stara zjeżdża w dół…
const IN_AT_S := 0.1  # …a następna już wsuwa się z prawej
const IN_S := 0.22
const FADE_S := 0.2  # „Ogranicz ruch”
const SIDE_DX := 600.0  # poza prawą krawędź pola gry

var def: MachineDef
var sockets: MachinePanelSockets
var dismantle: MachineSheetDismantle
var move: MOVE_ROW
var repair: REPAIR_ROW
var _inst: Dictionary = {}  # wpis `machines` snapshotu
var _body: Control
var _sheet: Control
var _table: Control
var _table_sig := ""
var _tw: Tween


## `no` – numer karty, `inst` – stojąca sztuka (wpis snapshotu), `act`, `move_act` – jej akcje
## `dismantle`, `move_machine` i `repair_machine`.
func setup(p_def: MachineDef, no: int, inst: Dictionary, act: Dictionary = {}, move_act: Dictionary = {},
		repair_act: Dictionary = {}) -> void:
	def = p_def
	name = "MachineSheet"
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	_body = _layer(self, "Body")
	var paper := UiAssets.texture(StringName("machine_sheet_%s" % def.family), Vector2i(SIZE))
	var sh := LevelPaper.art(paper, Rect2(SHADOW, SIZE))
	sh.modulate = Color(Pal.VOID, SHADOW_A)
	_body.add_child(sh)
	_sheet = _layer(_body, "Sheet")
	_sheet.add_child(LevelPaper.art(paper, Rect2(Vector2.ZERO, SIZE)))
	_fill_head(no)
	_fill_photo()
	_fill_text()
	_table = _layer(_sheet, "Table")
	sockets = MachinePanelSockets.new()
	sockets.position = Vector2(X, SOCKETS_Y)
	_sheet.add_child(sockets)
	dismantle = MachineSheetDismantle.new()
	dismantle.position = Vector2(X, DISMANTLE_Y)
	_sheet.add_child(dismantle)
	move = MOVE_ROW.new()
	move.position = Vector2(X, MOVE_Y)
	_sheet.add_child(move)
	repair = REPAIR_ROW.new()
	repair.position = Vector2(X, REPAIR_Y)
	_sheet.add_child(repair)
	update(inst, act, move_act, repair_act)


## Nowy wpis tej samej sztuki: parametry, gniazda i rozbiórka, gdy coś się zmieniło.
func update(inst: Dictionary, act: Dictionary, move_act: Dictionary = {}, repair_act: Dictionary = {}) -> void:
	_inst = inst
	var sig := str(_cells())
	if sig != _table_sig:
		_table_sig = sig
		_fill_table()
	sockets.setup(int(inst.get("crystal_slots", def.crystal_slots)), inst.get("crystals", []), def.family)
	dismantle.setup(act, (inst.get("crystals", []) as Array).size())
	move.setup(move_act, 0)
	repair.setup(inst, repair_act)


## Karta zeszła pod następną: zostaje sam obraz.
func retire() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	sockets.retire()
	dismantle.retire()
	move.retire()
	repair.retire()


# --- treść ---------------------------------------------------------------------------------------------------------

static func _layer(parent: Node, id: String) -> Control:
	var c := Control.new()
	c.name = id
	c.size = SIZE
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


func _fill_head(no: int) -> void:
	for h: Array in [[tr("UI_FORM_COMPANY"), HORIZONTAL_ALIGNMENT_LEFT],
			[tr("UI_MSHEET_NO_FMT").format({"n": "%02d" % no}), HORIZONTAL_ALIGNMENT_RIGHT]]:
		var l := LevelPaper.ink(h[0], 16, Pal.BONE, Rect2(X, HEAD_Y, W, 24), h[1])
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_sheet.add_child(l)


## Maszyna na zdjęciu: taśma pracy (pokazuje, jak działa).
func _fill_photo() -> void:
	var at := Vector2(PHOTO.get_center().x, FLOOR_Y)
	var disc := LevelPaper.art(TabBackdrop.soft_disc(), Rect2(at - Vector2(80, 12), Vector2(160, 24)))
	disc.modulate = Color(Pal.VOID_DEEP, 0.85)
	_sheet.add_child(disc)
	var tex := UiAssets.texture(def.art_id, Vector2i(128, 128))
	var art := LevelPaper.art(tex, UiAssets.canvas_rect(def.art_id, at, ART_FOOT, ART_K))
	art.name = "Machine"
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.modulate = Color(ART_LIT, ART_LIT, ART_LIT)
	_sheet.add_child(art)
	var anim := UiAnim.new(art)
	_sheet.add_child(anim)
	anim.play(def.art_id, &"work")


func _fill_text() -> void:
	var title := tr(def.name_key).to_upper()
	var t := LevelPaper.ink("", TITLE_PX, Pal.INK, TITLE)
	t.name = "Title"
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.uppercase = false
	t.text = title  # dopiero po włączeniu zawijania – inaczej etykieta rośnie do całej nazwy
	fit(t, title, TITLE_PX, TITLE_MIN_PX, false)
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sheet.add_child(t)
	var row := Control.new()
	row.name = "Kind"
	row.position = Vector2(SIDE_X, KIND_Y)
	row.size = Vector2(SIDE_W, KIND_H * 2.0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	row.draw.connect(_draw_kind.bind(row))
	_sheet.add_child(row)
	var text := TextFmt.desc(def.desc_key, def.desc_args, def)
	var l := LevelPaper.body(text, Pal.SCAB_DEEP, DESC)
	l.name = "Desc"
	fit(l, text, DESC_PX, DESC_MIN_PX, false)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sheet.add_child(l)


## Rodzina, pod spodem poziom Maszyny (rola jest w parametrach).
func _draw_kind(ci: Control) -> void:
	var f := DocFont.BOLD
	var y := roundf((KIND_H + f.get_ascent(KIND_PX) - f.get_descent(KIND_PX)) * 0.5)
	ci.draw_string(f, Vector2(0, y), tr("UI_FAMILY_%s" % String(def.family).to_upper()), HORIZONTAL_ALIGNMENT_LEFT, -1,
		KIND_PX, Pal.BLOOD)
	ci.draw_string(f, Vector2(0, y + KIND_H), tr("UI_SCHEM_TIER_FMT").format({"t": tr("UI_TIER_%d" % def.tier)}),
		HORIZONTAL_ALIGNMENT_LEFT, -1, KIND_PX, Pal.SCAB_DEEP)


# --- parametry -----------------------------------------------------------------------------------------------------

## Pola [podpis, wartość, ikony przed wartością], po dwa w wierszu.
func _cells() -> Array:
	return TrapInfo.rows(def, _inst, false)  # życie ma własną pozycję STAN


func _fill_table() -> void:
	UiBits.clear(_table)
	var cells := _cells()
	for i in cells.size():
		@warning_ignore("integer_division")
		var at := Vector2(X + CELL_STEP.x * (i % 2), TABLE_Y + CELL_STEP.y * (i / 2))
		_put(str(cells[i][0]), CAP_PX, false, Pal.SCAB_DEEP, Rect2(at, Vector2(CELL_W, CAP_H)))
		var x := 0.0
		for id: StringName in cells[i][2]:
			var ic := UiAssets.boxed(id, ICON_CELL)
			ic.position = at + Vector2(x, CAP_H - 1.0)
			_table.add_child(ic)
			x += ICON_CELL.x + 6.0
		var val := str(cells[i][1])
		var px := VAL_PX
		while px > VAL_MIN_PX and _text_w(val, px) > CELL_W - x:
			px -= 1
		var v := _put(val, px, true, Pal.INK, Rect2(at + Vector2(x, CAP_H - 2.0), Vector2(CELL_W - x, 30)))
		v.name = "Value_%d" % i


func _put(s: String, px: int, bold: bool, col: Color, r: Rect2) -> Label:
	var l := LevelPaper.ink(s, px, col, r)
	DocFont.apply(l, px, bold)
	l.uppercase = false
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_table.add_child(l)
	return l


static func _fit_rect(tex: Texture2D, r: Rect2) -> Rect2:
	var ts := tex.get_size()
	var sz := ts * minf(r.size.x / ts.x, r.size.y / ts.y)
	return Rect2(r.position + (r.size - sz) * 0.5, sz)


static func _text_w(s: String, px: int, bold := true) -> float:
	var f: Font = DocFont.BOLD if bold else DocFont.REGULAR
	return ceilf(f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)


## Tekst zawijany: największy stopień od `px` w dół, przy którym całość i każde słowo mieszczą się w polu etykiety.
static func fit(l: Label, s: String, px: int, min_px: int, bold: bool) -> void:
	var box := l.size
	var f := DocFont.apply(l, px, bold)
	while px > min_px:
		var ok := f.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, box.x, px).y <= box.y
		for word in s.split(" "):
			ok = ok and _text_w(word, px, bold) <= box.x
		if ok:
			break
		px -= 1
	l.add_theme_font_size_override(&"font_size", px)
	l.add_theme_constant_override(&"line_spacing", 0)
	l.size = box


# --- ruch ----------------------------------------------------------------------------------------------------------

## Karta wsuwa się z prawej krawędzi: wejście do karty i zmiana Maszyny (`delay` – gdy stara zjeżdża).
func enter_side(delay := 0.0) -> void:
	_tw = create_tween()
	if Settings.reduce_motion:
		_body.modulate.a = 0.0
		_tw.tween_property(_body, "modulate:a", 1.0, FADE_S)
		return
	_body.position.x = SIDE_DX
	_tw.tween_property(_body, "position:x", 0.0, IN_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT) \
		.set_delay(delay)


## Druk poprzedniej Maszyny zjeżdża pod dolną krawędź i znika („Ogranicz ruch” – przykrywa go nowy).
func swap_out() -> void:
	retire()
	if _tw != null:
		_tw.kill()
	_tw = create_tween()
	if Settings.reduce_motion:
		_tw.tween_interval(FADE_S)  # leży pod nową, aż ta się pokaże
	else:
		_tw.tween_property(_body, "position:y", SIZE.y + SHADOW.y * 4.0, OUT_S).set_trans(Tween.TRANS_QUAD) \
			.set_ease(Tween.EASE_IN)
	_tw.tween_callback(queue_free)


## Zamknięcie panelu: karta wysuwa się w prawo.
func leave_side(s: float) -> void:
	retire()
	if _tw != null:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(_body, "position:x", SIDE_DX, s).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
