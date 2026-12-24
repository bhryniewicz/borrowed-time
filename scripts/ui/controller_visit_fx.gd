# ControllerVisitFx – wejście „Wizyty kontrolera” (autor 24.12.2026, wersja A w grze): na automacie wypadł kontroler
# w meloniku. Cały ekran gaśnie razem z prawym panelem, z góry zjeżdżają dwa koguty, żelazny stempel wali w środek
# i zostawia „KONTROLA” (EN „AUDIT”), nad odciskiem wychyla się kontroler – i od razu wjeżdżają kartki, a odcisk
# zmniejszony zostaje nad nimi. Do kartek ok. 1,5 s. Poza stemplem żadnych napisów, taśm i znaków.
# `variant = &"b"` (tylko sonda, porównanie): stempel pada na druk firmy (ControllerForm), który potem wylatuje górą.
# `flares = false` – bez kogutów i ich światła. „Ogranicz ruch”: bez wstrząsu, kogutów i lotu – odcisk od razu.
# Użycie: `prepare()` z wyprzedzeniem, `play(bębny, pole)`; na `forms_due` otworzyć kartki na warstwie CARDS_LAYER
# i zawołać `cards_open()`, po wyborze `dismiss()`. Sam niczego nie losuje i nie decyduje (ControllerVisitFlow).
# Taśma stempla: art/v3/three/controller/stamp.js; odcisk: art/v3/gen_controller_visit.py.
# Dźwięk: `controller_alarm` (start), `controller_sting` (akcent w chwili uderzenia), `stamp_hit`.
class_name ControllerVisitFx
extends CanvasLayer

signal alarm
signal hit
signal forms_due
signal gone  # wszystko zniknęło (po `dismiss`)

# --- oś czasu (s)
const T_HIT := 0.74
const HIT_STOP_S := 0.06
const HIT_F := 14  # klatki taśmy przed uderzeniem
const TAPE_FPS := 60.0
const STING_LEAD := 0.57  # tyle przed uderzeniem startuje żądło – jego akcent wypada razem ze stemplem
const PEEK_AT := 0.86
const PEEK_S := 0.13
const T_FORMS := 1.44  # kartki
const PARK_S := 0.24  # odcisk jedzie nad kartki, kontroler chowa się za ramkę
const OUT_S := SurvivorForms.OUT_S
const RM_FORMS := 0.9  # „Ogranicz ruch”: tyle stoi odcisk na środku
const DIM_IN_S := 0.18

const LAYER := 50
const CARDS_LAYER := LAYER + 1
const TOP_LAYER := LAYER + 2  # odcisk, kontroler i stempel – nad kartkami
const SYMBOL := "controller"
const SLAM := &"controller_slam"
const SLAM_DATA := "res://assets/sprites/v3/controller/controller_slam.json"
const BEACON := preload("res://shaders/controller_beacon.gdshader")
const SLAM_SHADER := preload("res://shaders/premul_clamp.gdshader")

const STAMP_PX := Vector2(960, 474)  # = MARK w stamp.js
const STAMP_DEG := -6.0
const CENTER := Vector2(960, 540)
const PARK_C := Vector2(960, 106)
const PARK_K := 0.37
const PARK_DEG := -3.0
const FORM_K := 0.68  # wersja B: odcisk w polu druku
const PAPER_INK := 0.25  # tusz na papierze ciemniejszy niż na czarnym tle

const DIM_A := ChoiceFullscreen.DIM_A
const PULSES := 2.0
const PULSE_GROW := 0.16
const PULSE_S := 0.62
const FACE_PX := 10.0  # piksel kontrolera nad stemplem
const FACE_SRC := 3.0  # piksel symbolu w pliku
const SIREN_PX := 168.0
const SIREN_X := 112.0  # od lewej i od prawej krawędzi ekranu
const SIREN_S := 0.8  # obrót
const SIREN_LIT := 0.82
const LIGHT := 0.34
const SHAKE_PX := 15.0
const SHAKE_S := 0.30

var variant := &"a"
var flares := true

var _t := -1.0
var _rm := false
var _grid: ReelGrid
var _cell := -1
var _sent := {}
var _frames: Array = []
var _slam_tex: Texture2D
var _cards_t := -1.0  # czas od otwarcia kartek
var _out_t := -1.0  # czas od `dismiss` (ujemny – jeszcze czeka)
var _out := false
var _block: Control
var _light: ColorRect
var _back: Control
var _over: CanvasLayer
var _marks: Control
var _slam: Control
var _form: ControllerForm


func _init() -> void:
	layer = LAYER
	name = "ControllerVisitFx"


func _ready() -> void:
	_block = _canvas(self, _draw_back, CanvasItem.TEXTURE_FILTER_LINEAR)
	_light = ColorRect.new()
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = BEACON
	m.set_shader_parameter(&"color", Pal.ALARM)
	_light.material = m
	add_child(_light)
	_back = _canvas(self, _draw_sirens, CanvasItem.TEXTURE_FILTER_LINEAR)
	var premul := CanvasItemMaterial.new()
	premul.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_back.material = premul
	_over = CanvasLayer.new()
	_over.name = "Over"
	_over.layer = TOP_LAYER
	add_child(_over)
	_marks = _canvas(_over, _draw_marks, CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
	_slam = _canvas(_over, _draw_slam, CanvasItem.TEXTURE_FILTER_LINEAR)
	var sm := ShaderMaterial.new()
	sm.shader = SLAM_SHADER
	_slam.material = sm
	_hide()


func _canvas(parent: Node, f: Callable, filter: CanvasItem.TextureFilter) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = filter
	c.draw.connect(f)
	parent.add_child(c)
	return c


func active() -> bool:
	return _t >= 0.0


## Wczytuje taśmę w tle (gdy logika już wie, że przyjdzie kontroler).
func prepare() -> void:
	if _slam_tex == null and DisplayServer.get_name() != "headless":
		ResourceLoader.load_threaded_request(_slam_path())


## Pokaz dla symbolu na polu `cell` (0…8) stojących bębnów (−1 – bez pola). Headless – same sygnały.
func play(grid: ReelGrid, cell: int) -> void:
	if active():
		return
	if DisplayServer.get_name() == "headless":
		for s: Signal in [alarm, hit, forms_due]:
			s.emit()
		return
	if _slam_tex == null:
		prepare()
		_slam_tex = ResourceLoader.load_threaded_get(_slam_path())
	if _frames.is_empty():
		_frames = JSON.parse_string(FileAccess.get_file_as_string(SLAM_DATA))
	_grid = grid
	_cell = cell if grid != null and cell >= 0 and grid._cell_sym(cell) == SYMBOL else -1
	if variant == &"b":
		_form = ControllerForm.new()
		_over.add_child(_form)
		_over.move_child(_form, 0)
	_start(0.0)


## Sam odcisk nad kartkami, bez wejścia (oferta wczytana z zapisu).
func park() -> void:
	if active() or DisplayServer.get_name() == "headless":
		return
	_start(T_FORMS + PARK_S)
	for id: StringName in [&"alarm", &"sting", &"hit", &"forms"]:
		_sent[id] = true
	cards_open()


## Kartki otwarte na CARDS_LAYER: przyciemnienie przejmuje ich ekran, koguty gasną.
func cards_open() -> void:
	if active() and _cards_t < 0.0:
		_cards_t = 0.0


## Gaśnie po `delay` s (razem z kartkami) i oddaje pamięć karty; `gone` na końcu.
func dismiss(delay := 0.0) -> void:
	if active() and not _out:
		_out = true
		_out_t = -delay


## Natychmiast (koniec życia, wczytanie) – bez sygnału.
func stop() -> void:
	_hide()


func _start(at: float) -> void:
	_rm = Settings.reduce_motion
	_t = at
	_cards_t = -1.0
	_out = false
	_sent.clear()
	visible = true
	_over.visible = true
	_block.mouse_filter = Control.MOUSE_FILTER_STOP  # automat i cała gra pod spodem nieklikalne
	set_process(true)
	set_process_input(true)
	_apply()


func _hide() -> void:
	_t = -1.0
	_out = false
	visible = false
	_over.visible = false
	_slam_tex = null
	if _form != null:
		_form.queue_free()
		_form = null
	_block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)
	set_process_input(false)


func _slam_path() -> String:
	return "res://" + String(UiAssets.entry(SLAM).get("file", ""))


## Klawisze i pad w czasie wejścia przepadają (potem pilnuje tego ekran kartek).
func _input(e: InputEvent) -> void:
	if _cards_t < 0.0 and not (e is InputEventMouse) and not e.is_action(ChoiceFullscreen.PASS):
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var d := minf(delta, 1.0 / 30.0)
	_t += d
	if _cards_t >= 0.0:
		_cards_t += d
	if _out:
		_out_t += d
		if _out_t >= OUT_S:
			_hide()
			gone.emit()
			return
	_cue(&"alarm", 0.0, alarm, "controller_alarm")
	_cue(&"sting", 0.0 if _rm else T_HIT - STING_LEAD, Signal(), "controller_sting")
	_cue(&"hit", 0.0 if _rm else T_HIT, hit, "stamp_hit")
	_cue(&"forms", RM_FORMS if _rm else T_FORMS, forms_due, "")
	_apply()


func _cue(id: StringName, at: float, sig: Signal, sfx: String) -> void:
	if _t < at or _sent.has(id):
		return
	_sent[id] = true
	if sfx != "":
		AudioHub.play(sfx)
	if not sig.is_null():
		sig.emit()


# --- stan w chwili _t ---

func _span(a: float, b: float) -> float:
	return clampf((_t - a) / (b - a), 0.0, 1.0)


func _fade() -> float:
	return 1.0 - clampf(_out_t / OUT_S, 0.0, 1.0) if _out else 1.0


## 0 – odcisk na środku, 1 – nad kartkami.
func _parked() -> float:
	if _rm:
		return 1.0 if _t >= RM_FORMS else 0.0
	return smoothstep(0.0, 1.0, _span(T_FORMS, T_FORMS + PARK_S))


## Koguty i ich światło: gasną, gdy wjeżdżają kartki.
func _alarm_a() -> float:
	if not flares or _rm:
		return 0.0
	return minf(_span(0.0, 0.16), 1.0 - _span(T_FORMS, T_FORMS + 0.3)) * _fade()


func _origin() -> Vector2:
	return ((_block.size - ChoiceFullscreen.FRAME) * 0.5).round()


func _apply() -> void:
	var vp := _block.get_viewport_rect().size
	for c: Control in [_block, _light, _back, _marks, _slam]:
		c.size = vp
	var shake := Vector2.ZERO
	var from := T_HIT + HIT_STOP_S
	if not _rm and _t >= from:
		shake = Vector2(sin(_t * 71.0) * 0.5, cos(_t * 88.0)) * pow(1.0 - _span(from, from + SHAKE_S), 2.0) * SHAKE_PX
	offset = shake
	_over.offset = shake
	var a := _alarm_a()
	_light.visible = a > 0.0
	var m := _light.material as ShaderMaterial
	var y := SIREN_PX * 0.5
	m.set_shader_parameter(&"rect_px", vp)
	m.set_shader_parameter(&"lamp_a", Vector2(SIREN_X, y))
	m.set_shader_parameter(&"lamp_b", Vector2(vp.x - SIREN_X, y))
	m.set_shader_parameter(&"angle", _t / SIREN_S * TAU)
	m.set_shader_parameter(&"power", a * LIGHT)
	if _form != null:
		_place_form()
	for c: Control in [_block, _back, _marks, _slam]:
		c.queue_redraw()


## Wersja B: druk wylatuje z pola bębna na środek, po stemplu ustępuje kartkom górą.
func _place_form() -> void:
	var k := 1.0 if _rm else 1.0 - pow(1.0 - _span(0.12, 0.52), 3.0)
	var from := _cell_rect().get_center() if _cell >= 0 else _origin() + CENTER
	var mid := from.lerp(_origin() + CENTER, k)
	mid.y -= _parked() * (_origin().y + CENTER.y + ControllerForm.SIZE.y)
	_form.scale = Vector2.ONE * lerpf(0.08, 1.0, k)
	_form.rotation = lerpf(-1.4, 0.0, k)
	_form.position = mid - ControllerForm.SIZE * 0.5
	_form.modulate.a = (1.0 if _rm else _span(0.12, 0.2)) * _fade()


# --- rysowanie ---

func _draw_back() -> void:
	var a := DIM_A * (1.0 if _rm else _span(0.0, DIM_IN_S)) * _fade()
	if _cards_t >= 0.0:  # ekran kartek wnosi własne przyciemnienie – razem zawsze DIM_A
		var under := DIM_A * (1.0 if _rm else clampf(_cards_t / PerkPickScreen.DIM_S, 0.0, 1.0))
		a = minf(a, 1.0 - (1.0 - DIM_A) / (1.0 - under))
	_block.draw_rect(Rect2(Vector2.ZERO, _block.size).grow(40.0), Color(Pal.VOID_DEEP, a))
	if _cell >= 0 and not _rm and _t < T_HIT:
		_draw_symbol()


func _cell_rect() -> Rect2:
	return _grid.get_global_transform_with_canvas() * _grid.cell_rect(_cell)


## Pole kontrolera pulsuje nad przygaszonym automatem, aż spadnie stempel.
func _draw_symbol() -> void:
	var r := _cell_rect()
	var p := 0.5 - 0.5 * cos(minf(_t / PULSE_S, 1.0) * PULSES * TAU)
	var tex := UiAssets.texture(&"reel_sym_controller", Vector2i(84, 84))
	_block.draw_texture_rect(_grid.tile(_cell), r, false)
	_block.draw_rect(r, Color(Pal.VOID, 0.75))
	_block.draw_rect(r, Color(Pal.SCAB_DARK, 0.8 * p))
	_block.draw_rect(r.grow(1.0), Color(Pal.ALARM, 0.35 + 0.65 * p), false, 4.0)
	var s := tex.get_size() * (1.0 + PULSE_GROW * p)
	_block.draw_texture_rect(tex, Rect2(r.get_center() - s * 0.5, s), false)


func _draw_sirens() -> void:
	var a := _alarm_a()
	if a <= 0.0:
		return
	var tex := UiAssets.texture(&"controller_siren", Vector2i(1800, 1200))
	var down := 1.0 - pow(1.0 - _span(0.0, 0.24), 3.0)
	var f := int(fposmod(_t / SIREN_S, 1.0) * 24.0)
	for i in 2:
		var g := f if i == 0 else 23 - f
		var x := SIREN_X if i == 0 else _back.size.x - SIREN_X
		# koguty wiszą pod sufitem – klatka odwrócona w pionie; kolor przemnożony przez alfę
		_back.draw_set_transform(Vector2(x, -8.0 - (1.0 - down) * SIREN_PX), 0.0, Vector2(1, -1))
		_back.draw_texture_rect_region(tex, Rect2(-SIREN_PX * 0.5, -SIREN_PX, SIREN_PX, SIREN_PX),
			Rect2(g % 6 * 300, g / 6 * 300, 300, 300), Color(SIREN_LIT * a, SIREN_LIT * a, SIREN_LIT * a, a))
	_back.draw_set_transform(Vector2.ZERO)


## Odcisk i kontroler wychylający się zza jego górnej krawędzi (ten sam przechył).
func _draw_marks() -> void:
	if not _rm and _t < T_HIT:
		return
	var tex := UiAssets.texture(StringName("controller_stamp_" + _lang()), Vector2i(STAMP_PX))
	var p := _parked()
	var at := _origin() + CENTER.lerp(PARK_C, p)
	var k := lerpf(1.0, PARK_K, p)
	var deg := lerpf(STAMP_DEG, PARK_DEG, p)
	var col := Color(Color.WHITE, _fade())
	if _form != null:
		at = _form.position + ControllerForm.FIELD.get_center()
		k = FORM_K
		deg = STAMP_DEG
		col = Color(Color.WHITE.darkened(PAPER_INK), _form.modulate.a)
	_marks.draw_set_transform(at, deg_to_rad(deg), Vector2.ONE * k)
	_marks.draw_texture_rect(tex, Rect2(-STAMP_PX * 0.5, STAMP_PX), false, col)
	if _form == null:
		_draw_face(col)
	_marks.draw_set_transform(Vector2.ZERO)


func _draw_face(col: Color) -> void:
	var up := 1.0 if _rm else _span(PEEK_AT, PEEK_AT + PEEK_S)
	up = 1.0 - pow(1.0 - up, 3.0)
	up *= 1.0 - _span(T_FORMS, T_FORMS + 0.1) if not _rm else 1.0 - _parked()
	if up <= 0.0:
		return
	var tex := UiAssets.texture(&"reel_sym_controller", Vector2i(84, 84))
	var used := Rect2(tex.get_image().get_used_rect())
	var rows := roundf(used.size.y / FACE_SRC * up)  # całe piksele
	var src := Rect2(used.position, Vector2(used.size.x, rows * FACE_SRC))
	var sz := src.size * FACE_PX / FACE_SRC
	_marks.draw_texture_rect_region(tex, Rect2(Vector2(-sz.x * 0.5, -STAMP_PX.y * 0.5 - sz.y + 8.0), sz), src, col)


static func _lang() -> String:
	return "pl" if TranslationServer.get_locale().begins_with("pl") else "en"


## Klatka taśmy: spadanie, zatrzymanie na ostrej klatce uderzenia, odskok z rozpryskiem tuszu i kurzem.
func _draw_slam() -> void:
	if _rm or _slam_tex == null or _frames.is_empty():
		return
	var last := _frames.size() - 1
	var t := _t - T_HIT
	var i := HIT_F + int(floorf(t * TAPE_FPS))
	if t >= 0.0:
		i = last if t < HIT_STOP_S else HIT_F + int((t - HIT_STOP_S) * TAPE_FPS)
	if i < 0 or (i >= last and t >= HIT_STOP_S):
		return
	var f: Array = _frames[i]
	var src := Rect2(f[0], f[1], f[2], f[3])
	var at := _origin() + CENTER
	var k := 1.0
	if _form != null:
		at = _form.position + ControllerForm.FIELD.get_center()
		k = FORM_K
	_slam.draw_set_transform(at, 0.0, Vector2.ONE * k)
	_slam.draw_texture_rect_region(_slam_tex, Rect2(Vector2(f[4], f[5]) - CENTER, src.size * float(f[6])), src)
	_slam.draw_set_transform(Vector2.ZERO)
