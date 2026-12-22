# SummarySheet – druk raportu UNDEVIL INC. na ekranie podsumowania (22.12.2026: ten sam papier i pasek nagłówka co
# druki Ocalonego). Papier = ilustracja `form_report` (filtr liniowy, art/v3/gen_summary_art.py), teksty = UI pikselowe.
# Wejście wg jednego zegara `_t`: kartka wyjeżdża z góry jak z drukarki, potem kolejne linie wbijają się w papier
# (`add_line`: skala PUNCH → 1, wstrząs linii, tusz ciemnieje), liczby nabijają się od 0 (`count`), a pieczątki
# (`add_stamp`) spadają i drgają kartką. Kolejność i chwile ustala kolejność wywołań `add_*`. `finish()` – od razu stan
# końcowy (klik, „Ogranicz ruch”, samouczek). Tylko wygląd – treść buduje LifeSummaryScreen.
class_name SummarySheet
extends Control

signal finished

const ART := &"form_report"
const SIZE := Vector2(800, 830)
const TEXT_X := 60.0
const TEXT_W := 710.0
const FIELD := Rect2(478, 652, 300, 150)  # przerywane pole pieczątki (gen_summary_art.py: Report.FIELD)
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.55
const SLIDE_S := 0.42
const SLIDE_STEP := 6.0  # wysuwanie skokami (drukarka)
const PUNCH := 1.15
const PUNCH_S := 0.08
const DARKEN_S := 0.12  # tusz ciemnieje po uderzeniu
const FAINT := 0.35
const COUNT_S := 0.4
const STAMP_FROM := 2.2
const STAMP_FALL_S := 0.14
const STAMP_SOUND := "stamp_hit"
const LINE_SOUND := "papyrus_line"
## Drganie linii / kartki po uderzeniu (całe px, bez RNG)
const LINE_SHAKE := [Vector2(2, 2), Vector2(-2, -1), Vector2(1, 1)]
const SHEET_SHAKE := [Vector2(3, 5), Vector2(-3, -3), Vector2(2, 3), Vector2(-2, -2), Vector2(1, 1)]
const SHAKE_STEP_S := 0.034

var _t := 0.0
var _next_at := SLIDE_S  # chwila następnego elementu
var _playing := false
var _body: Control
var _lines: Array[Dictionary] = []  # {node, at, pos}
var _counts: Array[Dictionary] = []  # {label, value, format, at}
var _stamps: Array[Dictionary] = []  # {node, at}
var _sounds: Array[Dictionary] = []  # {at, id} – jeszcze niezagrane


func _init() -> void:
	name = "Sheet"
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body = Control.new()
	_body.name = "Body"
	_body.size = SIZE
	_body.visible = false
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_body)
	var paper := Control.new()
	paper.name = "Paper"
	paper.size = SIZE + SHADOW
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	paper.draw.connect(func() -> void:
		var tex := UiAssets.texture(ART, Vector2i(SIZE))
		paper.draw_texture_rect(tex, Rect2(SHADOW, SIZE), false, Color(Pal.INK, SHADOW_A))
		paper.draw_texture_rect(tex, Rect2(Vector2.ZERO, SIZE), false))
	_body.add_child(paper)


## Kartka z treścią (px druku).
func body() -> Control:
	return _body


## Linia raportu wbijana w papier; `slot_s` – po ilu sekundach rusza następny element.
func add_line(r: Rect2, slot_s: float) -> Control:
	var n := Control.new()
	n.position = r.position
	n.size = r.size
	n.pivot_offset = Vector2(0, r.size.y * 0.5)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.visible = false
	_body.add_child(n)
	_lines.append({"node": n, "at": _next_at, "pos": r.position})
	_sounds.append({"at": _next_at + PUNCH_S, "id": LINE_SOUND})
	_next_at += slot_s
	return n


## Liczba ostatnio dodanej linii nabija się od 0 do `value`; `format` – Callable(float) -> String.
func count(label: Label, value: float, format: Callable) -> void:
	_counts.append({"label": label, "value": value, "format": format, "at": float(_lines[-1]["at"]) + PUNCH_S})


## Pieczątka (węzeł z pivotem w środku) spada na kartkę; następny element rusza po `slot_s`.
func add_stamp(stamp: Control, slot_s: float) -> void:
	stamp.visible = false
	_body.add_child(stamp)
	_stamps.append({"node": stamp, "at": _next_at})
	_sounds.append({"at": _next_at + STAMP_FALL_S, "id": STAMP_SOUND})
	_next_at += slot_s


func play() -> void:
	_playing = true
	_t = 0.0
	AudioHub.play("papyrus_unroll")
	_apply()


## Od razu gotowy raport (bez dźwięku i drgań).
func finish() -> void:
	_playing = false
	_t = INF
	_sounds.clear()
	_apply()
	finished.emit()


func _process(delta: float) -> void:
	if not _playing:
		return
	_t += delta
	while not _sounds.is_empty() and _t >= float(_sounds[0]["at"]):
		AudioHub.play(str((_sounds.pop_front() as Dictionary)["id"]))
	_apply()
	if _t >= _end_s():
		finish()


func _end_s() -> float:
	var end := _next_at
	for c in _counts:
		end = maxf(end, float(c["at"]) + COUNT_S)
	for s in _stamps:
		end = maxf(end, float(s["at"]) + STAMP_FALL_S + SHAKE_STEP_S * SHEET_SHAKE.size())
	return end


func _apply() -> void:
	_body.visible = true
	var up := 0.0
	if _t < SLIDE_S:
		up = snappedf((SIZE.y + SHADOW.y + global_position.y) * pow(1.0 - _t / SLIDE_S, 2.0), SLIDE_STEP)
	var shift := Vector2.ZERO
	for s in _stamps:
		var k := (_t - float(s["at"])) / STAMP_FALL_S
		var n: Control = s["node"]
		n.visible = k >= 0.0
		n.scale = Vector2.ONE * lerpf(STAMP_FROM, 1.0, pow(clampf(k, 0.0, 1.0), 2.0))
		n.modulate.a = clampf(k * 1.6, 0.0, 1.0)
		if ScreenFX.enabled():
			shift += _shake(SHEET_SHAKE, _t - float(s["at"]) - STAMP_FALL_S)
	_body.position = Vector2(0, -up) + shift
	for l in _lines:
		_apply_line(l["node"], l["pos"], _t - float(l["at"]))
	for c in _counts:
		var k := clampf((_t - float(c["at"])) / COUNT_S, 0.0, 1.0)
		(c["label"] as Label).text = (c["format"] as Callable).call(float(c["value"]) * k)


func _apply_line(n: Control, at: Vector2, t: float) -> void:
	n.visible = t >= 0.0
	n.scale = Vector2.ONE * lerpf(PUNCH, 1.0, clampf(t / PUNCH_S, 0.0, 1.0))
	n.modulate.a = lerpf(FAINT, 1.0, clampf((t - PUNCH_S) / DARKEN_S, 0.0, 1.0))
	n.position = at + _shake(LINE_SHAKE, t - PUNCH_S)


## Krok drgania po `t` s od uderzenia (przed nim i po ostatnim kroku – zero).
static func _shake(steps: Array, t: float) -> Vector2:
	if t < 0.0 or t >= SHAKE_STEP_S * steps.size():
		return Vector2.ZERO
	return steps[int(t / SHAKE_STEP_S)]
