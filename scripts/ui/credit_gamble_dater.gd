# CreditGambleDater – DATOWNIK LOSUJĄCY klauzuli §7 (propozycja 23.12.2026): stempel z bębnem 10 pól, jasne pole
# = umorzenie, bordowe = porażka, więc szansę da się policzyć na bębnie. Korpus i bęben: art/v3/three/dater. Przebieg:
# zjazd na druk → bęben pędzi, hamuje, staje na krawędzi pola obok, drży i przeskakuje → odbija wynik (`hit`) → odjazd
# (`finished`). Wynik dostaje z zewnątrz (`run`), nic nie losuje. „Ogranicz ruch”: od razu `hit` i `finished`.
# Początek układu (0, 0) = środek dolnej krawędzi stopy.
class_name CreditGambleDater
extends Control

signal hit
signal finished

const BODY := Vector2(540, 620)  # pack.py: BODY, WIN, siatka bębna
const WIN := Vector2(372, 236)
const WIN_CY := -206.0
const COLS := 6
const PHASES := 18
const FACES := 10
const WIN_FACES := [0, 2, 5, 7]  # 4 z 10 pól = 40% (stała makiety)
const STEP := TAU / FACES
const APOTHEM := 142.0
const RIM := 149.3
const WORD_PX := 54
const WORD_W := 316.0
const PLATE := Rect2(-150, -372, 300, 32)
const SHADE := Vector2(14, 18)
# czas (s)
const IN_S := 0.42
const RUN_S := 1.0  # pełny pęd (z rozpędem)
const BRAKE_S := 1.75
const CREEP_S := 0.6
const HANG_S := 0.62  # zawahanie na krawędzi
const SNAP_S := 0.11
const SETTLE_S := 0.16
const READ_S := 0.55
const LIFT_S := 0.2  # zamach do uderzenia
const FALL_S := 0.11
const HOLD_S := 0.12
const OUT_S := 0.3
# pola na sekundę i odcinki
const SPEED := 14.0
const CREEP_V := 0.9
const EDGE := 0.53  # tyle pola brakuje do wyniku w chwili zawahania
const IN_FROM := 1100.0
const SWING := 120.0

var home := Vector2.ZERO  # miejsce losowania i uderzenia (na druku)
var strike := Vector2.ZERO
var strike_scale := 1.0
var _t := -1.0
var _won := false
var _words := ["", ""]  # umorzenie, porażka
var _face := 0  # pole, na którym staje bęben
var _pos := 0.0
var _speed := 0.0
var _sent := false
var _snapped := false
var _height := 0.0
var _drum: Control
var _sheet: Texture2D
var _font: Font
var _shade: TextureRect


func _init() -> void:
	name = "Dater"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_font = DocFont.BOLD
	_sheet = UiAssets.texture(&"credit_dater_drum", Vector2i(2232, 1416))
	var tex := UiAssets.texture(&"credit_dater", Vector2i(BODY))
	var at := Rect2(Vector2(-BODY.x * 0.5, -BODY.y), BODY)
	_shade = LevelPaper.art(tex, at)
	_shade.self_modulate = Color(Pal.VOID, 0.45)
	add_child(_shade)
	_drum = Control.new()
	_drum.position = Vector2(-WIN.x * 0.5, WIN_CY - WIN.y * 0.5)
	_drum.size = WIN
	_drum.clip_contents = true
	_drum.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drum.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_drum.draw.connect(_draw_drum)
	add_child(_drum)
	add_child(LevelPaper.art(tex, at))
	var plate := LevelPaper.ink(tr("UI_CREDIT_GAMBLE_PLATE"), 23, Pal.BONE_SHADE, PLATE, HORIZONTAL_ALIGNMENT_CENTER)
	plate.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	DocFont.apply(plate, 23, true)
	add_child(plate)


static func chance_pct() -> int:
	return roundi(100.0 * WIN_FACES.size() / FACES)


func run(won: bool, win_word: String, lose_word: String) -> void:
	_won = won
	_words = [win_word, lose_word]
	_face = 10 if won else 8  # pole tuż przed wynikiem jest zawsze przeciwne
	_sent = false
	_snapped = false
	if Settings.reduce_motion:
		hit.emit()
		finished.emit()
		return
	_t = 0.0
	visible = true
	AudioHub.play("papyrus_unroll")
	_apply(0.0)


func _process(delta: float) -> void:
	if _t < 0.0:
		return
	_t += delta
	_apply(delta)


func _apply(delta: float) -> void:
	var before := _pos
	_pos = _face_at(_t - IN_S)
	_speed = (_pos - before) / delta if delta > 0.0 else 0.0
	if delta > 0.0 and floori(_pos + 0.5) != floori(before + 0.5):
		AudioHub.play("ui_lock", {"volume_db": -3.0, "pitch": 1.5 - clampf(_speed / SPEED, 0.0, 1.0) * 0.35})
	var stop := IN_S + RUN_S + BRAKE_S + CREEP_S + HANG_S + SNAP_S
	if _t >= stop and not _snapped:
		_snapped = true
		AudioHub.play("crystal_insert")
		AudioHub.play("reel_win_seal_v3" if _won else "backfire", {"volume_db": -4.0})
	_drum.queue_redraw()
	_move(_t - stop - SETTLE_S - READ_S)


## Zjazd, postój, zamach, uderzenie, odjazd; `s` – czas od końca odczytu wyniku.
func _move(s: float) -> void:
	var k := clampf(_t / IN_S, 0.0, 1.0)
	_height = IN_FROM * pow(1.0 - k, 2.4)
	var at := home
	var z := 1.0
	modulate.a = 1.0
	if s > 0.0:
		var m := smoothstep(0.0, 1.0, clampf(s / LIFT_S, 0.0, 1.0))
		at = home.lerp(strike, m)
		z = lerpf(1.0, strike_scale, m)
		_height = SWING * m
		if s > LIFT_S:
			_height = SWING * (1.0 - pow(clampf((s - LIFT_S) / FALL_S, 0.0, 1.0), 2.0))
		if s >= LIFT_S + FALL_S and not _sent:
			_sent = true
			hit.emit()
		var out := (s - LIFT_S - FALL_S - HOLD_S) / OUT_S
		if out > 0.0:
			_height = SWING * 2.4 * out
			modulate.a = clampf(1.0 - out * out, 0.0, 1.0)
		if out >= 1.0:
			_t = -1.0
			visible = false
			finished.emit()
			return
	scale = Vector2(z, z)
	position = (at - Vector2(0, _height)).round()
	_shade.position = Vector2(-BODY.x * 0.5, -BODY.y) + SHADE * (1.0 + minf(_height, 240.0) / 60.0)


## Odcisk widać dopiero, gdy stopa się podnosi.
func lifted() -> bool:
	return not visible or modulate.a < 1.0


## Położenie bębna (w polach) w chwili `t` od rozkręcenia – droga policzona wstecz od pola wyniku.
func _face_at(t: float) -> float:
	const ACC := 0.25
	var run_way := SPEED * (RUN_S - ACC * 0.5)
	var brake_way := BRAKE_S * (CREEP_V + (SPEED - CREEP_V) / 3.0)
	var creep_way := CREEP_V * CREEP_S * 0.5
	var edge := _face - EDGE
	var p := edge - run_way - brake_way - creep_way
	if t <= 0.0:
		return p
	if t < ACC:
		return p + SPEED * t * t / ACC * 0.5
	if t < RUN_S:
		return p + SPEED * (t - ACC * 0.5)
	t -= RUN_S
	if t < BRAKE_S:
		var x := t / BRAKE_S
		return p + run_way + BRAKE_S * (CREEP_V * x + (SPEED - CREEP_V) * (1.0 - pow(1.0 - x, 3.0)) / 3.0)
	t -= BRAKE_S
	if t < CREEP_S:
		return edge - creep_way * pow(1.0 - t / CREEP_S, 2.0)
	t -= CREEP_S
	if t < HANG_S:  # drży coraz mocniej, cofa się odrobinę
		var h := t / HANG_S
		return edge + sin(t * 58.0) * 0.022 * h - 0.05 * sin(PI * h)
	t -= HANG_S
	if t < SNAP_S:
		return lerpf(edge, _face + 0.09, pow(t / SNAP_S, 1.6))
	t = minf((t - SNAP_S) / SETTLE_S, 1.0)
	return _face + 0.09 * cos(t * PI * 1.5) * (1.0 - t)


func _draw_drum() -> void:
	var first := floori(_pos) - 2
	for k in range(first, first + 6):
		var a := (_pos - k) * STEP
		if absf(a) < PI * 0.44:
			_draw_face(a, WIN_FACES.has(posmod(k, FACES)))
	if _snapped:  # wynik: jasny błysk albo przygaszenie sąsiadów
		var w := RIM * sin(STEP * 0.5)
		var mid := WIN.y * 0.5
		var age := _t - (IN_S + RUN_S + BRAKE_S + CREEP_S + HANG_S + SNAP_S)
		var dim := Color(Pal.VOID, 0.55 * clampf(age / 0.15, 0.0, 1.0))
		_drum.draw_rect(Rect2(0, 0, WIN.x, mid - w), dim)
		_drum.draw_rect(Rect2(0, mid + w, WIN.x, mid - w), dim)
		var flash := clampf(1.0 - age / 0.3, 0.0, 1.0) * 0.5
		_drum.draw_rect(Rect2(0, mid - w, WIN.x, w * 2.0), Color(Pal.BONE if _won else Pal.ALARM, flash))


func _draw_face(a: float, good: bool) -> void:
	var step := STEP / PHASES
	var q := roundf(a / step)
	var cell := posmod(int(q), PHASES) + (0 if good else PHASES)
	var origin := Vector2(cell % COLS, floori(float(cell) / COLS)) * WIN
	var mid := WIN.y * 0.5
	var h := STEP * 0.5
	var s0 := clampf(mid + RIM * sin(q * step - h), 0.0, WIN.y)
	var s1 := clampf(mid + RIM * sin(q * step + h), 0.0, WIN.y)
	var d0 := clampf(mid + RIM * sin(a - h), 0.0, WIN.y)
	var d1 := clampf(mid + RIM * sin(a + h), 0.0, WIN.y)
	if s1 - s0 < 1.0 or d1 - d0 < 1.0:
		return
	_drum.draw_texture_rect_region(_sheet, Rect2(0, d0, WIN.x, d1 - d0),
		Rect2(origin + Vector2(0, s0), Vector2(WIN.x, s1 - s0)))
	var word: String = _words[0 if good else 1]
	var wide := _font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, WORD_PX).x
	var sx := minf(1.0, WORD_W / maxf(wide, 1.0))
	var col := Pal.VOID if good else Pal.BONE
	var smear := 5 if _speed > SPEED * 0.45 else 1  # w pędzie napis się rozmywa
	for i in smear:
		var b := a - i * _speed * STEP / 60.0 / smear
		var lit := maxf(cos(b), 0.05)
		_drum.draw_set_transform(Vector2(WIN.x * 0.5, mid + APOTHEM * sin(b)), 0.0, Vector2(sx, lit))
		_drum.draw_string(_font, Vector2(-wide * 0.5, WORD_PX * 0.34), word, HORIZONTAL_ALIGNMENT_LEFT, -1, WORD_PX,
			Color(col, pow(lit, 0.7) / smear * (1.0 if smear == 1 else 1.4)))
	_drum.draw_set_transform(Vector2.ZERO)
