# Plansza odblokowania Kręgu (ScreenCircleUnlock) – MAKIETA (21.12.2026, życzenie autora): jak odblokowanie postaci,
# ale mini art Kręgu w ramie na środku, malowany pędzlem na oczach gracza (CirclePaintStage, ~2 s). Sztandar
# `CIRCLE n · NAZWA` w lewym górnym rogu, pod obrazem napis NEW CIRCLE UNLOCKED i jedno zdanie opisu, w prawym
# dolnym rogu tylko CONTINUE. Tło: ten sam mini art rozmyty i przygaszony – zapala się razem z malowaniem.
# Klik / Enter / Esc / Spacja w trakcie malowania – obraz od razu gotowy; następne naciśnięcie → `continue_pressed`.
# Niepodpięta do logiki gry (bez GameAPI). „Ogranicz ruch” – przenikanie bez pędzla.
class_name CircleUnlockScreen
extends Control

signal continue_pressed

const MARGIN := 32
const ART_POS := Vector2(400, 158)
const NOTE_Y := 836
const NOTE_W := 1120
const BTN_SIZE := Vector2(320, 75)
const UI_FADE_S := 0.4
const BACK_SIZE := Vector2i(24, 14)  # tło: mini art zmniejszony (filtr liniowy = rozmycie)
const BACK_A := 0.5

var args: Dictionary = {}
var _art: CirclePaintStage
var _back: TextureRect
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
	_art = CirclePaintStage.new()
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
	_art.paint(n)
	ScreenFit.attach(self)


func _rect(r: Rect2, col: Color) -> ColorRect:
	var c := ColorRect.new()
	c.color = col
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _build_back(n: int) -> void:
	_back = TextureRect.new()
	_back.name = "Back"
	_back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_back.stretch_mode = TextureRect.STRETCH_SCALE
	_back.size = Vector2(1920, 1080)
	_back.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.modulate.a = 0.0
	var img := UiAssets.texture(CirclePaintStage.art_id(n), Vector2i(960, 540)).get_image()
	if img != null and not img.is_empty():
		if img.is_compressed():
			img.decompress()
		img.resize(BACK_SIZE.x, BACK_SIZE.y, Image.INTERPOLATE_LANCZOS)
		_back.texture = ImageTexture.create_from_image(img)
	add_child(_back)


## Rama obrazu: twardy cień, `ink` 4, `panel` 6, `ink` 4 (płasko, tylko tokeny).
func _build_frame() -> void:
	var r := Rect2(ART_POS, CirclePaintStage.VIEW)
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
	_back.modulate.a = BACK_A * _art.progress()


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
