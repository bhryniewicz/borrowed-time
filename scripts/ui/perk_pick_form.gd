# PerkPickForm – jeden druk przydziału perka (ekran wyboru 1 z 3, zlecenie autora 22.12.2026). Papier, bordowy pasek,
# pismo i pole pieczątki jak na drukach poziomów (LevelOrderForm); papier `perk_pick_sheet_N` ma już wydarte zdjęcie
# (art/v3/gen_perk_pick.py – te same współrzędne), zaraz pod paskiem. Na zdjęciu ikona perka z własnego, dokładnego
# zestawu (`perk_pick_icon_<id>`, art/v3/gen_perk_pick_icons.py; brak – ikona z oferty), ×3, Nearest.
# Pod zdjęciem, w jednym miejscu, stan oferty (zależnie od `level`):
#   0  – „NOWY PERK”,
#   >0 – ulepszenie: odcisk „ULEPSZENIE · POZIOM 1 → 2”, a tuż pod opisem wiersz „było → będzie”.
# Oferta: {id, icon_id, name_key, desc_key albo desc, price?, level, next_level, was_text?, will_text?,
# delta_text?, doc? (własne oznaczenie na pasku, {n} – numer druku)}
# – teksty z liczbami gotowe od rodzica (TextFmt); druk niczego nie liczy.
# Wybór: klik w przerywane pole pieczątki (`field`, też fokus + Enter); przycisku nie ma (autor 22.12.2026).
# Ruch: wskazany druk unosi się (jak druki poziomów) i pokazuje blady ślad pieczęci, inne przygasają; wskazane pole
# zapala ramkę, a ślad się wzmacnia; `stamp()` – stempel spada na pole, w chwili uderzenia sygnał `hit`.
# „Ogranicz ruch” – odcisk od razu, bez uniesienia, stempla i wstrząsu.
class_name PerkPickForm
extends Control

signal chosen
signal hit

const SIZE := Vector2(540, 782)
const SHEETS: Array[StringName] = [&"perk_pick_sheet_1", &"perk_pick_sheet_2", &"perk_pick_sheet_3"]
const X := 36.0
const W := 474.0
const HEAD_Y := 23.0
const KIND := Rect2(36, 358, 474, 37)  # „NOWY PERK” albo odcisk ulepszenia
const KIND_PX := 25
const KIND_DEG := -1.2
const KIND_PAD := 14.0
const ICON_SET := "perk_pick_icon_"  # dokładniejszy zestaw ikon (assets/ui/perk_pick/icons)
const ICON_PX := 3.0  # piksel ikony na ekranie
const ICON_BOX := 240.0  # całe płótno ikony (80 px ×3)
const ICON_C := Vector2(273, 206)
const TITLE := Rect2(36, 409, 474, 54)
const TITLE_PX := 46
const TITLE_MIN_PX := 30
const DESC := Rect2(36, 462, 474, 126)  # opis i zaraz pod nim wiersz „było → będzie”
const DESC_PX := 23
const DESC_MIN_PX := 19
const DELTA_H := 46.0
const DELTA_GAP := 6.0
const DELTA_PX := 36
const NOTE_PX := 25
const CAPTION_PX := 20
const CAPTION_GAP := 11.0
const ARROW_GAP := 8.0
const ARROW_K := 0.95  # długość strzałki / rozmiar pisma
const KIND_ARROW_GAP := 12.0  # w odcisku ulepszenia luźniej
const KIND_ARROW_K := 1.1
const FIELD := Rect2(143, 614, 260, 124)  # przerywane pole na papierze (gen_perk_pick.py)
const FIELD_DASH := Vector2(12, 8)  # kreska, przerwa
const FIELD_W := 4.0
const FIELD_TINT := 0.1
const STAMP_PAD := 7.0
const STAMP_DEG := -5.0
const GHOST_A := 0.18
const GHOST_HOT_A := 0.45
const TOOL := Vector2(170, 234)
const TOOL_FOOT := 26.0
const TOOL_DROP := 230.0
const FALL_S := 0.15
const HOLD_S := 0.09
const LIFT_S := 0.2
const SHAKE: Array[Vector2] = [Vector2(3, 6), Vector2(-3, -3), Vector2(2, 3), Vector2(-1, -2), Vector2.ZERO]
const SHAKE_STEP_S := 0.034
const LIFT := 14.0
const SHADOW := Vector2(8, 10)
const SHADOW_UP := Vector2(14, 28)
const SHADOW_A := 0.6
const MUTED := 0.3
const MOVE_S := 0.14

var offer: Dictionary = {}
var field: Control  # pole pieczątki – jedyne miejsce wyboru
var enabled := true:
	set(v):
		enabled = v
		field.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if v else Control.CURSOR_ARROW
		field.focus_mode = Control.FOCUS_ALL if v else Control.FOCUS_NONE
		_mark_field()
var _no := 1
var _hot := false  # kursor nad polem
var _body: Control
var _sheet: Control
var _shadow: TextureRect
var _print: TextureRect  # odcisk w polu pieczątki
var _tool: TextureRect
var _lit := false
var _muted := false
var _stamped := false
var _tw: Tween


## `no` – numer druku na ekranie (1…3): papier i symbol druku.
func setup(p_offer: Dictionary, no: int) -> void:
	offer = p_offer
	_no = no
	name = "PerkPick_%d" % no
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body = _layer(self)
	var paper := UiAssets.texture(SHEETS[(no - 1) % SHEETS.size()], Vector2i(SIZE))
	_shadow = LevelPaper.art(paper, Rect2(SHADOW, SIZE))
	_shadow.modulate = Color(Pal.VOID, SHADOW_A)
	_body.add_child(_shadow)
	_sheet = _layer(_body)
	_sheet.add_child(LevelPaper.art(paper, Rect2(Vector2.ZERO, SIZE)))
	_fill_head()
	_fill_photo()
	_fill_text()
	_fill_foot()


func is_upgrade() -> bool:
	return int(offer.get("level", 0)) > 0


## Wskazanie: `lit` – ten druk, `muted` – inny (ten przygasa).
func point(lit: bool, muted: bool) -> void:
	if lit == _lit and muted == _muted:
		return
	if lit and not _lit:
		AudioHub.play("ui_hover")
	_lit = lit
	_muted = muted
	_apply()


## Pieczątka na wybranym druku: stempel spada, `hit` w chwili uderzenia, zostaje odcisk.
func stamp() -> void:
	enabled = false
	_print.visible = false
	if Settings.reduce_motion:
		_land()
		return
	var foot := (FIELD.get_center() - Vector2(TOOL.x * 0.5, TOOL.y - TOOL_FOOT)).round()
	_tool.position = foot - Vector2(0, TOOL_DROP)
	_tool.modulate.a = 0.0
	_tool.visible = true
	var tw := create_tween()
	tw.tween_property(_tool, "position:y", foot.y, FALL_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_tool, "modulate:a", 1.0, FALL_S * 0.4)
	tw.tween_callback(_land)
	tw.tween_interval(HOLD_S)
	tw.tween_property(_tool, "position:y", foot.y - TOOL_DROP * 0.7, LIFT_S)
	tw.parallel().tween_property(_tool, "modulate:a", 0.0, LIFT_S).set_ease(Tween.EASE_IN)
	tw.tween_callback(_tool.hide)


func _land() -> void:
	_stamped = true
	AudioHub.play("ui_lock")
	_apply()
	hit.emit()
	if Settings.reduce_motion:
		return
	var tw := create_tween()
	for d in SHAKE:
		tw.tween_property(_sheet, "position", d, SHAKE_STEP_S)


# --- treść druku ---

func _fill_head() -> void:
	for side: Array in [[tr("UI_FORM_COMPANY"), Pal.BONE, HORIZONTAL_ALIGNMENT_LEFT],
			[str(offer.get("doc", tr("UI_PERK_PICK_DOC_FMT"))).format({"n": _no}), Pal.BONE_SHADE, HORIZONTAL_ALIGNMENT_RIGHT]]:
		var l := LevelPaper.ink(side[0], 16, side[1], Rect2(X, HEAD_Y, W, 24), side[2])
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_sheet.add_child(l)
	if not is_upgrade():
		_put(tr("UI_PERK_PICK_NEW"), NOTE_PX, true, Pal.INK, KIND).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		return
	var mark := Control.new()
	mark.name = "Upgrade"
	mark.position = KIND.position
	mark.size = KIND.size
	mark.pivot_offset = KIND.size * 0.5
	mark.rotation_degrees = KIND_DEG
	mark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.draw.connect(_draw_upgrade.bind(mark))
	_sheet.add_child(mark)


## Odcisk „ULEPSZENIE  POZIOM 1 → 2” w podwójnej ramce.
func _draw_upgrade(ci: Control) -> void:
	var r := Rect2(Vector2.ZERO, ci.size)
	for line: Array in [[1.5, 3.0], [5.5, 1.0]]:  # wygładzone – ramka stoi lekko krzywo
		var q := r.grow(-float(line[0]))
		var a := q.position
		var b := q.end
		ci.draw_polyline(PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y), a, Vector2(a.x + 2.0, a.y)]),
			Pal.BLOOD, line[1], true)
	var f := DocFont.BOLD
	var y := roundf((r.size.y + f.get_ascent(KIND_PX) - f.get_descent(KIND_PX)) * 0.5) + 1.0
	ci.draw_string(f, Vector2(KIND_PAD, y), tr("UI_PERK_PICK_UPGRADE").to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1,
		KIND_PX, Pal.BLOOD)
	var was := tr("UI_PERK_PICK_LEVEL_FMT").format({"n": int(offer.get("level", 0))}).to_upper()
	var will := str(int(offer.get("next_level", 0)))
	var x := r.size.x - KIND_PAD - _text_w(was, KIND_PX) - _text_w(will, KIND_PX) - _arrow_w(KIND_PX)
	_draw_change(ci, Vector2(x, y), was, will, KIND_PX, Pal.BLOOD)


func _fill_photo() -> void:
	var own := StringName(str(offer.get("icon_id", "")))
	var fine := StringName(ICON_SET + str(offer.get("id", "")))
	var id := fine if UiAssets.has(fine) else own
	var face := Control.new()
	face.name = "Face"
	face.size = SIZE
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.texture_filter = UiAssets.texture_filter(id)
	face.draw.connect(_draw_icon.bind(face, id))
	_sheet.add_child(face)


func _draw_icon(ci: Control, id: StringName) -> void:
	var tex := UiAssets.texture(id, Vector2i.ONE * int(ICON_BOX))
	var src := Rect2(Vector2.ZERO, tex.get_size())  # zestaw druku ma równy kadr – bez przycinania
	if not String(id).begins_with(ICON_SET):
		src = PerkStrip.icon_src(id, tex)
	var sz := (src.size * minf(ICON_PX, ICON_BOX / maxf(src.size.x, src.size.y))).round()
	var at := (ICON_C - sz * 0.5).round()
	ci.draw_texture_rect_region(tex, Rect2(at + Vector2(5, 6), sz), src, Pal.INK)
	ci.draw_texture_rect_region(tex, Rect2(at, sz), src)


func _fill_text() -> void:
	var title := tr(str(offer.get("name_key", ""))).to_upper()
	var px := TITLE_PX
	while px > TITLE_MIN_PX and _text_w(title, px, false) > TITLE.size.x:
		px -= 2
	_put(title, px, false, Pal.INK, TITLE).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var change := is_upgrade() and str(offer.get("will_text", "")) != ""
	var room := DESC.size.y - (DELTA_H + DELTA_GAP if change else 0.0)
	var h := _fill_desc(room)
	if change:
		_fill_delta(DESC.position.y + h + DELTA_GAP)


## Opis (i cena Paktu pod nim) zmniejszany, aż zmieści się w `room` px; zwraca zajętą wysokość.
func _fill_desc(room: float) -> float:
	var t := str(offer.get("desc", tr(str(offer.get("desc_key", "")))))
	if str(offer.get("price", "")) != "":
		t += "\n" + str(offer["price"])
	var d := LevelPaper.body(t, Pal.SCAB_DEEP, DESC)
	var px := DESC_PX
	var f := DocFont.apply(d, px)
	var h := _wrapped_h(f, t, px)
	while px > DESC_MIN_PX and h > room:
		px -= 1
		h = _wrapped_h(f, t, px)
	d.add_theme_font_size_override(&"font_size", px)
	d.add_theme_constant_override(&"line_spacing", 0)
	_sheet.add_child(d)
	return ceilf(h)


static func _wrapped_h(f: Font, t: String, px: int) -> float:
	return f.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, W, px).y


## Wiersz „było → będzie” od wysokości `top`: stara wartość, strzałka, nowa wartość; obok, czego dotyczy.
func _fill_delta(top: float) -> void:
	var was := str(offer.get("was_text", ""))
	var will := str(offer.get("will_text", ""))
	var row := Control.new()
	row.name = "Delta"
	row.position = Vector2(X, top)
	row.size = Vector2(W, DELTA_H)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f := DocFont.BOLD
	var y := roundf((DELTA_H + f.get_ascent(DELTA_PX) - f.get_descent(DELTA_PX)) * 0.5) + 2.0
	row.draw.connect(func() -> void: _draw_change(row, Vector2(0, y), was, will, DELTA_PX, Pal.FLESH_DARK))
	_sheet.add_child(row)
	var used := _text_w(was, DELTA_PX) + _arrow_w(DELTA_PX) + _text_w(will, DELTA_PX) + CAPTION_GAP
	var c := LevelPaper.body(str(offer.get("delta_text", "")), Pal.SCAB_DEEP, Rect2(X + used, top, W - used, DELTA_H))
	DocFont.apply(c, CAPTION_PX)
	c.add_theme_constant_override(&"line_spacing", 0)
	c.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sheet.add_child(c)


## Rysuje `was → will` od punktu `at` (linia pisma), `was` kolorem `from`, reszta krwią. Strzałki nie ma w kroju
## maszyny – jest rysowana.
func _draw_change(ci: Control, at: Vector2, was: String, will: String, px: int, from: Color) -> void:
	var f := DocFont.BOLD
	ci.draw_string(f, at, was, HORIZONTAL_ALIGNMENT_LEFT, -1, px, from)
	var gap := _arrow_gap(px)
	var x := at.x + _text_w(was, px) + gap
	var w := _arrow_w(px) - gap * 2.0
	var y := at.y - roundf(px * 0.34)
	var head := roundf(px * 0.26)
	var th := roundf(px * 0.12)
	ci.draw_rect(Rect2(x, y - th * 0.5, w - head, th), Pal.BLOOD)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(x + w - head * 1.3, y - head), Vector2(x + w, y),
		Vector2(x + w - head * 1.3, y + head)]), Pal.BLOOD)
	ci.draw_string(f, Vector2(x + w + gap, at.y), will, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Pal.BLOOD)


static func _arrow_w(px: int) -> float:
	return roundf(px * (KIND_ARROW_K if px == KIND_PX else ARROW_K)) + _arrow_gap(px) * 2.0


static func _arrow_gap(px: int) -> float:
	return KIND_ARROW_GAP if px == KIND_PX else ARROW_GAP


static func _text_w(s: String, px: int, bold := true) -> float:
	var f: Font = DocFont.BOLD if bold else DocFont.REGULAR
	return ceilf(f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)


func _fill_foot() -> void:
	field = Control.new()
	field.name = "Field"
	field.position = FIELD.position
	field.size = FIELD.size
	field.focus_mode = Control.FOCUS_ALL
	field.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	field.draw.connect(_draw_field)
	field.mouse_entered.connect(_set_hot.bind(true))
	field.mouse_exited.connect(_set_hot.bind(false))
	field.focus_entered.connect(_mark_field)
	field.focus_exited.connect(_mark_field)
	field.gui_input.connect(_on_field_input)
	_sheet.add_child(field)
	_print = LevelPaper.stamp(FIELD.grow(-STAMP_PAD), STAMP_DEG)
	_print.name = "Stamp"
	_print.visible = false
	_sheet.add_child(_print)
	_tool = UiAssets.boxed(&"undevil_stamp_tool", TOOL)
	_tool.size = TOOL
	_tool.visible = false
	_sheet.add_child(_tool)


func _set_hot(on: bool) -> void:
	_hot = on
	if on and enabled:
		AudioHub.play("ui_hover")
	_mark_field()


func _field_lit() -> bool:
	return enabled and (_hot or field.has_focus())


func _mark_field() -> void:
	field.queue_redraw()
	_print.visible = _stamped or (enabled and (_lit or _field_lit()))
	_print.modulate.a = 1.0 if _stamped else (GHOST_HOT_A if _field_lit() else GHOST_A)


## Wskazane pole: grubsze kreski na tych samych miejscach co nadruk (gen_work_form.py: _dashes) i lekki tusz pod nimi.
func _draw_field() -> void:
	if not _field_lit():
		return
	var r := Rect2(Vector2.ZERO, FIELD.size)
	field.draw_rect(r, Color(Pal.BLOOD, FIELD_TINT))
	for horiz: bool in [true, false]:
		var length := r.size.x if horiz else r.size.y
		var n := roundi((length + FIELD_DASH.y) / (FIELD_DASH.x + FIELD_DASH.y))
		var step := (length - FIELD_DASH.x) / (n - 1)
		for i in n:
			var p := roundf(i * step)
			for q: float in [-1.0, (r.size.y if horiz else r.size.x) - FIELD_W + 2.0]:
				var at := Vector2(p, q) if horiz else Vector2(q, p)
				var dash := Vector2(FIELD_DASH.x, FIELD_W) if horiz else Vector2(FIELD_W, FIELD_DASH.x)
				field.draw_rect(Rect2(at, dash), Pal.BLOOD)


func _on_field_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	var hit_it := mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	if enabled and (hit_it or e.is_action_pressed(&"ui_accept")):
		field.accept_event()
		chosen.emit()


func _put(text: String, px: int, bold: bool, col: Color, r: Rect2) -> Label:
	var l := LevelPaper.ink(text, px, col, r)
	DocFont.apply(l, px, bold)
	_sheet.add_child(l)
	return l


func _layer(parent: Node) -> Control:
	var c := Control.new()
	c.size = SIZE
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


# --- stany ---

func _apply() -> void:
	var calm := Settings.reduce_motion
	var up := _lit and not calm
	_mark_field()
	if _tw != null:
		_tw.kill()
	var dim := LevelPaper.shade(MUTED if _muted else 0.0)
	if calm or not is_inside_tree():
		_sheet.modulate = dim
		return
	_tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tw.tween_property(_body, "position:y", -LIFT if up else 0.0, MOVE_S)
	_tw.tween_property(_shadow, "position", SHADOW_UP if up else SHADOW, MOVE_S)
	_tw.tween_property(_sheet, "modulate", dim, MOVE_S)
