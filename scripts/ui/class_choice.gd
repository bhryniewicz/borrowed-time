# Okno wyboru klasy pomocnika po pelnym nawroceniu (M3): Kat albo Spowiednik – nakladka CanvasLayer.
# Tylko czyta ConversionSystem i wola intencje choose_class; podpowiedz z grzechu (suggested_class).
# Postacie HD (D-009/D-010): HelperDef.sprite (char_executioner_hd / char_confessor_hd, 32×48, ×2).
# Specyfikacja: docs/grafika/ekrany/survivors.md.
# Okno otwiera ConversionSystem.open_choice (pauza &"convert" robi system, Q-022): pokazujemy je na
# Events.class_choice_opened, chowamy na class_choice_closed (takze po choose_class i koncu zycia).
extends CanvasLayer

const WINDOW := Rect2(130, 52, 380, 256)
const CARD := Vector2(176, 196)
const SPRITE_SCALE := 2
## Kolejnosc kart: Kat po lewej, Spowiednik po prawej (plansza 03).
const CLASS_ORDER: Array[StringName] = [&"executioner", &"confessor"]
const CLASS_DESC := {&"executioner": "CLASS_EXECUTIONER_DESC", &"confessor": "CLASS_CONFESSOR_DESC"}

var survivor_id: StringName = &""

var _window: Panel
var _title: Label
var _subtitle: Label
var _cards: HBoxContainer
var _note: Label
var _time: Label


func _ready() -> void:
	visible = false
	var root := Control.new()
	root.name = "Root"
	root.size = Vector2(640, 360)
	add_child(root)
	var backdrop := PatternRect.new().setup(PatternRect.Pattern.HATCH, Pal.VOID, Pal.VOID_2, 4)
	backdrop.name = "Backdrop"
	backdrop.size = root.size
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(backdrop)

	# Pigulka „CZAS STOI · mm:ss” nad oknem (jak Budowa/Proba) – pauza &"convert" z systemu.
	var pill := PanelContainer.new()
	pill.name = "Pill"
	pill.theme_type_variation = &"DemonBubble"
	pill.position = Vector2(WINDOW.position.x, WINDOW.position.y - 24)
	root.add_child(pill)
	_time = UiUtil.caption("", Pal.VOID)
	pill.add_child(_time)

	_window = Panel.new()
	_window.name = "Window"
	_window.position = WINDOW.position
	_window.size = WINDOW.size
	root.add_child(_window)

	_title = UiUtil.caption("", Pal.BONE)
	_title.name = "Title"
	_title.position = Vector2(8, 6)
	_title.size = Vector2(340, 10)
	_window.add_child(_title)

	var close := Button.new()
	close.name = "Close"
	close.text = "X"
	close.flat = true
	close.focus_mode = Control.FOCUS_NONE
	close.position = Vector2(WINDOW.size.x - 18, 3)
	close.size = Vector2(14, 14)
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
		close.add_theme_color_override(state, Pal.ALARM)
	close.add_theme_font_override(&"font", UiUtil.SILK)
	close.add_theme_font_size_override(&"font_size", 8)
	close.pressed.connect(cancel)
	_window.add_child(close)

	_subtitle = UiUtil.body("", Pal.SAND)
	_subtitle.name = "Subtitle"
	_subtitle.position = Vector2(8, 18)
	_subtitle.size = Vector2(364, 12)
	_window.add_child(_subtitle)

	_cards = HBoxContainer.new()
	_cards.name = "Cards"
	_cards.position = Vector2(10, 34)
	_cards.add_theme_constant_override(&"separation", 8)
	_window.add_child(_cards)

	_note = UiUtil.caption("", Pal.FLESH_DARK)
	_note.name = "Note"
	_note.position = Vector2(8, WINDOW.size.y - 18)
	_note.size = Vector2(364, 10)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_window.add_child(_note)

	Events.sand_changed.connect(_on_sand_changed)
	Events.class_choice_opened.connect(open)
	Events.class_choice_closed.connect(_on_closed)
	if ConversionSystem.is_choice_open():
		open(ConversionSystem.choice_survivor)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		cancel()
		get_viewport().set_input_as_handled()


## Pokazuje wybor (Events.class_choice_opened – pauza juz na stosie).
func open(for_survivor: StringName) -> void:
	survivor_id = for_survivor
	var i := Run.survivor_index(survivor_id)
	var victim: Dictionary = Run.survivors[i] if i >= 0 else {}
	_title.text = tr("CLASS_TITLE")
	var sin := UiUtil.sin_name(victim)
	var suggested := ConversionSystem.suggested_class(survivor_id)
	var hint := ""
	if suggested != &"" and DB.has_def(&"helpers", suggested):
		hint = tr((DB.get_def(&"helpers", suggested) as HelperDef).name_key)
	_subtitle.text = tr("CLASS_SUBTITLE") % [sin, hint] if not sin.is_empty() else ""
	_note.text = "" if ConversionSystem.has_free_helper_slot() else tr("CLASS_NO_SLOT") % ConversionSystem.helper_capacity()
	for c in _cards.get_children():
		_cards.remove_child(c)
		c.queue_free()
	for helper_id in CLASS_ORDER:
		if DB.has_def(&"helpers", helper_id):
			_cards.add_child(_make_card(DB.get_def(&"helpers", helper_id) as HelperDef, helper_id == suggested))
	_on_sand_changed(Hourglass.sand)
	visible = true


func _on_sand_changed(sand: float) -> void:
	var total := int(ceil(maxf(sand, 0.0)))
	_time.text = tr("BUILD_TIME_PAUSED") % ("%02d:%02d" % [floori(total / 60.0), total % 60])


## X / Esc: anulowanie wyboru (Ocalaly czeka dalej). Okno chowa sie na class_choice_closed.
func cancel() -> void:
	ConversionSystem.close_choice()


func _on_closed() -> void:
	visible = false
	survivor_id = &""


func _make_card(h: HelperDef, suggested: bool) -> Panel:
	var card := Panel.new()
	card.name = "Card_" + String(h.id)
	card.custom_minimum_size = CARD
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID_2, Pal.BONE if suggested else Pal.ASH, 2 if suggested else 1))

	var name_label := UiUtil.caption(tr(h.name_key), Pal.BONE)
	name_label.theme_type_variation = &"Heading"
	name_label.position = Vector2(0, 6)
	name_label.size = Vector2(CARD.x, 16)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(name_label)

	if suggested:
		var tag := UiUtil.sin_plate(tr("CLASS_SUGGESTED"), false)
		card.add_child(tag)
		tag.position = Vector2(floorf((CARD.x - tag.get_combined_minimum_size().x) / 2.0), 24)

	var tex: Texture2D = h.sprite if h.sprite != null else h.icon
	if tex != null:
		var scale := SPRITE_SCALE if h.sprite != null else 4
		var spr := UiUtil.sprite(tex, scale)
		spr.position = Vector2(floorf((CARD.x - tex.get_size().x * scale) / 2.0), 38)
		card.add_child(spr)
	else:
		var ph := Panel.new()
		ph.position = Vector2(56, 38)
		ph.size = Vector2(64, 96)
		ph.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.ASH_LIGHT, Pal.VOID, 1))
		card.add_child(ph)

	var desc := UiUtil.body(tr(CLASS_DESC.get(h.id, "")), Pal.SAND)
	# autowrap przed size: bez zawijania Label rozszerza sie do szerokosci calego wiersza.
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	desc.position = Vector2(6, 136)
	desc.size = Vector2(CARD.x - 12, 24)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.add_theme_constant_override(&"line_spacing", -2)
	card.add_child(desc)

	var b := Button.new()
	b.name = "Choose"
	b.text = tr("CLASS_CHOOSE")
	b.focus_mode = Control.FOCUS_NONE
	b.position = Vector2(20, CARD.y - 24)
	b.size = Vector2(CARD.x - 40, 16)
	b.disabled = not ConversionSystem.can_choose_class(survivor_id, h.id)
	b.add_theme_stylebox_override(&"disabled", UiUtil.box(Pal.VOID_2, Pal.VOID, 2, 2))
	b.add_theme_color_override(&"font_disabled_color", Pal.FLESH_DARK)
	b.pressed.connect(func() -> void: ConversionSystem.choose_class(survivor_id, h.id))
	card.add_child(b)
	return card
