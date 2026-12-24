# ShareTrackNote – karteczka przypięta nad linią kursu: ikona i nazwa odblokowanej rzeczy. Stany: FAR i NEXT (ikona jako
# rysunek piórem – shader share_track_sketch, bez pinezki), DONE (pełna ikona, pinezka, odcisk UNDEVIL INC.).
# `set_state(DONE, true, delay)` – wbicie: spada pinezka, papier siada, rysunek nabiera barw, wali pieczątka i zostawia
# odcisk z rozpryskiem tuszu. „Ogranicz ruch” – od razu stan końcowy.
class_name ShareTrackNote
extends Control

signal pointed(index: int, on: bool)
## Uderzenie w papier: pinezka (`hard` = false) albo pieczątka.
signal struck(hard: bool)

enum State { FAR, NEXT, DONE }

const SKETCH := preload("res://shaders/share_track_sketch.gdshader")

const SIZE := Vector2(168, 240)
const SLIPS: Array[StringName] = [&"share_slip_1", &"share_slip_2", &"share_slip_3"]
const ICON := Rect2(20, 12, 128, 128)
const SMALL_ICON := 104.0  # ikony rysowane mniejsze niż 128 px
const SMALL_BELOW := 100
const TITLE := Rect2(8, 195, 152, 42)
const TITLE_PX := Vector2i(14, 20)  # najmniejsze i największe pismo nazwy
const TITLE_LEAD := -1
const STAMP := Rect2(28, 124, 124, 62)
const STAMP_DEG := -7.0
const NEXT := Rect2(14, 156, 140, 26)
const PIN_TIP := Vector2(6, 45)  # czubek pinezki w grafice share_pin
const PIN_AT := Vector2(84, 14)
const SHADOW := Vector2(6, 8)
const SHADOW_A := 0.45
const TILT := 2.2  # stopnie
const DIM: Array[float] = [0.08, 0.0, 0.0]  # papier wg stanu
const INK_A: Array[float] = [0.72, 1.0, 1.0]  # rysunek wg stanu
const LIFT := 1.06
const LIFT_S := 0.10
const PIN_S := 0.11
const PIN_FROM := Vector2(64, -120)
const PIN_SCALE := 1.8
const FILL_S := 0.20
const SLAM_S := 0.12
const SLAM_FROM := 2.5
const DENT_S := 0.45
const DROPS := 9
const FRAME_W := 4.0

var index := 0
var state := State.FAR
var _body: Control
var _icon: TextureRect
var _paper: TextureRect
var _ink: ShaderMaterial
var _dent: Control
var _dent_k := 0.0
var _title: Label
var _next: Label
var _stamp: TextureRect
var _pin: TextureRect
var _hot := false
var _tw: Tween


func setup(p_index: int, item: Dictionary) -> void:
	index = p_index
	name = "Note%d" % (index + 1)
	size = SIZE
	pivot_offset = PIN_AT
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func() -> void: pointed.emit(index, true))
	mouse_exited.connect(func() -> void: pointed.emit(index, false))
	rotation_degrees = (ShareTrackChart.hash01(index + 31) - 0.5) * 2.0 * TILT
	var tex := UiAssets.texture(SLIPS[index % SLIPS.size()], Vector2i(SIZE))
	_body = Control.new()
	_body.size = SIZE
	_body.pivot_offset = SIZE * 0.5
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_body)
	var sh := LevelPaper.art(tex, Rect2(SHADOW, SIZE))
	sh.modulate = Color(Pal.INK, SHADOW_A)
	_body.add_child(sh)
	_paper = LevelPaper.art(tex, Rect2(Vector2.ZERO, SIZE))
	_body.add_child(_paper)
	_icon = icon_in(StringName(str(item["icon"])), ICON)
	_ink = sketch(_icon)
	_body.add_child(_icon)
	_title = _make_title(short_name(item))
	_body.add_child(_title)
	_dent = Control.new()
	_dent.position = STAMP.get_center()
	_dent.rotation_degrees = STAMP_DEG
	_dent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dent.draw.connect(_draw_dent)
	_body.add_child(_dent)
	_stamp = LevelPaper.stamp(STAMP, STAMP_DEG)
	_body.add_child(_stamp)
	_next = StaffFileBits.silk(tr("UI_SHARES_NEXT"), 16, Pal.BONE)
	_next.add_theme_stylebox_override(&"normal", _flat(Pal.BLOOD))
	StaffFileBits.put(_body, _next, NEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_pin = UiAssets.boxed(&"share_pin", Vector2(UiAssets.frame_size(&"share_pin")))
	_pin.position = PIN_AT - PIN_TIP
	_pin.pivot_offset = PIN_TIP
	_body.add_child(_pin)
	draw.connect(_draw_frame)
	_apply()


# --- wspólne z kartą i ekranem ---

## Liczba z odstępem co trzy cyfry (`1 240`).
static func num(n: int) -> String:
	var s := str(n)
	return s if s.length() < 4 else "%s %s" % [s.left(-3), s.right(3)]


## Ikona wpisana w pole `r`: rysunki 128 px w skali 1, mniejsze (postacie, symbole bębnów) do SMALL_ICON.
static func icon_in(id: StringName, r: Rect2) -> TextureRect:
	var fs := UiAssets.frame_size(id, Vector2i(128, 128))
	var px := r.size.x if maxi(fs.x, fs.y) >= SMALL_BELOW else SMALL_ICON
	var t := UiAssets.boxed(id, Vector2(px, px))
	t.position = (r.get_center() - Vector2(px, px) * 0.5).round()
	return t


## Zamienia ikonę w rysunek piórem; `fill` materiału = 1 – z powrotem pełna ikona.
static func sketch(icon: TextureRect) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SKETCH
	m.set_shader_parameter(&"px", Vector2.ONE / icon.size)
	icon.material = m
	return m


## Nazwa bez członu przed kropką (`KRĄG II · SYPIALNIE` → `SYPIALNIE`).
static func short_name(item: Dictionary) -> String:
	var t := str(TranslationServer.translate(str(item["name_key"])))
	return t.get_slice(" · ", 1) if t.contains(" · ") else t


## Największe pismo, przy którym nazwa mieści się w jednym albo dwóch wierszach.
func _make_title(text: String) -> Label:
	var px := TITLE_PX.y
	while px > TITLE_PX.x:
		var box := DocFont.BOLD.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, TITLE.size.x, px)
		var words := Array(text.split(" ")).map(func(w: String) -> float:
			return DocFont.BOLD.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
		var rows := roundi(box.y / DocFont.BOLD.get_height(px))
		if float(words.max()) <= TITLE.size.x and (rows == 1 or rows == 2 and px <= TITLE_PX.y - 3):
			break
		px -= 1
	var l := StaffFileBits.typed(text, px, Pal.VOID, true)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override(&"line_spacing", TITLE_LEAD)
	l.position = TITLE.position
	l.size = TITLE.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func _flat(col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	return sb


# --- stan ---

func set_state(s: State, animate := false, delay := 0.0) -> void:
	if s == state:
		return
	state = s
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_apply()
	if animate and s == State.DONE and not Settings.reduce_motion:
		_strike(delay)


func _strike(delay: float) -> void:
	var home := _pin.position
	_pin.visible = false
	_stamp.visible = false
	_set_fill(0.0)
	_tw = create_tween()
	_tw.tween_interval(delay)
	_tw.tween_callback(func() -> void:
		_pin.visible = true
		_pin.position = home + PIN_FROM
		_pin.scale = Vector2.ONE * PIN_SCALE)
	_tw.tween_property(_pin, "position", home, PIN_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.parallel().tween_property(_pin, "scale", Vector2.ONE, PIN_S)
	_tw.tween_callback(_hit.bind(false, 0.97))
	_tw.tween_method(_set_fill, 0.0, 1.0, FILL_S)
	_tw.tween_callback(func() -> void:
		z_index = 2  # spadająca pieczątka zasłania sąsiednie karteczki
		_stamp.visible = true
		_stamp.modulate.a = 0.0
		_stamp.scale = Vector2.ONE * SLAM_FROM)
	_tw.tween_property(_stamp, "scale", Vector2.ONE, SLAM_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.parallel().tween_property(_stamp, "modulate:a", 1.0, SLAM_S * 0.7)
	_tw.tween_callback(_hit.bind(true, 0.92))
	_tw.tween_method(_set_dent, 1.0, 0.0, DENT_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tw.tween_callback(func() -> void: z_index = 1 if _hot else 0)


## Karteczka wciśnięta w papier i odbicie.
func _hit(hard: bool, press: float) -> void:
	struck.emit(hard)
	_body.scale = Vector2.ONE * press
	_body.rotation_degrees = -1.6 if hard else 1.0
	var tw := create_tween().set_parallel()
	tw.tween_property(_body, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_body, "rotation", 0.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _set_fill(k: float) -> void:
	_ink.set_shader_parameter(&"fill", k)


func _set_dent(k: float) -> void:
	_dent_k = k
	_dent.queue_redraw()


## Ślad uderzenia: wgnieciona ramka rozchodząca się w papierze i krople tuszu.
func _draw_dent() -> void:
	if _dent_k <= 0.0:
		return
	var out := 1.0 - _dent_k
	var box := Rect2(-STAMP.size * 0.5, STAMP.size).grow(2.0 + 16.0 * out)
	_dent.draw_rect(box, Color(Pal.SCAB, 0.6 * _dent_k), false, 1.0 + 4.0 * _dent_k)
	for i in DROPS:
		var h := ShareTrackChart.hash01(index * 13 + i)
		var dir := Vector2.from_angle(TAU * (i + h * 0.7) / DROPS)
		var at := dir * STAMP.size * (0.5 + (0.18 + 0.3 * h) * out)
		_dent.draw_circle(at, 1.5 + 3.0 * h, Color(Pal.BLOOD, minf(1.0, _dent_k * 1.8)), true, -1.0, true)


func _apply() -> void:
	var done := state == State.DONE
	_paper.modulate = LevelPaper.shade(DIM[state])
	_ink.set_shader_parameter(&"ink", Color(Pal.FLESH_DARK if state == State.FAR else Pal.SCAB, INK_A[state]))
	_set_fill(1.0 if done else 0.0)
	_set_dent(0.0)
	_stamp.visible = done
	_stamp.modulate.a = 1.0
	_stamp.scale = Vector2.ONE
	_pin.visible = done
	_pin.position = PIN_AT - PIN_TIP
	_pin.scale = Vector2.ONE
	_next.visible = state == State.NEXT
	_title.add_theme_color_override(&"font_color", Pal.VOID if state >= State.NEXT else Pal.FLESH_DARK)


## Wskazana (mysz, klawiatura, pad): ramka, a w ruchu – uniesienie.
func set_hot(on: bool) -> void:
	if on == _hot:
		return
	_hot = on
	z_index = 1 if on else 0
	queue_redraw()
	if Settings.reduce_motion:
		return
	create_tween().tween_property(self, "scale", Vector2.ONE * (LIFT if on else 1.0), LIFT_S)


func _draw_frame() -> void:
	if _hot:
		draw_rect(Rect2(Vector2.ZERO, SIZE).grow(6.0), Pal.VOID, false, FRAME_W + 4.0)
		draw_rect(Rect2(Vector2.ZERO, SIZE).grow(6.0), Pal.ALARM, false, FRAME_W)
