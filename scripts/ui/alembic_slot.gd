# AlembicSlot – jedna przegroda (komora) w ladzie ekranu Alembiku (makieta A2 „relikwiarz-klatka”, wybór autora
# 21.12.2026). Położenie z assets/sprites/v3/alembic_room/alembic-room.json; pod przegrodą kamienny przycisk
# (SlimStoneButton) albo podpis. Stany (wpis `run.alembic.chambers[]` znormalizowany przez AlembicTabScreen):
#  - `locked`  – drzwiczki z łańcuchem; nad nimi plakietka ceny w Duszach, przycisk OTWÓRZ (powód blokady),
#  - `empty`   – puste, ciemne wnętrze; gdy ktoś czeka – przycisk WŁÓŻ,
#  - `brewing` – zielone wnętrze, klatka z płomieniem rosnącym z postępem (sześć nitów), na stopie `m:ss`,
#  - `ready`   – pełny płomień, na stopie wynik (ikona + liczba), przycisk ZBIERZ; klik w klatkę też zbiera.
# Światło klatki mruga skokowo (FX_FPS); „Ogranicz ruch” – stoi. Nic nie liczy.
class_name AlembicSlot
extends Control

signal pressed(idx: int)

const CAGE := Vector2(200, 208)
const STEPS := 6  # klatki 0–6 = zapalone nity, READY_FRAME = gotowe
const READY_FRAME := 7
const FOOT_GAP := 4.0
const PLATE_C := Vector2(100, 189)  # środek tabliczki stopy (px klatki)
const BTN_Y := 966.0
const BTN_H := 75.0
const FX_FPS := 6.0
const BURST_S := 0.6

var idx := 0
var center := false
var chamber: Dictionary = {}
var _work: TextureRect
var _cage: Control
var _icon: TextureRect
var _plate: Label
var _door: TextureRect
var _price: Control
var _state_label: Label
var _button: SlimStoneButton
var _under: Label
var _step := -1
var _t := 0.0
var _burst := 0.0
var _hover := false


func setup(index: int, geo: Dictionary) -> void:
	idx = index
	center = str(geo["key"]) == "c"
	name = "Chamber_%d" % index
	position = Vector2(geo["pos"][0], geo["pos"][1]).round()
	size = Vector2(geo["size"][0], geo["size"][1]).round()
	mouse_filter = Control.MOUSE_FILTER_STOP
	_work = UiAssets.sprite(&"alembic_slot_work_c" if center else &"alembic_slot_work_side")
	if center:
		_work.position = (Vector2(geo["work_pos"][0], geo["work_pos"][1]) - position).round()
	add_child(_work)
	_cage = Control.new()
	_cage.name = "Cage"
	_cage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cage.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_cage.size = CAGE
	_cage.position = Vector2(roundf((size.x - CAGE.x) * 0.5), size.y - CAGE.y - FOOT_GAP)
	_cage.draw.connect(_draw_cage)
	add_child(_cage)
	var glow := Control.new()
	glow.name = "Glow"
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	glow.size = CAGE
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = m
	glow.draw.connect(_draw_glow.bind(glow))
	_cage.add_child(glow)
	_icon = UiAssets.boxed(&"icon_soul", Vector2(22, 22))
	_cage.add_child(_icon)
	_plate = UiBits.label("", &"LabelTitle", Pal.BONE)
	_plate.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cage.add_child(_plate)
	if not center:
		_door = UiAssets.sprite(StringName("alembic_slot_door_%s" % str(geo["key"])))
		add_child(_door)
	_state_label = _shadowed(&"LabelTitle", Pal.FLESH_DARK)
	_state_label.size = size
	add_child(_state_label)
	_under = _shadowed(&"LabelTitle", Pal.FLESH)
	_under.position = Vector2(-20, BTN_Y - position.y)
	_under.size = Vector2(size.x + 40, 48)
	add_child(_under)
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))


static func _shadowed(variation: StringName, col: Color) -> Label:
	var l := UiBits.label("", variation, col)
	l.uppercase = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override(&"font_shadow_color", Pal.INK)
	l.add_theme_constant_override(&"shadow_offset_x", 2)
	l.add_theme_constant_override(&"shadow_offset_y", 2)
	return l


## Wygląd wg stanu komory. `button`: {name, text, enabled, primary, tip} albo {} (bez przycisku); `price`:
## {souls, ok} plakietki nad drzwiczkami albo {}; `under` – podpis zamiast przycisku.
func sync(ch: Dictionary, button: Dictionary, price: Dictionary, under: String) -> void:
	chamber = ch
	var st := str(ch["state"])
	var lit := st == "brewing" or st == "ready"
	_work.visible = lit
	_cage.visible = lit
	if _door != null:
		_door.visible = st == "locked"
	_state_label.visible = st == "empty"
	_state_label.text = tr("UI_ALEMBIC_TAB_STATE_EMPTY")
	_under.text = under
	tooltip_text = "%s · %s" % [tr("UI_ALEMBIC_TAB_CHAMBER_FMT").format({"n": AlembicTabScreen.ROMAN[idx % 3]}),
		tr("UI_ALEMBIC_TAB_STATE_%s" % st.to_upper())]
	_set_button(button)
	_set_price(price)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if bool(button.get("enabled", false)) \
		else Control.CURSOR_ARROW
	live(ch)


## Sam postęp i licznik (co ćwierć sekundy, bez przebudowy).
func live(ch: Dictionary) -> void:
	chamber = ch
	var st := str(ch["state"])
	if st != "brewing" and st != "ready":
		return
	_icon.visible = st == "ready"
	if st == "ready":
		UiAssets.fit(_icon, AlembicTabScreen.result_icon(str(ch["result"])), Vector2(22, 22))
		_plate.text = "+%d" % (int(ch["souls"]) if int(ch["souls"]) > 0 else 1)
	else:
		_plate.text = SurvivorBits.mmss(float(ch["eta_s"]))
	var tw := _plate.get_minimum_size()
	var iw := 28.0 if st == "ready" else 0.0
	_icon.position = (PLATE_C - Vector2((tw.x + iw) * 0.5, 11)).round()
	_plate.size = tw
	_plate.position = (PLATE_C - Vector2((tw.x + iw) * 0.5 - iw, tw.y * 0.5 + 1.0)).round()
	_cage.queue_redraw()


func _set_button(b: Dictionary) -> void:
	if _button != null and (b.is_empty() or _button.name != str(b["name"])):
		_button.name = "Old"
		_button.queue_free()
		_button = null
	if b.is_empty():
		return
	if _button == null:
		_button = SlimStoneButton.make_slim(str(b["text"]), Vector2(size.x + PlaqueButton.SHADOW, BTN_H))
		_button.name = str(b["name"])
		_button.focus_mode = Control.FOCUS_NONE
		_button.pressed.connect(func() -> void: pressed.emit(idx))
		add_child(_button)
	_button.text = str(b["text"])
	_button.disabled = not bool(b["enabled"])
	_button.primary = bool(b.get("primary", false))
	_button.tooltip_text = str(b.get("tip", ""))
	var w := size.x + PlaqueButton.SHADOW
	for style: StringName in [&"LabelPlaque", &"LabelTitle", &"LabelLabel"]:  # największy styl, który się mieści
		_button.text_style = style
		if _button.needed_width() <= w + 24.0:
			break
	_button.custom_minimum_size = Vector2(maxf(w, _button.needed_width()), BTN_H + PlaqueButton.SHADOW)
	_button.reset_size()
	_button.position = Vector2(roundf((size.x + PlaqueButton.SHADOW - _button.size.x) * 0.5), BTN_Y - position.y)


## Plakietka ceny na nadprożu nad drzwiczkami: ikona Dusz + liczba (brak środków – `alarm`).
func _set_price(p: Dictionary) -> void:
	if _price != null:
		_price.queue_free()
		_price = null
	if p.is_empty():
		return
	var box := J4Box.make([[Pal.INK, 3], [Pal.SCAB_DARK, 1]], Pal.VOID_2, 4, Vector4(16, 6, 16, 6))
	box.name = "Price"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := UiBits.hbox(10)
	row.add_child(UiAssets.boxed(&"side_cur_v6_soul", Vector2(34, 34)))
	var l := UiBits.label(str(int(p["souls"])), &"LabelPlaque", Pal.BONE if bool(p["ok"]) else Pal.ALARM)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	box.add_child(row)
	add_child(box)
	box.reset_size()
	box.position = Vector2(roundf((size.x - box.get_combined_minimum_size().x) * 0.5), -30)
	_price = box


## Plakietka i drzwiczki oddane animacji odblokowania.
func take_price() -> Control:
	var p := _price
	_price = null
	if _door != null:
		_door.visible = false
	return p


## Rozbłysk po włożeniu / zebraniu.
func burst() -> void:
	if not Settings.reduce_motion:
		_burst = BURST_S


func _set_hover(on: bool) -> void:
	_hover = on
	var lift := on and mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND
	var tint := Color(1.18, 1.16, 1.16) if lift else Color.WHITE  # rozjaśnienie najechanej przegrody
	_cage.self_modulate = tint
	if _door != null:
		_door.self_modulate = tint


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if _button != null and not _button.disabled:
			pressed.emit(idx)


func _process(delta: float) -> void:
	_t += delta
	_burst = maxf(0.0, _burst - delta)
	_work.modulate = Color.WHITE * (1.0 + _burst / BURST_S)
	_work.modulate.a = 1.0
	var s := 0 if Settings.reduce_motion else int(_t * FX_FPS)
	if (s != _step or _burst > 0.0) and _cage.visible:
		_step = s
		_cage.get_node("Glow").queue_redraw()


func _frame() -> int:
	return READY_FRAME if str(chamber.get("state", "")) == "ready" \
		else clampi(int(float(chamber.get("progress", 0.0)) * float(STEPS + 1)), 0, STEPS)


func _draw_cage() -> void:
	if not chamber.is_empty():
		_cage.draw_texture_rect_region(UiAssets.texture(&"alembic_cage"), Rect2(Vector2.ZERO, CAGE),
			Rect2(Vector2(CAGE.x * _frame(), 0), CAGE))


func _draw_glow(glow: Control) -> void:
	if chamber.is_empty():
		return
	var a := 0.85 if Settings.reduce_motion else 0.72 + 0.28 * absf(sin(float(_step + idx * 3) * 1.7))
	a = minf(1.0, a + _burst / BURST_S)
	glow.draw_texture_rect_region(UiAssets.texture(&"alembic_cage_glow"), Rect2(Vector2.ZERO, CAGE),
		Rect2(Vector2(CAGE.x * _frame(), 0), CAGE), Color(1, 1, 1, a))
