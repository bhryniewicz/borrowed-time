# Druk pani z Kadr (27.12.2026): papier firmy z czerwonym paskiem UNDEVIL INC. i numerem kroku (T001…), pod nim
# wpisuje się tekst punktu.
# Reszta jak w tut_bubble.gd (pisanie, wtrącone linie, DALEJ).
extends "res://scripts/ui/tutorial/tut_bubble.gd"

const PAPER := &"form_tutorial"
const PAPER_SLIM := &"form_tutorial_slim"
const SHADOW := Vector2(6, 8)
const HEAD_PX := 16
const COUNT_PX := 14
const COUNT_UP := 40.0  # od dołu druku
const SLIM_W := 300.0
const LOW := 150.0

var _shade: NinePatchRect
var _code: Label
var _head: Label


func _init(w := 372.0, font_px := 22) -> void:
	super(PAPER if w > SLIM_W else PAPER_SLIM, w, font_px)
	name = "Note"
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_shade = ART.bubble(_id)
	_shade.position = SHADOW
	_shade.self_modulate = Color(Pal.VOID_DEEP, 0.6)
	add_child(_shade)
	move_child(_shade, 0)
	var band := ART.rect(UiAssets.entry(_id)["band"])
	band.size.x += w - ART.frame_px(_id).x
	var tight := w <= SLIM_W
	var pad := 4.0 if tight else 10.0
	band = band.grow_individual(-pad, 0, -pad, 0)
	var firm := LevelPaper.ink(tr("UI_FORM_COMPANY"), HEAD_PX, Pal.BONE, band)
	_code = LevelPaper.ink("", HEAD_PX, Pal.BONE, band, HORIZONTAL_ALIGNMENT_RIGHT)
	for l: Label in [firm, _code]:
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if tight:  # wąski druk: nazwa firmy i numer obok siebie
			var f := FontVariation.new()
			f.base_font = l.get_theme_font(&"font")
			f.spacing_glyph = -1
			l.add_theme_font_override(&"font", f)
		add_child(l)
	_head = ART.typed("", COUNT_PX, Pal.FLESH_DARK, Rect2())
	add_child(_head)
	next.kind = BUTTON.Kind.LOOP
	next.fit_size()


## Numer kroku: kolejność w data/tutorial/steps.json, wtrącenia po krokach (0 – nie ma takiego kroku).
static func number(d: Dictionary) -> int:
	var id := str(d.get("aside", ""))
	if id == "":
		id = str(d.get("step", ""))
	var all := Run.TutorialSystem.steps() + Run.TutorialSystem.asides()
	for i in all.size():
		if str(all[i]["id"]) == id:
			return i + 1
	return 0


## Kod druku kroku: T001, T002… („” – pożegnanie po ostatnim kroku).
static func code(d: Dictionary) -> String:
	var n := number(d)
	return TranslationServer.translate("UI_TUT_STEP_NO_FMT").format({"n": "%03d" % n}) if n > 0 else ""


## Kod na pasku i drobny dopisek w rogu; przed `say`.
func set_code(no: String, corner := "") -> void:
	_code.text = no
	_head.text = corner


func _next_kind() -> int:
	return BUTTON.Kind.LOOP


func _layout() -> void:
	if _head == null:  # jeszcze w _init dymka
		return
	var m: Dictionary = UiAssets.entry(_id)["content_margin"]
	var x := float(m["left"])
	var w := width - x - float(m["right"])
	var y := float(m["top"])
	var h := text_height(w)
	_label.position = Vector2(x, y)
	_label.size = Vector2(w, h)
	y += h + 8.0
	if _foot and next.visible:
		var nx := x + w - next.size.x + 6.0
		if next.kind == BUTTON.Kind.ART_STRIP:
			nx = x + (w - next.size.x) * 0.5
		next.position = Vector2(nx, y).round()
		y += next.size.y
	elif _head.text != "":
		y += COUNT_PX
	size = Vector2(width, maxf(LOW, ceilf(y + float(m["bottom"]))))
	_head.position = Vector2(x, size.y - COUNT_UP)
	_head.size = Vector2(w, COUNT_PX + 4.0)
	_bg.size = size
	_shade.size = size
