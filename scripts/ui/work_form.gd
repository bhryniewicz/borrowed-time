# WorkForm – druk firmy UNDEVIL INC. (papirus „wersja C”, decyzja autora 21.12.2026): kartka z bloczka zleceń ze
# spinaczem, paskiem nagłówka, linijkami co 28 px i postrzępioną perforacją. Papier = ilustracja (filtr liniowy, id
# `form_<kind>_page` + `form_<kind>_foot`, gen: art/v3/gen_work_form.py): strona jest ucinana na linijce `rows`,
# pod nią stopka (szew chowa się pod nadrukowaną kreską). Teksty = UI pikselowe (tokeny Pal).
# Rodzaje: `choice` 400 px (pole opłaty, podpis, miejsce na pieczątkę), `list` 344 px (sama lista).
# Treść dokładają klasy pochodne / rodzic do `body()` w prostokąt x TEXT_X … text_right(), wiersze `row_y(i)`.
class_name WorkForm
extends Control

const ROW := 28.0
const HEAD_H := 118.0
const SEAM := 6.0
const MAX_ROWS := 20
const TEXT_X := 60.0
const TEXT_PAD_R := 30.0
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.55

var kind := &"choice"
var rows := 8:
	set(v):
		rows = clampi(v, 1, MAX_ROWS)
		_resize()
var _page: Texture2D
var _foot: Texture2D
var _sheet: Control  # papier z treścią (przesuwany przy wysuwaniu)
var _paper: Control
var _title: Label


func _init(form_kind := &"choice") -> void:
	kind = form_kind
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page = UiAssets.texture(StringName("form_%s_page" % kind), Vector2i(400, 684))
	_foot = UiAssets.texture(StringName("form_%s_foot" % kind), Vector2i(400, 130))
	_sheet = Control.new()
	_sheet.name = "Sheet"
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sheet)
	_paper = Control.new()
	_paper.name = "Paper"
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_paper.draw.connect(_draw_paper)
	_sheet.add_child(_paper)
	_resize()


## Nagłówek druku: symbol formularza, wiersz „kogo dotyczy” / numer, tytuł.
func set_head(form_no: String, subject: String, number: String, title: String) -> void:
	text(tr("UI_FORM_COMPANY"), &"LabelLabel", Pal.BONE, Rect2(TEXT_X, 23, text_w(), 24))
	_right(text(form_no, &"LabelLabel", Pal.BONE_SHADE, Rect2(TEXT_X, 23, text_w(), 24)))
	text(subject, &"LabelLabel", Pal.FLESH_DARK, Rect2(TEXT_X, 52, text_w(), 22))
	_right(text(number, &"LabelLabel", Pal.FLESH_DARK, Rect2(TEXT_X, 52, text_w(), 22)))
	_title = text(title, &"LabelTitle", Pal.VOID, Rect2(TEXT_X, 74, text_w(), 30))


func body() -> Control:
	return _sheet


func text_w() -> float:
	return size.x - TEXT_X - TEXT_PAD_R


func row_y(i: int) -> float:
	return HEAD_H + ROW * float(i)


## Górna krawędź stopki (kreska pod ostatnią linijką).
func foot_y() -> float:
	return row_y(rows)


## Etykieta tuszem na druku (WIELKIE LITERY poza `LabelBody`), wyśrodkowana w pionie w `r`.
func text(s: String, variation: StringName, col: Color, r: Rect2) -> Label:
	var l := UiBits.label(s, variation, col)
	l.uppercase = variation != &"LabelBody"
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.position = r.position
	l.size = r.size
	_sheet.add_child(l)
	return l


static func _right(l: Label) -> void:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _resize() -> void:
	if _paper == null:
		return
	size = Vector2(_page.get_width(), foot_y() + SEAM + _foot.get_height())
	custom_minimum_size = size
	_sheet.size = size
	_paper.size = size
	_paper.queue_redraw()


func _draw_paper() -> void:
	_draw_sheet(SHADOW, Color(Pal.INK, SHADOW_A))
	_draw_sheet(Vector2.ZERO, Color.WHITE)


func _draw_sheet(at: Vector2, tint: Color) -> void:
	var w := float(_page.get_width())
	var h := foot_y() + SEAM
	_paper.draw_texture_rect_region(_page, Rect2(at, Vector2(w, h)), Rect2(0, 0, w, h), tint)
	_paper.draw_texture_rect(_foot, Rect2(at + Vector2(0, h), Vector2(_foot.get_size())), false, tint)
