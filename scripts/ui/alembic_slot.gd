# AlembicSlot – jedna przegroda (komora) w ladzie ekranu Alembiku (makieta A2 „relikwiarz-klatka”, wybór autora
# 21.12.2026). Położenie z assets/sprites/v3/alembic_room/alembic-room.json. Bez przycisków i podpisów
# (autor 21.12.2026) – klika się samą przegrodę. Stany (wpis `run.alembic.chambers[]` znormalizowany przez
# AlembicTabScreen):
#  - `locked`  – drzwiczki z łańcuchem; nad nimi plakietka ceny w Duszach; klik otwiera (powód blokady w dymku),
#  - `empty`   – puste, ciemne wnętrze; klik nic nie robi,
#  - `brewing` – zielone wnętrze, klatka z płomieniem rosnącym z postępem (sześć nitów), na stopie `m:ss`,
#  - `ready`   – pełny płomień, poświata wylewa się z przegrody i pulsuje (PULSE_S); bez licznika i liczb; klik zbiera.
# Światło warzącej klatki mruga skokowo (FX_FPS); „Ogranicz ruch” – stoi. Nic nie liczy.
class_name AlembicSlot
extends Control

signal pressed(idx: int)

const CAGE := Vector2(200, 208)
const STEPS := 6  # klatki 0–6 = zapalone nity, READY_FRAME = gotowe
const READY_FRAME := 7
const FOOT_GAP := 4.0
const PLATE_C := Vector2(100, 189)  # środek tabliczki stopy (px klatki)
const FX_FPS := 6.0
const BURST_S := 0.6
const PULSE_S := 1.4  # oddech światła gotowej przegrody
const HALO := 2.3  # poświata gotowej (× klatka) – wychodzi na kamień wokół
const FLAME_C := Vector2(100, 134)  # środek płomienia (px klatki)

var idx := 0
var center := false
var chamber: Dictionary = {}
var _work: TextureRect
var _cage: Control
var _plate: Label
var _door: TextureRect
var _price: Control
var _state_label: Label
var _can := false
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
	_plate = UiBits.label("", &"LabelTitle", Pal.BONE)
	_plate.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cage.add_child(_plate)
	if not center:
		_door = UiAssets.sprite(StringName("alembic_slot_door_%s" % str(geo["key"])))
		add_child(_door)
	_state_label = _shadowed(&"LabelTitle", Pal.FLESH_DARK)
	_state_label.size = size
	add_child(_state_label)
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


## Wygląd wg stanu komory. `act`: {on – klik coś robi, tip – co albo dlaczego nie}; `price`: {souls, ok} plakietki
## nad drzwiczkami albo {}.
func sync(ch: Dictionary, act: Dictionary, price: Dictionary) -> void:
	chamber = ch
	var st := str(ch["state"])
	var lit := st == "brewing" or st == "ready"
	_work.visible = lit
	_cage.visible = lit
	if _door != null:
		_door.visible = st == "locked"
	_state_label.visible = st == "empty"
	_state_label.text = tr("UI_ALEMBIC_TAB_STATE_EMPTY")
	_plate.visible = st == "brewing"
	tooltip_text = "%s · %s" % [tr("UI_ALEMBIC_TAB_CHAMBER_FMT").format({"n": AlembicTabScreen.ROMAN[idx % 3]}),
		tr("UI_ALEMBIC_TAB_STATE_%s" % st.to_upper())]
	if str(act["tip"]) != "":
		tooltip_text += "\n%s" % str(act["tip"])
	_can = bool(act["on"])
	_set_price(price)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _can else Control.CURSOR_ARROW
	_set_hover(_hover)
	live(ch)


## Sam postęp i licznik (co ćwierć sekundy, bez przebudowy).
func live(ch: Dictionary) -> void:
	chamber = ch
	var st := str(ch["state"])
	if st != "brewing" and st != "ready":
		return
	_plate.text = SurvivorBits.mmss(float(ch["eta_s"]))
	var tw := _plate.get_minimum_size()
	_plate.size = tw
	_plate.position = (PLATE_C - Vector2(tw.x * 0.5, tw.y * 0.5 + 1.0)).round()
	_cage.queue_redraw()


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


## Rozbłysk po zebraniu.
func burst() -> void:
	if not Settings.reduce_motion:
		_burst = BURST_S


func _set_hover(on: bool) -> void:
	_hover = on
	var lift := on and _can
	var tint := Color(1.18, 1.16, 1.16) if lift else Color.WHITE  # rozjaśnienie najechanej przegrody
	_cage.self_modulate = tint
	if _door != null:
		_door.self_modulate = tint


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if _can:
			pressed.emit(idx)
		elif str(chamber.get("state", "")) == "locked":
			AudioHub.play("ui_error")


func _process(delta: float) -> void:
	_t += delta
	_burst = maxf(0.0, _burst - delta)
	var ready_now := str(chamber.get("state", "")) == "ready"
	_work.modulate = Color.WHITE * (1.0 + _burst / BURST_S)
	if ready_now:  # zieleń wnętrza jaśnieje nieco bardziej niż kamień (bez neonu)
		_work.modulate *= Color(1.0 + 0.12 * _pulse(), 1.05 + 0.23 * _pulse(), 1.0 + 0.12 * _pulse())
	_work.modulate.a = 1.0
	var s := 0 if Settings.reduce_motion else int(_t * FX_FPS)
	if (s != _step or _burst > 0.0 or ready_now) and _cage.visible:
		_step = s
		_cage.get_node("Glow").queue_redraw()


## Oddech gotowej przegrody 0…1 („Ogranicz ruch” – stałe pełne światło).
func _pulse() -> float:
	return 1.0 if Settings.reduce_motion else 0.5 - 0.5 * cos(_t * TAU / PULSE_S)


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
	if str(chamber.get("state", "")) == "ready":
		var src := Rect2(Vector2(CAGE.x * READY_FRAME, 0), CAGE)
		var halo := CAGE * (HALO + 0.15 * _pulse())
		glow.draw_texture_rect_region(UiAssets.texture(&"alembic_cage_glow"),
			Rect2(FLAME_C - FLAME_C / CAGE * halo, halo), src, Color(1, 1, 1, 0.30 + 0.55 * _pulse()))
		a = 0.6 + 0.4 * _pulse()
	a = minf(1.0, a + _burst / BURST_S)
	glow.draw_texture_rect_region(UiAssets.texture(&"alembic_cage_glow"), Rect2(Vector2.ZERO, CAGE),
		Rect2(Vector2(CAGE.x * _frame(), 0), CAGE), Color(1, 1, 1, a))
