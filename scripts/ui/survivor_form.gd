# SurvivorForm – jeden druk wyboru losu Ocalonego (PRZYDZIAŁ O-n), wygląd druków poziomów (autor 22.12.2026): arkusz
# `fate_sheet_N` (art/v3/gen_fate_decree.py – poszarpany papier, bordowy pasek, przerywane pole pieczątki; każdy numer
# ma inny brzeg) z otworem na zdjęcie, które leży pod papierem. Niżej nazwa, jedno zdanie skutku i samo pole
# pieczątki – bez wiersza z ceną / czasem i bez PRZYJĘTO (autor 22.12.2026: „to jest nieważne”). Pismo: krój
# dokumentów (DocFont). Opcja = słownik z SurvivorOptions – druk nie zna listy opcji; nieznana dostaje nazwę z danych
# i puste zdjęcie. Niedostępny: druk przygaszony, a w polu pieczątki czerwony odcisk z powodem.
# Wybór: klik w dowolne miejsce druku; jedyną animacją wyboru jest stempel (autor 23.12.2026) – `stamp`: spada, w chwili
# uderzenia sygnał `hit`, zostaje odcisk, a druk ani drgnie. Wskazanie jest nieruchome: pole pieczątki zapala ramkę
# i pokazuje blady ślad pieczęci, pozostałe druki są przygaszone. Wejście: `unfold` – druk wjeżdża spod dolnej
# krawędzi ekranu. „Ogranicz ruch” – od razu stan końcowy.
class_name SurvivorForm
extends Control

signal chosen(key: String)
signal hit

# układ arkusza – te same liczby co w gen_fate_decree.py
const SIZE := Vector2(436, 764)
const PHOTO := Rect2(28, 64, 386, 322)
const PIC := Rect2(32, 67, 378, 315)  # zdjęcie pod papierem: tyle, ile widać w wydartym otworze
const FIELD := Rect2(117, 588, 208, 118)  # przerywane pole pieczątki
const SHEETS: Array[StringName] = [&"fate_sheet_1", &"fate_sheet_2", &"fate_sheet_3"]
const X := 36.0
const W := 370.0
const HEAD_Y := 23.0
const TITLE := Rect2(36, 401, 370, 58)
const DESC := Rect2(36, 459, 370, 97)  # do kreski stopki
const TITLE_PX := 50  # stopnie pisma jak LevelOrderForm.TYPE
const TITLE_MIN_PX := 28
const DESC_PX := 23
const DESC_MIN_PX := 18
const DESC_LEAD := 2
const FIT_MIN_PX := 16
const PHOTO_CUT := 8.0  # ramka i zszywki starej odbitki `form_photo_*` zostają poza kadrem
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const FIELD_DASH := Vector2(12, 8)  # nadruk ramki pola: kreska, przerwa (gen_work_form.py: _dashes)
const FIELD_W := 4.0
const FIELD_TINT := 0.1
const UNFOLD_S := 0.34
const FALL_S := 0.15
const HOLD_S := 0.09
const LIFT_S := 0.20
const STAMP_PAD := 7.0
const STAMP_DEG := -6.0
const WHY_PX := 28
const WHY_PAD := Vector2(16, 12)
const TOOL := Vector2(170, 234)
const GHOST_A := 0.22
const DIM_OTHER := 0.24
const DIM_OFF := 0.3
const PHOTO_OFF := 0.55  # zdjęcie na niedostępnym druku dodatkowo przygaszone

var opt: Dictionary = {}
var interactive := false
var hovering := false
## najechany inny druk – ten przygasa
var muted := false
var _anim := &""  # &"unfold" | &"stamp" | &"" (spoczynek)
var _t := 0.0
var _hit_sent := false
var _body: Control  # druk razem z cieniem (wjazd)
var _sheet: Control  # papier z treścią
var _mark: Control  # ramka wskazanego pola pieczątki
var _ghost: TextureRect
var _tool: TextureRect


func _init(option: Dictionary = {}) -> void:
	opt = option
	name = "Form_%s" % str(opt.get("key", ""))
	size = SIZE
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	_body = _layer(self, "Body")
	_sheet = _layer(_body, "Sheet")
	_tool = UiAssets.boxed(&"undevil_stamp_tool", TOOL)
	_tool.size = TOOL
	_tool.visible = false
	_body.add_child(_tool)
	mouse_entered.connect(func() -> void:
		hovering = true
		if interactive and available():
			AudioHub.play("ui_hover"))
	mouse_exited.connect(func() -> void: hovering = false)


func available() -> bool:
	return bool(opt.get("enabled", false))


func _ready() -> void:
	_build()
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if available() else Control.CURSOR_FORBIDDEN
	_apply()


# --- do nadpisania w pochodnych ---

func _sheets() -> Array[StringName]:
	return SHEETS


## Oznaczenie dokumentu na pasku.
func _doc_text(no: int) -> String:
	return tr("UI_FATE_NO_FMT").format({"n": no})


func _photo_texture() -> Texture2D:
	var cut := AtlasTexture.new()
	cut.atlas = UiAssets.texture(StringName("form_photo_%s" % str(opt.get("photo", "blank"))), Vector2i(PHOTO.size))
	cut.region = Rect2(Vector2.ZERO, cut.atlas.get_size()).grow(-PHOTO_CUT)
	return cut


# --- treść druku ---

func _build() -> void:
	var no := int(opt.get("no", 1))
	var paper := UiAssets.texture(_sheets()[posmod(no - 1, _sheets().size())], Vector2i(SIZE))
	var shadow := LevelPaper.art(paper, Rect2(SHADOW, SIZE))
	shadow.modulate = Color(Pal.VOID, SHADOW_A)
	_sheet.add_child(shadow)
	_sheet.add_child(LevelPaper.rect(PHOTO, Pal.VOID))
	var photo := LevelPaper.art(_photo_texture(), PIC)
	photo.name = "Photo"
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if not available():
		photo.modulate = LevelPaper.shade(PHOTO_OFF)
	_sheet.add_child(photo)
	_sheet.add_child(LevelPaper.art(paper, Rect2(Vector2.ZERO, SIZE)))
	_head(tr("UI_FORM_COMPANY"), HORIZONTAL_ALIGNMENT_LEFT)
	_head(_doc_text(no), HORIZONTAL_ALIGNMENT_RIGHT)
	_title(str(opt.get("name", "")))
	_desc(DESC)
	_foot()


func _head(s: String, align: HorizontalAlignment) -> void:
	var l := LevelPaper.ink(s, 16, Pal.BONE, Rect2(X, HEAD_Y, W, 24), align)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sheet.add_child(l)


## Nazwa w jednym wierszu, zmniejszana, aż zmieści się w szerokości pola.
func _title(s: String) -> void:
	var px := TITLE_PX
	var l := LevelPaper.ink(s, px, Pal.INK, TITLE)
	var f := DocFont.apply(l, px)
	while px > TITLE_MIN_PX and _text_w(f, s.to_upper(), px) > TITLE.size.x:
		px -= 2
	l.add_theme_font_size_override(&"font_size", px)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sheet.add_child(l)


func _desc(r: Rect2) -> void:
	var s := str(opt.get("desc", ""))
	var l := LevelPaper.body(s, Pal.SCAB_DEEP, r)
	l.name = "Desc"
	_fit(l, s, DESC_PX, DESC_MIN_PX, false, r.size)
	_sheet.add_child(l)


func _foot() -> void:
	if not available():
		_why_stamp()
		return
	_mark = _layer(_sheet, "Field")
	_mark.position = FIELD.position
	_mark.size = FIELD.size
	_mark.draw.connect(func() -> void: draw_field(_mark))
	_ghost = LevelPaper.stamp(FIELD.grow(-STAMP_PAD), STAMP_DEG)
	_ghost.name = "Stamp"
	_sheet.add_child(_ghost)


## Wskazane pole: grubsze kreski na tych samych miejscach co nadruk i lekki tusz pod nimi.
static func draw_field(ci: Control) -> void:
	var r := Rect2(Vector2.ZERO, ci.size)
	ci.draw_rect(r, Color(Pal.BLOOD, FIELD_TINT))
	for horiz: bool in [true, false]:
		var length := r.size.x if horiz else r.size.y
		var n := roundi((length + FIELD_DASH.y) / (FIELD_DASH.x + FIELD_DASH.y))
		var step := (length - FIELD_DASH.x) / (n - 1)
		for i in n:
			var p := roundf(i * step)
			for q: float in [-1.0, (r.size.y if horiz else r.size.x) - FIELD_W + 2.0]:
				var at := Vector2(p, q) if horiz else Vector2(q, p)
				var dash := Vector2(FIELD_DASH.x, FIELD_W) if horiz else Vector2(FIELD_W, FIELD_DASH.x)
				ci.draw_rect(Rect2(at, dash), Pal.BLOOD)


## Niedostępny druk: w polu pieczątki czerwony odcisk z powodem w podwójnej ramce.
func _why_stamp() -> void:
	var mark := _layer(_sheet, "Why")
	var r := FIELD.grow(-STAMP_PAD)
	mark.position = r.position
	mark.size = r.size
	mark.pivot_offset = r.size * 0.5
	mark.rotation_degrees = STAMP_DEG
	mark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mark.draw.connect(func() -> void:
		for line: Array in [[1.5, 3.0], [6.0, 1.0]]:  # wygładzone – ramka stoi krzywo
			var q := Rect2(Vector2.ZERO, mark.size).grow(-float(line[0]))
			var a := q.position
			var b := q.end
			mark.draw_polyline(PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y), a,
				Vector2(a.x + 2.0, a.y)]), Pal.BLOOD, line[1], true))
	var s := str(opt.get("why_text", "")).to_upper()
	var l := LevelPaper.body(s, Pal.BLOOD, Rect2(WHY_PAD, r.size - WHY_PAD * 2.0))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fit(l, s, WHY_PX, FIT_MIN_PX, true, l.size)
	mark.add_child(l)


## Tekst zawijany: największy stopień od `px` w dół, przy którym całość (i każde słowo) mieści się w `box`.
static func _fit(l: Label, s: String, px: int, min_px: int, bold: bool, box: Vector2) -> void:
	var f := DocFont.apply(l, px, bold)
	while px > min_px and not _fits(f, s, px, box):
		px -= 1
	l.add_theme_font_size_override(&"font_size", px)
	l.add_theme_constant_override(&"line_spacing", DESC_LEAD)
	l.size = box


static func _fits(f: Font, s: String, px: int, box: Vector2) -> bool:
	for word in s.split(" "):
		if _text_w(f, word, px) > box.x:
			return false
	var h := f.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, box.x, px).y
	var lines := roundf(h / f.get_height(px))
	return h + DESC_LEAD * (lines - 1.0) <= box.y


static func _text_w(f: Font, s: String, px: int) -> float:
	return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


static func _layer(parent: Node, id: String) -> Control:
	var c := Control.new()
	c.name = id
	c.size = SIZE
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


# --- wybór i ruch ---

func _gui_input(ev: InputEvent) -> void:
	var mb := ev as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		press()


## Klik / klawisz numeru druku.
func press() -> void:
	if not interactive:
		return
	if not available():
		AudioHub.play("ui_error")
		return
	chosen.emit(str(opt.get("key", "")))


func play(anim: StringName) -> void:
	_anim = anim
	_t = 0.0
	_hit_sent = false
	if Settings.reduce_motion:
		if anim == &"stamp":
			_send_hit()
		else:
			_anim = &""
	_apply()


func _send_hit() -> void:
	if not _hit_sent:
		_hit_sent = true
		hit.emit()


func _process(delta: float) -> void:
	_t += delta
	match _anim:
		&"unfold":
			if _t >= UNFOLD_S:
				_anim = &""
		&"stamp":
			if _t >= FALL_S:
				_send_hit()
	_apply()


func _lit() -> bool:
	return hovering and interactive and available()


## Droga od miejsca druku pod dolną krawędź ekranu (px druku – ekran bywa pomniejszony).
func _way_out() -> float:
	if not is_inside_tree():
		return SIZE.y
	var g := get_global_transform_with_canvas()
	return maxf(SIZE.y, (get_viewport_rect().size.y - g.origin.y) / maxf(0.01, g.get_scale().y) + SHADOW.y)


func _apply() -> void:
	var away := 0.0  # 0 – na miejscu, 1 – cały pod dolną krawędzią ekranu
	if _anim == &"unfold":
		away = pow(1.0 - clampf(_t / UNFOLD_S, 0.0, 1.0), 3.0)
	_body.position = Vector2(0, roundf(away * _way_out()))
	_body.visible = away < 1.0
	var lit := _lit()
	var dim := DIM_OFF if not available() else (DIM_OTHER if muted and _anim != &"stamp" else 0.0)
	_sheet.modulate = LevelPaper.shade(dim)
	var stamped := _anim == &"stamp" and _hit_sent and (Settings.reduce_motion or _t >= FALL_S + HOLD_S)
	if _ghost != null:
		_ghost.visible = stamped or lit
		_ghost.modulate.a = 1.0 if stamped else GHOST_A
		_mark.visible = lit
	_apply_tool()


## Stempel: spada na pole pieczątki (przyspieszając), stoi HOLD_S, odskakuje w górę i znika.
func _apply_tool() -> void:
	var end := FALL_S + HOLD_S + LIFT_S
	_tool.visible = _anim == &"stamp" and not Settings.reduce_motion and _t < end
	if not _tool.visible:
		return
	var foot := FIELD.get_center() - Vector2(TOOL.x * 0.5, TOOL.y - 26.0)
	var dy := 0.0
	var a := 1.0
	if _t < FALL_S:
		var f := pow(_t / FALL_S, 2.2)
		dy = -190.0 * (1.0 - f)
		a = clampf(_t / 0.05, 0.0, 1.0)
	elif _t > FALL_S + HOLD_S:
		var g := (_t - FALL_S - HOLD_S) / LIFT_S
		dy = -130.0 * g
		a = 1.0 - g * g
	_tool.position = (foot + Vector2(0, dy)).round()
	_tool.modulate.a = a
