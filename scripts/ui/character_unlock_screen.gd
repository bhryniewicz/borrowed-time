# Plansza odblokowania postaci (ScreenCharacterUnlock) – układ z 21.12.2026 (życzenie autora): ilustracja nowej
# postaci na cały ekran (`char_screen_<id>`), malowana na oczach gracza przez niewidzialną rękę pędzlem
# (CharPaintStage; „Ogranicz ruch” – przenikanie z gruntu). Pod koniec malowania pojawiają się: w lewym górnym rogu
# duży sztandar z imieniem (ScreenBannerBig, długość wg imienia, wejście z animacją), pod nim krótki opis; na dole
# na środku sam napis `+ NEW CHARACTER UNLOCKED +` pismem maszynowym (DocFont, bez tabliczki); w prawym dolnym rogu
# tylko jedna tabliczka `CONTINUE` (bez „zagraj jako”). Klik / Enter / Esc / Spacja w trakcie malowania – obraz od razu
# gotowy; dopiero następne naciśnięcie przechodzi dalej.
# Pokazywana po rozliczeniu, przed podsumowaniem (kolejka `start_flow.unlocks_pending`). Bez demona.
# Akcja: `continue_unlock`.
class_name CharacterUnlockScreen
extends Control

const MARGIN := 32
const NOTE_POS := Vector2(32, 230)
const NOTE_W := 600
const CAPTION_PX := 44
const CAPTION_BOTTOM := 40  # dół napisu nad dolną krawędzią ekranu
const CAPTION_OUTLINE := 10
const BTN_SIZE := Vector2(320, 75)
const UI_FADE_S := 0.4

var args: Dictionary = {}
var _c: Dictionary = {}
var _art: CharPaintStage
var _banner: ScreenBannerBig
var _ui: Array[CanvasItem] = []


func setup(p_args: Dictionary) -> void:
	args = p_args


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var snap := GameAPI.snapshot()
	var chars := CharBits.characters(snap)
	var id := str(args.get("character", ""))
	if id == "":
		var pend: Array = (snap.get("start_flow", {}) as Dictionary).get("unlocks_pending", [])
		id = str(pend[0]) if not pend.is_empty() else ""
	_c = chars[CharBits.find(chars, id)] if not chars.is_empty() else {}
	var under := ColorRect.new()
	under.color = Pal.INK
	under.size = Vector2(1920, 1080)
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(under)
	_art = CharPaintStage.new()
	_art.size = Vector2(1920, 1080)
	add_child(_art)
	TutorialHint.tag(_art, "character_portrait")  # samouczek modalny (D250)
	_banner = ScreenBannerBig.attach_big(self, str(_c.get("name_key", "")))
	var note := _note()
	add_child(note)
	var caption := _caption()
	add_child(caption)
	caption.size = caption.get_combined_minimum_size()
	caption.position = Vector2(roundf((1920.0 - caption.size.x) * 0.5), 1080.0 - CAPTION_BOTTOM - caption.size.y)
	var b := PlaqueButton.make(tr("UI_CONTINUE_CAPS"), BTN_SIZE, true)
	b.name = "Continue"
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(_continue)
	ScreenFit.mark(b, &"end", &"end")
	add_child(b)
	b.size = b.get_combined_minimum_size()  # tabliczka poszerza się pod napis – przyklejona prawym brzegiem
	b.position = Vector2(1920 - MARGIN, 1080 - MARGIN) - b.size
	TutorialHint.tag(b, "character_begin")  # samouczek modalny (D250)
	_ui = [_banner, note, caption, b]
	for c in _ui:
		c.visible = false
	_art.ui_cue.connect(_show_ui)
	_art.paint(str(_c.get("id", "")))  # niewidzialna ręka maluje postać
	ScreenFit.attach(self)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


## Na dole na środku: `+ NEW CHARACTER UNLOCKED +` – maszynowy odcisk `bone` z obrysem `void-deep` i cieniem `ink`,
## plusy pikselowe `blood`; bez tabliczki, wprost na ilustracji.
func _caption() -> Control:
	var row := UiBits.hbox(18)
	row.name = "Caption"
	for part: String in ["+", tr("UI_NEW_CHARACTER_UNLOCKED"), "+"]:
		var plus := part == "+"
		var l := UiBits.label(part, &"LabelPlaque" if plus else &"LabelTitle", Pal.BLOOD if plus else Pal.BONE)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		CharBits.text_shadow(l, Pal.INK, 3)
		if plus:
			l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN  # oś wielkich liter napisu
		else:
			DocFont.apply(l, CAPTION_PX, true)
			l.add_theme_color_override(&"font_outline_color", Pal.VOID_DEEP)
			l.add_theme_constant_override(&"outline_size", CAPTION_OUTLINE)
			l.add_theme_constant_override(&"shadow_outline_size", CAPTION_OUTLINE)
		row.add_child(l)
	ScreenFit.mark(row, &"center", &"end")
	return row


## Pod sztandarem: opis postaci (Pixelify `bone-shade` z cieniem 2 `ink`), wprost na ilustracji.
func _note() -> Control:
	var col := UiBits.vbox(10)
	col.name = "Note"
	col.position = NOTE_POS
	col.custom_minimum_size = Vector2(NOTE_W, 0)
	var key := "CHAR_%s_DESC" % str(_c.get("id", "")).to_upper()
	var desc := tr(key) if TranslationServer.translate(key) != key else tr(str(_c.get("motto_key", "")))
	var d := UiBits.label(desc, &"LabelBody", Pal.BONE_SHADE)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(NOTE_W, 0)
	CharBits.text_shadow(d, Pal.INK, 2)
	col.add_child(d)
	ScreenFit.mark(col, &"start", &"start")
	return col


## Pod koniec malowania: sztandar gra wejście, napis i tabliczka wyłaniają się.
func _show_ui() -> void:
	_banner.play_in()
	for c in _ui:
		c.visible = true
		if c == _banner or Settings.reduce_motion:
			continue
		c.modulate.a = 0.0
		create_tween().tween_property(c, "modulate:a", 1.0, UI_FADE_S)


## W trakcie malowania – najpierw dokończ obraz; potem dalej.
func _continue() -> void:
	if _art.busy():
		_art.skip()
		return
	GameAPI.decide({"id": "play_as", "params": {"character": str(args.get("character", ""))}})  # zaznacza nową postać


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and _art.busy():
		accept_event()
		_art.skip()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or event.is_echo():
		return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_continue()
