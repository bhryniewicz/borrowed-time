# AlembicSlot – jedna komora w ladzie ekranu Alembiku: we wnęce stoi mały alembik (pixel art ×2, tokeny; autor
# 22.12.2026 – zamiast klatki z płomieniem). Położenie z assets/sprites/v3/alembic_room/alembic-room.json. Bez
# przycisków – klika się samą komorę. Stany (wpis `run.alembic.chambers[]` znormalizowany przez AlembicTabScreen):
#  - `locked`  – sama zaciemniona wnęka z kłódką (`level_glyph_locked`, jak na zablokowanym druku poziomu), nad nią
#                plakietka ceny w Duszach (tylko następna do kupienia); klik otwiera, a gdy nie można – kłódka trzyma
#                (powód w dymku),
#  - `empty`   – ciemna kolba bez płynu; po wskazaniu napis PUSTA,
#  - `brewing` – poziom płynu w kolbie = postęp, bąbelki, słaba poświata; po wskazaniu nad komorą `m:ss`,
#  - `ready`   – pełna, jaskrawa, poświata pulsuje (PULSE_S); wskazana świeci mocniej, klik odbiera.
# Klatki zmieniają się skokowo (FX_FPS); „Ogranicz ruch” – stoi. Nic nie liczy.
class_name AlembicSlot
extends Control

signal pressed(idx: int)

const FRAME := Vector2(96, 92)  # klatka `alembic_still`
const PX := 2.0
const FRAMES := 4  # kolumny: klatki bąbelków
const LEVELS := 36  # wiersze 1…LEVELS = poziom płynu; 0 – pusta
const ROW_READY := LEVELS + 1
const FOOT_GAP := 9.0
const BULB := Vector2(37, 54)  # środek bańki (px klatki) – stąd świeci
const FX_FPS := 6.0
const BURST_S := 0.6
const PULSE_S := 1.6
const GLOW := 480.0  # bok poświaty na ekranie (skok 8 px jak malowane tło)
const GLOW_WORK := 0.30
const GLOW_READY := 0.62  # do GLOW_READY + GLOW_PULSE w rytmie oddechu
const GLOW_PULSE := 0.22
const GLOW_HOVER := 1.0
const HOVER_ZOOM := 1.3
const HOVER_K := 9.0  # szybkość narastania poświaty po wskazaniu
const CAPTION_Y := 760.0  # napis po wskazaniu, na nadprożu (px pola)
const LOCK := 126.0
const LOCK_Y := 60.0
const SHADE_A := 0.62  # zaciemnienie zamkniętej wnęki
const SHADE_PAD := Vector4(14, 8, 14, 10)  # otwór wnęki w polu komory: lewo, góra, prawo, dół
const SHADE_STEP := 9.0  # schodki łuku wnęki

var idx := 0
var center := false
var chamber: Dictionary = {}
var lock: TextureRect
var _work: TextureRect
var _still: Control
var _shade: Control
var _glow: Control
var _price: Control
var _caption: Label
var _can := false
var _step := -1
var _t := 0.0
var _burst := 0.0
var _hover := false
var _hover_k := 0.0
var _flare := 0.0
var _quiet := false
var _freed := false  # kłódka oddana animacji odblokowania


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
	_still = _layer("Still", FRAME * PX, CanvasItem.TEXTURE_FILTER_NEAREST)
	_still.position = Vector2(roundf((size.x - _still.size.x) * 0.5), size.y - _still.size.y - FOOT_GAP)
	_still.draw.connect(_draw_still)
	_glow = _layer("Glow", Vector2(GLOW, GLOW), CanvasItem.TEXTURE_FILTER_NEAREST)
	_glow.position = (_still.position + BULB * PX - _glow.size * 0.5).round()
	_glow.pivot_offset = _glow.size * 0.5
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = m
	_glow.draw.connect(func() -> void:
		_glow.draw_texture_rect(UiAssets.texture(&"alembic_still_glow"), Rect2(Vector2.ZERO, _glow.size), false))
	_shade = _layer("Shade", size, CanvasItem.TEXTURE_FILTER_NEAREST)
	_shade.draw.connect(_draw_shade)
	lock = LevelPaper.art(LevelPaper.scaled(&"level_glyph_locked", Vector2i(LOCK, LOCK)),
		Rect2(roundf((size.x - LOCK) * 0.5), LOCK_Y, LOCK, LOCK))
	lock.name = "Lock"
	lock.pivot_offset = Vector2(LOCK * 0.5, LOCK * 0.2)
	add_child(lock)
	_caption = UiBits.label("", &"LabelTitle", Pal.BONE)
	_caption.name = "Caption"
	_caption.uppercase = true
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.add_theme_color_override(&"font_outline_color", Pal.VOID_DEEP)
	_caption.add_theme_constant_override(&"outline_size", 8)
	_caption.position = Vector2(0, CAPTION_Y - position.y)
	_caption.size.x = size.x
	_caption.visible = false
	add_child(_caption)
	mouse_entered.connect(func() -> void:
		if _state() == "ready":
			AudioHub.play("ui_hover")
		_set_hover(true))
	mouse_exited.connect(func() -> void:
		_quiet = false
		_set_hover(false))


func _layer(id: String, s: Vector2, filter: CanvasItem.TextureFilter) -> Control:
	var c := Control.new()
	c.name = id
	c.size = s
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = filter
	add_child(c)
	return c


## Wygląd wg stanu komory. `act`: {on – klik coś robi, tip – co albo dlaczego nie}; `price`: {souls, ok} plakietki
## nad zamkniętą komorą albo {}.
func sync(ch: Dictionary, act: Dictionary, price: Dictionary) -> void:
	if _state() != str(ch["state"]):  # świeżo opróżniona: nad komorą wisi napis łupu, bez PUSTA do ponownego wskazania
		_quiet = str(ch["state"]) == "empty"
	chamber = ch
	_freed = false
	_flare = 0.0
	var shut := _state() == "locked"
	lock.visible = shut
	_still.visible = not shut
	_still.modulate.a = 1.0
	_shade.visible = shut
	_shade.modulate.a = 1.0
	tooltip_text = "%s · %s\n%s" % [tr("UI_ALEMBIC_TAB_CHAMBER_FMT").format({"n": AlembicTabScreen.ROMAN[idx % 3]}),
		tr("UI_ALEMBIC_TAB_STATE_LOCKED"), str(act["tip"])] if shut else ""
	_can = bool(act["on"])
	_set_price(price)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _can else Control.CURSOR_ARROW
	_set_hover(_hover)
	live(ch)


## Sam postęp i licznik (co ćwierć sekundy, bez przebudowy).
func live(ch: Dictionary) -> void:
	chamber = ch
	match _state():
		"brewing":
			_caption.text = SurvivorBits.mmss(float(ch["eta_s"]))
			_caption.add_theme_color_override(&"font_color", Pal.BONE)
		"empty":
			_caption.text = tr("UI_ALEMBIC_TAB_STATE_EMPTY")
			_caption.add_theme_color_override(&"font_color", Pal.FLESH)
	_still.queue_redraw()
	_light(0.0)


func _state() -> String:
	return str(chamber.get("state", "empty"))


## Plakietka ceny nad kłódką: ikona Dusz + liczba (brak środków – `alarm`).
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
	box.position = Vector2(roundf((size.x - box.get_combined_minimum_size().x) * 0.5), -42)
	_price = box


## Plakietka i kłódka oddane animacji odblokowania; wnęka jeszcze ciemna.
func take_price() -> Control:
	var p := _price
	_price = null
	_freed = true
	lock.visible = false
	_caption.visible = false
	tooltip_text = ""
	return p


## Odsłonięcie po otwarciu: 0 – ciemna wnęka, 1 – jasna, z pustym alembikiem (AlembicUnlock).
func show_still(k: float) -> void:
	_shade.modulate.a = 1.0 - k
	_still.visible = k > 0.0
	_still.modulate.a = k
	_still.queue_redraw()


## Zielony żar po otwarciu komory (0…1) – steruje AlembicUnlock.
func flare(a: float) -> void:
	_flare = a


## Rozbłysk po odebraniu.
func burst() -> void:
	if not Settings.reduce_motion:
		_burst = BURST_S


func _set_hover(on: bool) -> void:
	_hover = on
	var st := _state()
	_caption.visible = on and (st == "brewing" or st == "empty") and not _freed and not _quiet
	var lift := on and _can and st == "locked"
	lock.self_modulate = Color(1.2, 1.18, 1.18) if lift else Color.WHITE  # kłódka, na którą stać, jaśnieje


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if _can:
			pressed.emit(idx)
		elif _state() == "locked" and not _freed:
			LevelPaper.jolt(lock)


func _process(delta: float) -> void:
	_t += delta
	_burst = maxf(0.0, _burst - delta)
	var s := 0 if Settings.reduce_motion else int(_t * FX_FPS)
	if s != _step:
		_step = s
		_still.queue_redraw()
	_light(delta)


## Światło komory: malowana zieleń wnęki i poświata kolby wg stanu, wskazania i rozbłysku.
func _light(delta: float) -> void:
	var st := _state()
	var aim := 1.0 if _hover and st == "ready" else 0.0
	_hover_k = aim if Settings.reduce_motion or delta <= 0.0 else move_toward(_hover_k, aim, delta * HOVER_K)
	var room := 0.0
	var a := 0.0
	match st:
		"brewing":
			room = 0.45
			a = GLOW_WORK * (0.9 + 0.1 * absf(sin(float(_step + idx * 3) * 1.7)))
		"ready":
			room = 1.0
			a = lerpf(GLOW_READY + GLOW_PULSE * _pulse(), GLOW_HOVER, _hover_k)
	var extra := maxf(_burst / BURST_S, _flare)
	_glow.modulate.a = minf(1.0, a + extra)
	_glow.visible = _glow.modulate.a > 0.0
	_glow.scale = Vector2.ONE * (lerpf(1.0, HOVER_ZOOM, maxf(_hover_k, extra)) if st == "ready" or extra > 0.0 else 0.8)
	var k := 1.0 + 0.35 * _hover_k + extra * 0.6
	_work.modulate = Color(k, k, k, maxf(room, minf(1.0, extra)))
	_work.visible = _work.modulate.a > 0.0


## Oddech gotowej komory 0…1 („Ogranicz ruch” – stałe światło).
func _pulse() -> float:
	return 1.0 if Settings.reduce_motion else 0.5 - 0.5 * cos(_t * TAU / PULSE_S)


func _row() -> int:
	match _state():
		"brewing":
			return clampi(1 + int(float(chamber.get("progress", 0.0)) * float(LEVELS)), 1, LEVELS)
		"ready":
			return ROW_READY
	return 0


func _draw_still() -> void:
	_still.draw_texture_rect_region(UiAssets.texture(&"alembic_still"), Rect2(Vector2.ZERO, FRAME * PX),
		Rect2(FRAME * Vector2(posmod(_step + idx, FRAMES), _row()), FRAME))


## Cień w otworze wnęki – kształt schodkowego łuku z malowanego tła.
func _draw_shade() -> void:
	var r := Rect2(SHADE_PAD.x, SHADE_PAD.y, size.x - SHADE_PAD.x - SHADE_PAD.z, size.y - SHADE_PAD.y - SHADE_PAD.w)
	var col := Color(Pal.VOID_DEEP, SHADE_A)
	for i in 3:
		var inset := SHADE_STEP * float(3 - i)
		_shade.draw_rect(Rect2(r.position + Vector2(inset, SHADE_STEP * i), Vector2(r.size.x - inset * 2.0, SHADE_STEP)), col)
	_shade.draw_rect(Rect2(r.position + Vector2(0, SHADE_STEP * 3.0), r.size - Vector2(0, SHADE_STEP * 3.0)), col)
