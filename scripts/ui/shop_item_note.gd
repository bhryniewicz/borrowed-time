# ShopItemNote – druczek opisu towaru w sklepie: mały druk UNDEVIL INC. w stylu druków poziomów (22.12.2026; papier
# `shop_note_wide` / `shop_note_tall`, gen: art/v3/gen_shop_note.py). Na bordowym pasku firma i stały numer
# `KWIT S-<miejsce towaru w data/counter_items.json>` (reset sklepu S-00), pod nim nazwa krojem tytułu (z prawej powód
# blokady) i opis. Bez pieczątek, pól i ceny (cena stoi na kamieniu).
# Miejsce (`place`): `&"stone"` – szeroki druczek tuż pod najechanym kamieniem; `&"wall"` – wyższy, zawsze w tym
# samym miejscu na ścianie z lewej. Wejście: wysuwa się skokami spod kamienia; „Ogranicz ruch” – od razu.
class_name ShopItemNote
extends Control

const SHEETS := {&"stone": &"shop_note_wide", &"wall": &"shop_note_tall"}
const SIZES := {&"stone": Vector2(620, 204), &"wall": Vector2(430, 256)}
const WALL_AT := Vector2(40, 150)
## geometria pliku (gen_shop_note.py)
const ROW := 26.0
const HEAD := 98.0
const FOOT := 26.0
const PAD := Vector2(36, 30)  # tekst od lewej / prawej krawędzi pliku
const BAR := Vector2(23, 24)  # y, wysokość napisów na pasku
const NAME := Vector2(48, 60)  # y, wysokość wiersza nazwy (zapas nad literami – kreski Ś, Ń nie są ucinane)
const BAR_PX := 16
const NAME_PX := 36
const NAME_MIN_PX := 26
const WHY_PX := 22
const BODY_PX := 23
const WHY_GAP := 16.0
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const OPEN_S := 0.12
const STEP_PX := 6.0
const RESET_NO := 0

var place := &"stone"
var _sheet: Control
var _firm: Label
var _no: Label
var _name: Label
var _why: Label
var _desc: Label
var _tw: Tween


func _init(where := &"stone") -> void:
	name = "Note"
	place = where
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	size = SIZES[place] + SHADOW
	_sheet = Control.new()
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.size = SIZES[place]
	_sheet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_sheet.draw.connect(_draw_sheet)
	add_child(_sheet)
	var w := _sheet.size.x - PAD.x - PAD.y
	var bar := Rect2(PAD.x, BAR.x, w, BAR.y)
	_firm = _bar_label(bar, HORIZONTAL_ALIGNMENT_LEFT)
	_no = _bar_label(bar, HORIZONTAL_ALIGNMENT_RIGHT)
	_name = _label(NAME_PX, Pal.INK, Rect2(PAD.x, NAME.x, w, NAME.y))
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name.clip_text = true
	_why = _label(WHY_PX, Pal.BLOOD, Rect2(PAD.x, NAME.x, w, NAME.y), true)
	_why.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_desc = _label(BODY_PX, Pal.SCAB_DEEP, Rect2(PAD.x, HEAD, w, _sheet.size.y - HEAD - FOOT))
	_desc.name = "Desc"
	_desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var f := _desc.get_theme_font(&"font")
	_desc.add_theme_constant_override(&"line_spacing", int(ROW - f.get_height(BODY_PX)))
	visible = false


## Napis na bordowym pasku – jak na druku poziomu.
func _bar_label(r: Rect2, align: HorizontalAlignment) -> Label:
	var l := LevelPaper.ink("", BAR_PX, Pal.BONE, r, align)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sheet.add_child(l)
	return l


func _label(px: int, col: Color, r: Rect2, bold := false) -> Label:
	var l := Label.new()
	DocFont.apply(l, px, bold)
	l.add_theme_color_override(&"font_color", col)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = r.position
	l.size = r.size
	_sheet.add_child(l)
	return l


## Stały numer przedmiotu: miejsce w pliku danych (od 1); nieznany id (reset sklepu) – RESET_NO.
static func item_no(id: String) -> int:
	for i in DB.counter_items.size():
		if str((DB.counter_items[i] as Dictionary).get("id", "")) == id:
			return i + 1
	return RESET_NO


func fill(no: int, title: String, desc: String, why: String) -> void:
	_firm.text = tr("UI_FORM_COMPANY")
	_no.text = tr("UI_SHOP_ITEM_NO_FMT").format({"n": "%02d" % no})
	_name.text = title.to_upper()
	_why.text = why.to_upper()
	var ww := _why.get_theme_font(&"font").get_string_size(_why.text, HORIZONTAL_ALIGNMENT_LEFT, -1, WHY_PX).x
	_name.size.x = _why.size.x - (ww + WHY_GAP if why != "" else 0.0)
	_fit_name()
	_desc.text = desc


## Długa nazwa (albo obok powodu blokady) – mniejszym stopniem.
func _fit_name() -> void:
	var f := _name.get_theme_font(&"font")
	var px := NAME_PX
	while px > NAME_MIN_PX and f.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > _name.size.x:
		px -= 1
	_name.add_theme_font_size_override(&"font_size", px)


## Linijki opisu mieszczące się na druczku / zajęte (testy).
func rows() -> int:
	return int((_sheet.size.y - HEAD - FOOT) / ROW)


func used_rows() -> int:
	return _desc.get_line_count()


func title() -> String:
	return _name.text


func why() -> String:
	return _why.text


## Pokazuje druczek: pod kamieniem o prostokącie `stone` (w granicach pola `field_w`) albo w stałym miejscu.
func open(stone: Rect2, field_w: float, margin: float, quick: bool) -> void:
	var at := WALL_AT
	if place == &"stone":
		var x := stone.get_center().x - _sheet.size.x * 0.5
		at = Vector2(clampf(x, margin, field_w - margin - _sheet.size.x), stone.end.y)
	position = at.round()
	visible = true
	_kill()
	if quick:
		_slide(1.0)
		return
	_slide(0.0)
	_tw = create_tween()
	_tw.tween_method(_slide, 0.0, 1.0, OPEN_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func close() -> void:
	_kill()
	visible = false


func _kill() -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()


## Kartka wysunięta w części `k` – skokami jak z drukarki.
func _slide(k: float) -> void:
	_sheet.position.y = -roundf(size.y * (1.0 - k) / STEP_PX) * STEP_PX


func _draw_sheet() -> void:
	var tex := UiAssets.texture(SHEETS[place], Vector2i(_sheet.size))
	_sheet.draw_texture_rect(tex, Rect2(SHADOW, _sheet.size), false, Color(Pal.VOID, SHADOW_A))
	_sheet.draw_texture_rect(tex, Rect2(Vector2.ZERO, _sheet.size), false)
