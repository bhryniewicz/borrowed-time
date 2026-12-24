# ChoiceSheet – MAKIETA jednego druku wspólnego wyboru na cały ekran (ChoiceFullscreen; Grafik, 24.12.2026, nie wpięta).
# Rodzina druków UNDEVIL INC.: arkusz `choice_sheet_N` (art/v3/gen_choice_sheet.py – te same współrzędne), po lewej
# zdjęcie, obok nazwa i opis, niżej jedna lub dwie kolumny skutku z dużą liczbą / hasłem, na dole pole pieczątki.
# Oferta: {doc, name, desc, photo, cut?, pixel?, cols: [{label, big, text, bad?}]} – teksty z liczbami gotowe od
# rodzica, druk nic nie liczy. `photo` – id z manifestu, `cut` – kadr (ułamki), `pixel` – ikona ×3 na mgle.
# Wskazanie: ramka pola pieczątki, inne druki przygaszone – odcisk dopiero po kliknięciu.
# Wybór: klik w dowolne miejsce druku; jedyna animacja to stempel – jak PerkPickForm. „Ogranicz ruch” – odcisk od razu.
class_name ChoiceSheet
extends Control

signal chosen
signal hit

const SIZE := Vector2(600, 840)
const SHEETS: Array[StringName] = [&"choice_sheet_1", &"choice_sheet_2", &"choice_sheet_3"]
const PHOTO := Rect2(28, 72, 272, 282)
const FIELD := Rect2(170, 656, 260, 134)
const HEAD := Rect2(36, 31, 534, 24)
const TITLE := Rect2(316, 76, 254, 88)  # do dwóch wierszy
const TITLE_PX := 42
const TITLE_MIN_PX := 28
const DESC_GAP := 8.0  # opis zaraz pod tytułem, do kreski działu
const DESC_END := 362.0
const DESC_PX := 23
const DESC_MIN_PX := 18
const COL_Y := 382.0
const COL_H := 242.0
const COL_W := 246.0
const COL_X: Array[float] = [36.0, 320.0]
const COL_WIDE := 530.0  # jedna kolumna na całą szerokość
const COL_LINE := Rect2(300, 382, 2, 242)
const COL_LINE_A := 0.55
const LABEL_PX := 25
const LABEL_MIN_PX := 19
const BIG_Y := 34.0
const BIG_PX := 64
const BIG_MIN_PX := 36
const TEXT_Y := 112.0
const TEXT_PX := 25
const TEXT_MIN_PX := 19
const LOSE_TINT := 0.09
const FOG := &"choice_sheet_fog"
const ICON_K := 3.0  # piksel ikony na ekranie
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const MUTED := 0.3
const STAMP_PAD := 7.0
const STAMP_DEG := -5.0

var enabled := false:
	set(v):
		enabled = v
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if v else Control.CURSOR_ARROW
		_apply()
var _sheet: Control
var _field: Control
var _print: TextureRect
var _tool: TextureRect
var _lit := false
var _muted := false
var _stamped := false


## `no` – numer druku na ekranie (1…3).
func setup(offer: Dictionary, no: int) -> void:
	name = "Choice_%d" % no
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	var paper := UiAssets.texture(SHEETS[(no - 1) % SHEETS.size()], Vector2i(SIZE))
	var shadow := LevelPaper.art(paper, Rect2(SHADOW, SIZE))
	shadow.modulate = Color(Pal.VOID, SHADOW_A)
	add_child(shadow)
	_sheet = Control.new()
	_sheet.name = "Sheet"
	_sheet.size = SIZE
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sheet)
	_sheet.add_child(LevelPaper.rect(PHOTO, Pal.VOID))
	_fill_photo(offer)
	_sheet.add_child(LevelPaper.art(paper, Rect2(Vector2.ZERO, SIZE)))
	for h: Array in [[tr("UI_FORM_COMPANY"), HORIZONTAL_ALIGNMENT_LEFT],
			[str(offer.get("doc", "")), HORIZONTAL_ALIGNMENT_RIGHT]]:
		var l := LevelPaper.ink(h[0], 16, Pal.BONE, HEAD, h[1])
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_sheet.add_child(l)
	var y := TITLE.position.y + DESC_GAP
	y += _wrapped(str(offer.get("name", "")).to_upper(), TITLE, TITLE_PX, TITLE_MIN_PX, Pal.INK)
	_wrapped(str(offer.get("desc", "")), Rect2(TITLE.position.x, y, TITLE.size.x, DESC_END - y), DESC_PX, DESC_MIN_PX,
		Pal.SCAB_DEEP)
	var cols: Array = offer.get("cols", [])
	for i in mini(cols.size(), COL_X.size()):
		_column(COL_X[i], COL_WIDE if cols.size() == 1 else COL_W, cols[i])
	if cols.size() > 1:
		_sheet.add_child(LevelPaper.rect(COL_LINE, Color(Pal.SCAB, COL_LINE_A)))
	_fill_foot()


## Wskazanie: `lit` – ten druk, `muted` – inny (ten przygasa).
func point(lit: bool, muted: bool) -> void:
	if lit == _lit and muted == _muted:
		return
	if lit and not _lit and enabled:
		AudioHub.play("ui_hover")
	_lit = lit
	_muted = muted
	_apply()


func stamp() -> void:
	enabled = false
	if Settings.reduce_motion:
		_land()
		return
	var foot := (FIELD.get_center() - Vector2(_tool.size.x * 0.5, _tool.size.y - PerkPickForm.TOOL_FOOT)).round()
	_tool.position = foot - Vector2(0, PerkPickForm.TOOL_DROP)
	_tool.visible = true
	var tw := create_tween()
	tw.tween_property(_tool, "position:y", foot.y, PerkPickForm.FALL_S).set_trans(Tween.TRANS_QUAD) \
		.set_ease(Tween.EASE_IN)
	tw.tween_callback(_land)
	tw.tween_interval(PerkPickForm.HOLD_S)
	tw.tween_property(_tool, "position:y", foot.y - PerkPickForm.TOOL_DROP * 0.7, PerkPickForm.LIFT_S)
	tw.parallel().tween_property(_tool, "modulate:a", 0.0, PerkPickForm.LIFT_S).set_ease(Tween.EASE_IN)
	tw.tween_callback(_tool.hide)


func _land() -> void:
	_stamped = true
	AudioHub.play("stamp_hit")
	_apply()
	hit.emit()


# --- treść ---

func _fill_photo(offer: Dictionary) -> void:
	var id := StringName(str(offer.get("photo", "")))
	var tex := UiAssets.texture(id, Vector2i(PHOTO.size))
	if bool(offer.get("pixel", false)):
		_sheet.add_child(LevelPaper.art(UiAssets.texture(FOG, Vector2i(PHOTO.size)), PHOTO))
		var sz := tex.get_size() * ICON_K
		var r := Rect2((PHOTO.get_center() - sz * 0.5).round(), sz)
		for shade: bool in [true, false]:
			var ic := LevelPaper.art(tex, Rect2(r.position + (Vector2(5, 6) if shade else Vector2.ZERO), sz))
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ic.self_modulate = Pal.INK if shade else Color.WHITE
			_sheet.add_child(ic)
		return
	var cut := AtlasTexture.new()
	var part: Rect2 = offer.get("cut", Rect2(0, 0, 1, 1))
	cut.atlas = tex
	cut.region = Rect2(part.position * tex.get_size(), part.size * tex.get_size())
	var t := LevelPaper.art(cut, PHOTO)
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_sheet.add_child(t)


## Kolumna skutku: podpis, duże hasło i zdanie, czego dotyczy; `bad` – strata, na lekkim czerwonym tle.
func _column(x: float, w: float, c: Dictionary) -> void:
	var at := Vector2(x, COL_Y)
	var bad := bool(c.get("bad", false))
	var col := Pal.BLOOD if bad else Pal.INK
	var big := str(c.get("big", ""))
	if bad:
		_sheet.add_child(LevelPaper.rect(Rect2(at - Vector2(8, 4), Vector2(w + 16, COL_H + 2)),
			Color(Pal.BLOOD, LOSE_TINT)))
	_line(str(c.get("label", "")), Rect2(at, Vector2(w, 32)), LABEL_PX, LABEL_MIN_PX, col)
	if big != "":
		_line(big, Rect2(at + Vector2(0, BIG_Y), Vector2(w, TEXT_Y - BIG_Y)), BIG_PX, BIG_MIN_PX, col)
	var y := TEXT_Y if big != "" else BIG_Y + 8.0
	_wrapped(str(c.get("text", "")), Rect2(at + Vector2(0, y), Vector2(w, COL_H - y)), TEXT_PX, TEXT_MIN_PX,
		Pal.SCAB_DEEP)


func _line(s: String, r: Rect2, px: int, min_px: int, col: Color) -> void:
	while px > min_px and DocFont.BOLD.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > r.size.x:
		px -= 2
	var l := LevelPaper.ink(s, px, col, r)
	DocFont.apply(l, px, true)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sheet.add_child(l)


## Tekst zawijany, zmniejszany, aż zmieści się w `r`; zwraca wysokość pisma.
func _wrapped(s: String, r: Rect2, px: int, min_px: int, col: Color) -> float:
	var l := LevelPaper.body(s, col, r)
	var f := DocFont.apply(l, px)
	while px > min_px and not _fits(f, s, px, r.size):
		px -= 1
	l.add_theme_font_size_override(&"font_size", px)
	l.add_theme_constant_override(&"line_spacing", 0)
	l.size = r.size
	_sheet.add_child(l)
	return ceilf(f.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, r.size.x, px).y)


static func _fits(f: Font, s: String, px: int, box: Vector2) -> bool:
	for word in s.split(" "):
		if f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > box.x:
			return false
	return f.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, box.x, px).y <= box.y


func _fill_foot() -> void:
	_field = Control.new()
	_field.name = "Field"
	_field.position = FIELD.position
	_field.size = FIELD.size
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field.draw.connect(func() -> void: SurvivorForm.draw_field(_field))
	_sheet.add_child(_field)
	_print = LevelPaper.stamp(FIELD.grow(-STAMP_PAD), STAMP_DEG)
	_print.name = "Stamp"
	_sheet.add_child(_print)
	_tool = UiAssets.boxed(&"undevil_stamp_tool", PerkPickForm.TOOL)
	_tool.size = PerkPickForm.TOOL
	_tool.visible = false
	add_child(_tool)
	_apply()


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if enabled and mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		chosen.emit()


func _apply() -> void:
	if _field == null:
		return
	_field.visible = _lit and enabled
	_print.visible = _stamped
	_sheet.modulate = LevelPaper.shade(MUTED if _muted else 0.0)
