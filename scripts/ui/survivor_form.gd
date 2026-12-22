# SurvivorForm – jeden druk wyboru losu Ocalonego (PRZYDZIAŁ O-n), wygląd druków poziomów (autor 22.12.2026): arkusz
# `fate_sheet_N` (art/v3/gen_fate_decree.py – poszarpany papier, bordowy pasek, przerywane pole pieczątki; każdy numer
# ma inny brzeg) z otworem na zdjęcie, które leży pod papierem. Niżej nazwa, wiersz z liczbami (czas / utrzymanie),
# jedno zdanie skutku i PRZYJĘTO z polem pieczątki. Pismo: krój dokumentów (DocFont). Opcja = słownik
# z SurvivorOptions – druk nie zna listy opcji; nieznana dostaje nazwę z danych i puste zdjęcie.
# Niedostępny: druk przygaszony, ODMOWA i w polu pieczątki odcisk z powodem.
# Ruch: `unfold` – kartka wysuwa się z góry jak z drukarki (UNFOLD_S); najechanie – pozostałe druki przygasają,
# a w polu pieczątki widać jej blady ślad; `stamp` – stempel spada, w chwili uderzenia sygnał `hit`,
# zostaje odcisk; `withdraw` – odrzucony druk wjeżdża z powrotem. „Ogranicz ruch” – od razu stan końcowy.
class_name SurvivorForm
extends Control

signal chosen(key: String)
signal hit

# układ arkusza – te same liczby co w gen_fate_decree.py
const SIZE := Vector2(436, 800)
const PHOTO := Rect2(28, 64, 386, 322)
const PIC := Rect2(32, 67, 378, 315)  # zdjęcie pod papierem: tyle, ile widać w wydartym otworze
const FIELD := Rect2(194, 624, 208, 118)  # przerywane pole pieczątki
const SHEETS: Array[StringName] = [&"fate_sheet_1", &"fate_sheet_2", &"fate_sheet_3"]
const X := 36.0
const W := 370.0
const HEAD_Y := 23.0
const TITLE := Rect2(36, 401, 370, 58)
const NOTE := Rect2(36, 457, 370, 30)
const DESC_END := 592.0  # opis kończy się nad kreską stopki
const ACK_W := 140.0
const TITLE_PX := 50  # stopnie pisma jak LevelOrderForm.TYPE
const TITLE_MIN_PX := 28
const NOTE_PX := 26
const DESC_PX := 23
const DESC_MIN_PX := 18
const DESC_LEAD := 2
const FIT_MIN_PX := 16
const PHOTO_CUT := 8.0  # ramka i zszywki starej odbitki `form_photo_*` zostają poza kadrem
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const UNFOLD_S := 0.38
const FALL_S := 0.15
const HOLD_S := 0.09
const LIFT_S := 0.20
const WITHDRAW_S := 0.28
const STEP_PX := 6.0  # wysuwanie skokami (drukarka)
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
var _anim := &""  # &"unfold" | &"stamp" | &"withdraw" | &"" (spoczynek)
var _t := 0.0
var _hit_sent := false
var _clip: Control
var _sheet: Control  # papier z treścią (przesuwany przy wysuwaniu)
var _ghost: TextureRect
var _tool: TextureRect


func _init(option: Dictionary = {}) -> void:
	opt = option
	name = "Form_%s" % str(opt.get("key", ""))
	size = SIZE
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	# papier wysuwa się w oknie przycinania (zapas na cień)
	_clip = _layer(self, "Clip")
	_clip.size = SIZE + SHADOW
	_sheet = _layer(_clip, "Sheet")
	_tool = UiAssets.boxed(&"undevil_stamp_tool", TOOL)
	_tool.size = TOOL
	_tool.visible = false
	add_child(_tool)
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


func _ack_text() -> String:
	return tr("UI_FORM_APPROVED")


func _photo_texture() -> Texture2D:
	var cut := AtlasTexture.new()
	cut.atlas = UiAssets.texture(StringName("form_photo_%s" % str(opt.get("photo", "blank"))), Vector2i(PHOTO.size))
	cut.region = Rect2(Vector2.ZERO, cut.atlas.get_size()).grow(-PHOTO_CUT)
	return cut


# --- treść druku ---

func _build() -> void:
	var no := int(opt.get("no", 1))
	var paper := UiAssets.texture(_sheets()[posmod(no - 1, _sheets().size())], Vector2i(SIZE))
	var shade := LevelPaper.art(paper, Rect2(SHADOW, SIZE))
	shade.modulate = Color(Pal.VOID, SHADOW_A)
	_sheet.add_child(shade)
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
	_line(str(opt.get("name", "")), TITLE_PX, false, Pal.INK, TITLE)
	var y := NOTE.position.y
	var note := str(opt.get("line", ""))
	if note != "":
		var poor := str(opt.get("why", "")) == "no_sand"
		_line(note, NOTE_PX, true, Pal.BLOOD if poor else Pal.SCAB, NOTE)
		y = NOTE.end.y
	_desc(Rect2(X, y + 2.0, W, DESC_END - y - 2.0))
	_foot()


func _head(s: String, align: HorizontalAlignment) -> void:
	var l := LevelPaper.ink(s, 16, Pal.BONE, Rect2(X, HEAD_Y, W, 24), align)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sheet.add_child(l)


## Jeden wiersz krojem dokumentów, zmniejszany, aż zmieści się w szerokości pola.
func _line(s: String, px: int, bold: bool, col: Color, r: Rect2) -> void:
	var l := LevelPaper.ink(s, px, col, r)
	var f := DocFont.apply(l, px, bold)
	while px > TITLE_MIN_PX and _text_w(f, s.to_upper(), px) > r.size.x:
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
	var s := _ack_text() if available() else tr("UI_FORM_REFUSED")
	var box := Vector2(ACK_W, FIELD.size.y)
	var l := LevelPaper.body(s.to_upper(), Pal.INK, Rect2(Vector2(X, FIELD.position.y), box))
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fit(l, s.to_upper(), NOTE_PX, FIT_MIN_PX, true, box)
	_sheet.add_child(l)
	if not available():
		_why_stamp()
		return
	_ghost = LevelPaper.stamp(FIELD.grow(-STAMP_PAD), STAMP_DEG)
	_ghost.name = "Stamp"
	_sheet.add_child(_ghost)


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
			_anim = &"" if anim == &"unfold" else &"gone"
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


func _apply() -> void:
	var up := 0.0  # o ile kartka jest schowana (px w górę)
	match _anim:
		&"unfold":
			var k := clampf(_t / UNFOLD_S, 0.0, 1.0)
			up = size.y * (1.0 - (1.0 - pow(1.0 - k, 2.0)))
		&"withdraw":
			up = size.y * pow(clampf(_t / WITHDRAW_S, 0.0, 1.0), 2.0)
		&"gone":
			up = size.y
	up = roundf(up / STEP_PX) * STEP_PX
	_sheet.position = Vector2(0, -up)
	_clip.visible = up < size.y
	var lit := hovering and interactive and available()
	var dim := DIM_OFF if not available() else (DIM_OTHER if muted and _anim != &"stamp" else 0.0)
	_clip.modulate = LevelPaper.shade(dim)
	var stamped := _anim == &"stamp" and _hit_sent and (Settings.reduce_motion or _t >= FALL_S + HOLD_S)
	if _ghost != null:
		_ghost.visible = stamped or lit
		_ghost.modulate.a = 1.0 if stamped else GHOST_A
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
