# Zjazd na niższe piętro (25.12.2026, zdarzenie `floor_transition`), na cały ekran: kamera cofa się z sali do kabiny
# windy, krata się zamyka, szyb jedzie w górę (okna mijanych pięter, przeciwwaga, dźwigary, duchy), strzałka idzie na
# nowe piętro, na tabliczce przeskakuje numer, wpada podstemplowane zlecenie, krata się otwiera i kamera wchodzi
# w otwór – za nim jest już prawdziwa gra (wycięta w CanvasGroup – shaders/group_hole.gdshader), więc nic nie
# podmienia się na końcu.
# Scena ma współrzędne 1920×1080, liczone od środka ekranu; inne proporcje dostają dalszy ciąg szybu.
# Pauzę piasku trzyma i zdejmuje logika. Klik, Enter, spacja = `skip_transition`. „Ogranicz ruch”: ściemnienie.
extends Control

signal covered  # stary obraz zasłonięty – pora na nowe tło

const TAPES := preload("res://scripts/ui/transitions/_tapes.gd")
const STAGE := Vector2(1920, 1080)
const FIELD_X := 260.0  # układ grafik kabiny (pole 1401 px) w scenie 1920
## Części czasu przejścia.
const SHUT := 0.16  # krata zamknięta
const STOP := 0.70  # winda staje
const UNLOCK := 0.78  # krata zaczyna się otwierać
const OPENED := 0.88
const WALK := 0.85  # kamera rusza w otwór
const ZOOM := 4.4  # przy tym zbliżeniu otwór kabiny jest większy od ekranu
const FOLD_S := 0.1  # pominięcie
const FADE_S := 0.12  # „Ogranicz ruch”
const MAX_STEP := 1.0 / 15.0
const TRAVEL := 2160.0  # px szybu; wielokrotność kafla ściany
const RAMP := 0.28  # część jazdy na rozpęd i na hamowanie
const FAST := 1.6  # liny i przeciwwaga względem ściany
const NEAR := 1.5  # dźwigar
const MIST := 1.35
const HOLE := Rect2(713, 300, 492, 534)  # otwór kabiny
## Kratki kabiny (×3) – drgania zapisane w taśmie, dla części rysowanych osobno.
const SHAKE_X: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, -1, 0, 0, 0, 0, 0, 0, 0, 0, 0]
const SHAKE_Y: Array[int] = [0, 0, 0, 0, 0, 0, 1, -2, 2, 0, 1, 1, 0, -1, 0, 4, -2, 1, 0, 0, 0, 0, 0, 0]
const BLINK: Array[int] = [7, 11, 15]
const PX := 3.0
const CABIN_AT := Vector2(105, 0)
const BACK_AT := Vector2(145, 92)
const DIAL_AT := Vector2(167, 14)
const PLATE_AT := Vector2(131, 288)
const NUMBER := Rect2(50, 8, 104, 20)
const TITLE := Rect2(7, 32, 190, 25)
const RAIL_X: Array[float] = [109.0, 343.0]
const SPARK_AT: Array[Vector2] = [Vector2(1050, 742), Vector2(348, 742)]
const STEAM_AT: Array[Vector2] = [Vector2(1050, 1010), Vector2(348, 1010)]
const WINDOWS: Array[StringName] = [&"trans_floor_shaft_window_a", &"trans_floor_shaft_window_b",
	&"trans_floor_shaft_window_c"]
const WINDOW_X: Array[float] = [232.0, 1690.0, 232.0]  # skąd, mijane, dokąd
const WINDOW_NO := Vector2(320, 122)
const WEIGHT_X := 1420.0
const ORDER_AT := Vector2(1400, 330)
const ORDER_TEXT := Rect2(46, 110, 228, 84)
const ORDER_SLIDE_S := 0.33
const ORDER_LEAD_S := 0.62  # tyle przed zatrzymaniem zlecenie rusza
const IDS: Array[StringName] = [&"trans_floor_shaft_wall", &"trans_floor_shaft_wall_fast",
	&"trans_floor_shaft_window_a", &"trans_floor_shaft_window_b", &"trans_floor_shaft_window_c",
	&"trans_floor_shaft_ropes_cw", &"trans_floor_shaft_counterweight", &"trans_floor_shaft_beam",
	&"trans_floor_shaft_sweep", &"trans_floor_shaft_vignette", &"trans_floor_cabin", &"trans_floor_cabin_back",
	&"trans_floor_cabin_dial", &"trans_floor_cabin_needle", &"trans_floor_cabin_plate", &"trans_floor_cabin_rail",
	&"trans_floor_extras_mist", &"trans_floor_extras_ghost_a", &"trans_floor_extras_ghost_b",
	&"trans_floor_extras_sparks", &"trans_floor_extras_steam", &"trans_floor_extras_order"]
const SOUND_RIDE := "trans_lift_ride"
## [chwila (część czasu), dźwięk]; hamulec i krata trochę przed obrazem – ich uderzenia są w środku nagrania.
const SOUNDS: Array[Array] = [[0.0, "trans_lift_gate_close"], [SHUT, SOUND_RIDE], [STOP - 0.04, "trans_lift_brake"],
	[STOP, "trans_lift_bell"], [UNLOCK - 0.04, "trans_lift_gate_open"]]

var tapes := TAPES.new(IDS)

var _t := -1.0
var _s := 2.5
var _fold := -1.0
var _dim := false
var _covered := false
var _from := 1
var _to := 2
var _title := ""
var _said := 0
var _half := STAGE * 0.5  # pół widocznej sceny (px sceny)

@onready var _stage: Node2D = $Stage
@onready var _shaft: CanvasGroup = $Stage/Shaft
@onready var _walls: Node2D = $Stage/Shaft/Walls
@onready var _cabin: Node2D = $Stage/Cabin
@onready var _black: ColorRect = $Dim


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.color = Pal.VOID_DEEP
	_walls.draw.connect(_draw_walls)
	_cabin.draw.connect(_draw_cabin)
	EventBus.quit_requested.connect(func(_p: Dictionary) -> void: tapes.release())


func _exit_tree() -> void:
	tapes.release_later()


func active() -> bool:
	return _t >= 0.0


## Jedzie winda z tabliczką – sztandar piętra jest zbędny.
func riding() -> bool:
	return active() and not _dim


## Zdarzenie `floor_transition`.
func play(p: Dictionary) -> void:
	_fold = -1.0
	_s = float(p.get("seconds", 0.0))
	if _s <= 0.0:
		covered.emit()
		return
	_from = int(p.get("from_depth", 1))
	_to = int(p.get("to_depth", 2))
	_title = tr(str(p.get("name", ""))).to_upper()
	_dim = Settings.reduce_motion
	_covered = false
	_said = 0
	_t = 0.0
	if not _dim:
		tapes.prepare()
		tapes.take()
	mouse_filter = Control.MOUSE_FILTER_STOP
	modulate.a = 1.0
	_stage.visible = not _dim
	_black.visible = _dim
	show()
	_apply()


## Zdarzenie `transition_ended`: pominięte – szybkie zwinięcie; samo z siebie – obraz dogania logikę.
func ended(skipped: bool) -> void:
	if not active() or _dim:
		return
	if skipped:
		_cover()
		AudioHub.stop(SOUND_RIDE)
		_fold = FOLD_S
	else:
		_t = maxf(_t, _s * 0.94)


## Znika od razu (koniec życia, wczytanie).
func drop() -> void:
	if riding():
		AudioHub.stop(SOUND_RIDE)
	_t = -1.0
	_fold = -1.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	tapes.release()


func _skip() -> void:
	if _dim or _fold >= 0.0:
		return
	if not bool(GameAPI.decide({"id": "skip_transition"}).get("ok", false)):
		ended(true)  # logika już skończyła – zostało samo zwinięcie


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
		accept_event()
		_skip()


func _input(e: InputEvent) -> void:
	if active() and not GameAPI.menu_open and e.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		_skip()


func _process(delta: float) -> void:
	if not active() or GameAPI.menu_open:
		return
	var d := minf(delta, MAX_STEP)
	if _fold >= 0.0:
		_fold -= d
		modulate.a = clampf(_fold / FOLD_S, 0.0, 1.0)
		if _fold < 0.0:
			drop()
		return
	_t += d
	if _t >= (FADE_S * 2.0 if _dim else _s):
		_cover()
		drop()
		return
	_apply()


func _cover() -> void:
	if not _covered:
		_covered = true
		covered.emit()


func _apply() -> void:
	if _dim:
		_black.color.a = clampf(1.0 - absf(_t / FADE_S - 1.0), 0.0, 1.0)
		if _t >= FADE_S and not _covered:
			_cover()
			GameAPI.decide({"id": "skip_transition"})
		return
	if _u() >= SHUT:
		_cover()
	while _said < SOUNDS.size() and _u() >= float(SOUNDS[_said][0]):
		AudioHub.play(str(SOUNDS[_said][1]))
		_said += 1
	var k := size.y / STAGE.y
	_half = size * 0.5 / k
	var z := _zoom()
	var eye := HOLE.get_center().lerp(STAGE * 0.5, clampf((ZOOM - z) / (ZOOM - 1.0), 0.0, 1.0))
	_stage.scale = Vector2.ONE * (k * z)
	_stage.position = (size * 0.5 - eye * (k * z)).round()
	var hole := _stage.get_global_transform_with_canvas() * HOLE
	var view := get_viewport_rect().size
	(_shaft.material as ShaderMaterial).set_shader_parameter(&"hole",
		Vector4(hole.position.x / view.x, hole.position.y / view.y, hole.end.x / view.x, hole.end.y / view.y))
	_walls.queue_redraw()
	_cabin.queue_redraw()


func _u() -> float:
	return _t / _s


## Kamera: na początku cofa się z otworu, na końcu w niego wchodzi.
func _zoom() -> float:
	var u := _u()
	if u < SHUT:
		var a := 1.0 - u / SHUT
		return lerpf(1.0, ZOOM, a * a * a)
	var b := clampf((u - WALK) / (1.0 - WALK), 0.0, 1.0)
	return lerpf(1.0, ZOOM, b * b)


## Droga windy 0…1: rozpęd, stała prędkość, hamowanie.
func _ride() -> float:
	var x := clampf((_u() - SHUT) / (STOP - SHUT), 0.0, 1.0)
	var v := 1.0 / (1.0 - RAMP)
	if x < RAMP:
		return v * x * x / (2.0 * RAMP)
	if x < 1.0 - RAMP:
		return v * (x - RAMP * 0.5)
	return 1.0 - v * (1.0 - x) * (1.0 - x) / (2.0 * RAMP)


## Prędkość ściany, px/s.
func _speed() -> float:
	var x := clampf((_u() - SHUT) / (STOP - SHUT), 0.0, 1.0)
	return TRAVEL / (1.0 - RAMP) * clampf(minf(x, 1.0 - x) / RAMP, 0.0, 1.0) / (_s * (STOP - SHUT))


func _cabin_frame() -> int:
	var u := _u()
	if u < SHUT:
		return mini(6, int(u / SHUT * 7.0))
	if u < STOP:
		var f := int((_t - _s * SHUT) * tapes.fps(&"trans_floor_cabin"))
		return 7 + f if f < 2 else 9 + (f - 2) % 6
	if u < UNLOCK:
		return 15 + mini(2, int((u - STOP) / (UNLOCK - STOP) * 3.0))
	return 18 + mini(5, int((u - UNLOCK) / (OPENED - UNLOCK) * 6.0))


# --- szyb -----------------------------------------------------------------------------------------------------------

func _draw_walls() -> void:
	if not riding():
		return
	var gone := _ride() * TRAVEL
	var v := _speed()
	var fast := clampf((v - 1400.0) / 1000.0, 0.0, 1.0)
	_walls.draw_rect(Rect2(STAGE * 0.5 - _half, _half * 2.0), Pal.VOID_DEEP)
	_wide(&"trans_floor_shaft_wall", gone)
	if fast > 0.0:
		tapes.tint = Color(1, 1, 1, fast)
		_wide(&"trans_floor_shaft_wall_fast", gone)
		tapes.tint = Color.WHITE
	for i in 3:
		_window(i, STAGE.y * 0.5 + TRAVEL * 0.5 * i - gone, v)
	_mist(gone * MIST)
	var top := STAGE.y * 0.5 + (TRAVEL * 0.5 - gone) * FAST - tapes.size_of(&"trans_floor_shaft_counterweight").y * 0.5
	_ropes(top + 5.0, gone * FAST)
	tapes.draw(_walls, &"trans_floor_shaft_counterweight", Vector2(WEIGHT_X - 100.0, top))
	_ghost(&"trans_floor_extras_ghost_a", 452.0, 0.30, 1500.0)
	_ghost(&"trans_floor_extras_ghost_b", 1610.0, 0.24, 1800.0)
	_ghost(&"trans_floor_extras_ghost_b", 96.0, 0.42, 1800.0)
	for at: float in [0.28, 0.80]:
		_wide_beam(STAGE.y * 0.5 + (at * TRAVEL - gone) * NEAR)
	for x in RAIL_X:
		tapes.tile_y(_walls, &"trans_floor_cabin_rail", FIELD_X + x * PX, gone, STAGE.y)
	_walls.draw_texture_rect(tapes.texture(&"trans_floor_shaft_vignette"),
		Rect2(STAGE * 0.5 - _half, _half * 2.0), false)


## Kafel na całą szerokość ekranu: środek sceny i odbicia po bokach.
func _wide(id: StringName, scroll: float) -> void:
	var w := tapes.size_of(id).x
	var x0 := roundf((STAGE.x - w) * 0.5)
	for i in ceili(maxf(0.0, _half.x - w * 0.5) / w) + 1:
		for x: float in ([x0] if i == 0 else [x0 - w * i, x0 + w * i]):
			tapes.tile_y(_walls, id, x, scroll, STAGE.y, i % 2 == 1)


## Mgła dwa razy większa niż plik: jeden kafel kryje całą szerokość, bez szwu.
func _mist(scroll: float) -> void:
	var id := &"trans_floor_extras_mist"
	var px := tapes.size_of(id) * 2.0
	var y := -fposmod(scroll, px.y)
	while y < STAGE.y:
		_walls.draw_texture_rect(tapes.texture(id), Rect2(Vector2((STAGE.x - px.x) * 0.5, y).round(), px), false)
		y += px.y


func _wide_beam(y: float) -> void:
	var px := tapes.size_of(&"trans_floor_shaft_beam")
	if y < -px.y or y > STAGE.y + px.y:
		return
	for i in range(-1, 2):
		tapes.draw(_walls, &"trans_floor_shaft_beam", Vector2(px.x * i, y - px.y * 0.5))


func _window(i: int, y: float, v: float) -> void:
	var kind: int = (_from - 1 + [0, 2, 1][i]) % WINDOWS.size()
	var id := WINDOWS[kind]
	var px := tapes.size_of(id)
	if y < -px.y or y > STAGE.y + px.y:
		return
	var at := Vector2(WINDOW_X[i], y) - px * 0.5
	tapes.draw(_walls, id, at)
	if i != 1:  # mijane piętro bez numeru
		_text(_walls, _number(_from if i == 0 else _to), at + WINDOW_NO, 24, 160.0)
	var light: Color = [Pal.GRACE, Pal.ALARM, Pal.BONE][kind]
	tapes.tint = Color(light, 0.5 * minf(1.0, v / 1200.0))
	tapes.draw(_walls, &"trans_floor_shaft_sweep", Vector2(0, y - 240.0))
	tapes.tint = Color.WHITE


func _ropes(bottom: float, scroll: float) -> void:
	var id := &"trans_floor_shaft_ropes_cw"
	var px := tapes.size_of(id)
	var y := -fposmod(scroll, px.y)
	while y < bottom:
		var h := minf(px.y, bottom - y)
		_walls.draw_texture_rect_region(tapes.texture(id), Rect2(WEIGHT_X - px.x * 0.5, roundf(y), px.x, h),
			Rect2(0, 0, px.x, h))
		y += px.y


## Duch mija kabinę w górę; `at` – część czasu, w której wchodzi od dołu.
func _ghost(id: StringName, x: float, at: float, speed: float) -> void:
	var t := _t - at * _s
	var px := tapes.size_of(id)
	if t < 0.0 or t * speed > STAGE.y + px.y:
		return
	tapes.draw(_walls, id, Vector2(x - px.x * 0.5, STAGE.y - t * speed), int(_t * tapes.fps(id)) % tapes.frames(id))


# --- kabina ---------------------------------------------------------------------------------------------------------

func _draw_cabin() -> void:
	if not riding():
		return
	var f := _cabin_frame()
	var u := _u()
	var shake := Vector2(SHAKE_X[f], SHAKE_Y[f]) * PX
	# wnętrze zasłania starą salę, a znika przed nową
	var inside := clampf((u / SHUT - 0.45) / 0.5, 0.0, 1.0) * clampf((UNLOCK + 0.03 - u) / 0.05, 0.0, 1.0)
	if inside > 0.0:
		tapes.tint = Color(1, 1, 1, inside)
		_part(&"trans_floor_cabin_back", BACK_AT, shake, 1 if f in BLINK else 0)
		tapes.tint = Color.WHITE
	_part(&"trans_floor_cabin", CABIN_AT, Vector2.ZERO, f)
	_part(&"trans_floor_cabin_dial", DIAL_AT, shake)
	var per := 6.0
	var last := tapes.frames(&"trans_floor_cabin_needle") - 1
	_part(&"trans_floor_cabin_needle", DIAL_AT, shake,
		mini(last, roundi((lerpf(_from, _to, _ride()) - 1.0) * per)))
	_part(&"trans_floor_cabin_plate", PLATE_AT, shake)
	var base := Vector2(FIELD_X, 0) + PLATE_AT * PX + shake
	var ride := _ride()
	if ride < 0.5 or ride > 0.56:  # numer przeskakuje
		_text(_cabin, _number(_from if ride < 0.5 else _to), base + NUMBER.get_center() * PX, 48, NUMBER.size.x * PX)
	_text(_cabin, _title, base + TITLE.get_center() * PX, 32, TITLE.size.x * PX - 24.0)
	if _speed() > 300.0 and (ride < 0.25 or ride > 0.75):
		_pair(&"trans_floor_extras_sparks", SPARK_AT, int(_t * 16.0) % 8)
	var steam := int((_t - (_s * STOP - 0.1)) * tapes.fps(&"trans_floor_extras_steam"))
	if steam >= 0 and steam < tapes.frames(&"trans_floor_extras_steam"):
		_pair(&"trans_floor_extras_steam", STEAM_AT, steam)
	_order()


func _part(id: StringName, at: Vector2, shake: Vector2, f := 0) -> void:
	tapes.draw(_cabin, id, Vector2(FIELD_X, 0) + at * PX + shake, f)


## Ta sama taśma po prawej i (odbita) po lewej stronie kabiny; `anchor` z manifestu trafia w punkt.
func _pair(id: StringName, at: Array[Vector2], f: int) -> void:
	var a: Array = UiAssets.entry(id).get("anchor", [0, 0])
	var w := tapes.size_of(id).x
	tapes.draw(_cabin, id, Vector2(FIELD_X, 0) + at[0] - Vector2(a[0], a[1]), f)
	tapes.draw(_cabin, id, Vector2(FIELD_X, 0) + at[1] - Vector2(w - float(a[0]), a[1]), f, Vector2(-1, 1))


func _order() -> void:
	var t := _t - (_s * STOP - ORDER_LEAD_S)
	if t < 0.0:
		return
	var id := &"trans_floor_extras_order"
	var go := clampf(t / ORDER_SLIDE_S, 0.0, 1.0)
	var out := STAGE.x * 0.5 + _half.x - ORDER_AT.x  # droga spoza prawej krawędzi
	var at := (ORDER_AT + Vector2(out * (1.0 - go) * (1.0 - go), 0)).round()
	tapes.draw(_cabin, id, at, int(t * tapes.fps(id)))
	_text(_cabin, tr("UI_FLOOR_NO_FMT").format({"n": _to}), at + ORDER_TEXT.get_center(), 32, ORDER_TEXT.size.x, Pal.INK)


## Napis wyśrodkowany w punkcie, najwyżej `wide` px.
func _text(ci: CanvasItem, s: String, at: Vector2, px: int, wide: float, col := Pal.BONE) -> void:
	var font := ThemeDB.get_project_theme().get_font(&"font", &"LabelTitle")
	while px > 16 and font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide:
		px -= 8
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var y := (font.get_ascent(px) - font.get_descent(px)) * 0.5
	ci.draw_string(font, (at + Vector2(-w * 0.5, y)).round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


static func _number(depth: int) -> String:
	return str(TranslationServer.translate("UI_FLOOR_SIGN_FMT") % [depth, ""]).get_slice(" ", 0)
