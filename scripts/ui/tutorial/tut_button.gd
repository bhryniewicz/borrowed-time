# Przycisk samouczka. Dwa wyglądy: z taśmy trzech klatek (`tut_btn_*`: zwykły, najechany, wciśnięty) i drukowany na
# papierze dymka (`paper` – pole z atramentu, `link` – sam podkreślony napis). Nie bierze fokusu: klawisze prowadzi
# _hub.gd, a spacja w grze zostaje dla wajchy.
extends Control

signal pressed

const ART := preload("res://scripts/ui/tutorial/tut_art.gd")
const PAD := Vector2(18, 8)
const LINE := 2.0
const LOOP := &"tut_point_a_ring_w"  # słowo zakreślone czerwonym piórem
const LOOP_PAD := Vector2(26, 13)

enum Kind { ART_STRIP, PAPER, LINK, LOOP }

var picked := false:  # wskazany klawiaturą
	set(v):
		picked = v
		queue_redraw()
var tilt := 0.0:  # dzwoniąca słuchawka: obrót obrazka (rad), napis pod nim stoi
	set(v):
		if tilt != v:
			tilt = v
			queue_redraw()
var text := ""
var kind := Kind.PAPER
var px := 20
var sound := "ui_click"
var light := false  # LINK na ciemnym tle
var _id := &""
var _hover := false
var _down := false


static func strip(id: StringName, at: Vector2, label := "") -> Control:
	var b := new()
	b.kind = Kind.ART_STRIP
	b._id = id
	b.text = label
	b.position = at
	var s: Array = UiAssets.entry(id)["size"]
	b.size = Vector2(float(s[0]), float(s[1]))
	return b


static func printed(label: String, font_px: int, as_link := false) -> Control:
	var b := new()
	b.kind = Kind.LINK if as_link else Kind.PAPER
	b.text = label
	b.px = font_px
	b.fit_size()
	return b


## Zmiana wyglądu w miejscu: sama ikona (`tip` – dymek pod kursorem) albo napis.
func show_art(id: StringName, tip: String) -> void:
	kind = Kind.ART_STRIP
	_id = id
	text = ""
	tooltip_text = tip
	size = ART.frame_px(id)
	queue_redraw()


func show_text(label: String, as_kind: Kind) -> void:
	kind = as_kind
	text = label
	tooltip_text = ""
	fit_size()
	queue_redraw()


func fit_size() -> void:
	var w := _font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	var pad := PAD * 2.0
	if kind == Kind.LINK:
		pad = Vector2(0, 8)
	elif kind == Kind.LOOP:
		pad = LOOP_PAD * 2.0
	size = (w + pad).ceil()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_entered.connect(_point.bind(true))
	mouse_exited.connect(_point.bind(false))


func _font() -> Font:
	return DocFont.REGULAR if kind == Kind.LINK else DocFont.BOLD


func _point(on: bool) -> void:
	_hover = on
	_down = _down and on
	if on:
		AudioHub.play("ui_hover")
	queue_redraw()


func press() -> void:
	AudioHub.play(sound)
	pressed.emit()


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if mb.pressed:
		_down = true
	elif _down:
		_down = false
		press()
	queue_redraw()


func _draw() -> void:
	var lit := _hover or picked
	if kind == Kind.ART_STRIP:
		var mid := Vector2(size.x, size.y if text == "" else ART.field(_id, "label").position.y) * 0.5
		draw_set_transform(mid, tilt)
		draw_texture(ART.cell(_id, 2 if _down else (1 if lit else 0)), -mid)
		draw_set_transform(Vector2.ZERO)
		if text != "":
			var r := ART.field(_id, "label")
			_text(Rect2(r.position + Vector2(0, 3.0 if _down else 0.0), r.size), 24, Pal.BONE)
		return
	if kind == Kind.LINK:
		var ink := Pal.BLOOD if lit else Pal.SCAB
		if light:
			ink = Pal.BONE if lit else Pal.FLESH
		_text(Rect2(Vector2.ZERO, size), px, ink)
		var y := roundf(size.y * 0.5 + _font().get_ascent(px) * 0.5)
		draw_rect(Rect2(0, y, size.x, 1.0), ink)
		return
	if kind == Kind.LOOP:
		_draw_loop(lit)
		return
	draw_rect(Rect2(Vector2.ZERO, size), Pal.SCAB if lit else Pal.VOID)
	draw_rect(Rect2(Vector2.ONE * 3.0, size - Vector2.ONE * 6.0), Pal.FLESH if lit else Pal.FLESH_DARK, false, LINE)
	_text(Rect2(Vector2(0, 1.0 if _down else 0.0), size), px, Pal.BONE)


## Napis w odręcznej pętli; pod kursorem grubsza i ciemniejsza.
func _draw_loop(lit: bool) -> void:
	var n := int(UiAssets.entry(LOOP)["frames"])
	var r := Rect2(Vector2(0, 1.0 if _down else 0.0), size)
	for i in (2 if lit else 1):
		draw_texture_rect(ART.cell(LOOP, n - 1), r.grow(float(i) * 2.0), false, Pal.BLOOD)
	_text(r, px, Pal.VOID if not lit else Pal.BLOOD)


func _text(r: Rect2, font_px: int, col: Color) -> void:
	var f := _font()
	var p := ART.fit(f, text, font_px, r.size.x)
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, p).x
	var at := r.position + Vector2((r.size.x - w) * 0.5, (r.size.y + f.get_ascent(p) - f.get_descent(p)) * 0.5)
	draw_string(f, at.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, p, col)
