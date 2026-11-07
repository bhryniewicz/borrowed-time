# HandSlot (system designu `HandSlot`; Piwnica v4 §6 – okno Ręki): slot 240×344 z kartą `FateCard` (klik = zagranie,
# E4 – bez celowania), pusty (ramka przerywana `panel`, `EMPTY`) albo zablokowany (paski 45°, `+1 SLOT · SCAR TREE
# PERK` – D18: Deeper Pockets, max 3). Pod kartą podpis: `CLICK · PLAY NOW` (najechana – plakietka `bone`),
# `GOES TO · THE CHUTE` (Ofiara), `SIGNED WITH · THE DEMON` (Pakt). Klik → `pressed(index)`; akcję `play_card` woła
# okno Ręki. Nic nie liczy.
class_name HandSlot
extends Control

signal pressed(index: int)

const CAPTION_Y := 356
const H := 396

var index := 0
var state := &"empty"  # card / empty / locked
var card_data: Dictionary = {}
## Powód blokady `play_card` (`why_disabled` z available_actions słowami, Q-163); "" = karta grywalna.
var blocked_why := ""

var _card: FateCard
var _caption: PanelContainer
var _caption_label: Label
var _hover := false


func _init() -> void:
	custom_minimum_size = Vector2(CardBits.CARD.x, H)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(p_index: int, p_state: StringName, c: Dictionary = {}, p_blocked_why := "") -> void:
	index = p_index
	state = p_state
	card_data = c
	blocked_why = p_blocked_why
	if is_node_ready():
		_build()


func _ready() -> void:
	_build()


func _build() -> void:
	UiBits.clear(self)
	_card = null
	match state:
		&"card":
			_card = FateCard.new()
			var c := card_data.duplicate()
			c["revealed"] = true
			_card.set_card(c)
			if blocked_why != "":
				_card.set_state(false, false, true)  # wyszarzona – szachownica `void`
			else:
				_card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			_card.pressed.connect(func() -> void: pressed.emit(index))
			_card.mouse_entered.connect(func() -> void: _set_hover(true))
			_card.mouse_exited.connect(func() -> void: _set_hover(false))
			add_child(_card)
			if blocked_why != "":
				_card.tooltip_text += "\n" + blocked_why  # po _ready karty (set_card ustawia podpowiedź)
			_caption = SchemBits.box(Pal.VOID_2, 3, Vector4(10, 4, 10, 4))
			_caption.position = Vector2(0, CAPTION_Y)
			_caption_label = UiBits.label("", &"LabelLabel")
			_caption_label.uppercase = true
			_caption.add_child(_caption_label)
			add_child(_caption)
			_set_hover(_hover)
		&"locked":
			add_child(_frame_box(true))
		_:
			add_child(_frame_box(false))


func _frame_box(locked: bool) -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size = CardBits.CARD
	p.size = CardBits.CARD
	if locked:
		p.add_theme_stylebox_override(&"panel", SchemBits.flat(Pal.VOID_2, 3, Vector4(16, 16, 16, 16)))
		var st := TextureRect.new()
		st.texture = UiAssets.texture(&"theme_9p_stripes_pause")
		st.stretch_mode = TextureRect.STRETCH_TILE
		st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		st.position = Vector2(3, 3)
		st.size = CardBits.CARD - Vector2(6, 6)
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(st)
		p.add_child(holder)
	else:
		var sb := StyleBoxTexture.new()
		sb.texture = UiAssets.texture(&"theme_9p_slot_dashed")
		sb.set_texture_margin_all(3)
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		sb.draw_center = false
		p.add_theme_stylebox_override(&"panel", sb)
	var l := UiBits.label(tr("UI_HAND_LOCKED") if locked else tr("UI_HAND_EMPTY"), &"LabelLabel",
		Pal.BONE_SHADE if locked else Pal.FLESH_DARK)
	l.uppercase = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_child(l)
	return p


func _set_hover(on: bool) -> void:
	_hover = on
	if _caption == null:
		return
	if blocked_why != "":
		_caption_label.text = blocked_why
		_caption_label.add_theme_color_override(&"font_color", Pal.BONE_SHADE)
		_caption.add_theme_stylebox_override(&"panel", SchemBits.flat(Pal.VOID_2, 3, Vector4(10, 4, 10, 4)))
		return
	var play := on or not (str(card_data.get("kind", "")) in ["summon", "pact"])
	_caption_label.text = tr("UI_PLAY_NOW") if play else CardBits.hand_caption(card_data)
	_caption_label.add_theme_color_override(&"font_color", Pal.VOID if play else Pal.BONE_SHADE)
	_caption.add_theme_stylebox_override(&"panel",
		SchemBits.flat(Pal.BONE if play else Pal.VOID_2, 3, Vector4(10, 4, 10, 4)))
