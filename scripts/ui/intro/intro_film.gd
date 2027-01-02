# INTRO gry (prośba autora 01.01.2027): demon szaleje w dworze, dwóch pracowników UNDEVIL INC. wciąga go ssawką do
# kapsuły i odwozi na salę Maszyn. Nakładka nad całą grą: main.gd kładzie ją raz, przy pierwszej nowej grze
# (Meta.intro_seen), nad gotowym już ekranem pytania o szkolenie / wyboru pracownika – intro niczego nie wstrzymuje.
# `closing` – kadr czarny (koniec albo pominięcie), `finished` – nakładka znikła. Dowolny klawisz, klik albo pad pomija.
# „Ogranicz ruch”: stojące kadry przenikające przez czerń. Czasy i wyłącznik: data/balance.json → ui.intro.
# Ujęcia: shot_*.gd (intro_stage.gd), grafiki `intro_*` (art/v3/three/intro/), dźwięki `intro_*` (data/audio.json,
# tools/audio/gen_intro_sfx.py – każdy plik zaczyna się w chwili swojego `cue`; pominięcie je ucina).
extends CanvasLayer

signal closing
signal finished

const CFG := "ui.intro."
const SHOTS := {
	"rampage": preload("res://scripts/ui/intro/shot_rampage.gd"),
	"arrival": preload("res://scripts/ui/intro/shot_arrival.gd"),
	"suction": preload("res://scripts/ui/intro/shot_suction.gd"),
	"capture": preload("res://scripts/ui/intro/shot_capture.gd"),
	"delivery": preload("res://scripts/ui/intro/shot_delivery.gd"),
	"title": preload("res://scripts/ui/intro/shot_title.gd"),
}
const STAGE := preload("res://scripts/ui/intro/intro_stage.gd")
## Podpis pod ujęciem (klucz) – najwyżej trzy.
const CAPTIONS := {"rampage": "UI_INTRO_CAPTION_1", "arrival": "UI_INTRO_CAPTION_2", "delivery": "UI_INTRO_CAPTION_3"}
const LAYER := 95  # nad przejściami (50), pod podglądem debug (100)
const SIZE := Vector2(1920, 1080)
const BAR_PX := 92.0
const MAX_STEP := 1.0 / 15.0
const CAPTION_AT := 0.9

var _list: Array = []  # [id, sekundy]
var _i := -1
var _t := 0.0
var _out := -1.0  # > 0: gaśnie po pominięciu
var _open := -1.0  # > 0: czarny kadr odsłania grę
var _age := 0.0
var _shot: STAGE = null

var _root: Control
var _stage: Node2D
var _shade: ColorRect
var _caption: Label
var _hint: Label
var _bars: Array[ColorRect] = []


## Czy pokazać intro: nie w testach, symulacji i bez ekranu; raz na profil gracza.
static func wanted() -> bool:
	return allowed(bool(DB.balance.get_value(CFG + "enabled", true)), Meta.intro_seen, Settings.test_process,
			DisplayServer.get_name())


static func allowed(enabled: bool, seen: bool, test_process: bool, display: String) -> bool:
	return enabled and not seen and not test_process and display != "headless"


func _ready() -> void:
	layer = LAYER
	for s: Variant in DB.balance.get_value(CFG + "shots", []):
		if SHOTS.has(str(s[0])):
			_list.append([str(s[0]), maxf(0.5, float(s[1]))])
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.clip_contents = true
	add_child(_root)
	_rect(Pal.INK)
	_stage = Node2D.new()
	_root.add_child(_stage)
	_root.add_child(_vignette())
	_shade = _rect(Pal.INK)
	for top: bool in [true, false]:
		var b := ColorRect.new()
		b.color = Pal.INK
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		b.offset_bottom = BAR_PX if top else 0.0
		b.offset_top = 0.0 if top else -BAR_PX
		_root.add_child(b)
		_bars.append(b)
	_caption = _line(28, Pal.BONE, HORIZONTAL_ALIGNMENT_CENTER)
	_hint = _line(20, Pal.FLESH_DARK, HORIZONTAL_ALIGNMENT_RIGHT)
	_hint.text = tr("UI_INTRO_SKIP")
	_root.resized.connect(_fit)
	_fit()
	_next()


func _rect(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(r)
	return r


func _line(px: int, color: Color, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	DocFont.apply(l, px)
	l.add_theme_color_override(&"font_color", color)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = -BAR_PX
	l.offset_left = 40.0
	l.offset_right = -40.0
	_root.add_child(l)
	return l


func _vignette() -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, Color(Pal.INK, 0.0))
	g.set_color(1, Color(Pal.INK, 0.8))
	g.add_point(0.5, Color(Pal.INK, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.16, 0.5)
	t.width = 480
	t.height = 270
	var r := TextureRect.new()
	r.texture = t
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	return r


func _sec(key: String) -> float:
	return maxf(0.0, float(DB.balance.get_value(CFG + key, 0.0)))


## Cały przebieg [s].
func total() -> float:
	return _list.reduce(func(a: float, s: Array) -> float: return a + float(s[1]), 0.0)


func shot_id() -> String:
	return str(_list[_i][0]) if _i >= 0 and _i < _list.size() else ""


func skip() -> void:
	if _out < 0.0 and _open < 0.0 and _age >= _sec("guard_s"):
		_out = _sec("skip_s")
		if _shot != null:
			_shot.hush()


## Nic nie przechodzi do ekranu pod spodem; naciśnięcie pomija. Pełny ekran (F11) działa jak zawsze.
func _input(e: InputEvent) -> void:
	if _open >= 0.0 or e.is_action(&"toggle_fullscreen"):
		return
	var press := e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton \
			or e is InputEventScreenTouch
	if press and e.is_pressed() and not e.is_echo():
		skip()
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var d := minf(delta, MAX_STEP)
	_age += d
	if _open >= 0.0:
		_open -= d
		_root.modulate.a = clampf(_open / maxf(0.01, _sec("reveal_s")), 0.0, 1.0)
		if _open <= 0.0:
			set_process(false)
			finished.emit()
			queue_free()
		return
	if _out >= 0.0:
		_out -= d
		_shade.color.a = maxf(_shade.color.a, 1.0 - _out / maxf(0.01, _sec("skip_s")))
		_caption.modulate.a = 1.0 - _shade.color.a
		if _out <= 0.0:
			_close()
		return
	_t += d
	if _shot == null or _t >= _shot.seconds:
		_next()
		if _shot == null:
			_close()
			return
	_apply()


func _next() -> void:
	_i += 1
	_t = 0.0
	if _shot != null:
		_shot.queue_free()
		_shot = null
	if _i >= _list.size():
		return
	var id := shot_id()
	_shot = SHOTS[id].new()
	_shot.seconds = _list[_i][1]
	_stage.add_child(_shot)
	_shot.build()
	_caption.text = tr(CAPTIONS[id]) if CAPTIONS.has(id) else ""
	_apply()


func _apply() -> void:
	_shot.step(_shot.still() if Settings.reduce_motion else _t)
	var fade := _sec("still_fade_s") if Settings.reduce_motion else _sec("cut_s")
	var end := fade if _i < _list.size() - 1 else maxf(fade, _sec("end_s"))
	_shade.color.a = 1.0 - minf(STAGE.soft(_t, 0.0, fade), 1.0 - STAGE.soft(_t, _shot.seconds - end, _shot.seconds))
	_caption.modulate.a = minf(STAGE.soft(_t, CAPTION_AT, CAPTION_AT + 0.4),
			1.0 - STAGE.soft(_t, _shot.seconds - 0.3, _shot.seconds))
	_hint.modulate.a = STAGE.soft(_age, 1.0, 1.6)


## Czarny kadr: gra pod spodem gotowa, nakładka gaśnie.
func _close() -> void:
	if _shot != null:
		_shot.queue_free()
		_shot = null
	_shade.color.a = 1.0
	_caption.text = ""
	_hint.text = ""
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_open = _sec("reveal_s")
	closing.emit()


## Obraz zakrywa cały ekran, środek w środku.
func _fit() -> void:
	var k := maxf(_root.size.x / SIZE.x, _root.size.y / SIZE.y)
	_stage.scale = Vector2(k, k)
	_stage.position = (_root.size - SIZE * k) * 0.5
