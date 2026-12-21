# SummarySheet – arkusz papirusu podsumowania życia (21.12.2026, życzenie autora: „podsumowanie jest na papirusie”).
# Ilustracja `summary_papyrus` (filtr liniowy, ROBOCZA – art/v3/gen_summary_art.py): rozwija się z góry na dół (dolna
# rolka zjeżdża), potem kolejne linie dopisują się atramentem od lewej (add_line – przycięcie rosnące na szerokość),
# na końcu spada pieczątka firmy (`summary_stamp`) i arkusz drga. `finish()` – od razu stan końcowy (klik, „Ogranicz
# ruch”, samouczek). Tylko wygląd – treść buduje LifeSummaryScreen.
class_name SummarySheet
extends Control

signal finished

const ART := &"summary_papyrus"
const STAMP := &"summary_stamp"
const META := "res://assets/sprites/v3/summary/summary-papyrus.json"
const SIZE := Vector2(1060, 930)
const ROLL_H := 78.0  # dolna rolka z cieniem (px dołu tekstury) – jedzie w dół przy rozwijaniu
const UNROLL_S := 0.5
const STAMP_FALL_S := 0.14
const STAMP_FROM := 2.4  # skala pieczątki tuż przed uderzeniem
const STAMP_WAIT_S := 0.22
const STAMP_TILT := -0.13  # radiany
const STAMP_SOUND := "scar_carve"  # ROBOCZE: brak dźwięku pieczątki (prośba do Reżysera – audio)
## Wstrząs arkusza po uderzeniu (całe px, bez RNG)
const SHAKE := [Vector2(3, 5), Vector2(-3, -3), Vector2(2, 3), Vector2(-2, -2), Vector2(1, 1), Vector2(0, 0)]
const SHAKE_STEP_S := 0.034

var open := 0.0:
	set(v):
		open = v
		queue_redraw()
var _tex: Texture2D
var _lines: Array[Dictionary] = []  # {clip: Control, w: float, dur: float}
var _stamp: TextureRect
var _tw: Tween
var _busy := false


static func content_rect() -> Rect2:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(META))
	var c: Array = (d as Dictionary).get("content", []) if d is Dictionary else []
	return Rect2(c[0], c[1], c[2], c[3]) if c.size() == 4 else Rect2(96, 84, 868, 760)


func _init() -> void:
	name = "Sheet"
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_tex = UiAssets.texture(ART, Vector2i(SIZE))


## Miejsce na jedną linię pisma w prostokącie `r` (px arkusza); treść dodaje wołający do zwróconego węzła.
func add_line(r: Rect2, dur: float) -> Control:
	var clip := Control.new()
	clip.position = r.position
	clip.size = r.size
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(clip)
	var body := Control.new()
	body.size = r.size
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(body)
	clip.visible = false
	_lines.append({"clip": clip, "w": r.size.x, "dur": dur})
	return body


## Pieczątka firmy: środek `at` (px arkusza).
func add_stamp(at: Vector2) -> void:
	_stamp = TextureRect.new()
	_stamp.name = "Stamp"
	_stamp.texture = UiAssets.texture(STAMP)
	_stamp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ts := _stamp.texture.get_size()
	_stamp.size = ts
	_stamp.position = (at - ts * 0.5).round()
	_stamp.pivot_offset = ts * 0.5
	_stamp.rotation = STAMP_TILT
	_stamp.visible = false
	add_child(_stamp)


func busy() -> bool:
	return _busy


func play() -> void:
	_busy = true
	open = 0.0
	_tw = create_tween()
	_tw.tween_property(self, "open", 1.0, UNROLL_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for l: Dictionary in _lines:
		var clip: Control = l["clip"]
		_tw.tween_callback(func() -> void:
			clip.size.x = 0.0
			clip.visible = true)
		_tw.tween_property(clip, "size:x", float(l["w"]), float(l["dur"]))
	if _stamp != null:
		_tw.tween_interval(STAMP_WAIT_S)
		_tw.tween_callback(func() -> void:
			_stamp.scale = Vector2.ONE * STAMP_FROM
			_stamp.modulate.a = 0.0
			_stamp.visible = true)
		_tw.tween_property(_stamp, "scale", Vector2.ONE, STAMP_FALL_S).set_trans(Tween.TRANS_QUAD).set_ease(
			Tween.EASE_IN)
		_tw.parallel().tween_property(_stamp, "modulate:a", 1.0, STAMP_FALL_S * 0.6)
		_tw.tween_callback(func() -> void: AudioHub.play(STAMP_SOUND))
		if ScreenFX.enabled():
			for s: Vector2 in SHAKE:
				_tw.tween_callback(func() -> void: position = s)
				_tw.tween_interval(SHAKE_STEP_S)
	_tw.tween_callback(finish)


## Od razu gotowy arkusz (bez dźwięku i wstrząsu).
func finish() -> void:
	if _tw != null:
		_tw.kill()
		_tw = null
	_busy = false
	open = 1.0
	position = Vector2.ZERO
	for l: Dictionary in _lines:
		(l["clip"] as Control).size.x = float(l["w"])
		(l["clip"] as Control).visible = true
	if _stamp != null:
		_stamp.scale = Vector2.ONE
		_stamp.modulate.a = 1.0
		_stamp.visible = true
	finished.emit()


func _draw() -> void:
	if _tex == null or open <= 0.0:
		return
	if open >= 1.0:
		draw_texture_rect(_tex, Rect2(Vector2.ZERO, SIZE), false)
		return
	var k := _tex.get_size() / SIZE
	var y := roundf(lerpf(ROLL_H, SIZE.y - ROLL_H, open))
	draw_texture_rect_region(_tex, Rect2(0, 0, SIZE.x, y), Rect2(0, 0, SIZE.x * k.x, y * k.y))
	draw_texture_rect_region(_tex, Rect2(0, y, SIZE.x, ROLL_H),
		Rect2(0, (SIZE.y - ROLL_H) * k.y, SIZE.x * k.x, ROLL_H * k.y))


## Kreska atramentem (ręcznie prowadzona: skoki 1 px i drobne przerwy – stałe, bez RNG) na całą szerokość `n`.
static func ink_rule(n: Control, y: float, thick: float, col: Color, x0 := 0.0, x1 := -1.0) -> void:
	n.draw.connect(func() -> void:
		var x := x0
		var end := x1 if x1 >= 0.0 else n.size.x
		var i := 0
		while x < end:
			var h := absf(fposmod(sin(float(i) * 12.9898 + y) * 43758.5453, 1.0))
			var w := minf(10.0 + roundf(h * 22.0), end - x)
			n.draw_rect(Rect2(x, y + (1.0 if h > 0.72 else 0.0), w, thick), col)
			x += w + (2.0 if h > 0.93 else 0.0)
			i += 1)
