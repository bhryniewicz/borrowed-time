# WERSJA 1 (23.12.2026) – poprzedni koncept, zostaje do porównania na prośbę autora; nowy: share_track_note.gd.
# ShareTrackNoteV1 – karteczka kamienia milowego przypięta nad linią kursu: ikona odblokowanej rzeczy i próg w
# udziałach.
# Stany: DONE (pinezka, odcisk ZATWIERDZONO), NEXT / NEAR (najbliższe: ikona blado, jak szkic), HIDDEN („???” i
# zamazane
# wiersze). Próg jest zawsze jawny. `set_state(…, true)` – odcisk wali w papier, zakryta karteczka się odwraca;
# „Ogranicz ruch” – od razu stan końcowy.
class_name ShareTrackNoteV1
extends Control

signal pointed(index: int, on: bool)
signal struck

enum State { HIDDEN, NEAR, NEXT, DONE }

const SIZE := Vector2(160, 224)
const SLIPS: Array[StringName] = [&"share_v1_slip_1", &"share_v1_slip_2", &"share_v1_slip_3"]
const ICON := Rect2(16, 14, 128, 128)
const SMALL_ICON := 104.0  # ikony rysowane mniejsze niż 128 px
const SMALL_BELOW := 100
const NUM := Rect2(8, 184, 144, 34)
const NUM_PX := 28
const STAMP := Rect2(5, 139, 150, 39)
const STAMP_DEG := -5.0
const PIN_TIP := Vector2(6, 45)  # czubek pinezki w grafice share_pin
const PIN_AT := Vector2(80, 14)
const SHADOW := Vector2(6, 8)
const SHADOW_A := 0.45
const TILT := 2.2  # stopnie
const DIM: Array[float] = [0.26, 0.10, 0.0, 0.0]  # papier wg stanu
const ICON_A: Array[float] = [0.0, 0.42, 0.62, 1.0]
const UNKNOWN_PX := 46
const LIFT := 1.06
const LIFT_S := 0.10
const SLAM_S := 0.13
const SLAM_FROM := 2.3
const FLIP_S := 0.22
const FRAME_W := 4.0

var index := 0
var state := State.HIDDEN
var _body: Control
var _icon: TextureRect
var _paper: TextureRect
var _veil: Control
var _num: Label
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
	rotation_degrees = (ShareTrackChartV1.hash01(index + 31) - 0.5) * 2.0 * TILT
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
	_body.add_child(_icon)
	_veil = _make_veil()
	_body.add_child(_veil)
	_num = StaffFileBits.typed(num(int(item["at"])), NUM_PX, Pal.VOID, true)
	StaffFileBits.put(_body, _num, NUM, HORIZONTAL_ALIGNMENT_CENTER)
	_stamp = approved(STAMP, STAMP_DEG)
	_body.add_child(_stamp)
	_next = StaffFileBits.silk(tr("UI_SHARES_NEXT"), 16, Pal.BONE)
	_next.add_theme_stylebox_override(&"normal", _flat(Pal.BLOOD))
	StaffFileBits.put(_body, _next, Rect2(12, 149, 136, 26), HORIZONTAL_ALIGNMENT_CENTER)
	_pin = UiAssets.boxed(&"share_pin", Vector2(UiAssets.frame_size(&"share_pin")))
	_pin.position = PIN_AT - PIN_TIP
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


## Odcisk ZATWIERDZONO w bieżącym języku.
static func approved(r: Rect2, deg: float) -> TextureRect:
	var id := &"share_stamp_pl" if TranslationServer.get_locale().begins_with("pl") else &"share_stamp_en"
	var t := LevelPaper.art(LevelPaper.scaled(id, Vector2i(r.size)), r)
	t.pivot_offset = r.size * 0.5
	t.rotation_degrees = deg
	return t


static func _flat(col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	return sb


func _make_veil() -> Control:
	var v := Control.new()
	v.size = SIZE
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	StaffFileBits.put(v, StaffFileBits.typed("???", UNKNOWN_PX, Pal.VOID, true), Rect2(8, 36, 144, 56),
		HORIZONTAL_ALIGNMENT_CENTER)
	for i in 3:
		var w := 66.0 + 56.0 * ShareTrackChartV1.hash01(index * 3 + i + 5)
		v.add_child(LevelPaper.rect(Rect2(18, 108 + i * 20, w, 12), Pal.VOID))
	return v


# --- stan ---

func set_state(s: State, animate := false) -> void:
	if s == state:
		return
	var was := state
	state = s
	if _tw != null and _tw.is_valid():
		_tw.kill()
		_body.scale = Vector2.ONE
	_apply()
	if not animate or Settings.reduce_motion:
		return
	if s == State.DONE:
		_slam()
	elif was == State.HIDDEN:
		_body.scale.x = 0.0
		_tw = create_tween()
		_tw.tween_property(_body, "scale:x", 1.0, FLIP_S).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _slam() -> void:
	_stamp.scale = Vector2.ONE * SLAM_FROM
	_stamp.modulate.a = 0.0
	_tw = create_tween()
	_tw.tween_property(_stamp, "scale", Vector2.ONE, SLAM_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.parallel().tween_property(_stamp, "modulate:a", 1.0, SLAM_S * 0.7)
	_tw.tween_callback(struck.emit)
	_tw.tween_property(_body, "scale", Vector2.ONE * 0.95, 0.03)
	_tw.tween_property(_body, "scale", Vector2.ONE, 0.12)


func _apply() -> void:
	_paper.modulate = LevelPaper.shade(DIM[state])
	_icon.visible = state != State.HIDDEN
	_icon.modulate.a = ICON_A[state]
	_veil.visible = state == State.HIDDEN
	_stamp.visible = state == State.DONE
	_stamp.modulate.a = 1.0
	_stamp.scale = Vector2.ONE
	_pin.visible = state != State.HIDDEN
	_next.visible = state == State.NEXT
	_num.add_theme_color_override(&"font_color", Pal.VOID if state >= State.NEXT else Pal.FLESH_DARK)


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
