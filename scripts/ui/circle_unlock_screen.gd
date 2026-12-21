# Plansza odblokowania Kręgu (ScreenCircleUnlock) – MAKIETA (21.12.2026, życzenie autora): jak odblokowanie postaci,
# ale mini art Kręgu w ramie na środku, malowany pędzlem tym samym efektem co postacie
# (CharPaintStage: najpierw całość w szarościach, potem kolor). Sztandar
# `CIRCLE n · NAZWA` w lewym górnym rogu, pod obrazem napis NEW CIRCLE UNLOCKED i jedno zdanie opisu, w prawym
# dolnym rogu tylko CONTINUE. Tło: ten sam mini art rozmyty i przygaszony – najpierw szary, potem w kolorze.
# Klik / Enter / Esc / Spacja w trakcie malowania – obraz od razu gotowy; następne naciśnięcie →
# `continue_pressed`.
# Niepodpięta do logiki gry (bez GameAPI). „Ogranicz ruch” – przenikanie bez pędzla.
class_name CircleUnlockScreen
extends Control

signal continue_pressed

const MARGIN := 32
const ART_POS := Vector2(400, 158)
const VIEW := Vector2(1120, 630)  # obraz w ramie (16:9, jak mapa malowania)
const ART_SIZE := Vector2i(960, 540)
const NOTE_Y := 836
const NOTE_W := 1120
const BTN_SIZE := Vector2(320, 75)
const UI_FADE_S := 0.4
const BACK_SIZE := Vector2i(24, 14)  # tło: mini art zmniejszony (filtr liniowy = rozmycie)
const BACK_A := 0.5

var args: Dictionary = {}
var _art: CharPaintStage
var _back: TextureRect
var _back_gray: TextureRect
var _ui: Array[CanvasItem] = []


## `circle` 1…9.
func setup(p_args: Dictionary) -> void:
	args = p_args


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var n := clampi(int(args.get("circle", 1)), 1, 9)
	add_child(_rect(Rect2(0, 0, 1920, 1080), Pal.INK))
	_build_back(n)
	_build_frame()
	_art = CharPaintStage.new()
	_art.size = VIEW
	_art.position = ART_POS
	ScreenFit.mark(_art, &"center", &"center")
	add_child(_art)
	var banner := ScreenBanner.attach(self, "UI_CIRCLE_TITLE_%d" % n)
	var note := _note(n)
	add_child(note)
	var b := PlaqueButton.make(tr("UI_CONTINUE_CAPS"), BTN_SIZE, true)
	b.name = "Continue"
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(_continue)
	ScreenFit.mark(b, &"end", &"end")
	add_child(b)
	b.size = b.get_combined_minimum_size()
	b.position = Vector2(1920 - MARGIN, 1080 - MARGIN) - b.size
	_ui = [banner, note, b]
	for c in _ui:
		c.visible = false
	_art.ui_cue.connect(_show_ui)
	_art.paint_art(_art_id(n), ART_SIZE)
	ScreenFit.attach(self)


func _rect(r: Rect2, col: Color) -> ColorRect:
	var c := ColorRect.new()
	c.color = col
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func _art_id(n: int) -> StringName:
	return StringName("circle_art_%d" % n)


func _back_rect(node_name: String) -> TextureRect:
	var r := TextureRect.new()
	r.name = node_name
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.size = Vector2(1920, 1080)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.modulate.a = 0.0
	add_child(r)
	return r


func _build_back(n: int) -> void:
	_back_gray = _back_rect("BackGray")
	_back = _back_rect("Back")
	var img := UiAssets.texture(_art_id(n), ART_SIZE).get_image()
	if img != null and not img.is_empty():
		if img.is_compressed():
			img.decompress()
		img.resize(BACK_SIZE.x, BACK_SIZE.y, Image.INTERPOLATE_LANCZOS)
		_back.texture = ImageTexture.create_from_image(img)
		img.convert(Image.FORMAT_RGB8)
		img.adjust_bcs(1.0, 1.0, 0.0)
		_back_gray.texture = ImageTexture.create_from_image(img)


## Rama obrazu: twardy cień, `ink` 4, `panel` 6, `ink` 4 (płasko, tylko tokeny).
func _build_frame() -> void:
	var r := Rect2(ART_POS, VIEW)
	for f: Array in [[Rect2(r.grow(14).position + Vector2(8, 8), r.grow(14).size), Pal.VOID_DEEP], [r.grow(14), Pal.INK],
			[r.grow(10), Pal.PANEL], [r.grow(4), Pal.INK]]:
		var c := _rect(f[0], f[1])
		ScreenFit.mark(c, &"center", &"center")
		add_child(c)


func _note(n: int) -> Control:
	var col := UiBits.vbox(8)
	col.name = "Note"
	col.position = Vector2(960 - NOTE_W * 0.5, NOTE_Y)
	col.custom_minimum_size = Vector2(NOTE_W, 0)
	var row := UiBits.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for part: Array in [["+", Pal.BLOOD], [tr("UI_NEW_CIRCLE_UNLOCKED"), Pal.BONE], ["+", Pal.BLOOD]]:
		var l := UiBits.label(part[0], &"LabelTitle", part[1])
		l.uppercase = true
		CharBits.text_shadow(l, Pal.INK, 3)
		row.add_child(l)
	col.add_child(row)
	var d := UiBits.label(tr("UI_CIRCLE_DESC_%d" % n), &"LabelBody", Pal.BONE_SHADE)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(NOTE_W, 0)
	CharBits.text_shadow(d, Pal.INK, 2)
	col.add_child(d)
	ScreenFit.mark(col, &"center", &"center")
	return col


func _process(_delta: float) -> void:
	var c := _art.color_progress()
	_back_gray.modulate.a = BACK_A * _art.progress() * (1.0 - c)
	_back.modulate.a = BACK_A * c


func _show_ui() -> void:
	for c in _ui:
		c.visible = true
		if Settings.reduce_motion:
			continue
		c.modulate.a = 0.0
		create_tween().tween_property(c, "modulate:a", 1.0, UI_FADE_S)


## W trakcie malowania – najpierw dokończ obraz; potem dalej.
func _continue() -> void:
	if _art.busy():
		_art.skip()
	else:
		continue_pressed.emit()


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and _art.busy():
		accept_event()
		_art.skip()


func _input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo or not is_visible_in_tree():
		return
	if k.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_SPACE]:
		get_viewport().set_input_as_handled()
		_continue()
