# SummarySheet – druk raportu UNDEVIL INC. na ekranie podsumowania, w stylu druków poziomów (22.12.2026): wyrwana góra
# i dół, ten sam pasek, marginesy i pismo. Papier = `form_report` (wygrana) / `form_report_fail` (przegrana) –
# ilustracja, filtr liniowy, gen_summary_art.py.
# Wejście wg jednego zegara `_t`: kartka wyjeżdża z góry jak z drukarki, potem kolejno piszą się teksty (`type`,
# SummaryTypewriter), czas nabija się od zera (`count`), a pieczątki (`add_stamp`) spadają i drgają kartką. Chwile
# ustala kolejność wywołań. `finish()` – od razu stan końcowy (klik, „Ogranicz ruch”).
# Tylko wygląd – treść buduje LifeSummaryScreen.
class_name SummarySheet
extends Control

signal finished

const ART := &"form_report"
const ART_FAIL := &"form_report_fail"
const ART_RULE := &"form_report_rule"
const ART_FIELD := &"form_report_field"
const ART_PAD := Vector2(2, 2)  # grafika pola ma zapas na grubość kresek
const SIZE := Vector2(800, 1032)
const BAND_X := 28.0  # pasek i kreski na papierze: 28…778 (gen_summary_art.py)
const TEXT_X := 36.0
const TEXT_W := 734.0
const RULE := Vector2(751, 2)
const FIELD := Vector2(300, 146)  # przerywane pole pieczątki
const FIELD_AT := Vector2(478, 12)  # od kreski nad RAZEM
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const SLIDE_S := 0.38
const SLIDE_STEP := 6.0  # wysuwanie skokami (drukarka)
const STAMP_FROM := 2.2
const STAMP_FALL_S := 0.14
const STAMP_SOUND := "stamp_hit"
## Drganie kartki po uderzeniu (całe px, bez RNG)
const SHEET_SHAKE := [Vector2(3, 5), Vector2(-3, -3), Vector2(2, 3), Vector2(-2, -2), Vector2(1, 1)]
const SHAKE_STEP_S := 0.034

var _t := 0.0
var _next_at := SLIDE_S  # chwila następnego elementu
var _playing := false
var _body: Control
var _field: Control
var _writer := SummaryTypewriter.new()
var _marks: Array[Dictionary] = []  # {node, at} – ikony
var _counts: Array[Dictionary] = []  # {label, value, format, at, dur}
var _stamps: Array[Dictionary] = []  # {node, at}
var _sounds: Array[Dictionary] = []  # {at, id} – jeszcze niezagrane


func _init(won := true) -> void:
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
		var tex := UiAssets.texture(ART if won else ART_FAIL, Vector2i(SIZE))
		paper.draw_texture_rect(tex, Rect2(SHADOW, SIZE), false, Color(Pal.VOID, SHADOW_A))
		paper.draw_texture_rect(tex, Rect2(Vector2.ZERO, SIZE), false))
	_body.add_child(paper)
	_field = _print(ART_FIELD, Rect2(FIELD_AT, FIELD + ART_PAD))


## Kartka z treścią (px druku).
func body() -> Control:
	return _body


## Kreska działu przez całą szerokość druku.
func rule(y: float) -> void:
	_print(ART_RULE, Rect2(Vector2(BAND_X, y), RULE))


## Przerywane pole pieczątki przy RAZEM, którego górna kreska leży na `y`.
func place_field(y: float) -> void:
	_field.position = FIELD_AT + Vector2(0, y)


func field() -> Rect2:
	return Rect2(_field.position, FIELD)


## Bez pola jest w tym miejscu czysty papier (oferta premii ma własne pola).
func show_field(on: bool) -> void:
	_field.visible = on


func _print(id: StringName, r: Rect2) -> Control:
	var t := LevelPaper.art(UiAssets.texture(id, Vector2i(r.size)), r)
	_body.add_child(t)
	return t


## Etykiety (już na kartce) piszą się jedna po drugiej przez `slot_s`; potem rusza następny element.
func type(labels: Array[Label], slot_s: float) -> void:
	_writer.add(labels, _next_at, slot_s)
	_next_at += slot_s


## Ikona pojawia się razem z następnym elementem.
func mark(node: Control) -> void:
	node.visible = false
	_marks.append({"node": node, "at": _next_at})


## Liczba nabija się od 0 do `value` przez `dur`; `format` – Callable(float) -> String.
func count(label: Label, value: float, format: Callable, dur: float) -> void:
	label.visible = false
	_counts.append({"label": label, "value": value, "format": format, "at": _next_at, "dur": dur})
	_next_at += dur


## Pieczątka (węzeł z pivotem w środku) spada na kartkę po `wait_s`; następny element rusza po `slot_s` od startu.
func add_stamp(stamp: Control, wait_s: float, slot_s: float) -> void:
	stamp.visible = false
	_body.add_child(stamp)
	_next_at += wait_s
	_stamps.append({"node": stamp, "at": _next_at})
	_sounds.append({"at": _next_at + STAMP_FALL_S, "id": STAMP_SOUND})
	_next_at += slot_s


func play() -> void:
	_playing = true
	_t = 0.0
	_writer.reset()
	AudioHub.play("papyrus_unroll")
	_apply()


## Dopisek na gotowej już kartce – od razu cały.
func finish_writing() -> void:
	_writer.apply(INF)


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
	_writer.click(_t)
	_apply()
	if _t >= duration():
		finish()


## Drganie gotowej kartki po późniejszej pieczątce (losowanie premii).
func jolt() -> void:
	if not ScreenFX.enabled():
		return
	var tw := create_tween()
	for d: Vector2 in SHEET_SHAKE + [Vector2.ZERO]:
		tw.tween_callback(func() -> void: _body.position = d)
		tw.tween_interval(SHAKE_STEP_S)


## Ile trwa całe wejście kartki [s].
func duration() -> float:
	var end := _next_at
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
			shift += _shake(_t - float(s["at"]) - STAMP_FALL_S)
	_body.position = Vector2(0, -up) + shift
	_writer.apply(_t)
	for m in _marks:
		(m["node"] as Control).visible = _t >= float(m["at"])
	for c in _counts:
		var k := clampf((_t - float(c["at"])) / maxf(float(c["dur"]), 0.001), 0.0, 1.0)
		var l: Label = c["label"]
		l.visible = _t >= float(c["at"])
		l.text = (c["format"] as Callable).call(float(c["value"]) * k)


## Krok drgania po `t` s od uderzenia (przed nim i po ostatnim kroku – zero).
static func _shake(t: float) -> Vector2:
	if t < 0.0 or t >= SHAKE_STEP_S * SHEET_SHAKE.size():
		return Vector2.ZERO
	return SHEET_SHAKE[int(t / SHAKE_STEP_S)]
