# Reka Kart Losu (STYL §7: sloty kart HAND, puste – przerywana ramka FLESH-DARK).
# Liczba slotow = EnvelopeSystem.hand_capacity(), karty z Run.hand / hand_card(slot), odswiezanie na
# Events.hand_changed. Klik w karte -> okienko karty (64x96 + pelny opis) z UZYJ (use_card, blokada
# use_block_reason -> tr("CARD_BLOCK_*")), ODRZUC (discard_card) i WROC. UI tylko intencje.
class_name HandView
extends Control

const SLOT_H := 34
const SLOT_W_MAX := 44
const GAP := 4
const POPUP_SIZE := Vector2(252, 112)

## Lewy gorny rog okienka karty w ukladzie 640x360.
@export var popup_position: Vector2 = Vector2(220, 180)

var _popup_layer: CanvasLayer
var _popup: Panel
var _popup_slot: int = -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	Events.hand_changed.connect(refresh)
	Events.life_started.connect(refresh)
	Settings.changed.connect(refresh)
	refresh()


func slot_width(capacity: int) -> int:
	var cap := maxi(capacity, 1)
	return mini(SLOT_W_MAX, floori((size.x - GAP * (cap - 1)) / cap))


func refresh() -> void:
	if not is_inside_tree():
		return
	for c in get_children():
		if c != _popup_layer:
			remove_child(c)
			c.queue_free()
	var cap := EnvelopeSystem.hand_capacity()
	var w := slot_width(cap)
	for i in cap:
		var pos := Vector2(i * (w + GAP), 0)
		var def := EnvelopeSystem.hand_card(i)
		if def == null:
			var empty := PatternRect.new().setup(PatternRect.Pattern.DASHED, Pal.VOID_2, Pal.FLESH_DARK)
			empty.name = "Slot%d" % i
			empty.position = pos
			empty.size = Vector2(w, SLOT_H)
			add_child(empty)
		else:
			add_child(_card_slot(i, def, pos, Vector2(w, SLOT_H)))
	if _popup_slot >= 0:
		if EnvelopeSystem.hand_card(_popup_slot) == null:
			close_popup()
		else:
			open_popup(_popup_slot)


## Mala karta w slocie: ramka 2 px w kolorze rzadkosci, tlo jak awers (holo dla 7), ikona typu.
func _card_slot(slot: int, def: FateCardDef, pos: Vector2, slot_size: Vector2) -> Button:
	var b := Button.new()
	b.name = "Slot%d" % slot
	b.position = pos
	b.size = slot_size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = tr(def.name_key)
	var r := clampi(def.rarity, 1, FateCardDef.RARITY_MAX)
	var bg := Pal.VOID_2 if r <= 4 else Pal.VOID
	var fc := FateCardView.frame_color(r)
	b.add_theme_stylebox_override(&"normal", UiUtil.box(bg, fc, 2))
	b.add_theme_stylebox_override(&"hover", UiUtil.box(bg, Pal.BONE, 2))
	b.add_theme_stylebox_override(&"pressed", UiUtil.box(bg, Pal.BONE, 2))
	b.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	if r >= 7:
		var holo := ColorRect.new()
		holo.position = Vector2(2, 2)
		holo.size = slot_size - Vector2(4, 4)
		holo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holo.material = FateCardView.holo_material(holo.size)
		b.add_child(holo)
	if def.icon != null:
		var icon := UiUtil.sprite(def.icon, 1)
		icon.position = ((slot_size - def.icon.get_size()) / 2.0).floor()
		b.add_child(icon)
	b.pressed.connect(open_popup.bind(slot))
	return b


# --- Okienko karty ---

func open_popup(slot: int) -> void:
	var def := EnvelopeSystem.hand_card(slot)
	if def == null:
		return
	close_popup()
	_popup_slot = slot
	_popup_layer = CanvasLayer.new()
	_popup_layer.name = "CardPopup"
	_popup_layer.layer = 30
	add_child(_popup_layer)
	_popup = Panel.new()
	_popup.position = popup_position
	_popup.size = POPUP_SIZE
	_popup_layer.add_child(_popup)
	var view := FateCardView.new()
	view.position = Vector2(8, 8)
	view.show_card(def)
	_popup.add_child(view)
	var x := 80
	var w := int(POPUP_SIZE.x) - x - 8
	var label := UiUtil.caption(FateCardView.type_label(def), FateCardView.label_color(def))
	label.position = Vector2(x, 8)
	label.size = Vector2(w, 8)
	_popup.add_child(label)
	var title := UiUtil.caption(tr(def.name_key), FateCardView.title_color(def))
	title.position = Vector2(x, 18)
	title.size = Vector2(w, 8)
	_popup.add_child(title)
	var desc := UiUtil.body_native("", Pal.SAND)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.position = Vector2(x, 28)
	desc.custom_minimum_size = Vector2(w, 0)
	desc.size = Vector2(w, 44)
	desc.max_lines_visible = 3
	desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	desc.text = tr(def.desc_key)
	desc.add_theme_constant_override(&"line_spacing", -3)
	_popup.add_child(desc)
	var reason := EnvelopeSystem.use_block_reason(slot)
	if reason != &"":
		var block := UiUtil.caption(tr("CARD_BLOCK_" + String(reason).to_upper()), Pal.FLESH_DARK)
		block.name = "Block"
		block.position = Vector2(x, 74)
		block.size = Vector2(w, 8)
		_popup.add_child(block)
	var use := _button(tr("FATE_USE"), Vector2(x, 88), 52)
	use.name = "Use"
	use.disabled = reason != &""
	use.pressed.connect(func() -> void:
		if EnvelopeSystem.use_card(slot):
			close_popup())
	var discard := _button(tr("FATE_DISCARD"), Vector2(x + 56, 88), 52, true)
	discard.name = "Discard"
	discard.pressed.connect(func() -> void:
		close_popup()
		EnvelopeSystem.discard_card(slot))
	var back := _button(tr("FATE_BACK"), Vector2(x + 112, 88), 52, true)
	back.name = "Back"
	back.pressed.connect(close_popup)


func close_popup() -> void:
	_popup_slot = -1
	if _popup_layer != null:
		_popup_layer.queue_free()
		_popup_layer = null
		_popup = null


func is_popup_open() -> bool:
	return _popup_layer != null


func _button(text: String, pos: Vector2, width: int, plain: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.position = pos
	b.size = Vector2(width, 14)
	if plain:
		# Przycisk bez kosztu: ASH + ramka ASH-LIGHT, tekst BONE (jak HELP w planszy 08).
		b.add_theme_stylebox_override(&"normal", UiUtil.box(Pal.ASH, Pal.VOID, 1, 1))
		b.add_theme_stylebox_override(&"hover", UiUtil.box(Pal.ASH_LIGHT, Pal.VOID, 1, 1))
		b.add_theme_stylebox_override(&"pressed", UiUtil.box(Pal.ASH, Pal.BONE, 1, 1))
		for st: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
			b.add_theme_color_override(st, Pal.BONE)
	_popup.add_child(b)
	return b
