# Karta Losu 64x96 (STYL §7, plansza 05) – awers rysowany w kodzie, rewers z card_back.png.
# Ramki rzadkosci z Pal.FATE_FRAME; rzadkosc 7: tlo z demonic_holo.gdshader (nowy ShaderMaterial,
# kolory z Pal jako uniformy, node_size z rozmiaru tla, speed = 0 przy Settings.reduce_motion).
# Tylko wyglad: dane z FateCardDef, bez logiki. Bez AA, bez zaokraglen, kontur 1 px VOID, cien 2 px.
class_name FateCardView
extends Control

signal pressed

const SIZE := Vector2(64, 96)
const BACK := preload("res://assets/sprites/cards/card_back.png")
const HOLO := preload("res://shaders/demonic_holo.gdshader")
const HOLO_SPEED := 6.0
const WINDOW_H := 32
## Zapowiedz rzadkiej: blysk ramki rewersu, 2 stany co 0,25 s (~4 FPS, jak puls alarmu).
const HINT_STEP := 0.25
## Silkscreen bez odstepu miedzy literami – tylko na awersie 64x96 (waskie okno tekstu).
static var _tight_font: FontVariation = null

var card: FateCardDef = null
var face_up: bool = false
var _hint_rarity: int = 0
var _hint_on: bool = true
var _hint_timer: Timer
var _body: Control
var _hint_frame: Panel


func _init() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	pivot_offset = SIZE / 2.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	_body = Control.new()
	_body.name = "Body"
	_body.size = SIZE
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_body)
	_hint_frame = Panel.new()
	_hint_frame.name = "RareHint"
	_hint_frame.position = Vector2(-2, -2)
	_hint_frame.size = SIZE + Vector2(4, 4)
	_hint_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_frame.visible = false
	add_child(_hint_frame)
	_hint_timer = Timer.new()
	_hint_timer.wait_time = HINT_STEP
	_hint_timer.timeout.connect(_on_hint_tick)
	add_child(_hint_timer)


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()
		accept_event()


## Rewers (karta zakryta). Bez zapowiedzi: rarity_hint = 0.
func show_back(rarity_hint: int = 0) -> void:
	card = null
	face_up = false
	_clear()
	var shadow := _shadow_box(Pal.VOID)
	shadow.draw_center = false
	var sh := Panel.new()
	sh.size = SIZE
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sh.add_theme_stylebox_override(&"panel", shadow)
	_body.add_child(sh)
	var back := UiUtil.sprite(BACK, 1)
	_body.add_child(back)
	set_rare_hint(rarity_hint)


## Zapowiedz rzadkiej przed odkryciem: migajaca ramka 2 px w kolorze rzadkosci wokol rewersu
## (przy reduce_motion – stala). 0 = brak.
func set_rare_hint(rarity: int) -> void:
	_hint_rarity = rarity
	_hint_frame.visible = rarity > 0
	if rarity <= 0:
		_hint_timer.stop()
		return
	_hint_frame.add_theme_stylebox_override(&"panel", UiUtil.frame(frame_color(rarity), 2))
	_hint_on = true
	_hint_frame.modulate = Color(1, 1, 1, 1)
	if Settings.reduce_motion:
		_hint_timer.stop()
	elif is_inside_tree():
		_hint_timer.start()
	else:
		_hint_timer.autostart = true


func _on_hint_tick() -> void:
	_hint_on = not _hint_on
	_hint_frame.visible = _hint_on and _hint_rarity > 0


## Awers karty.
func show_card(def: FateCardDef) -> void:
	card = def
	face_up = true
	set_rare_hint(0)
	_clear()
	if def == null:
		show_back()
		return
	var r := clampi(def.rarity, 1, FateCardDef.RARITY_MAX)
	# Warstwy ramki od zewnatrz: kontur VOID 1 px (z cieniem), potem kolory rzadkosci.
	var layers: Array = frame_layers(r)
	var outer := Panel.new()
	outer.size = SIZE
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_theme_stylebox_override(&"panel", _shadow_box(layers[0][0]))
	_body.add_child(outer)
	var inset := 1
	for i in range(1, layers.size()):
		var c: Color = layers[i][0]
		var w: int = layers[i][1]
		var rect := ColorRect.new()
		rect.color = c
		rect.position = Vector2(inset, inset)
		rect.size = SIZE - Vector2(inset, inset) * 2
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_body.add_child(rect)
		inset += w
	var bg := ColorRect.new()
	bg.name = "Bg"
	bg.color = Pal.VOID_2 if r <= 4 else Pal.VOID
	bg.position = Vector2(inset, inset)
	bg.size = SIZE - Vector2(inset, inset) * 2
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(bg)
	if r >= 7:
		bg.material = holo_material(bg.size)

	var x := inset + 1
	var w_in := int(SIZE.x) - 2 * x + 1
	var col := VBoxContainer.new()
	col.position = Vector2(x, inset + 1)
	col.size = Vector2(w_in, SIZE.y - 2 * inset - 2)
	col.add_theme_constant_override(&"separation", 1)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.clip_contents = true
	_body.add_child(col)

	var label := UiUtil.caption(type_label(def), label_color(def))
	label.add_theme_font_override(&"font", tight_font())
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.custom_minimum_size = Vector2(w_in, 0)
	label.add_theme_constant_override(&"line_spacing", -2)
	col.add_child(label)

	col.add_child(make_window(def, Vector2(w_in, WINDOW_H)))

	var title := UiUtil.caption(tr(def.name_key), title_color(def))
	title.add_theme_font_override(&"font", tight_font())
	title.autowrap_mode = TextServer.AUTOWRAP_WORD
	title.custom_minimum_size = Vector2(w_in, 0)
	title.add_theme_constant_override(&"line_spacing", -2)
	col.add_child(title)

	var desc := UiUtil.body_native(tr(def.desc_key), Pal.SAND)
	desc.name = "Desc"
	# Na awersie jeden wiersz z „…” (pelny opis – panel szczegolow / okienko karty). Bez autowrap:
	# Label z zawijaniem zglaszal wysokosc wszystkich wierszy i VBox go wycinal.
	desc.autowrap_mode = TextServer.AUTOWRAP_OFF
	desc.clip_text = true
	desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	desc.custom_minimum_size = Vector2(w_in, 0)
	col.add_child(desc)


static func tight_font() -> FontVariation:
	if _tight_font == null:
		_tight_font = UiUtil.SILK.duplicate() as FontVariation
		_tight_font.spacing_glyph = 0
	return _tight_font


## Okno ilustracji (plansza 05): tlo wg typu (Schemat – kratka blueprintu, Klatwa – SCAB,
## Pakt – poziome paski SCAB/BLOOD), ramka 1 px w kolorze rzadkosci, ikona typu 16x16 na srodku.
static func make_window(def: FateCardDef, window_size: Vector2) -> Control:
	var win := Panel.new()
	win.name = "Window"
	win.custom_minimum_size = window_size
	win.size = window_size
	win.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := clampi(def.rarity, 1, FateCardDef.RARITY_MAX)
	var border: Color = Pal.ALARM if r >= 7 else frame_color(r)
	match def.type:
		FateCardDef.Type.SCHEMATIC:
			var grid := PatternRect.new().setup(PatternRect.Pattern.GRID, Pal.VOID, Pal.VOID_2, 4)
			grid.size = window_size
			win.add_child(grid)
		FateCardDef.Type.PACT:
			var stripes := PatternRect.new().setup(PatternRect.Pattern.HSTRIPES, Pal.SCAB, Pal.BLOOD, 2)
			stripes.size = window_size
			win.add_child(stripes)
		FateCardDef.Type.CURSE:
			var fill := ColorRect.new()
			fill.color = Pal.SCAB
			fill.size = window_size
			fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			win.add_child(fill)
		_:
			var fill2 := ColorRect.new()
			fill2.color = Pal.VOID
			fill2.size = window_size
			fill2.mouse_filter = Control.MOUSE_FILTER_IGNORE
			win.add_child(fill2)
	var edge := Panel.new()
	edge.size = window_size
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.add_theme_stylebox_override(&"panel", UiUtil.frame(border, 1))
	win.add_child(edge)
	win.add_theme_stylebox_override(&"panel", UiUtil.frame(border, 1))
	if def.icon != null:
		var icon := UiUtil.sprite(def.icon, 1)
		icon.position = ((window_size - def.icon.get_size()) / 2.0).floor()
		win.add_child(icon)
	return win


## Warstwy ramki od zewnatrz: [[kolor, szerokosc], ...]; pierwsza = kontur VOID 1 px.
static func frame_layers(rarity: int) -> Array:
	match rarity:
		6:
			return [[Pal.VOID, 1], [Pal.ALARM, 2], [Pal.BLOOD, 1]]
		7:
			return [[Pal.VOID, 1], [Pal.BLOOD, 1], [Pal.BONE, 1], [Pal.ALARM, 1]]
	return [[Pal.VOID, 1], [frame_color(rarity), 2]]


static func frame_color(rarity: int) -> Color:
	return Pal.FATE_FRAME.get(clampi(rarity, 1, FateCardDef.RARITY_MAX), Pal.ASH_LIGHT)


## „TYP · CZAS DZIALANIA”.
static func type_label(def: FateCardDef) -> String:
	var t: String = FateCardDef.Type.keys()[def.type]
	var tm: String = FateCardDef.Timing.keys()[def.timing]
	return TranslationServer.translate("FATE_LABEL") % [
		TranslationServer.translate("FATE_TYPE_" + t), TranslationServer.translate("FATE_TIMING_" + tm)]


## Etykieta typu: Klatwa = ALARM (zagrozenie); inaczej kolor rzadkosci, ale nie ciemniejszy niz FLESH_DARK.
static func label_color(def: FateCardDef) -> Color:
	if def.type == FateCardDef.Type.CURSE:
		return Pal.ALARM
	match def.rarity:
		1, 2:
			return Pal.FLESH_DARK
		3:
			return Pal.SAND
		4:
			return Pal.BONE_SHADE
		5:
			return Pal.BLOOD
		6:
			return Pal.ALARM
	return Pal.BONE


## Tytul: BONE; Klatwa i Mityczna (5) – ALARM (plansza 05).
static func title_color(def: FateCardDef) -> Color:
	if def.type == FateCardDef.Type.CURSE or def.rarity == 5:
		return Pal.ALARM
	if def.rarity == 6:
		return Pal.ALARM
	return Pal.BONE


## Nowy material holo dla rzadkosci 7 (plik shadera bez zmian).
static func holo_material(node_size: Vector2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = HOLO
	m.set_shader_parameter(&"c_void", Pal.VOID)
	m.set_shader_parameter(&"c_void2", Pal.VOID_2)
	m.set_shader_parameter(&"c_scab", Pal.SCAB)
	m.set_shader_parameter(&"node_size", node_size)
	m.set_shader_parameter(&"speed", 0.0 if Settings.reduce_motion else HOLO_SPEED)
	return m


func _shadow_box(border: Color) -> StyleBoxFlat:
	var sb := UiUtil.box(border, border, 1)
	# Twardy cien 2 px w prawo-dol (#000 tylko na cien UI, jak Theme).
	sb.shadow_color = Color(0, 0, 0, 1)
	sb.shadow_size = 1
	sb.shadow_offset = Vector2(2, 2)
	return sb


func _clear() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
