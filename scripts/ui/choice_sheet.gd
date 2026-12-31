# ChoiceSheet – JEDEN druk wspólnego wyboru na cały ekran (ChoiceFullscreen; autor 24.12.2026): perk, los Ocalonego
# i kara mają ten sam układ, różni je tylko treść. Arkusz `choice_sheet_N` (art/v3/gen_choice_sheet.py – te same
# współrzędne): bordowy pasek, wydarte zdjęcie, nazwa, opis, kreska, pole pieczątki.
# Oferta (ChoiceOffers): {doc, name, desc, photo, cut?, pixel?, enabled?, stamp?, kind?, level?, next_level?,
# was_text?, will_text?, delta_text?, change?, gain?} – teksty z liczbami gotowe, druk nic nie liczy.
# `photo` – id z manifestu, `cut` – kadr (ułamki), `pixel` – ikona na mgle; `pixel_fit` – ikona dowolnej wielkości na mgle,
# w całości i w skali całkowitej, z małym znakiem `badge` w rogu (kary DecreeDef); `layers` – zdjęcie złożone z warstw [tekstura, Rect2
# w px obrazka szerokości `layers_w`], przycięte do otworu od góry (drzwi „Co dalej?”);
# `kind` – dopisek pod nazwą („NOWY PERK”); `gain` – duża kwota pod nazwą („+75”); `level` > 0 –
# ulepszenie: odcisk poziomu i opis z obiema liczbami (`change` – ChoiceChange.changed) albo duże
# „było → będzie”; `stamp` – czyj odcisk zostaje po wyborze (domyślnie znak firmy).
# Wskazanie: ramka pola pieczątki, inne druki przygaszone – odcisk dopiero po kliknięciu. Niedostępny: przygaszony,
# w polu sam odcisk skreślenia, bez powodu (autor 24.12.2026).
# Wybór: klik w dowolne miejsce druku; jedyna animacja to stempel – spada, w chwili uderzenia `hit`, druk ani drgnie.
# „Ogranicz ruch” – odcisk od razu.
class_name ChoiceSheet
extends Control

signal chosen
signal hit

const SIZE := Vector2(436, 796)
const SHEETS: Array[StringName] = [&"choice_sheet_1", &"choice_sheet_2", &"choice_sheet_3"]
const PHOTO := Rect2(28, 72, 386, 314)
const PIC := Rect2(32, 75, 378, 307)  # zdjęcie pod papierem: tyle, ile widać w wydartym otworze
const X := 36.0
const W := 370.0
const HEAD := Rect2(X, 31, W, 24)
const TITLE := Rect2(X, 396, W, 58)
const TITLE_PX := 50
const TITLE_MIN_PX := 26
const KIND_H := 32.0
const KIND_GAP := 9.0
const KIND_PX := 22
const DESC := Rect2(X, 456, W, 150)  # do kreski stopki; dopisek zabiera z góry KIND_H + KIND_GAP
const DESC_PX := 23
const DESC_MIN_PX := 18
const DESC_LEAD := 2
const FIELD := Rect2(91, 626, 260, 124)
const FOG := &"choice_sheet_fog"
const ICON_K := 3.0  # piksel ikony na ekranie
const FIT_BOX := Vector2(330, 256)  # pole ikony `pixel_fit` w zdjęciu
const FIT_K_MAX := 5
const BADGE_BOX := Vector2(112, 104)
const BADGE_PAD := Vector2(24, 20)  # od brzegu otworu – znak nie wchodzi pod wydarty papier
const BADGE_DX := -34.0  # ikona odsuwa się od znaku
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const MUTED := 0.3
const OFF := 0.3
const PHOTO_OFF := 0.55  # zdjęcie na niedostępnym druku dodatkowo przygaszone
const STAMP := &"undevil_stamp"
const STAMP_DENIED := &"stamp_denied"
const STAMP_PAD := 7.0
const STAMP_DEG := -5.0
const TOOL := Vector2(170, 234)
const TOOL_FOOT := 26.0
const TOOL_DROP := 230.0
const FALL_S := 0.15
const HOLD_S := 0.09
const LIFT_S := 0.2

var opt: Dictionary = {}
var enabled := false:
	set(v):
		enabled = v
		_apply()
var _sheet: Control
var _field: Control
var _print: TextureRect
var _tool: TextureRect
var _lit := false
var _muted := false
var _stamped := false
var _t := -1.0  # czas stempla; < 0 – nie stempluje

static var _used_rects := {}  # id ikony → Rect2 treści pliku


## `no` – numer druku na ekranie (1…4).
func setup(offer: Dictionary, no: int) -> void:
	opt = offer
	name = "Choice_%d" % no
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if available() else Control.CURSOR_FORBIDDEN
	var paper := UiAssets.texture(SHEETS[(no - 1) % SHEETS.size()], Vector2i(SIZE))
	var shadow := LevelPaper.art(paper, Rect2(SHADOW, SIZE))
	shadow.modulate = Color(Pal.VOID, SHADOW_A)
	add_child(shadow)
	_sheet = _layer(Rect2(Vector2.ZERO, SIZE), "Sheet")
	add_child(_sheet)
	_sheet.add_child(LevelPaper.rect(PHOTO, Pal.VOID))
	var photo := _layer(Rect2(Vector2.ZERO, SIZE), "Photo")
	photo.modulate = LevelPaper.shade(0.0 if available() else PHOTO_OFF)
	_sheet.add_child(photo)
	_fill_photo(photo)
	_sheet.add_child(LevelPaper.art(paper, Rect2(Vector2.ZERO, SIZE)))
	for h: Array in [[tr("UI_FORM_COMPANY"), HORIZONTAL_ALIGNMENT_LEFT],
			[str(opt.get("doc", "")).format({"n": no}), HORIZONTAL_ALIGNMENT_RIGHT]]:
		var l := LevelPaper.ink(h[0], 16, Pal.BONE, HEAD, h[1])
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_sheet.add_child(l)
	_fill_text()
	_fill_foot()


func available() -> bool:
	return bool(opt.get("enabled", true))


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
	_t = 0.0
	_place_tool()


func _land() -> void:
	_stamped = true
	AudioHub.play("stamp_hit")
	_apply()
	hit.emit()


func _process(delta: float) -> void:
	if _t < 0.0:
		return
	_t += delta
	if not _stamped and _t >= FALL_S:
		_land()
	if _t >= FALL_S + HOLD_S + LIFT_S:
		_t = -1.0
	_place_tool()


## Stempel: spada na pole pieczątki (przyspieszając), stoi HOLD_S, odskakuje w górę i znika.
func _place_tool() -> void:
	_tool.visible = _t >= 0.0
	var dy := 0.0
	var a := 1.0
	if _t < FALL_S:
		dy = -TOOL_DROP * (1.0 - pow(maxf(_t, 0.0) / FALL_S, 2.0))
		a = clampf(_t / (FALL_S * 0.4), 0.0, 1.0)
	elif _t > FALL_S + HOLD_S:
		var g := (_t - FALL_S - HOLD_S) / LIFT_S
		dy = -TOOL_DROP * 0.7 * g
		a = 1.0 - g * g
	_tool.position = (FIELD.get_center() - Vector2(TOOL.x * 0.5, TOOL.y - TOOL_FOOT) + Vector2(0, dy)).round()
	_tool.modulate.a = a


# --- treść ---

func _fill_photo(to: Control) -> void:
	if opt.has("layers"):
		_fill_layers(to)
		return
	var id := StringName(str(opt.get("photo", "")))
	if bool(opt.get("pixel_fit", false)):
		to.add_child(LevelPaper.art(UiAssets.texture(FOG, Vector2i(PHOTO.size)), PHOTO))
		var badge := StringName(str(opt.get("badge", "")))
		_fit_icon(to, id, PIC.get_center() + Vector2(0.0 if badge == &"" else BADGE_DX, 0), FIT_BOX)
		if badge != &"":
			_fit_icon(to, badge, PIC.end - BADGE_PAD - BADGE_BOX * 0.5, BADGE_BOX)
		return
	var tex := UiAssets.texture(id, Vector2i(PIC.size))
	if bool(opt.get("pixel", false)):
		to.add_child(LevelPaper.art(UiAssets.texture(FOG, Vector2i(PHOTO.size)), PHOTO))
		var sz := tex.get_size() * ICON_K
		var at := (PIC.get_center() - sz * 0.5).round()
		for shade: bool in [true, false]:
			var ic := LevelPaper.art(tex, Rect2(at + (Vector2(5, 6) if shade else Vector2.ZERO), sz))
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ic.self_modulate = Pal.INK if shade else Color.WHITE
			to.add_child(ic)
		return
	var cut := AtlasTexture.new()
	var part: Rect2 = opt.get("cut", Rect2(0, 0, 1, 1))
	cut.atlas = tex
	cut.region = Rect2(part.position * tex.get_size(), part.size * tex.get_size())
	var t := LevelPaper.art(cut, PIC)
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	to.add_child(t)


## Warstwy od spodu, w skali szerokości otworu; co wystaje, tego nie widać.
func _fill_layers(to: Control) -> void:
	var box := _layer(PIC, "Layers")
	box.clip_contents = true
	to.add_child(box)
	var k := PIC.size.x / float(opt["layers_w"])
	for l: Array in opt["layers"]:
		var r: Rect2 = l[1]
		box.add_child(LevelPaper.art(l[0], Rect2(r.position * k, r.size * k)))


## Pole treści pliku (bez przezroczystych marginesów), zapamiętane po id.
static func _used(id: StringName, tex: Texture2D) -> Rect2:
	if not _used_rects.has(id):
		var img := tex.get_image()
		if img.is_compressed():
			img.decompress()
		var u := img.get_used_rect()
		_used_rects[id] = Rect2(u) if u.has_area() else Rect2(Vector2.ZERO, tex.get_size())
	return _used_rects[id]


## Ikona w największej skali całkowitej mieszczącej się w `box`, wyśrodkowana treścią pliku na `at`, z twardym cieniem.
## Za duża do małego kadru – jej osobny mały rysunek (`small` w manifeście).
static func _fit_icon(to: Control, id: StringName, at: Vector2, box: Vector2) -> void:
	var tex := UiAssets.texture(id, Vector2i(48, 48))
	var src := _used(id, tex)
	var small := StringName(str(UiAssets.entry(id).get("small", "")))
	if small != &"" and (src.size.x > box.x or src.size.y > box.y):
		_fit_icon(to, small, at, box)
		return
	var k := clampi(floori(minf(box.x / src.size.x, box.y / src.size.y)), 1, FIT_K_MAX)
	var cut := AtlasTexture.new()
	cut.atlas = tex
	cut.region = src
	var sz := src.size * k
	for shade: bool in [true, false]:
		var ic := LevelPaper.art(cut, Rect2((at - sz * 0.5).round() + (Vector2(5, 6) if shade else Vector2.ZERO), sz))
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.self_modulate = Pal.INK if shade else Color.WHITE
		to.add_child(ic)


func _fill_text() -> void:
	_one_line(str(opt.get("name", "")).to_upper(), TITLE, TITLE_PX, TITLE_MIN_PX, false, Pal.INK)
	var box := DESC.grow_side(SIDE_TOP, -(KIND_H + KIND_GAP))
	var level := int(opt.get("level", 0))
	var row := Rect2(DESC.position, Vector2(W, KIND_H))
	if level > 0:
		_sheet.add_child(ChoiceChange.mark(row, level, int(opt.get("next_level", level + 1))))
	elif str(opt.get("gain", "")) != "":
		var g := Rect2(DESC.position, Vector2(W, ChoiceChange.DELTA_H))
		_one_line(str(opt["gain"]), g, ChoiceChange.DELTA_PX, ChoiceChange.DELTA_MIN_PX, true, Pal.BLOOD)
		box = DESC.grow_side(SIDE_TOP, -g.size.y)
	elif str(opt.get("kind", "")) != "":
		_one_line(str(opt["kind"]), row, KIND_PX, KIND_PX, true, Pal.INK)
	else:
		box = DESC
	if level > 0 and str(opt.get("will_text", "")) != "":
		var d := ChoiceChange.delta(box, str(opt.get("was_text", "")), str(opt["will_text"]))
		_sheet.add_child(d)
		box = box.grow_side(SIDE_TOP, -d.size.y)
		_wrapped(str(opt.get("delta_text", "")), box)
		return
	if level > 0 and opt.has("change"):
		_sheet.add_child(ChoiceChange.text(str(opt["change"]), box, DESC_PX, DESC_MIN_PX))
		return
	_wrapped(str(opt.get("desc", "")), box)


## Jeden wiersz, zmniejszany, aż zmieści się w szerokości `r`.
func _one_line(s: String, r: Rect2, px: int, min_px: int, bold: bool, col: Color) -> void:
	while px > min_px and ChoiceChange.text_w(s, px, bold) > r.size.x:
		px -= 2
	var l := LevelPaper.ink(s, px, col, r)
	DocFont.apply(l, px, bold)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sheet.add_child(l)


## Tekst zawijany, zmniejszany, aż zmieści się w `r`.
func _wrapped(s: String, r: Rect2) -> void:
	var l := LevelPaper.body(s, Pal.SCAB_DEEP, r)
	l.name = "Desc"
	var px := DESC_PX
	var f := DocFont.apply(l, px)
	while px > DESC_MIN_PX and not fits(f, s, px, r.size):
		px -= 1
	l.add_theme_font_size_override(&"font_size", px)
	l.add_theme_constant_override(&"line_spacing", DESC_LEAD)
	l.size = r.size
	_sheet.add_child(l)


## Czy tekst (i każde jego słowo) mieści się w polu pismem `px`.
static func fits(f: Font, s: String, px: int, box: Vector2) -> bool:
	for word in s.split(" "):
		if f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > box.x:
			return false
	var h := f.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, box.x, px).y
	return h + DESC_LEAD * (roundf(h / f.get_height(px)) - 1.0) <= box.y


func _fill_foot() -> void:
	_field = _layer(FIELD, "Field")
	_field.draw.connect(func() -> void: SurvivorForm.draw_field(_field))
	_sheet.add_child(_field)
	var mark := StringName(str(opt.get("stamp", STAMP))) if available() else STAMP_DENIED
	_print = LevelPaper.stamp(FIELD.grow(-STAMP_PAD), STAMP_DEG, mark)
	_print.name = "Stamp"
	_sheet.add_child(_print)
	_stamped = not available()
	_tool = UiAssets.boxed(&"undevil_stamp_tool", TOOL)
	_tool.size = TOOL
	_tool.visible = false
	add_child(_tool)
	_apply()


static func _layer(r: Rect2, id: String) -> Control:
	var c := Control.new()
	c.name = id
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		chosen.emit()


func _apply() -> void:
	if _field == null:
		return
	_field.visible = _lit and enabled
	_print.visible = _stamped
	_sheet.modulate = LevelPaper.shade(OFF if not available() else (MUTED if _muted else 0.0))
