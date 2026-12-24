# AlembicSlot – jedna komora w ladzie ekranu Alembiku: we wnęce stoi mały alembik (pixel art ×2, tokeny; autor
# 22.12.2026 – zamiast klatki z płomieniem). Położenie z assets/sprites/v3/alembic_room/alembic-room.json. Bez
# przycisków – klika się samą komorę. Stany (wpis `run.alembic.chambers[]` znormalizowany przez AlembicTabScreen):
#  - `locked`  – sama zaciemniona wnęka z kłódką (`level_glyph_locked`, jak na zablokowanym druku poziomu); klik
#                otwiera, a gdy nie można – kłódka trzyma (cena i powód w dymku),
#  - `empty`   – ciemna kolba bez płynu,
#  - `brewing` – poziom płynu w kolbie = postęp, bąbelki, słaba poświata; czas pokazuje AlembicTimer (linia dookoła),
#  - `ready`   – pełna, jaskrawa, bez napisu, z zieloną linią dookoła (AlembicTimer): poświata w barwie płynu stale
#                i powoli pulsuje (PULSE_S), z szyi idą iskry; wskazana świeci mocniej, klik odbiera (AlembicWinFx).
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
const CENTER_DX := 20.0  # środkowa wnęka jest namalowana w prawo od pola z alembic-room.json
const BULB := Vector2(37, 54)  # środek bańki (px klatki) – stąd świeci
const FX_FPS := 6.0
const PULSE_S := 2.4
const GLOW := 480.0  # bok poświaty na ekranie (skok 8 px jak malowane tło)
const GLOW_WORK := 0.30
const GLOW_READY := 0.42  # do GLOW_READY + GLOW_PULSE w rytmie oddechu
const GLOW_PULSE := 0.50
const GLOW_STEP := 0.05  # poświata rośnie skokami
const GLOW_HOVER := 1.0
const HOVER_ZOOM := 1.3
const HOVER_K := 9.0  # szybkość narastania poświaty po wskazaniu
const MOTES := 9  # iskry nad gotową kolbą
const MOTE_S := 2.2  # tyle leci jedna
const MOTE_RISE := 96.0
const MOTE_PX := 3.0
const DRAIN := 0.8  # przyciemnienie pustej kolby za pokazaną wygraną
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
var _motes: Control
var _timer: AlembicTimer
var _can := false
var _step := -1
var _t := 0.0
var _hover := false
var _hover_k := 0.0
var _flare := 0.0
var _surge := 1.0  # mnożnik stałego światła w napięciu przed wydobyciem
var _home := Vector2.ZERO
var _freed := false  # kłódka oddana animacji odblokowania


func setup(index: int, geo: Dictionary) -> void:
	idx = index
	center = str(geo["key"]) == "c"
	name = "Chamber_%d" % index
	position = Vector2(geo["pos"][0], geo["pos"][1]).round()
	if center:
		position.x += CENTER_DX
	size = Vector2(geo["size"][0], geo["size"][1]).round()
	_home = position
	mouse_filter = Control.MOUSE_FILTER_STOP
	_work = UiAssets.sprite(&"alembic_slot_work_c" if center else &"alembic_slot_work_side")
	if center:
		_work.position = (Vector2(geo["work_pos"][0], geo["work_pos"][1]) - position).round()
	add_child(_work)
	_timer = AlembicTimer.new()
	_timer.setup(size)
	add_child(_timer)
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
	_motes = _layer("Motes", size, CanvasItem.TEXTURE_FILTER_NEAREST)
	_motes.draw.connect(_draw_motes)
	mouse_entered.connect(func() -> void:
		if _state() == "ready":
			AudioHub.play("alembic_glass")
		_set_hover(true))
	mouse_exited.connect(func() -> void:
		_set_hover(false))


func _layer(id: String, s: Vector2, filter: CanvasItem.TextureFilter) -> Control:
	var c := Control.new()
	c.name = id
	c.size = s
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = filter
	add_child(c)
	return c


## Wygląd wg stanu komory. `act`: {on – klik coś robi, tip – co albo dlaczego nie}.
func sync(ch: Dictionary, act: Dictionary) -> void:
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
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _can else Control.CURSOR_ARROW
	_set_hover(_hover)
	live(ch)


## Sam postęp i licznik (co ćwierć sekundy, bez przebudowy).
func live(ch: Dictionary) -> void:
	chamber = ch
	var st := _state()
	_timer.sync(st, float(ch["progress"]), SurvivorBits.mmss(float(ch["eta_s"])))
	_motes.visible = st == "ready"
	_still.queue_redraw()
	_light(0.0)


func _state() -> String:
	return str(chamber.get("state", "empty"))


## Światło gotowej kolby w napięciu: < 1 cofa się, > 1 wzbiera i rozlewa (AlembicWinFx).
func surge(k: float) -> void:
	_surge = k


## Środek bańki (px sceny) – stąd wychodzi wygrana.
func bulb() -> Vector2:
	return _home + _still.position + BULB * PX


## Drżenie i wstrząs całej komory (AlembicWinFx).
func jolt(off: Vector2) -> void:
	position = _home + off.round()


## Pusta kolba przygaszona, gdy przed nią stoi wygrana.
func drained(on: bool) -> void:
	_still.modulate = Color.WHITE.lerp(Pal.VOID, DRAIN) if on else Color.WHITE


## Iskry unoszące się z szyi gotowej kolby (kwadraty na siatce; „Ogranicz ruch” – stoją).
func _draw_motes() -> void:
	var from := _still.position + Vector2(BULB.x * PX, 24.0)
	for i in MOTES:
		var u := fposmod(_step / FX_FPS / MOTE_S + AlembicWinFx.rnd(i, 1.0), 1.0)
		var x := (AlembicWinFx.rnd(i, 2.0) - 0.5) * (24.0 + 60.0 * u) + sin(u * 9.0 + i) * 6.0
		var at := from + Vector2(x, 12.0 - MOTE_RISE * u)
		var col := Pal.BONE if u < 0.25 else (Pal.GRACE if u < 0.7 else Pal.GRACE_DARK)
		_motes.draw_rect(Rect2(at.snappedf(MOTE_PX), Vector2.ONE * MOTE_PX * (2.0 if u < 0.6 and i % 3 == 0 else 1.0)), col)


## Kłódka oddana animacji odblokowania; wnęka jeszcze ciemna.
func release_lock() -> void:
	_freed = true
	lock.visible = false
	tooltip_text = ""


## Odsłonięcie po otwarciu: 0 – ciemna wnęka, 1 – jasna, z pustym alembikiem (AlembicUnlock).
func show_still(k: float) -> void:
	_shade.modulate.a = 1.0 - k
	_still.visible = k > 0.0
	_still.modulate.a = k
	_still.queue_redraw()


## Zielony żar (0…1) – otwarcie komory (AlembicUnlock) i wydobycie (AlembicWinFx).
func flare(a: float) -> void:
	_flare = a


func _set_hover(on: bool) -> void:
	_hover = on
	var st := _state()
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
	var s := 0 if Settings.reduce_motion else int(_t * FX_FPS)
	if s != _step:
		_step = s
		_still.queue_redraw()
		_motes.queue_redraw()
		_timer.pulse(_pulse())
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
	var extra := _flare
	_glow.modulate.a = minf(1.0, snappedf(a, GLOW_STEP) * _surge + extra)
	_glow.visible = _glow.modulate.a > 0.0
	_glow.scale = Vector2.ONE * (lerpf(1.0, HOVER_ZOOM, maxf(_hover_k, extra)) * maxf(1.0, _surge)
		if st == "ready" or extra > 0.0 else 0.8)
	var k := 1.0 + 0.35 * _hover_k + extra * 0.6
	_work.modulate = Color(k, k, k, maxf(room * minf(1.0, _surge), minf(1.0, extra)))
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
