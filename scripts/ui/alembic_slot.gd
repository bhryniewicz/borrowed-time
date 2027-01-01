# AlembicSlot – jedna komora w ladzie ekranu Alembiku: we wnęce stoi małe naczynie – żelazna kapsuła w obręczach, za szkłem
# zielona mgła i czarna sylwetka demona (wzorzec autora 01.01.2027; art/v3/three/alembik_naczynia/; do tego dnia pikselowa
# kolba – art/v3/archiwum_alembik_naczynia/). Położenie z assets/sprites/v3/alembic_room/alembic-room.json. Bez
# przycisków – klika się samą komorę. Stany (wpis `run.alembic.chambers[]` znormalizowany przez AlembicTabScreen):
#  - `empty`   – ciemne szkło, bez poświaty,
#  - `brewing` – poziom mgły = postęp, w niej rosnący cień, słaba poświata, linia dookoła (AlembicTimer),
#  - `ready`   – pełna poświata i demon; `level` (udane ponowne destylacje) wybiera stopień 0…3: demon większy i
#                wścieklejszy, dłoń na szkle, pęknięcia, łańcuchy, dłoń na zewnątrz. Poświata stoi za naczyniem i pulsuje
#                (PULSE_S), z zaworu idą iskry; wskazane świeci mocniej, klik odbiera (AlembicWinFx).
# `charge(level)` – udana destylacja na oczach gracza: wstrząs, rozbłysk i przejście w wyższy stopień.
# Klatki mgły przenikają się w shaderze (alembic_vessel); „Ogranicz ruch” – stoi. Nic nie liczy.
class_name AlembicSlot
extends Control

signal pressed(idx: int)

const VESSEL := preload("res://shaders/alembic_vessel.gdshader")
const FRAME := Vector2(192, 184)  # naczynie na ekranie (komórka arkusza `alembic_still` ×1,5)
const FRAMES := 6  # kolumny: pętla mgły
const BREW_ROWS := 6  # wiersze 1…BREW_ROWS = poziom mgły; 0 – pusta
const ROW_READY := BREW_ROWS + 1  # gotowa bez ponownej destylacji, dalej kolejne stopnie
const TIERS := 4  # stopnie gotowej: 0, 1, 2 i 3+ udanych ponownych destylacji
const MIST_FPS := Vector2(2.4, 1.1)  # klatki/s pętli: podstawa i przyrost na stopień
const CHARGE_S := 0.55  # przejście w wyższy stopień
const CHARGE_JOLT := 5.0
const FOOT_GAP := 9.0
const CENTER_DX := 20.0  # środkowa wnęka jest namalowana w prawo od pola z alembic-room.json
const BULB := Vector2(96, 92)  # środek szkła (px naczynia) – stąd świeci
const FX_FPS := 6.0
const PULSE_S := 2.4
const GLOW := 480.0  # bok poświaty na ekranie
const GLOW_TIER := Vector2(0.10, 0.07)  # na stopień: siła i wielkość poświaty
const GLOW_WORK := 0.30
const GLOW_READY := 0.42  # do GLOW_READY + GLOW_PULSE w rytmie oddechu
const GLOW_PULSE := 0.50
const GLOW_STEP := 0.05  # poświata rośnie skokami
const GLOW_HOVER := 1.0
const HOVER_ZOOM := 1.3
const HOVER_K := 9.0  # szybkość narastania poświaty po wskazaniu
const MOTES := 9  # iskry nad gotowym naczyniem
const MOTES_TIER := 4  # na każdy stopień więcej
const MOTE_S := 2.2  # tyle leci jedna
const MOTE_RISE := 96.0
const MOTE_PX := 1.6
const DRAIN := 0.8  # przyciemnienie pustego naczynia za pokazaną wygraną

var idx := 0
var center := false
var chamber: Dictionary = {}
var _work: TextureRect
var _still: Control
var _glow: Control
var _motes: Control
var _timer: AlembicTimer
var _can := false
var _step := -1
var _mist := 0.0  # faza pętli mgły (klatki)
var _tier := 0
var _from := 0  # stopień sprzed `charge`
var _charge := 1.0  # 0…1 – postęp przejścia
var _mat := ShaderMaterial.new()
var _t := 0.0
var _hover := false
var _hover_k := 0.0
var _flare := 0.0
var _surge := 1.0  # mnożnik stałego światła w napięciu przed wydobyciem
var _home := Vector2.ZERO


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
	_glow = _layer("Glow", Vector2(GLOW, GLOW), CanvasItem.TEXTURE_FILTER_LINEAR)
	_timer = AlembicTimer.new()
	_timer.setup(size)
	add_child(_timer)
	_still = _layer("Still", FRAME, UiAssets.texture_filter(&"alembic_still"))
	_still.position = Vector2(roundf((size.x - _still.size.x) * 0.5), size.y - _still.size.y - FOOT_GAP)
	_mat.shader = VESSEL
	_mat.set_shader_parameter(&"cells", Vector2(FRAMES, BREW_ROWS + 1 + TIERS))
	_still.material = _mat
	_still.draw.connect(_draw_still)
	_glow.position = (_still.position + BULB - _glow.size * 0.5).round()
	_glow.pivot_offset = _glow.size * 0.5
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = m
	_glow.draw.connect(func() -> void:
		_glow.draw_texture_rect(UiAssets.texture(&"alembic_still_glow"), Rect2(Vector2.ZERO, _glow.size), false))
	_motes = _layer("Motes", size, CanvasItem.TEXTURE_FILTER_LINEAR)
	_motes.draw.connect(_draw_motes)
	mouse_entered.connect(func() -> void:
		if _state() == "ready":
			AudioHub.play("alembic_glass")
		_hover = true)
	mouse_exited.connect(func() -> void:
		_hover = false)


func _layer(id: String, s: Vector2, filter: CanvasItem.TextureFilter) -> Control:
	var c := Control.new()
	c.name = id
	c.size = s
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = filter
	add_child(c)
	return c


## Wygląd wg stanu komory; `can` – klik coś robi.
func sync(ch: Dictionary, can: bool) -> void:
	_flare = 0.0
	_can = can
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _can else Control.CURSOR_ARROW
	live(ch)


## Sam postęp (co ćwierć sekundy, bez przebudowy).
func live(ch: Dictionary) -> void:
	chamber = ch
	var st := _state()
	_timer.sync(st, float(ch["progress"]))
	_motes.visible = st == "ready"
	if _charge >= 1.0 or st != "ready":
		_tier = clampi(int(ch.get("level", 0)), 0, TIERS - 1)
		_charge = 1.0
	_look()
	_light(0.0)


func _state() -> String:
	return str(chamber.get("state", "empty"))


## Udana ponowna destylacja (AlembicDistillFlow): naczynie przechodzi w stopień `level`.
func charge(level: int) -> void:
	var to := clampi(level, 0, TIERS - 1)
	if to == _tier and _charge >= 1.0:
		return
	_from = _tier
	_tier = to
	_charge = 1.0 if Settings.reduce_motion else 0.0
	chamber["level"] = level
	_look()


## Światło gotowej kolby w napięciu: < 1 cofa się, > 1 wzbiera i rozlewa (AlembicWinFx).
func surge(k: float) -> void:
	_surge = k


## Środek bańki (px sceny) – stąd wychodzi wygrana.
func bulb() -> Vector2:
	return _home + _still.position + BULB


## Drżenie i wstrząs całej komory (AlembicWinFx).
func jolt(off: Vector2) -> void:
	position = _home + off.round()


## Pusta kolba przygaszona, gdy przed nią stoi wygrana.
func drained(on: bool) -> void:
	_still.modulate = Color.WHITE.lerp(Pal.VOID, DRAIN) if on else Color.WHITE


## Iskry unoszące się z szyi gotowej kolby („Ogranicz ruch” – stoją).
func _draw_motes() -> void:
	var from := _still.position + Vector2(BULB.x, 12.0)
	for i in MOTES + MOTES_TIER * _tier:
		var u := fposmod(_step / FX_FPS / MOTE_S + AlembicWinFx.rnd(i, 1.0), 1.0)
		var x := (AlembicWinFx.rnd(i, 2.0) - 0.5) * (24.0 + 60.0 * u) + sin(u * 9.0 + i) * 6.0
		var at := from + Vector2(x, 12.0 - MOTE_RISE * u)
		var col := Pal.BONE if u < 0.25 else (Pal.GRACE if u < 0.7 else Pal.GRACE_DARK)
		_motes.draw_circle(at, MOTE_PX * (1.7 if i % 3 == 0 else 1.0) * (1.0 - 0.6 * u), Color(col, 1.0 - u * u), true, -1.0, true)


## Zielony żar (0…1) przy wydobyciu (AlembicWinFx).
func flare(a: float) -> void:
	_flare = a


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if _can:
			pressed.emit(idx)


func _process(delta: float) -> void:
	_t += delta
	var s := 0 if Settings.reduce_motion else int(_t * FX_FPS)
	if s != _step:
		_step = s
		_motes.queue_redraw()
		_timer.pulse(_pulse())
	if not Settings.reduce_motion:
		_mist = fposmod(_mist + delta * (MIST_FPS.x + MIST_FPS.y * (_tier if _state() == "ready" else 0)), float(FRAMES))
	if _charge < 1.0:
		_charge = minf(1.0, _charge + delta / CHARGE_S)
		var k := 1.0 - _charge
		_flare = k * k
		jolt(Vector2(sin(_t * 91.0), cos(_t * 73.0) * 0.6) * CHARGE_JOLT * k if k > 0.0 else Vector2.ZERO)
	_look()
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
			a = minf(1.0, lerpf(GLOW_READY + GLOW_TIER.x * _tier + GLOW_PULSE * _pulse(), GLOW_HOVER, _hover_k))
	var extra := _flare
	_glow.modulate.a = minf(1.0, snappedf(a, GLOW_STEP) * _surge + extra)
	_glow.visible = _glow.modulate.a > 0.0
	_glow.scale = Vector2.ONE * (lerpf(1.0, HOVER_ZOOM, maxf(_hover_k, extra)) * maxf(1.0, _surge)
		+ GLOW_TIER.y * _tier if st == "ready" or extra > 0.0 else 0.8)
	var k := 1.0 + 0.35 * _hover_k + extra * 0.6
	_work.modulate = Color(k, k, k, maxf(room * minf(1.0, _surge), minf(1.0, extra)))
	_work.visible = _work.modulate.a > 0.0


## Oddech gotowej komory 0…1 („Ogranicz ruch” – stałe światło).
func _pulse() -> float:
	return 1.0 if Settings.reduce_motion else 0.5 - 0.5 * cos(_t * TAU / PULSE_S)


## Wiersz arkusza dla bieżącego stanu (postęp w dół do pełnego wiersza).
func _row() -> int:
	match _state():
		"brewing":
			return int(float(chamber.get("progress", 0.0)) * float(BREW_ROWS))
		"ready":
			return ROW_READY + _tier
	return 0


func _look() -> void:
	var a := _row()
	var b := a
	var k := 0.0
	match _state():
		"brewing":
			b = mini(a + 1, BREW_ROWS)
			k = float(chamber.get("progress", 0.0)) * float(BREW_ROWS) - a
		"ready":
			a = ROW_READY + _from if _charge < 1.0 else b
			k = _charge
	_mat.set_shader_parameter(&"row_a", float(a))
	_mat.set_shader_parameter(&"row_b", float(b))
	_mat.set_shader_parameter(&"row_k", clampf(k, 0.0, 1.0))
	_mat.set_shader_parameter(&"frame", _mist)


func _draw_still() -> void:
	_still.draw_texture_rect(UiAssets.texture(&"alembic_still"), Rect2(Vector2.ZERO, FRAME), false)
